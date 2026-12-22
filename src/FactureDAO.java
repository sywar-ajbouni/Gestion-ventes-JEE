package tn.isg.ventes.dao;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import tn.isg.ventes.model.BonLivraison;
import tn.isg.ventes.model.Facture;
import tn.isg.ventes.model.LigneFacture;
import tn.isg.ventes.model.Reglement;
import tn.isg.ventes.util.BusinessException;
import tn.isg.ventes.util.Db;
import tn.isg.ventes.util.Montant;
import tn.isg.ventes.util.Numero;

public class FactureDAO {

    /** Le client d'une facture est celui des commandes dont proviennent les BL facturés. */
    private static final String BASE =
            "SELECT {TOP} f.id_facture, f.numero, f.date_facture, f.montant_ht, f.montant_tva, f.montant_ttc, f.statut, "
            + "cl.id_client, cl.raison_sociale, ISNULL(r.t, 0) AS regle "
            + "FROM FACTURE f "
            + "OUTER APPLY (SELECT TOP 1 c.id_client, c.raison_sociale FROM LIGNE_FACTURE lf "
            + "   JOIN LIGNE_BL lb ON lb.id_ligne_bl = lf.id_ligne_bl "
            + "   JOIN BON_LIVRAISON b ON b.id_bl = lb.id_bl "
            + "   JOIN COMMANDE co ON co.id_commande = b.id_commande "
            + "   JOIN CLIENT c ON c.id_client = co.id_client "
            + "   WHERE lf.id_facture = f.id_facture) cl "
            + "OUTER APPLY (SELECT SUM(montant) AS t FROM REGLEMENT WHERE id_facture = f.id_facture) r ";

    /** Quantité restant à facturer pour une ligne de BL (livré - déjà facturé hors factures annulées). */
    private static final String RESTE_FACTURER =
            "OUTER APPLY (SELECT SUM(lf.quantite_facturee) AS q FROM LIGNE_FACTURE lf "
            + "   JOIN FACTURE f ON f.id_facture = lf.id_facture "
            + "   WHERE lf.id_ligne_bl = lb.id_ligne_bl AND f.statut <> 'ANNULEE') inv ";

    private Facture map(ResultSet rs) throws SQLException {
        Facture f = new Facture();
        f.setId(rs.getInt("id_facture"));
        f.setNumero(rs.getString("numero"));
        f.setDateFacture(rs.getDate("date_facture").toLocalDate());
        f.setMontantHt(rs.getBigDecimal("montant_ht"));
        f.setMontantTva(rs.getBigDecimal("montant_tva"));
        f.setMontantTtc(rs.getBigDecimal("montant_ttc"));
        f.setStatut(rs.getString("statut"));
        f.setIdClient(rs.getInt("id_client"));
        String nom = rs.getString("raison_sociale");
        f.setClientNom(nom == null ? "" : nom);
        f.setMontantRegle(rs.getBigDecimal("regle"));
        return f;
    }

