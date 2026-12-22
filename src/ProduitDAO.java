package tn.isg.ventes.dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.List;
import tn.isg.ventes.model.Produit;
import tn.isg.ventes.util.BusinessException;
import tn.isg.ventes.util.Db;

public class ProduitDAO {

    private static final String COLS = "id_produit, reference, designation, prix_ht, taux_tva, quantite_stock, actif";

    private Produit map(ResultSet rs) throws SQLException {
        Produit p = new Produit();
        p.setId(rs.getInt("id_produit"));
        p.setReference(rs.getString("reference"));
        p.setDesignation(rs.getString("designation"));
        p.setPrixHt(rs.getBigDecimal("prix_ht"));
        p.setTauxTva(rs.getBigDecimal("taux_tva"));
        p.setQuantiteStock(rs.getInt("quantite_stock"));
        p.setActif(rs.getBoolean("actif"));
        return p;
    }

    /** Recherche par référence ou désignation (tous les produits si q est vide). */
    public List<Produit> search(String q) throws SQLException {
        boolean filtre = q != null && !q.isEmpty();
        String sql = "SELECT " + COLS + " FROM PRODUIT"
                + (filtre ? " WHERE reference LIKE ? OR designation LIKE ?" : "") + " ORDER BY reference";
        List<Produit> list = new ArrayList<>();
        try (Connection c = Db.getConnection(); PreparedStatement ps = c.prepareStatement(sql)) {
            if (filtre) {
                ps.setString(1, "%" + q + "%");
                ps.setString(2, "%" + q + "%");
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(map(rs));
                }
            }
        }
        return list;
    }

    public List<Produit> findActifs() throws SQLException {
        List<Produit> list = new ArrayList<>();
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement("SELECT " + COLS + " FROM PRODUIT WHERE actif = 1 ORDER BY reference");
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                list.add(map(rs));
            }
        }
        return list;
    }

    /** Produits actifs dont le stock est inférieur ou égal au seuil (10 premiers, du plus bas au plus haut). */
    public List<Produit> findStockBas(int seuil) throws SQLException {
        List<Produit> list = new ArrayList<>();
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement("SELECT TOP (10) " + COLS
                     + " FROM PRODUIT WHERE actif = 1 AND quantite_stock <= ? ORDER BY quantite_stock, reference")) {
            ps.setInt(1, seuil);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(map(rs));
                }
            }
        }
        return list;
    }

    public Produit findById(int id) throws SQLException {
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement("SELECT " + COLS + " FROM PRODUIT WHERE id_produit = ?")) {
            ps.setInt(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? map(rs) : null;
            }
        }
    }

    public int insert(Produit p) throws SQLException, BusinessException {
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "INSERT INTO PRODUIT (reference, designation, prix_ht, taux_tva, quantite_stock, actif) VALUES (?, ?, ?, ?, ?, 1)",
                     Statement.RETURN_GENERATED_KEYS)) {
            ps.setString(1, p.getReference());
            ps.setString(2, p.getDesignation());
            ps.setBigDecimal(3, p.getPrixHt());
            ps.setBigDecimal(4, p.getTauxTva());
            ps.setInt(5, p.getQuantiteStock());
            ps.executeUpdate();
            try (ResultSet k = ps.getGeneratedKeys()) {
                return k.next() ? k.getInt(1) : 0;
            }
        } catch (SQLException e) {
            if (Db.isDuplicate(e)) {
                throw new BusinessException("Cette référence existe déjà.");
            }
            throw e;
        }
    }

    /** Refuse la mise à jour si le stock a changé depuis l'ouverture du formulaire (livraison entre-temps). */
    public void update(Produit p, int stockInitial) throws SQLException, BusinessException {
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "UPDATE PRODUIT SET reference = ?, designation = ?, prix_ht = ?, taux_tva = ?, quantite_stock = ? WHERE id_produit = ? AND quantite_stock = ?")) {
            ps.setString(1, p.getReference());
            ps.setString(2, p.getDesignation());
            ps.setBigDecimal(3, p.getPrixHt());
            ps.setBigDecimal(4, p.getTauxTva());
            ps.setInt(5, p.getQuantiteStock());
            ps.setInt(6, p.getId());
            ps.setInt(7, stockInitial);
            if (ps.executeUpdate() == 0) {
                throw new BusinessException("Le stock de ce produit a changé entre-temps : rouvrez la fiche depuis la liste puis recommencez.");
            }
        } catch (SQLException e) {
            if (Db.isDuplicate(e)) {
                throw new BusinessException("Cette référence existe déjà.");
            }
            throw e;
        }
    }

    public void setActif(int id, boolean actif) throws SQLException {
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement("UPDATE PRODUIT SET actif = ? WHERE id_produit = ?")) {
            ps.setBoolean(1, actif);
            ps.setInt(2, id);
            ps.executeUpdate();
        }
    }
}
