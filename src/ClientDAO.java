package tn.isg.ventes.dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.List;
import tn.isg.ventes.model.Client;
import tn.isg.ventes.util.BusinessException;
import tn.isg.ventes.util.Db;

public class ClientDAO {

    private static final String COLS = "id_client, raison_sociale, adresse, telephone, email, identifiant_fiscal, actif";

    private Client map(ResultSet rs) throws SQLException {
        Client c = new Client();
        c.setId(rs.getInt("id_client"));
        c.setRaisonSociale(rs.getString("raison_sociale"));
        c.setAdresse(rs.getString("adresse"));
        c.setTelephone(rs.getString("telephone"));
        c.setEmail(rs.getString("email"));
        c.setIdentifiantFiscal(rs.getString("identifiant_fiscal"));
        c.setActif(rs.getBoolean("actif"));
        return c;
    }

    /** Recherche par raison sociale, téléphone, email ou identifiant fiscal (tous les clients si q est vide). */
    public List<Client> search(String q) throws SQLException {
        boolean filtre = q != null && !q.isEmpty();
        String sql = "SELECT " + COLS + " FROM CLIENT"
                + (filtre ? " WHERE raison_sociale LIKE ? OR telephone LIKE ? OR email LIKE ? OR identifiant_fiscal LIKE ?" : "")
                + " ORDER BY raison_sociale";
        List<Client> list = new ArrayList<>();
        try (Connection c = Db.getConnection(); PreparedStatement ps = c.prepareStatement(sql)) {
            if (filtre) {
                for (int i = 1; i <= 4; i++) {
                    ps.setString(i, "%" + q + "%");
                }
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(map(rs));
                }
            }
        }
        return list;
    }

    public List<Client> findActifs() throws SQLException {
        List<Client> list = new ArrayList<>();
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement("SELECT " + COLS + " FROM CLIENT WHERE actif = 1 ORDER BY raison_sociale");
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                list.add(map(rs));
            }
        }
        return list;
    }

    public Client findById(int id) throws SQLException {
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement("SELECT " + COLS + " FROM CLIENT WHERE id_client = ?")) {
            ps.setInt(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? map(rs) : null;
            }
        }
    }

    public int insert(Client cl) throws SQLException {
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "INSERT INTO CLIENT (raison_sociale, adresse, telephone, email, identifiant_fiscal, actif) VALUES (?, ?, ?, ?, ?, 1)",
                     Statement.RETURN_GENERATED_KEYS)) {
            ps.setString(1, cl.getRaisonSociale());
            ps.setString(2, cl.getAdresse());
            ps.setString(3, cl.getTelephone());
            ps.setString(4, cl.getEmail());
            ps.setString(5, cl.getIdentifiantFiscal());
            ps.executeUpdate();
            try (ResultSet k = ps.getGeneratedKeys()) {
                return k.next() ? k.getInt(1) : 0;
            }
        }
    }

    public void update(Client cl) throws SQLException {
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "UPDATE CLIENT SET raison_sociale = ?, adresse = ?, telephone = ?, email = ?, identifiant_fiscal = ? WHERE id_client = ?")) {
            ps.setString(1, cl.getRaisonSociale());
            ps.setString(2, cl.getAdresse());
            ps.setString(3, cl.getTelephone());
            ps.setString(4, cl.getEmail());
            ps.setString(5, cl.getIdentifiantFiscal());
            ps.setInt(6, cl.getId());
            ps.executeUpdate();
        }
    }

    public void setActif(int id, boolean actif) throws SQLException {
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement("UPDATE CLIENT SET actif = ? WHERE id_client = ?")) {
            ps.setBoolean(1, actif);
            ps.setInt(2, id);
            ps.executeUpdate();
        }
    }

    /** Suppression possible uniquement si le client n'a aucune commande (l'historique est préservé). */
    public void delete(int id) throws SQLException, BusinessException {
        try (Connection c = Db.getConnection()) {
            try (PreparedStatement ps = c.prepareStatement("SELECT COUNT(*) FROM COMMANDE WHERE id_client = ?")) {
                ps.setInt(1, id);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next() && rs.getInt(1) > 0) {
                        throw new BusinessException("Ce client possède des commandes : suppression impossible. "
                                + "Désactivez-le pour conserver l'historique commercial.");
                    }
                }
            }
            try (PreparedStatement ps = c.prepareStatement("DELETE FROM CLIENT WHERE id_client = ?")) {
                ps.setInt(1, id);
                ps.executeUpdate();
            } catch (SQLException e) {
                if (Db.isForeignKey(e)) {
                    throw new BusinessException("Ce client est référencé par d'autres données : désactivez-le à la place.");
                }
                throw e;
            }
        }
    }
}
