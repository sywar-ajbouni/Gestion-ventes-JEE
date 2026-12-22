package tn.isg.ventes.dao;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import tn.isg.ventes.model.Facture;
import tn.isg.ventes.model.Reglement;
import tn.isg.ventes.util.BusinessException;
import tn.isg.ventes.util.Db;

public class ReglementDAO {

    private static final String BASE =
            "SELECT r.id_reglement, r.date_reglement, r.montant, r.mode_reglement, r.reference, r.id_facture, f.numero, "
            + "ISNULL((SELECT TOP 1 c.raison_sociale FROM LIGNE_FACTURE lf "
            + "   JOIN LIGNE_BL lb ON lb.id_ligne_bl = lf.id_ligne_bl "
            + "   JOIN BON_LIVRAISON b ON b.id_bl = lb.id_bl "
            + "   JOIN COMMANDE co ON co.id_commande = b.id_commande "
            + "   JOIN CLIENT c ON c.id_client = co.id_client WHERE lf.id_facture = f.id_facture), '') AS client "
            + "FROM REGLEMENT r JOIN FACTURE f ON f.id_facture = r.id_facture ";

    private Reglement map(ResultSet rs) throws SQLException {
        Reglement r = new Reglement();
        r.setId(rs.getInt("id_reglement"));
        r.setDateReglement(rs.getDate("date_reglement").toLocalDate());
        r.setMontant(rs.getBigDecimal("montant"));
        r.setModeReglement(rs.getString("mode_reglement"));
        String ref = rs.getString("reference");
        r.setReference(ref == null ? "" : ref);
        r.setIdFacture(rs.getInt("id_facture"));
        r.setNumeroFacture(rs.getString("numero"));
        r.setClientNom(rs.getString("client"));
        return r;
    }

    /** Recherche par numéro de facture, client ou référence du règlement. */
    public List<Reglement> search(String q) throws SQLException {
        boolean filtre = q != null && !q.isEmpty();
        String sql = "SELECT * FROM (" + BASE + ") x "
                + (filtre ? "WHERE x.numero LIKE ? OR x.client LIKE ? OR x.reference LIKE ? " : "")
                + "ORDER BY x.date_reglement DESC, x.id_reglement DESC";
        List<Reglement> list = new ArrayList<>();
        try (Connection c = Db.getConnection(); PreparedStatement ps = c.prepareStatement(sql)) {
            if (filtre) {
                for (int i = 1; i <= 3; i++) {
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

    List<Reglement> findByFacture(Connection c, int idFacture) throws SQLException {
        List<Reglement> list = new ArrayList<>();
        try (PreparedStatement ps = c.prepareStatement(
                BASE + "WHERE r.id_facture = ? ORDER BY r.date_reglement, r.id_reglement")) {
            ps.setInt(1, idFacture);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(map(rs));
                }
            }
        }
        return list;
    }

    /** Règlements enregistrés sur les factures liées à une commande. */
    public List<Reglement> findByCommande(int idCommande) throws SQLException {
        List<Reglement> list = new ArrayList<>();
        try (Connection c = Db.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     BASE + "WHERE r.id_facture IN (SELECT lf2.id_facture FROM LIGNE_FACTURE lf2 "
                     + "JOIN LIGNE_BL lb2 ON lb2.id_ligne_bl = lf2.id_ligne_bl "
                     + "JOIN BON_LIVRAISON b2 ON b2.id_bl = lb2.id_bl WHERE b2.id_commande = ?) "
                     + "ORDER BY r.date_reglement, r.id_reglement")) {
            ps.setInt(1, idCommande);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(map(rs));
                }
            }
        }
        return list;
    }

    /**
     * Enregistre un règlement et met à jour le statut de la facture dans la même transaction.
     * Règle appliquée : montant strictement positif et inférieur ou égal au reste à payer
     * (aucune exception métier n'est prévue : un trop-perçu est refusé).
     */
    public int enregistrer(Reglement r) throws SQLException, BusinessException {
        return Db.inTransaction(c -> {
            BigDecimal ttc;
            String statut;
            LocalDate dateFacture;
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT montant_ttc, statut, date_facture FROM FACTURE WITH (UPDLOCK, ROWLOCK) WHERE id_facture = ?")) {
                ps.setInt(1, r.getIdFacture());
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) {
                        throw new BusinessException("Facture introuvable.");
                    }
                    ttc = rs.getBigDecimal(1);
                    statut = rs.getString(2);
                    dateFacture = rs.getDate(3).toLocalDate();
                }
            }
            if (Facture.ANNULEE.equals(statut)) {
                throw new BusinessException("Impossible d'enregistrer un règlement sur une facture annulée.");
            }
            if (r.getDateReglement().isBefore(dateFacture)) {
                throw new BusinessException("La date du règlement ne peut pas précéder la date de la facture.");
            }
            if (r.getDateReglement().isAfter(LocalDate.now())) {
                throw new BusinessException("La date du règlement ne peut pas être dans le futur.");
            }
            BigDecimal dejaRegle;
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT ISNULL(SUM(montant), 0) FROM REGLEMENT WHERE id_facture = ?")) {
                ps.setInt(1, r.getIdFacture());
                try (ResultSet rs = ps.executeQuery()) {
                    rs.next();
                    dejaRegle = rs.getBigDecimal(1);
                }
            }
            BigDecimal reste = ttc.subtract(dejaRegle);
            if (r.getMontant().signum() <= 0) {
                throw new BusinessException("Le montant du règlement doit être strictement positif.");
            }
            if (reste.signum() == 0) {
                throw new BusinessException("Cette facture est déjà entièrement réglée.");
            }
            if (r.getMontant().compareTo(reste) > 0) {
                throw new BusinessException("Le montant dépasse le reste à payer (" + reste.toPlainString() + ").");
            }
            int id;
            try (PreparedStatement ps = c.prepareStatement(
                    "INSERT INTO REGLEMENT (date_reglement, montant, mode_reglement, reference, id_facture) VALUES (?, ?, ?, ?, ?)",
                    Statement.RETURN_GENERATED_KEYS)) {
                ps.setDate(1, java.sql.Date.valueOf(r.getDateReglement()));
                ps.setBigDecimal(2, r.getMontant());
                ps.setString(3, r.getModeReglement());
                ps.setString(4, r.getReference().isEmpty() ? null : r.getReference());
                ps.setInt(5, r.getIdFacture());
                ps.executeUpdate();
                try (ResultSet k = ps.getGeneratedKeys()) {
                    k.next();
                    id = k.getInt(1);
                }
            }
            String nouveau = dejaRegle.add(r.getMontant()).compareTo(ttc) >= 0 ? Facture.REGLEE : Facture.PARTIELLEMENT_REGLEE;
            try (PreparedStatement ps = c.prepareStatement("UPDATE FACTURE SET statut = ? WHERE id_facture = ?")) {
                ps.setString(1, nouveau);
                ps.setInt(2, r.getIdFacture());
                ps.executeUpdate();
            }
            return id;
        });
    }
}
