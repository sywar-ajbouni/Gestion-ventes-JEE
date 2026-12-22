<% String pageTitle = "Nouvelle facture"; String active = "factures"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<% List<BonLivraison> facturables = (List<BonLivraison>) request.getAttribute("facturables"); %>
<form method="post" action="<%= ctx %>/factures">
<%= Fmt.csrf(session) %>
<input type="hidden" name="action" value="save">
<div class="card">
    <div class="card-head"><h2>Bons de livraison à facturer</h2>
        <span class="muted">Sélectionnez un ou plusieurs BL d'un même client. Les quantités livrées non encore facturées seront facturées.</span></div>
    <div class="table-wrap"><table class="table">
        <thead><tr><th></th><th>Bon de livraison</th><th>Date</th><th>Commande</th><th class="num">Quantité livrée</th><th class="num">Reste à facturer</th></tr></thead>
        <% if (facturables.isEmpty()) { %><tbody><tr><td colspan="6" class="empty">Aucune quantité livrée en attente de facturation.</td></tr></tbody><% } %>
        <% String courant = null; for (BonLivraison b : facturables) {
               if (!b.getClientNom().equals(courant)) {
                   if (courant != null) { %></tbody><% } courant = b.getClientNom(); %>
        <tbody><tr><td colspan="6" class="group-title"><%= Fmt.esc(b.getClientNom()) %></td></tr>
        <%     } %>
        <tr><td><input type="checkbox" class="bl-check" name="idBl" value="<%= b.getId() %>" data-client="<%= b.getIdClient() %>"></td>
            <td><a class="link-strong" href="<%= ctx %>/livraisons?action=view&amp;id=<%= b.getId() %>"><%= Fmt.esc(b.getNumero()) %></a></td>
            <td><%= Fmt.date(b.getDateBl()) %></td><td><%= Fmt.esc(b.getNumeroCommande()) %></td>
            <td class="num"><%= b.getQuantiteTotale() %></td><td class="num"><%= b.getQuantiteAFacturer() %></td></tr>
        <% } if (courant != null) { %></tbody><% } %>
    </table></div>
    <div class="card-foot">
        <button class="btn btn-primary" id="btnFacturer" type="submit" disabled>Créer la facture</button>
        <a class="btn btn-outline" href="<%= ctx %>/factures">Annuler</a>
    </div>
</div>
</form>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
