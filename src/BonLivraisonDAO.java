package tn.isg.ventes.dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import tn.isg.ventes.model.BonLivraison;
import tn.isg.ventes.model.Commande;
import tn.isg.ventes.model.LigneBL;
import tn.isg.ventes.util.BusinessException;
import tn.isg.ventes.util.Db;
import tn.isg.ventes.util.Numero;

public class BonLivraisonDAO {

    private static final String BASE =
            "SELECT b.id_bl, b.numero, b.date_bl, b.statut, b.id_commande, co.numero AS num_cmd, co.id_client, "
            + "cl.raison_sociale, ISNULL(t.q, 0) AS qte "
            + "FROM BON_LIVRAISON b JOIN COMMANDE co ON co.id_commande = b.id_commande "
            + "JOIN CLIENT cl ON cl.id_client = co.id_client "
            + "OUTER APPLY (SELECT SUM(quantite_livree) AS q FROM LIGNE_BL WHERE id_bl = b.id_bl) t ";

    private BonLivraison mapEntete(ResultSet rs) throws SQLException {
        BonLivraison bl = new BonLivraison();
        bl.setId(rs.getInt("id_bl"));
        bl.setNumero(rs.getString("numero"));
        bl.setDateBl(rs.getDate("date_bl").toLocalDate());
        bl.setStatut(rs.getString("statut"));
        bl.setIdCommande(rs.getInt("id_commande"));
        bl.setNumeroCommande(rs.getString("num_cmd"));
        bl.setIdClient(rs.getInt("id_client"));
        bl.setClientNom(rs.getString("raison_sociale"));
        bl.setQuantiteTotale(rs.getInt("qte"));
        return bl;
    }

    /** Recherche par numéro de BL, numéro de commande ou client, et par statut. */
    public List<BonLivraison> search(String q, String statut) throws SQLException {
        StringBuilder where = new StringBuilder("WHERE 1 = 1");
        List<Object> params = new ArrayList<>();
        if (q != null && !q.isEmpty()) {
            where.append(" AND (b.numero LIKE ? OR co.numero LIKE ? OR cl.raison_sociale LIKE ?)");
            for (int i = 0; i < 3; i++) {
                params.add("%" + q + "%");
            }
        }
        if (statut != null && !statut.isEmpty()) {
            where.append(" AND b.statut = ?");
            params.add(statut);
        }
        return query(where.toString(), params);
    }

    public List<BonLivraison> findByCommande(int idCommande) throws SQLException {
        List<Object> params = new ArrayList<>();
        params.add(idCommande);
        return query("WHERE b.id_commande = ?", params);
    }