    private List<Facture> list(String where, List<Object> params, int limit) throws SQLException {
        List<Facture> list = new ArrayList<>();
        String sql = BASE.replace("{TOP}", limit > 0 ? "TOP (" + limit + ")" : "")
                + where + " ORDER BY f.date_facture DESC, f.id_facture DESC";
        try (Connection c = Db.getConnection(); PreparedStatement ps = c.prepareStatement(sql)) {
            Db.bind(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(map(rs));
                }
            }
        }
        return list;
    }

    /** Recherche par numéro ou client (q), client précis (idClient > 0) et statut de règlement. */
    public List<Facture> search(String q, int idClient, String statut) throws SQLException {
        StringBuilder where = new StringBuilder("WHERE 1 = 1");
        List<Object> params = new ArrayList<>();
        if (q != null && !q.isEmpty()) {
            where.append(" AND (f.numero LIKE ? OR cl.raison_sociale LIKE ?)");
            params.add("%" + q + "%");
            params.add("%" + q + "%");
        }
        if (idClient > 0) {
            where.append(" AND cl.id_client = ?");
            params.add(idClient);
        }
        if (statut != null && !statut.isEmpty()) {
            where.append(" AND f.statut = ?");
            params.add(statut);
        }
        return list(where.toString(), params, 0);
    }

    /** Factures non réglées ou partiellement réglées (pour l'enregistrement d'un règlement). */
    public List<Facture> findImpayees(int limit) throws SQLException {
        return list("WHERE f.statut IN ('NON_REGLEE', 'PARTIELLEMENT_REGLEE')", new ArrayList<>(), limit);
    }

    /** Factures qui portent sur des livraisons d'une commande donnée. */
    public List<Facture> findByCommande(int idCommande) throws SQLException {
        List<Object> params = new ArrayList<>();
        params.add(idCommande);
        return list("WHERE f.id_facture IN (SELECT lf2.id_facture FROM LIGNE_FACTURE lf2 "
                + "JOIN LIGNE_BL lb2 ON lb2.id_ligne_bl = lf2.id_ligne_bl "
                + "JOIN BON_LIVRAISON b2 ON b2.id_bl = lb2.id_bl WHERE b2.id_commande = ?)", params, 0);
    }

    public Facture findById(int id) throws SQLException {
        try (Connection c = Db.getConnection()) {
            Facture f = null;
            try (PreparedStatement ps = c.prepareStatement(BASE.replace("{TOP}", "") + "WHERE f.id_facture = ?")) {
                ps.setInt(1, id);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        f = map(rs);
                    }
                }
            }
            if (f == null) {
                return null;
            }
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT lf.id_ligne_facture, lf.id_facture, lf.id_ligne_bl, b.id_bl, b.numero AS num_bl, "
                    + "p.reference, p.designation, lf.quantite_facturee, lf.prix_unitaire_ht, lf.taux_tva "
                    + "FROM LIGNE_FACTURE lf JOIN LIGNE_BL lb ON lb.id_ligne_bl = lf.id_ligne_bl "
                    + "JOIN BON_LIVRAISON b ON b.id_bl = lb.id_bl "
                    + "JOIN LIGNE_COMMANDE lc ON lc.id_ligne = lb.id_ligne_commande "
                    + "JOIN PRODUIT p ON p.id_produit = lc.id_produit "
                    + "WHERE lf.id_facture = ? ORDER BY lf.id_ligne_facture")) {
                ps.setInt(1, id);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        LigneFacture l = new LigneFacture();
                        l.setId(rs.getInt("id_ligne_facture"));
                        l.setIdFacture(rs.getInt("id_facture"));
                        l.setIdLigneBl(rs.getInt("id_ligne_bl"));
                        l.setIdBl(rs.getInt("id_bl"));
                        l.setNumeroBl(rs.getString("num_bl"));
                        l.setReference(rs.getString("reference"));
                        l.setDesignation(rs.getString("designation"));
                        l.setQuantiteFacturee(rs.getInt("quantite_facturee"));
                        l.setPrixUnitaireHt(rs.getBigDecimal("prix_unitaire_ht"));
                        l.setTauxTva(rs.getBigDecimal("taux_tva"));
                        f.getLignes().add(l);
                    }
                }
            }
            f.setReglements(new ReglementDAO().findByFacture(c, id));
            return f;
        }
    }

    /** Bons de livraison valides dont des quantités restent à facturer. */
    public List<BonLivraison> findBLFacturables() throws SQLException {
        List<BonLivraison> list = new ArrayList<>();
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT b.id_bl, b.numero, b.date_bl, b.id_commande, co.numero AS num_cmd, c.id_client, c.raison_sociale, "
                     + "SUM(lb.quantite_livree) AS livre, SUM(lb.quantite_livree - ISNULL(inv.q, 0)) AS reste "
                     + "FROM BON_LIVRAISON b JOIN COMMANDE co ON co.id_commande = b.id_commande "
                     + "JOIN CLIENT c ON c.id_client = co.id_client "
                     + "JOIN LIGNE_BL lb ON lb.id_bl = b.id_bl "
                     + RESTE_FACTURER
                     + "WHERE b.statut = 'VALIDE' "
                     + "GROUP BY b.id_bl, b.numero, b.date_bl, b.id_commande, co.numero, c.id_client, c.raison_sociale "
                     + "HAVING SUM(lb.quantite_livree - ISNULL(inv.q, 0)) > 0 "
                     + "ORDER BY c.raison_sociale, b.date_bl, b.id_bl");
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                BonLivraison bl = new BonLivraison();
                bl.setId(rs.getInt("id_bl"));
                bl.setNumero(rs.getString("numero"));
                bl.setDateBl(rs.getDate("date_bl").toLocalDate());
                bl.setIdCommande(rs.getInt("id_commande"));
                bl.setNumeroCommande(rs.getString("num_cmd"));
                bl.setIdClient(rs.getInt("id_client"));
                bl.setClientNom(rs.getString("raison_sociale"));
                bl.setQuantiteTotale(rs.getInt("livre"));
                bl.setQuantiteAFacturer(rs.getInt("reste"));
                list.add(bl);
            }
        }
        return list;
    }

    /**
     * Crée une facture à partir d'un ou plusieurs BL d'un même client.
     * Choix de conception : chaque ligne de facture reprend la quantité livrée non encore facturée
     * (prix et TVA de la commande) ; une même quantité livrée ne peut donc jamais être facturée deux fois.
     */
    public int creer(int[] idBls) throws SQLException, BusinessException {
        if (idBls == null || idBls.length == 0) {
            throw new BusinessException("Sélectionnez au moins un bon de livraison.");
        }
        return Db.inTransaction(c -> {
            StringBuilder in = new StringBuilder();
            for (int i = 0; i < idBls.length; i++) {
                in.append(i == 0 ? "?" : ", ?");
            }

            // 1. verrouiller les BL (empêche deux facturations simultanées des mêmes quantités)
            Set<Integer> clients = new HashSet<>();
            Set<Integer> trouves = new HashSet<>();
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT b.id_bl, b.statut, co.id_client FROM BON_LIVRAISON b WITH (UPDLOCK, ROWLOCK) "
                    + "JOIN COMMANDE co ON co.id_commande = b.id_commande WHERE b.id_bl IN (" + in + ")")) {
                for (int i = 0; i < idBls.length; i++) {
                    ps.setInt(i + 1, idBls[i]);
                }
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        if (!"VALIDE".equals(rs.getString("statut"))) {
                            throw new BusinessException("Un bon de livraison sélectionné est annulé.");
                        }
                        trouves.add(rs.getInt("id_bl"));
                        clients.add(rs.getInt("id_client"));
                    }
                }
            }
            Set<Integer> demandes = new HashSet<>();
            for (int id : idBls) {
                demandes.add(id);
            }
            if (!trouves.equals(demandes)) {
                throw new BusinessException("Bon de livraison introuvable.");
            }
            if (clients.size() != 1) {
                throw new BusinessException("Les bons de livraison d'une même facture doivent appartenir au même client.");
            }

            // 2. déterminer les quantités restant à facturer
            List<LigneFacture> lignes = new ArrayList<>();
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT lb.id_ligne_bl, lb.quantite_livree - ISNULL(inv.q, 0) AS reste, lc.prix_unitaire_ht, lc.taux_tva "
                    + "FROM LIGNE_BL lb JOIN LIGNE_COMMANDE lc ON lc.id_ligne = lb.id_ligne_commande "
                    + RESTE_FACTURER
                    + "WHERE lb.id_bl IN (" + in + ") ORDER BY lb.id_ligne_bl")) {
                for (int i = 0; i < idBls.length; i++) {
                    ps.setInt(i + 1, idBls[i]);
                }
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        int reste = rs.getInt("reste");
                        if (reste > 0) {
                            LigneFacture l = new LigneFacture();
                            l.setIdLigneBl(rs.getInt("id_ligne_bl"));
                            l.setQuantiteFacturee(reste);
                            l.setPrixUnitaireHt(rs.getBigDecimal("prix_unitaire_ht"));
                            l.setTauxTva(rs.getBigDecimal("taux_tva"));
                            lignes.add(l);
                        }
                    }
                }
            }
            if (lignes.isEmpty()) {
                throw new BusinessException("Les quantités de ces bons de livraison sont déjà entièrement facturées.");
            }

            // 3. calculer les montants à partir des lignes facturées
            BigDecimal ht = Montant.ZERO;
            BigDecimal tva = Montant.ZERO;
            for (LigneFacture l : lignes) {
                ht = ht.add(l.getMontantHt());
                tva = tva.add(l.getMontantTva());
            }
            BigDecimal ttc = ht.add(tva);

            // 4. insérer la facture (numéro unique) et ses lignes
            LocalDate date = LocalDate.now();
            int idFacture;
            try (PreparedStatement ps = c.prepareStatement(
                    "INSERT INTO FACTURE (numero, date_facture, montant_ht, montant_tva, montant_ttc, statut) "
                    + "VALUES (?, ?, ?, ?, ?, 'NON_REGLEE')", Statement.RETURN_GENERATED_KEYS)) {
                ps.setString(1, Numero.provisoire());
                ps.setDate(2, java.sql.Date.valueOf(date));
                ps.setBigDecimal(3, ht);
                ps.setBigDecimal(4, tva);
                ps.setBigDecimal(5, ttc);
                ps.executeUpdate();
                try (ResultSet k = ps.getGeneratedKeys()) {
                    k.next();
                    idFacture = k.getInt(1);
                }
            }
            try (PreparedStatement ps = c.prepareStatement("UPDATE FACTURE SET numero = ? WHERE id_facture = ?")) {
                ps.setString(1, Numero.definitif("FAC", date, idFacture));
                ps.setInt(2, idFacture);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = c.prepareStatement(
                    "INSERT INTO LIGNE_FACTURE (id_facture, id_ligne_bl, quantite_facturee, prix_unitaire_ht, taux_tva) "
                    + "VALUES (?, ?, ?, ?, ?)")) {
                for (LigneFacture l : lignes) {
                    ps.setInt(1, idFacture);
                    ps.setInt(2, l.getIdLigneBl());
                    ps.setInt(3, l.getQuantiteFacturee());
                    ps.setBigDecimal(4, l.getPrixUnitaireHt());
                    ps.setBigDecimal(5, l.getTauxTva());
                    ps.executeUpdate();
                }
            }
            return idFacture;
        });
    }

    /** Annule une facture sans règlement : ses quantités redeviennent facturables. */
    public void annuler(int id) throws SQLException, BusinessException {
        Db.inTransaction(c -> {
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT statut FROM FACTURE WITH (UPDLOCK, ROWLOCK) WHERE id_facture = ?")) {
                ps.setInt(1, id);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) {
                        throw new BusinessException("Facture introuvable.");
                    }
                    if (Facture.ANNULEE.equals(rs.getString(1))) {
                        throw new BusinessException("Cette facture est déjà annulée.");
                    }
                }
            }
            try (PreparedStatement ps = c.prepareStatement("SELECT COUNT(*) FROM REGLEMENT WHERE id_facture = ?")) {
                ps.setInt(1, id);
                try (ResultSet rs = ps.executeQuery()) {
                    rs.next();
                    if (rs.getInt(1) > 0) {
                        throw new BusinessException("Cette facture a déjà reçu des règlements : annulation impossible.");
                    }
                }
            }
            try (PreparedStatement ps = c.prepareStatement("UPDATE FACTURE SET statut = 'ANNULEE' WHERE id_facture = ?")) {
                ps.setInt(1, id);
                ps.executeUpdate();
            }
            return null;
        });
    }
}
