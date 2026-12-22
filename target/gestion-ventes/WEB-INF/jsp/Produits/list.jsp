<% String pageTitle = "Produits & stock"; String active = "produits"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<jsp:useBean id="filtre" class="tn.isg.ventes.model.Filtre" scope="request"/>
<jsp:setProperty name="filtre" property="*"/>
<% List<Produit> produits = (List<Produit>) request.getAttribute("produits"); boolean ecriture = AccessPolicy.canWrite(user, "produits"); %>
<% if (ecriture) { %><div class="page-actions"><a class="btn btn-primary" href="<%= ctx %>/produits?action=new">+ Nouveau produit</a></div><% } %>
<div class="card">
    <form class="filters" method="get" action="<%= ctx %>/produits">
        <label class="field grow"><span>Rechercher</span>
            <input type="text" name="q" value="<jsp:getProperty name="filtre" property="QHtml"/>" placeholder="Référence ou désignation"></label>
        <div class="btns"><button class="btn btn-primary" type="submit">Rechercher</button>
            <a class="btn btn-outline" href="<%= ctx %>/produits">Réinitialiser</a></div>
    </form>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>Référence</th><th>Désignation</th><th class="num">Prix HT</th><th class="num">TVA</th><th class="num">Stock</th><th>Disponibilité</th><th></th></tr></thead>
        <tbody>
        <% if (produits.isEmpty()) { %><tr><td colspan="7" class="empty">Aucun produit trouvé.</td></tr><% } %>
        <% for (Produit p : produits) { %>
        <tr>
            <td class="link-strong"><%= Fmt.esc(p.getReference()) %></td>
            <td><%= Fmt.esc(p.getDesignation()) %></td>
            <td class="num"><%= Fmt.money(p.getPrixHt()) %></td>
            <td class="num"><%= p.getTauxTva().stripTrailingZeros().toPlainString() %> %</td>
            <td class="num"><%= p.getQuantiteStock() %></td>
            <td><% if (!p.isActif()) { %><span class="badge badge-draft">Désactivé</span>
                <% } else if (p.getQuantiteStock() <= 0) { %><span class="badge badge-danger">Rupture</span>
                <% } else { %><span class="badge badge-success">Disponible</span><% } %></td>
            <td class="actions">
                <% if (ecriture) { %>
                <a class="btn btn-outline btn-sm" href="<%= ctx %>/produits?action=edit&amp;id=<%= p.getId() %>">Modifier</a>
                <form class="inline" method="post" action="<%= ctx %>/produits" data-confirm="<%= p.isActif() ? "Désactiver ce produit ?" : "Réactiver ce produit ?" %>">
                    <%= Fmt.csrf(session) %><input type="hidden" name="action" value="toggle"><input type="hidden" name="id" value="<%= p.getId() %>">
                    <button class="btn btn-outline btn-sm" type="submit"><%= p.isActif() ? "Désactiver" : "Réactiver" %></button></form>
                <% } %>
            </td>
        </tr>
        <% } %>
        </tbody></table></div>
</div>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