    private List<BonLivraison> query(String where, List<Object> params) throws SQLException {
        List<BonLivraison> list = new ArrayList<>();
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement(BASE + where + " ORDER BY b.date_bl DESC, b.id_bl DESC")) {
            Db.bind(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(mapEntete(rs));
                }
            }
        }
        return list;
    }

    public BonLivraison findById(int id) throws SQLException {
        try (Connection c = Db.getConnection()) {
            BonLivraison bl = null;
            try (PreparedStatement ps = c.prepareStatement(BASE + "WHERE b.id_bl = ?")) {
                ps.setInt(1, id);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        bl = mapEntete(rs);
                    }
                }
            }
            if (bl == null) {
                return null;
            }
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT lb.id_ligne_bl, lb.id_bl, lb.id_ligne_commande, lb.quantite_livree, p.reference, p.designation, "
                    + "lc.prix_unitaire_ht, lc.taux_tva, ISNULL(inv.q, 0) AS facturee "
                    + "FROM LIGNE_BL lb JOIN LIGNE_COMMANDE lc ON lc.id_ligne = lb.id_ligne_commande "
                    + "JOIN PRODUIT p ON p.id_produit = lc.id_produit "
                    + "OUTER APPLY (SELECT SUM(lf.quantite_facturee) AS q FROM LIGNE_FACTURE lf "
                    + "   JOIN FACTURE f ON f.id_facture = lf.id_facture "
                    + "   WHERE lf.id_ligne_bl = lb.id_ligne_bl AND f.statut <> 'ANNULEE') inv "
                    + "WHERE lb.id_bl = ? ORDER BY lb.id_ligne_bl")) {
                ps.setInt(1, id);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        LigneBL l = new LigneBL();
                        l.setId(rs.getInt("id_ligne_bl"));
                        l.setIdBl(rs.getInt("id_bl"));
                        l.setIdLigneCommande(rs.getInt("id_ligne_commande"));
                        l.setQuantiteLivree(rs.getInt("quantite_livree"));
                        l.setReference(rs.getString("reference"));
                        l.setDesignation(rs.getString("designation"));
                        l.setPrixUnitaireHt(rs.getBigDecimal("prix_unitaire_ht"));
                        l.setTauxTva(rs.getBigDecimal("taux_tva"));
                        l.setQuantiteFacturee(rs.getInt("facturee"));
                        bl.getLignes().add(l);
                        bl.setQuantiteAFacturer(bl.getQuantiteAFacturer() + l.getResteAFacturer());
                    }
                }
            }
            return bl;
        }
    }

    /**
     * Crée un bon de livraison à partir d'une commande validée ou partiellement livrée.
     * quantites : id de la ligne de commande -> quantité livrée (les quantités nulles sont ignorées).
     * Une seule transaction : BL, lignes, stock et statut de la commande sont validés ensemble.
     */
    public int creer(int idCommande, Map<Integer, Integer> quantites) throws SQLException, BusinessException {
        return Db.inTransaction(c -> {
            // 1. verrouiller la commande et contrôler son statut
            String statut;
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT statut FROM COMMANDE WITH (UPDLOCK, ROWLOCK) WHERE id_commande = ?")) {
                ps.setInt(1, idCommande);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) {
                        throw new BusinessException("Commande introuvable.");
                    }
                    statut = rs.getString(1);
                }
            }
            if (!Commande.VALIDEE.equals(statut) && !Commande.PARTIELLEMENT_LIVREE.equals(statut)) {
                throw new BusinessException("Un bon de livraison ne peut être établi que pour une commande validée ou partiellement livrée.");
            }

            // 2. contrôler chaque quantité (positive, <= reste à livrer, stock suffisant)
            Map<Integer, Integer> aLivrer = new LinkedHashMap<>();
            for (Map.Entry<Integer, Integer> e : quantites.entrySet()) {
                int qte = e.getValue();
                if (qte < 0) {
                    throw new BusinessException("Une quantité négative n'est pas autorisée.");
                }
                if (qte == 0) {
                    continue;
                }
                int idProduit;
                String designation;
                int reste;
                try (PreparedStatement ps = c.prepareStatement(
                        "SELECT lc.id_produit, p.designation, lc.quantite - ISNULL(("
                        + "SELECT SUM(lb.quantite_livree) FROM LIGNE_BL lb JOIN BON_LIVRAISON b ON b.id_bl = lb.id_bl "
                        + "WHERE lb.id_ligne_commande = lc.id_ligne AND b.statut = 'VALIDE'), 0) AS reste "
                        + "FROM LIGNE_COMMANDE lc JOIN PRODUIT p ON p.id_produit = lc.id_produit "
                        + "WHERE lc.id_ligne = ? AND lc.id_commande = ?")) {
                    ps.setInt(1, e.getKey());
                    ps.setInt(2, idCommande);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) {
                            throw new BusinessException("Ligne de commande invalide.");
                        }
                        idProduit = rs.getInt("id_produit");
                        designation = rs.getString("designation");
                        reste = rs.getInt("reste");
                    }
                }
                if (qte > reste) {
                    throw new BusinessException("Livraison excessive pour « " + designation + " » : "
                            + qte + " demandé(s) alors qu'il reste " + reste + " à livrer.");
                }
                // sortie de stock (refusée si le stock est insuffisant)
                try (PreparedStatement ps = c.prepareStatement(
                        "UPDATE PRODUIT SET quantite_stock = quantite_stock - ? WHERE id_produit = ? AND quantite_stock >= ?")) {
                    ps.setInt(1, qte);
                    ps.setInt(2, idProduit);
                    ps.setInt(3, qte);
                    if (ps.executeUpdate() == 0) {
                        throw new BusinessException("Stock insuffisant pour « " + designation + " ».");
                    }
                }
                aLivrer.put(e.getKey(), qte);
            }
            if (aLivrer.isEmpty()) {
                throw new BusinessException("Aucune quantité à livrer : saisissez au moins une quantité positive.");
            }

            // 3. créer le BL et ses lignes
            LocalDate date = LocalDate.now();
            int idBl;
            try (PreparedStatement ps = c.prepareStatement(
                    "INSERT INTO BON_LIVRAISON (numero, date_bl, statut, id_commande) VALUES (?, ?, 'VALIDE', ?)",
                    Statement.RETURN_GENERATED_KEYS)) {
                ps.setString(1, Numero.provisoire());
                ps.setDate(2, java.sql.Date.valueOf(date));
                ps.setInt(3, idCommande);
                ps.executeUpdate();
                try (ResultSet k = ps.getGeneratedKeys()) {
                    k.next();
                    idBl = k.getInt(1);
                }
            }
            try (PreparedStatement ps = c.prepareStatement("UPDATE BON_LIVRAISON SET numero = ? WHERE id_bl = ?")) {
                ps.setString(1, Numero.definitif("BL", date, idBl));
                ps.setInt(2, idBl);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = c.prepareStatement(
                    "INSERT INTO LIGNE_BL (id_bl, id_ligne_commande, quantite_livree) VALUES (?, ?, ?)")) {
                for (Map.Entry<Integer, Integer> e : aLivrer.entrySet()) {
                    ps.setInt(1, idBl);
                    ps.setInt(2, e.getKey());
                    ps.setInt(3, e.getValue());
                    ps.executeUpdate();
                }
            }

            // 4. mettre à jour le statut de la commande
            CommandeDAO.recalculerStatutLivraison(c, idCommande);
            return idBl;
        });
    }

    /** Annule un BL non facturé : le stock est remis et le statut de la commande recalculé. */
    public void annuler(int idBl) throws SQLException, BusinessException {
        Db.inTransaction(c -> {
            int idCommande;
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT id_commande, statut FROM BON_LIVRAISON WITH (UPDLOCK, ROWLOCK) WHERE id_bl = ?")) {
                ps.setInt(1, idBl);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) {
                        throw new BusinessException("Bon de livraison introuvable.");
                    }
                    if (!"VALIDE".equals(rs.getString("statut"))) {
                        throw new BusinessException("Ce bon de livraison est déjà annulé.");
                    }
                    idCommande = rs.getInt("id_commande");
                }
            }
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT COUNT(*) FROM LIGNE_FACTURE lf JOIN FACTURE f ON f.id_facture = lf.id_facture "
                    + "JOIN LIGNE_BL lb ON lb.id_ligne_bl = lf.id_ligne_bl "
                    + "WHERE lb.id_bl = ? AND f.statut <> 'ANNULEE'")) {
                ps.setInt(1, idBl);
                try (ResultSet rs = ps.executeQuery()) {
                    rs.next();
                    if (rs.getInt(1) > 0) {
                        throw new BusinessException("Ce bon de livraison est déjà facturé : annulez d'abord la facture.");
                    }
                }
            }
            // remise en stock
            try (PreparedStatement ps = c.prepareStatement(
                    "UPDATE p SET p.quantite_stock = p.quantite_stock + lb.quantite_livree "
                    + "FROM PRODUIT p JOIN LIGNE_COMMANDE lc ON lc.id_produit = p.id_produit "
                    + "JOIN LIGNE_BL lb ON lb.id_ligne_commande = lc.id_ligne WHERE lb.id_bl = ?")) {
                ps.setInt(1, idBl);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = c.prepareStatement("UPDATE BON_LIVRAISON SET statut = 'ANNULE' WHERE id_bl = ?")) {
                ps.setInt(1, idBl);
                ps.executeUpdate();
            }
            CommandeDAO.recalculerStatutLivraison(c, idCommande);
            return null;
        });
    }
}
