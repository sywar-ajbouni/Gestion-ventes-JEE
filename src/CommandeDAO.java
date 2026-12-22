package tn.isg.ventes.dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import tn.isg.ventes.model.Commande;
import tn.isg.ventes.model.LigneCommande;
import tn.isg.ventes.util.BusinessException;
import tn.isg.ventes.util.Db;
import tn.isg.ventes.util.Numero;

public class CommandeDAO {

    /** Montant HT et TVA d'une ligne (même règle d'arrondi que la classe Montant). */
    private static final String HT = "CAST(lc.quantite * lc.prix_unitaire_ht AS DECIMAL(18,3))";
    private static final String TVA = "CAST(ROUND(CAST(lc.quantite * lc.prix_unitaire_ht AS DECIMAL(18,3)) * lc.taux_tva / 100, 3) AS DECIMAL(18,3))";

    private static final String BASE =
            "SELECT {TOP} co.id_commande, co.numero, co.date_commande, co.statut, co.id_client, cl.raison_sociale, "
            + "ISNULL(t.ht, 0) AS ht, ISNULL(t.tva, 0) AS tva "
            + "FROM COMMANDE co JOIN CLIENT cl ON cl.id_client = co.id_client "
            + "OUTER APPLY (SELECT SUM(" + HT + ") AS ht, SUM(" + TVA + ") AS tva "
            + "FROM LIGNE_COMMANDE lc WHERE lc.id_commande = co.id_commande) t ";

