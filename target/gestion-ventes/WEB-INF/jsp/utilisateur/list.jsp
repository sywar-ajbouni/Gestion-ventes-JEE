<% String pageTitle = "Utilisateurs & rôles"; String active = "utilisateurs"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<% List<Utilisateur> utilisateurs = (List<Utilisateur>) request.getAttribute("utilisateurs"); %>
<div class="page-actions"><a class="btn btn-primary" href="<%= ctx %>/utilisateurs?action=new">+ Nouvel utilisateur</a></div>
<div class="card"><div class="table-wrap"><table class="table">
    <thead><tr><th>Nom</th><th>Email</th><th>Rôle(s)</th><th>Statut</th><th></th></tr></thead>
    <tbody>
    <% for (Utilisateur u : utilisateurs) { %>
    <tr>
        <td class="link-strong"><%= Fmt.esc(u.getNomComplet()) %></td>
        <td><%= Fmt.esc(u.getEmail()) %></td>
        <td><%= Fmt.esc(u.getRolesLibelle()) %></td>
        <td><%= Fmt.actifBadge(u.isActif()) %></td>
        <td class="actions">
            <a class="btn btn-outline btn-sm" href="<%= ctx %>/utilisateurs?action=edit&amp;id=<%= u.getId() %>">Modifier</a>
            <% if (u.getId() != user.getId()) { %>
            <form class="inline" method="post" action="<%= ctx %>/utilisateurs" data-confirm="<%= u.isActif() ? "Désactiver ce compte ?" : "Réactiver ce compte ?" %>">
                <%= Fmt.csrf(session) %><input type="hidden" name="action" value="toggle"><input type="hidden" name="id" value="<%= u.getId() %>">
                <button class="btn btn-outline btn-sm" type="submit"><%= u.isActif() ? "Désactiver" : "Réactiver" %></button></form>
            <% } %>
        </td>
    </tr>
    <% } %>
    </tbody></table></div></div>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
