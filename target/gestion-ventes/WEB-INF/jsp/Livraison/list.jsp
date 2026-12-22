<% String pageTitle = "Bons de livraison"; String active = "livraisons"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<jsp:useBean id="filtre" class="tn.isg.ventes.model.Filtre" scope="request"/>
<jsp:setProperty name="filtre" property="*"/>
<% List<BonLivraison> bons = (List<BonLivraison>) request.getAttribute("bons"); boolean ecriture = AccessPolicy.canWrite(user, "livraisons"); %>
<% if (ecriture) { %><div class="page-actions"><a class="btn btn-primary" href="<%= ctx %>/livraisons?action=new">+ Nouveau bon de livraison</a></div><% } %>
<div class="card">
    <form class="filters" method="get" action="<%= ctx %>/livraisons">
        <label class="field grow"><span>N° de BL, commande ou client</span>
            <input type="text" name="q" value="<jsp:getProperty name="filtre" property="QHtml"/>" placeholder="Rechercher…"></label>
        <label class="field"><span>Statut</span>
            <select name="statut"><option value="">Tous</option>
                <option value="VALIDE" <%= "VALIDE".equals(filtre.getStatut()) ? "selected" : "" %>>Validé</option>
                <option value="ANNULE" <%= "ANNULE".equals(filtre.getStatut()) ? "selected" : "" %>>Annulé</option></select></label>
        <div class="btns"><button class="btn btn-primary" type="submit">Filtrer</button>
            <a class="btn btn-outline" href="<%= ctx %>/livraisons">Réinitialiser</a></div>
    </form>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>Numéro</th><th>Date</th><th>Commande</th><th>Client</th><th>Statut</th><th class="num">Quantité livrée</th><th></th></tr></thead>
        <tbody>
        <% if (bons.isEmpty()) { %><tr><td colspan="7" class="empty">Aucun bon de livraison.</td></tr><% } %>
        <% for (BonLivraison b : bons) { %>
        <tr><td><a class="link-strong" href="<%= ctx %>/livraisons?action=view&amp;id=<%= b.getId() %>"><%= Fmt.esc(b.getNumero()) %></a></td>
            <td><%= Fmt.date(b.getDateBl()) %></td>
            <td><a href="<%= ctx %>/commandes?action=view&amp;id=<%= b.getIdCommande() %>"><%= Fmt.esc(b.getNumeroCommande()) %></a></td>
            <td><%= Fmt.esc(b.getClientNom()) %></td><td><%= Fmt.badge(b.getStatut()) %></td>
            <td class="num"><%= b.getQuantiteTotale() %></td>
            <td class="actions"><a class="btn btn-outline btn-sm" href="<%= ctx %>/livraisons?action=view&amp;id=<%= b.getId() %>">Détail</a></td></tr>
        <% } %>
        </tbody></table></div>
</div>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
