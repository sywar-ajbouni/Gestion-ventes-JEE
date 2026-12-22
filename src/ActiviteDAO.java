package tn.isg.ventes.dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import tn.isg.ventes.model.Activite;
import tn.isg.ventes.util.Db;

/** Journal d'activité : enregistrement et consultation de l'historique des opérations. */
public class ActiviteDAO {

    /** Le libellé de l'objet (n° de commande, de BL, de facture, nom du client...) est lu au moment de l'affichage. */
    private static final String BASE =
            "SELECT {TOP} j.id_journal, j.date_action, j.id_utilisateur, u.prenom, u.nom, j.action, j.type_objet, j.id_objet, j.details, "
            + "CASE j.type_objet "
            + "  WHEN 'COMMANDE' THEN (SELECT numero FROM COMMANDE WHERE id_commande = j.id_objet) "
            + "  WHEN 'BON_LIVRAISON' THEN (SELECT numero FROM BON_LIVRAISON WHERE id_bl = j.id_objet) "
            + "  WHEN 'FACTURE' THEN (SELECT numero FROM FACTURE WHERE id_facture = j.id_objet) "
            + "  WHEN 'CLIENT' THEN (SELECT raison_sociale FROM CLIENT WHERE id_client = j.id_objet) "
            + "  WHEN 'PRODUIT' THEN (SELECT reference FROM PRODUIT WHERE id_produit = j.id_objet) "
            + "  WHEN 'UTILISATEUR' THEN (SELECT email FROM UTILISATEUR WHERE id_utilisateur = j.id_objet) "
            + "  ELSE NULL END AS libelle "
            + "FROM JOURNAL j LEFT JOIN UTILISATEUR u ON u.id_utilisateur = j.id_utilisateur ";

    public void enregistrer(int idUtilisateur, String action, String typeObjet, int idObjet, String details) throws SQLException {
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "INSERT INTO JOURNAL (id_utilisateur, action, type_objet, id_objet, details) VALUES (?, ?, ?, ?, ?)")) {
            if (idUtilisateur > 0) {
                ps.setInt(1, idUtilisateur);
            } else {
                ps.setNull(1, Types.INTEGER);
            }
            ps.setString(2, action);
            ps.setString(3, typeObjet);
            if (idObjet > 0) {
                ps.setInt(4, idObjet);
            } else {
                ps.setNull(4, Types.INTEGER);
            }
            if (details == null || details.isEmpty()) {
                ps.setNull(5, Types.NVARCHAR);
            } else {
                ps.setString(5, details.length() > 300 ? details.substring(0, 300) : details);
            }
            ps.executeUpdate();
        }
    }

    public List<Activite> dernieres(int n) throws SQLException {
        return lister("WHERE 1 = 1", new ArrayList<>(), n);
    }

    /** Recherche par utilisateur, action, objet ou détail (q) et par période. */
    public List<Activite> recherche(String q, LocalDate debut, LocalDate fin, int limite) throws SQLException {
        StringBuilder where = new StringBuilder("WHERE 1 = 1");
        List<Object> params = new ArrayList<>();
        if (q != null && !q.isEmpty()) {
            where.append(" AND (u.nom LIKE ? OR u.prenom LIKE ? OR j.action LIKE ? OR j.type_objet LIKE ? OR j.details LIKE ?)");
            for (int i = 0; i < 5; i++) {
                params.add("%" + q + "%");
            }
        }
        if (debut != null) {
            where.append(" AND CAST(j.date_action AS DATE) >= ?");
            params.add(debut);
        }
        if (fin != null) {
            where.append(" AND CAST(j.date_action AS DATE) <= ?");
            params.add(fin);
        }
        return lister(where.toString(), params, limite);
    }

    private List<Activite> lister(String where, List<Object> params, int limite) throws SQLException {
        String sql = BASE.replace("{TOP}", limite > 0 ? "TOP (" + limite + ")" : "")
                + where + " ORDER BY j.date_action DESC, j.id_journal DESC";
        List<Activite> list = new ArrayList<>();
        try (Connection c = Db.getConnection(); PreparedStatement ps = c.prepareStatement(sql)) {
            Db.bind(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Activite a = new Activite();
                    a.setId(rs.getInt("id_journal"));
                    a.setDateAction(rs.getTimestamp("date_action").toLocalDateTime());
                    a.setIdUtilisateur(rs.getInt("id_utilisateur"));
                    String prenom = rs.getString("prenom");
                    String nom = rs.getString("nom");
                    a.setUtilisateurNom(prenom == null ? "—" : (prenom + " " + (nom == null ? "" : nom)).trim());
                    a.setAction(rs.getString("action"));
                    String type = rs.getString("type_objet");
                    a.setTypeObjet(type == null ? "" : type);
                    a.setIdObjet(rs.getInt("id_objet"));
                    String libelle = rs.getString("libelle");
                    a.setLibelle(libelle == null ? "" : libelle);
                    String details = rs.getString("details");
                    a.setDetails(details == null ? "" : details);
                    list.add(a);
                }
            }
        }
        return list;
    }
}
