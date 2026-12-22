package tn.isg.ventes.dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.List;
import tn.isg.ventes.model.Utilisateur;
import tn.isg.ventes.util.BusinessException;
import tn.isg.ventes.util.Db;
import tn.isg.ventes.util.PasswordUtil;

public class UtilisateurDAO {

    private static final String COLS = "id_utilisateur, nom, prenom, email, mot_de_passe, role, actif";

    private Utilisateur map(ResultSet rs) throws SQLException {
        Utilisateur u = new Utilisateur();
        u.setId(rs.getInt("id_utilisateur"));
        u.setNom(rs.getString("nom"));
        u.setPrenom(rs.getString("prenom"));
        u.setEmail(rs.getString("email"));
        u.setMotDePasse(rs.getString("mot_de_passe"));
        u.setRole(rs.getString("role"));
        u.setActif(rs.getBoolean("actif"));
        return u;
    }

    /** Retourne l'utilisateur si l'email et le mot de passe sont corrects et le compte actif, sinon null. */
    public Utilisateur authenticate(String email, String motDePasse) throws SQLException {
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT " + COLS + " FROM UTILISATEUR WHERE email = ? AND actif = 1")) {
            ps.setString(1, email);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    Utilisateur u = map(rs);
                    if (PasswordUtil.verify(motDePasse, u.getMotDePasse())) {
                        return u;
                    }
                }
            }
        }
        return null;
    }

    public List<Utilisateur> findAll() throws SQLException {
        List<Utilisateur> list = new ArrayList<>();
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement("SELECT " + COLS + " FROM UTILISATEUR ORDER BY nom, prenom");
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                list.add(map(rs));
            }
        }
        return list;
    }

    public Utilisateur findById(int id) throws SQLException {
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement("SELECT " + COLS + " FROM UTILISATEUR WHERE id_utilisateur = ?")) {
            ps.setInt(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? map(rs) : null;
            }
        }
    }

    public int insert(Utilisateur u, String motDePasseClair) throws SQLException, BusinessException {
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "INSERT INTO UTILISATEUR (nom, prenom, email, mot_de_passe, role, actif) VALUES (?, ?, ?, ?, ?, ?)",
                     Statement.RETURN_GENERATED_KEYS)) {
            ps.setString(1, u.getNom());
            ps.setString(2, u.getPrenom());
            ps.setString(3, u.getEmail());
            ps.setString(4, PasswordUtil.hash(motDePasseClair));
            ps.setString(5, u.getRole());
            ps.setBoolean(6, u.isActif());
            ps.executeUpdate();
            try (ResultSet k = ps.getGeneratedKeys()) {
                return k.next() ? k.getInt(1) : 0;
            }
        } catch (SQLException e) {
            if (Db.isDuplicate(e)) {
                throw new BusinessException("Cette adresse email est déjà utilisée.");
            }
            throw e;
        }
    }

    /** Met à jour l'utilisateur ; le mot de passe n'est modifié que s'il est renseigné. */
    public void update(Utilisateur u, String nouveauMotDePasse) throws SQLException, BusinessException {
        boolean changerMdp = nouveauMotDePasse != null && !nouveauMotDePasse.isEmpty();
        String sql = "UPDATE UTILISATEUR SET nom = ?, prenom = ?, email = ?, role = ?, actif = ?"
                + (changerMdp ? ", mot_de_passe = ?" : "") + " WHERE id_utilisateur = ?";
        try (Connection c = Db.getConnection(); PreparedStatement ps = c.prepareStatement(sql)) {
            int i = 1;
            ps.setString(i++, u.getNom());
            ps.setString(i++, u.getPrenom());
            ps.setString(i++, u.getEmail());
            ps.setString(i++, u.getRole());
            ps.setBoolean(i++, u.isActif());
            if (changerMdp) {
                ps.setString(i++, PasswordUtil.hash(nouveauMotDePasse));
            }
            ps.setInt(i, u.getId());
            ps.executeUpdate();
        } catch (SQLException e) {
            if (Db.isDuplicate(e)) {
                throw new BusinessException("Cette adresse email est déjà utilisée.");
            }
            throw e;
        }
    }

    public void setActif(int id, boolean actif) throws SQLException {
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement("UPDATE UTILISATEUR SET actif = ? WHERE id_utilisateur = ?")) {
            ps.setBoolean(1, actif);
            ps.setInt(2, id);
            ps.executeUpdate();
        }
    }
}
