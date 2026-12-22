<% String pageTitle = "Détail du bon de livraison"; String active = "livraisons"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<jsp:useBean id="bl" class="tn.isg.ventes.model.BonLivraison" scope="request"/>
<% boolean ecriture = AccessPolicy.canWrite(user, "livraisons"); int totalQte = 0, totalFac = 0;
   for (LigneBL l : bl.getLignes()) { totalQte += l.getQuantiteLivree(); totalFac += l.getQuantiteFacturee(); } %>
<div class="page-actions">
    <a class="btn btn-outline" href="<%= ctx %>/livraisons">← Retour à la liste</a>
    <span class="spacer"></span>
    <button type="button" class="btn btn-outline" onclick="window.print()">Imprimer</button>
    <% if (ecriture && BonLivraison.VALIDE.equals(bl.getStatut())) { %>
    <form class="inline" method="post" action="<%= ctx %>/livraisons" data-confirm="Annuler ce bon de livraison ? Le stock sera remis à jour.">
        <%= Fmt.csrf(session) %><input type="hidden" name="action" value="annuler"><input type="hidden" name="id" value="<%= bl.getId() %>">
        <button class="btn btn-danger" type="submit">Annuler le BL</button></form>
    <% } %>
</div>
<div class="card">
    <div class="card-head"><h2>Bon de livraison <%= Fmt.esc(bl.getNumero()) %></h2><%= Fmt.badge(bl.getStatut()) %></div>
    <div class="card-body"><div class="meta">
        <div class="item"><div class="k">Date</div><div class="v"><%= Fmt.date(bl.getDateBl()) %></div></div>
        <div class="item"><div class="k">Client</div><div class="v"><a href="<%= ctx %>/clients?action=view&amp;id=<%= bl.getIdClient() %>"><%= Fmt.esc(bl.getClientNom()) %></a></div></div>
        <div class="item"><div class="k">Commande</div><div class="v"><a href="<%= ctx %>/commandes?action=view&amp;id=<%= bl.getIdCommande() %>"><%= Fmt.esc(bl.getNumeroCommande()) %></a></div></div>
    </div></div>
</div>
<div class="card">
    <div class="card-head"><h2>Lignes livrées</h2></div>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>Référence</th><th>Désignation</th><th class="num">Quantité livrée</th><th class="num">Déjà facturé</th><th class="num">Reste à facturer</th></tr></thead>
        <tbody>
        <% for (LigneBL l : bl.getLignes()) { %>
        <tr><td><%= Fmt.esc(l.getReference()) %></td><td><%= Fmt.esc(l.getDesignation()) %></td>
            <td class="num"><%= l.getQuantiteLivree() %></td><td class="num"><%= l.getQuantiteFacturee() %></td><td class="num"><%= l.getResteAFacturer() %></td></tr>
        <% } %>
        </tbody>
        <tfoot><tr><td colspan="2">Total</td><td class="num"><%= totalQte %></td><td class="num"><%= totalFac %></td><td class="num"><%= totalQte - totalFac %></td></tr></tfoot>
    </table></div>
</div>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
