package tn.isg.ventes.dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import tn.isg.ventes.model.Statistiques;
import tn.isg.ventes.util.Db;

/** Indicateurs du tableau de bord. */
public class DashboardDAO {

    /** Un produit actif est signalé "stock bas" lorsque sa quantité est inférieure ou égale à ce seuil. */
    public static final int SEUIL_STOCK_BAS = 10;

    public Statistiques charger() throws SQLException {
        Statistiques s = new Statistiques();
        try (Connection c = Db.getConnection()) {
            // nombre de commandes (hors annulées)
            try (PreparedStatement ps = c.prepareStatement("SELECT COUNT(*) FROM COMMANDE WHERE statut <> 'ANNULEE'");
                 ResultSet rs = ps.executeQuery()) {
                rs.next();
                s.setNbCommandes(rs.getInt(1));
            }
            // montant des ventes : TTC des commandes validées, en cours de livraison ou livrées
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT ISNULL(SUM(CAST(lc.quantite * lc.prix_unitaire_ht AS DECIMAL(18,3)) "
                    + "+ CAST(ROUND(CAST(lc.quantite * lc.prix_unitaire_ht AS DECIMAL(18,3)) * lc.taux_tva / 100, 3) AS DECIMAL(18,3))), 0) "
                    + "FROM LIGNE_COMMANDE lc JOIN COMMANDE co ON co.id_commande = lc.id_commande "
                    + "WHERE co.statut IN ('VALIDEE', 'PARTIELLEMENT_LIVREE', 'LIVREE')");
                 ResultSet rs = ps.executeQuery()) {
                rs.next();
                s.setMontantVentes(rs.getBigDecimal(1));
            }
            // factures non réglées et reste à payer
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT COUNT(*), ISNULL(SUM(f.montant_ttc - ISNULL(r.t, 0)), 0) FROM FACTURE f "
                    + "OUTER APPLY (SELECT SUM(montant) AS t FROM REGLEMENT WHERE id_facture = f.id_facture) r "
                    + "WHERE f.statut IN ('NON_REGLEE', 'PARTIELLEMENT_REGLEE')");
                 ResultSet rs = ps.executeQuery()) {
                rs.next();
                s.setNbFacturesNonReglees(rs.getInt(1));
                s.setResteAPayer(rs.getBigDecimal(2));
            }
            // règlements enregistrés
            try (PreparedStatement ps = c.prepareStatement("SELECT COUNT(*), ISNULL(SUM(montant), 0) FROM REGLEMENT");
                 ResultSet rs = ps.executeQuery()) {
                rs.next();
                s.setNbReglements(rs.getInt(1));
                s.setMontantReglements(rs.getBigDecimal(2));
            }
        }
        s.setDernieresCommandes(new CommandeDAO().findDernieres(5));
        s.setFacturesImpayees(new FactureDAO().findImpayees(5));
        s.setSeuilStock(SEUIL_STOCK_BAS);
        s.setProduitsStockBas(new ProduitDAO().findStockBas(SEUIL_STOCK_BAS));
        s.setDernieresActivites(new ActiviteDAO().dernieres(8));
        return s;
    }
}