    private List<Commande> list(String where, List<Object> params, int limit) throws SQLException {
        String sql = BASE.replace("{TOP}", limit > 0 ? "TOP (" + limit + ")" : "")
                + where + " ORDER BY co.date_commande DESC, co.id_commande DESC";
        List<Commande> result = new ArrayList<>();
        try (Connection c = Db.getConnection(); PreparedStatement ps = c.prepareStatement(sql)) {
            Db.bind(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Commande cmd = new Commande();
                    cmd.setId(rs.getInt("id_commande"));
                    cmd.setNumero(rs.getString("numero"));
                    cmd.setDateCommande(rs.getDate("date_commande").toLocalDate());
                    cmd.setStatut(rs.getString("statut"));
                    cmd.setIdClient(rs.getInt("id_client"));
                    cmd.setClientNom(rs.getString("raison_sociale"));
                    cmd.setMontantHt(rs.getBigDecimal("ht"));
                    cmd.setMontantTva(rs.getBigDecimal("tva"));
                    cmd.setMontantTtc(cmd.getMontantHt().add(cmd.getMontantTva()));
                    result.add(cmd);
                }
            }
        }
        return result;
    }

    /** Recherche par numéro ou client (q), client précis (idClient > 0), période et statut. */
    public List<Commande> search(String q, int idClient, LocalDate debut, LocalDate fin, String statut) throws SQLException {
        StringBuilder where = new StringBuilder("WHERE 1 = 1");
        List<Object> params = new ArrayList<>();
        if (q != null && !q.isEmpty()) {
            where.append(" AND (co.numero LIKE ? OR cl.raison_sociale LIKE ?)");
            params.add("%" + q + "%");
            params.add("%" + q + "%");
        }
        if (idClient > 0) {
            where.append(" AND co.id_client = ?");
            params.add(idClient);
        }
        if (debut != null) {
            where.append(" AND co.date_commande >= ?");
            params.add(debut);
        }
        if (fin != null) {
            where.append(" AND co.date_commande <= ?");
            params.add(fin);
        }
        if (statut != null && !statut.isEmpty()) {
            where.append(" AND co.statut = ?");
            params.add(statut);
        }
        return list(where.toString(), params, 0);
    }

    /** Commandes à préparer par le magasinier : validées ou partiellement livrées. */
    public List<Commande> findAPreparer() throws SQLException {
        return list("WHERE co.statut IN ('VALIDEE', 'PARTIELLEMENT_LIVREE')", new ArrayList<>(), 0);
    }

    public List<Commande> findDernieres(int n) throws SQLException {
        return list("WHERE 1 = 1", new ArrayList<>(), n);
    }

    public Commande findById(int id) throws SQLException {
        try (Connection c = Db.getConnection()) {
            return load(c, id);
        }
    }

    /** Charge la commande avec ses lignes, quantités livrées/facturées et totaux. */
    Commande load(Connection c, int id) throws SQLException {
        Commande cmd = null;
        try (PreparedStatement ps = c.prepareStatement(
                "SELECT co.id_commande, co.numero, co.date_commande, co.statut, co.id_client, cl.raison_sociale, "
                + "co.id_utilisateur, u.prenom, u.nom "
                + "FROM COMMANDE co JOIN CLIENT cl ON cl.id_client = co.id_client "
                + "LEFT JOIN UTILISATEUR u ON u.id_utilisateur = co.id_utilisateur WHERE co.id_commande = ?")) {
            ps.setInt(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    cmd = new Commande();
                    cmd.setId(rs.getInt("id_commande"));
                    cmd.setNumero(rs.getString("numero"));
                    cmd.setDateCommande(rs.getDate("date_commande").toLocalDate());
                    cmd.setStatut(rs.getString("statut"));
                    cmd.setIdClient(rs.getInt("id_client"));
                    cmd.setClientNom(rs.getString("raison_sociale"));
                    cmd.setIdUtilisateur(rs.getInt("id_utilisateur"));
                    String prenom = rs.getString("prenom");
                    String nom = rs.getString("nom");
                    cmd.setUtilisateurNom(((prenom == null ? "" : prenom) + " " + (nom == null ? "" : nom)).trim());
                }
            }
        }
        if (cmd == null) {
            return null;
        }
        try (PreparedStatement ps = c.prepareStatement(
                "SELECT lc.id_ligne, lc.id_commande, lc.id_produit, p.reference, p.designation, lc.quantite, "
                + "lc.prix_unitaire_ht, lc.taux_tva, ISNULL(liv.q, 0) AS livree, ISNULL(fac.q, 0) AS facturee "
                + "FROM LIGNE_COMMANDE lc JOIN PRODUIT p ON p.id_produit = lc.id_produit "
                + "OUTER APPLY (SELECT SUM(lb.quantite_livree) AS q FROM LIGNE_BL lb "
                + "   JOIN BON_LIVRAISON b ON b.id_bl = lb.id_bl "
                + "   WHERE lb.id_ligne_commande = lc.id_ligne AND b.statut = 'VALIDE') liv "
                + "OUTER APPLY (SELECT SUM(lf.quantite_facturee) AS q FROM LIGNE_FACTURE lf "
                + "   JOIN FACTURE f ON f.id_facture = lf.id_facture "
                + "   JOIN LIGNE_BL lb ON lb.id_ligne_bl = lf.id_ligne_bl "
                + "   WHERE lb.id_ligne_commande = lc.id_ligne AND f.statut <> 'ANNULEE') fac "
                + "WHERE lc.id_commande = ? ORDER BY lc.id_ligne")) {
            ps.setInt(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    LigneCommande l = new LigneCommande();
                    l.setId(rs.getInt("id_ligne"));
                    l.setIdCommande(rs.getInt("id_commande"));
                    l.setIdProduit(rs.getInt("id_produit"));
                    l.setReference(rs.getString("reference"));
                    l.setDesignation(rs.getString("designation"));
                    l.setQuantite(rs.getInt("quantite"));
                    l.setPrixUnitaireHt(rs.getBigDecimal("prix_unitaire_ht"));
                    l.setTauxTva(rs.getBigDecimal("taux_tva"));
                    l.setQuantiteLivree(rs.getInt("livree"));
                    l.setQuantiteFacturee(rs.getInt("facturee"));
                    cmd.getLignes().add(l);
                }
            }
        }
        cmd.calculerTotaux();
        return cmd;
    }

    /** Crée une commande en brouillon avec ses lignes (transaction). */
    public int insert(Commande cmd) throws SQLException, BusinessException {
        return Db.inTransaction(c -> {
            int id;
            try (PreparedStatement ps = c.prepareStatement(
                    "INSERT INTO COMMANDE (numero, date_commande, statut, id_client, id_utilisateur) VALUES (?, ?, 'BROUILLON', ?, ?)",
                    Statement.RETURN_GENERATED_KEYS)) {
                ps.setString(1, Numero.provisoire());
                ps.setDate(2, java.sql.Date.valueOf(cmd.getDateCommande()));
                ps.setInt(3, cmd.getIdClient());
                ps.setInt(4, cmd.getIdUtilisateur());
                ps.executeUpdate();
                try (ResultSet k = ps.getGeneratedKeys()) {
                    k.next();
                    id = k.getInt(1);
                }
            }
            try (PreparedStatement ps = c.prepareStatement("UPDATE COMMANDE SET numero = ? WHERE id_commande = ?")) {
                ps.setString(1, Numero.definitif("CMD", cmd.getDateCommande(), id));
                ps.setInt(2, id);
                ps.executeUpdate();
            }
            insererLignes(c, id, cmd.getLignes());
            return id;
        });
    }

    /** Modifie une commande en brouillon : en-tête et lignes (transaction). */
    public void update(Commande cmd) throws SQLException, BusinessException {
        Db.inTransaction(c -> {
            verrouillerStatut(c, cmd.getId(), Commande.BROUILLON, "Seule une commande en brouillon peut être modifiée.");
            try (PreparedStatement ps = c.prepareStatement(
                    "UPDATE COMMANDE SET date_commande = ?, id_client = ? WHERE id_commande = ?")) {
                ps.setDate(1, java.sql.Date.valueOf(cmd.getDateCommande()));
                ps.setInt(2, cmd.getIdClient());
                ps.setInt(3, cmd.getId());
                ps.executeUpdate();
            }
            try (PreparedStatement ps = c.prepareStatement("DELETE FROM LIGNE_COMMANDE WHERE id_commande = ?")) {
                ps.setInt(1, cmd.getId());
                ps.executeUpdate();
            }
            insererLignes(c, cmd.getId(), cmd.getLignes());
            return null;
        });
    }

    private void insererLignes(Connection c, int idCommande, List<LigneCommande> lignes) throws SQLException, BusinessException {
        // le taux de TVA est repris du produit ; le prix saisi est conservé dans la ligne
        try (PreparedStatement ps = c.prepareStatement(
                "INSERT INTO LIGNE_COMMANDE (id_commande, id_produit, quantite, prix_unitaire_ht, taux_tva) "
                + "SELECT ?, id_produit, ?, ?, taux_tva FROM PRODUIT WHERE id_produit = ? AND actif = 1")) {
            for (LigneCommande l : lignes) {
                ps.setInt(1, idCommande);
                ps.setInt(2, l.getQuantite());
                ps.setBigDecimal(3, l.getPrixUnitaireHt());
                ps.setInt(4, l.getIdProduit());
                if (ps.executeUpdate() == 0) {
                    throw new BusinessException("Produit introuvable ou désactivé.");
                }
            }
        }
    }

    /** Verrouille la commande et vérifie son statut courant. */
    private String verrouillerStatut(Connection c, int id, String attendu, String message) throws SQLException, BusinessException {
        try (PreparedStatement ps = c.prepareStatement(
                "SELECT statut FROM COMMANDE WITH (UPDLOCK, ROWLOCK) WHERE id_commande = ?")) {
            ps.setInt(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new BusinessException("Commande introuvable.");
                }
                String statut = rs.getString(1);
                if (attendu != null && !attendu.equals(statut)) {
                    throw new BusinessException(message);
                }
                return statut;
            }
        }
    }

    /** Valide une commande : au moins une ligne, données cohérentes, client et produits actifs. */
    public void valider(int id) throws SQLException, BusinessException {
        Db.inTransaction(c -> {
            verrouillerStatut(c, id, Commande.BROUILLON, "Seule une commande en brouillon peut être validée.");
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT COUNT(*) AS nb, "
                    + "ISNULL(SUM(CASE WHEN lc.quantite <= 0 OR lc.prix_unitaire_ht < 0 THEN 1 ELSE 0 END), 0) AS incoherentes, "
                    + "ISNULL(SUM(CASE WHEN p.actif = 0 THEN 1 ELSE 0 END), 0) AS inactifs "
                    + "FROM LIGNE_COMMANDE lc JOIN PRODUIT p ON p.id_produit = lc.id_produit WHERE lc.id_commande = ?")) {
                ps.setInt(1, id);
                try (ResultSet rs = ps.executeQuery()) {
                    rs.next();
                    if (rs.getInt("nb") == 0) {
                        throw new BusinessException("Validation impossible : la commande ne contient aucune ligne.");
                    }
                    if (rs.getInt("incoherentes") > 0) {
                        throw new BusinessException("Validation impossible : une ligne contient une quantité ou un prix incohérent.");
                    }
                    if (rs.getInt("inactifs") > 0) {
                        throw new BusinessException("Validation impossible : la commande contient un produit désactivé.");
                    }
                }
            }
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT cl.actif FROM COMMANDE co JOIN CLIENT cl ON cl.id_client = co.id_client WHERE co.id_commande = ?")) {
                ps.setInt(1, id);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next() && !rs.getBoolean(1)) {
                        throw new BusinessException("Validation impossible : le client est désactivé.");
                    }
                }
            }
            changerStatut(c, id, Commande.VALIDEE);
            return null;
        });
    }

    /** Annule une commande qui n'a fait l'objet d'aucune livraison en cours. */
    public void annuler(int id) throws SQLException, BusinessException {
        Db.inTransaction(c -> {
            String statut = verrouillerStatut(c, id, null, null);
            if (!Commande.BROUILLON.equals(statut) && !Commande.VALIDEE.equals(statut)) {
                throw new BusinessException("Cette commande ne peut plus être annulée (statut : " + statut + ").");
            }
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT COUNT(*) FROM BON_LIVRAISON WHERE id_commande = ? AND statut = 'VALIDE'")) {
                ps.setInt(1, id);
                try (ResultSet rs = ps.executeQuery()) {
                    rs.next();
                    if (rs.getInt(1) > 0) {
                        throw new BusinessException("Des bons de livraison existent pour cette commande : annulez-les d'abord.");
                    }
                }
            }
            changerStatut(c, id, Commande.ANNULEE);
            return null;
        });
    }

    private void changerStatut(Connection c, int id, String statut) throws SQLException {
        try (PreparedStatement ps = c.prepareStatement("UPDATE COMMANDE SET statut = ? WHERE id_commande = ?")) {
            ps.setString(1, statut);
            ps.setInt(2, id);
            ps.executeUpdate();
        }
    }

    /**
     * Recalcule le statut de livraison (validée / partiellement livrée / livrée)
     * à partir des quantités livrées par les bons de livraison valides.
     */
    static void recalculerStatutLivraison(Connection c, int idCommande) throws SQLException {
        int commande;
        int livre;
        String statut;
        try (PreparedStatement ps = c.prepareStatement(
                "SELECT co.statut, "
                + "(SELECT ISNULL(SUM(quantite), 0) FROM LIGNE_COMMANDE WHERE id_commande = co.id_commande) AS cmd, "
                + "(SELECT ISNULL(SUM(lb.quantite_livree), 0) FROM LIGNE_BL lb JOIN BON_LIVRAISON b ON b.id_bl = lb.id_bl "
                + "   WHERE b.id_commande = co.id_commande AND b.statut = 'VALIDE') AS liv "
                + "FROM COMMANDE co WHERE co.id_commande = ?")) {
            ps.setInt(1, idCommande);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    return;
                }
                statut = rs.getString("statut");
                commande = rs.getInt("cmd");
                livre = rs.getInt("liv");
            }
        }
        if (Commande.BROUILLON.equals(statut) || Commande.ANNULEE.equals(statut)) {
            return;
        }
        String nouveau = livre <= 0 ? Commande.VALIDEE : (livre >= commande ? Commande.LIVREE : Commande.PARTIELLEMENT_LIVREE);
        try (PreparedStatement ps = c.prepareStatement("UPDATE COMMANDE SET statut = ? WHERE id_commande = ?")) {
            ps.setString(1, nouveau);
            ps.setInt(2, idCommande);
            ps.executeUpdate();
        }
    }
}
