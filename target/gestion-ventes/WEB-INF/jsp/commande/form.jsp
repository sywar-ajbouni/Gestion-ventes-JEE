<%! 
    private static String options(List<Produit> produits, int selectionne) {
        StringBuilder sb = new StringBuilder("<option value=\"\">— Choisir un produit —</option>");
        for (Produit p : produits) {
            sb.append("<option value=\"").append(p.getId()).append("\" data-prix=\"").append(Fmt.plain(p.getPrixHt()))
              .append("\" data-tva=\"").append(p.getTauxTva().stripTrailingZeros().toPlainString())
              .append("\" data-stock=\"").append(p.getQuantiteStock()).append("\"")
              .append(p.getId() == selectionne ? " selected" : "").append(">")
              .append(Fmt.esc(p.getReference() + " · " + p.getDesignation())).append("</option>");
        }
        return sb.toString();
    }
%>
<% Commande commande0 = (Commande) request.getAttribute("commande"); String pageTitle = commande0.getId() == 0 ? "Nouvelle commande" : "Modifier la commande " + commande0.getNumero(); String active = "commandes"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<jsp:useBean id="commande" class="tn.isg.ventes.model.Commande" scope="request"/>
<% List<Client> clients = (List<Client>) request.getAttribute("clients");
   List<Produit> produits = (List<Produit>) request.getAttribute("produits"); %>
<form method="post" action="<%= ctx %>/commandes">
<%= Fmt.csrf(session) %>
<input type="hidden" name="action" value="save">
<input type="hidden" name="id" value="<jsp:getProperty name="commande" property="id"/>">
<div class="card">
    <div class="card-head"><h2>Informations générales</h2></div>
    <div class="card-body"><div class="form-grid">
        <label class="field"><span>Client <em>*</em></span>
            <select name="idClient" required><option value="">— Choisir un client —</option>
            <% for (Client c : clients) { %><option value="<%= c.getId() %>" <%= c.getId() == commande.getIdClient() ? "selected" : "" %>><%= Fmt.esc(c.getRaisonSociale()) %></option><% } %>
            </select></label>
        <label class="field"><span>Date de la commande <em>*</em></span>
            <input type="date" name="dateCommande" required value="<%= Fmt.iso(commande.getDateCommande()) %>"></label>
    </div></div>
</div>
<div class="card">
    <div class="card-head"><h2>Lignes de commande</h2>
        <button type="button" class="btn btn-outline btn-sm" id="addLigne">+ Ajouter une ligne</button></div>
    <div class="table-wrap"><table class="table">
        <thead><tr><th style="width:42%">Produit</th><th class="num">Quantité</th><th class="num">Prix unitaire HT</th><th class="num">TVA</th><th class="num">Total HT</th><th></th></tr></thead>
        <tbody id="lignesBody">
        <% for (LigneCommande l : commande.getLignes()) { %>
        <tr class="ligne">
            <td><select name="produitId" class="sel-produit"><%= options(produits, l.getIdProduit()) %></select></td>
            <td><input type="number" name="quantite" class="in-qte qty-input" min="1" step="1" value="<%= l.getQuantite() %>"></td>
            <td><input type="number" name="prixUnitaire" class="in-prix qty-input" min="0" step="0.001" value="<%= Fmt.plain(l.getPrixUnitaireHt()) %>"></td>
            <td class="num tva-cell"></td><td class="num ht-cell"></td>
            <td><button type="button" class="btn-icon rm" title="Retirer la ligne">&times;</button></td>
        </tr>
        <% } %>
        </tbody></table></div>
    <div class="totals-wrap"><div class="totals">
        <div class="row"><span>Total HT</span><span><span id="totHt">0,000</span> TND</span></div>
        <div class="row"><span>TVA</span><span><span id="totTva">0,000</span> TND</span></div>
        <div class="row total"><span>Total TTC</span><span><span id="totTtc">0,000</span> TND</span></div>
    </div></div>
    <div class="card-foot">
        <button class="btn btn-outline" type="submit" name="next" value="save">Enregistrer en brouillon</button>
        <button class="btn btn-primary" type="submit" name="next" value="validate">Enregistrer et valider</button>
        <a class="btn btn-outline" href="<%= ctx %>/commandes">Annuler</a>
    </div>
</div>
</form>
<template id="ligneTpl"><tr class="ligne">
    <td><select name="produitId" class="sel-produit"><%= options(produits, 0) %></select><small class="hint stock-cell"></small></td>
    <td><input type="number" name="quantite" class="in-qte qty-input" min="1" step="1" value="1"></td>
    <td><input type="number" name="prixUnitaire" class="in-prix qty-input" min="0" step="0.001" value=""></td>
    <td class="num tva-cell"></td><td class="num ht-cell"></td>
    <td><button type="button" class="btn-icon rm" title="Retirer la ligne">&times;</button></td>
</tr></template>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
