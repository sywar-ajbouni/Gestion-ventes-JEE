package tn.isg.ventes.dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import tn.isg.ventes.model.Note;
import tn.isg.ventes.util.BusinessException;
import tn.isg.ventes.util.Db;

public class NoteDAO {

    /** Notes d'un document (COMMANDE ou FACTURE), de la plus récente à la plus ancienne. */
    public List<Note> findByDocument(String type, int idDocument) throws SQLException {
        List<Note> list = new ArrayList<>();
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT n.id_note, n.type_document, n.id_document, n.id_utilisateur, u.prenom, u.nom, n.contenu, n.date_creation "
                     + "FROM NOTE n JOIN UTILISATEUR u ON u.id_utilisateur = n.id_utilisateur "
                     + "WHERE n.type_document = ? AND n.id_document = ? ORDER BY n.date_creation DESC, n.id_note DESC")) {
            ps.setString(1, type);
            ps.setInt(2, idDocument);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Note n = new Note();
                    n.setId(rs.getInt("id_note"));
                    n.setTypeDocument(rs.getString("type_document"));
                    n.setIdDocument(rs.getInt("id_document"));
                    n.setIdUtilisateur(rs.getInt("id_utilisateur"));
                    n.setAuteur((rs.getString("prenom") + " " + rs.getString("nom")).trim());
                    n.setContenu(rs.getString("contenu"));
                    n.setDateCreation(rs.getTimestamp("date_creation").toLocalDateTime());
                    list.add(n);
                }
            }
        }
        return list;
    }

    /** Ajoute une note si le document existe. */
    public void ajouter(Note n) throws SQLException, BusinessException {
        String existe = "COMMANDE".equals(n.getTypeDocument())
                ? "SELECT 1 FROM COMMANDE WHERE id_commande = ?"
                : "SELECT 1 FROM FACTURE WHERE id_facture = ?";
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "INSERT INTO NOTE (type_document, id_document, id_utilisateur, contenu) "
                     + "SELECT ?, ?, ?, ? WHERE EXISTS (" + existe + ")")) {
            ps.setString(1, n.getTypeDocument());
            ps.setInt(2, n.getIdDocument());
            ps.setInt(3, n.getIdUtilisateur());
            ps.setString(4, n.getContenu());
            ps.setInt(5, n.getIdDocument());
            if (ps.executeUpdate() == 0) {
                throw new BusinessException("Document introuvable.");
            }
        }
    }
}
