<% String pageTitle = "Clients"; String active = "clients"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<jsp:useBean id="filtre" class="tn.isg.ventes.model.Filtre" scope="request"/>
<jsp:setProperty name="filtre" property="*"/>
<% List<Client> clients = (List<Client>) request.getAttribute("clients"); boolean ecriture = AccessPolicy.canWrite(user, "clients"); %>
<% if (ecriture) { %>
<div class="page-actions"><a class="btn btn-primary" href="<%= ctx %>/clients?action=new">+ Nouveau client</a></div>
<% } %>
<div class="card">
    <form class="filters" method="get" action="<%= ctx %>/clients">
        <label class="field grow"><span>Rechercher</span>
            <input type="text" name="q" value="<jsp:getProperty name="filtre" property="QHtml"/>" placeholder="Raison sociale, téléphone, email, identifiant fiscal"></label>
        <div class="btns"><button class="btn btn-primary" type="submit">Rechercher</button>
            <a class="btn btn-outline" href="<%= ctx %>/clients">Réinitialiser</a></div>
    </form>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>Raison sociale / Nom</th><th>Téléphone</th><th>Email</th><th>Identifiant fiscal</th><th>Statut</th><th></th></tr></thead>
        <tbody>
        <% if (clients.isEmpty()) { %><tr><td colspan="6" class="empty">Aucun client trouvé.</td></tr><% } %>
        <% for (Client c : clients) { %>
        <tr>
            <td><a class="link-strong" href="<%= ctx %>/clients?action=view&amp;id=<%= c.getId() %>"><%= Fmt.esc(c.getRaisonSociale()) %></a></td>
            <td><%= Fmt.esc(c.getTelephone()) %></td>
            <td><%= Fmt.esc(c.getEmail()) %></td>
            <td><%= Fmt.esc(c.getIdentifiantFiscal()) %></td>
            <td><%= Fmt.actifBadge(c.isActif()) %></td>
            <td class="actions">
                <a class="btn btn-outline btn-sm" href="<%= ctx %>/clients?action=view&amp;id=<%= c.getId() %>">Historique</a>
                <% if (ecriture) { %>
                <a class="btn btn-outline btn-sm" href="<%= ctx %>/clients?action=edit&amp;id=<%= c.getId() %>">Modifier</a>
                <form class="inline" method="post" action="<%= ctx %>/clients" data-confirm="<%= c.isActif() ? "Désactiver ce client ?" : "Réactiver ce client ?" %>">
                    <%= Fmt.csrf(session) %><input type="hidden" name="action" value="toggle"><input type="hidden" name="id" value="<%= c.getId() %>">
                    <button class="btn btn-outline btn-sm" type="submit"><%= c.isActif() ? "Désactiver" : "Réactiver" %></button></form>
                <form class="inline" method="post" action="<%= ctx %>/clients" data-confirm="Supprimer définitivement ce client ?">
                    <%= Fmt.csrf(session) %><input type="hidden" name="action" value="delete"><input type="hidden" name="id" value="<%= c.getId() %>">
                    <button class="btn btn-danger btn-sm" type="submit">Supprimer</button></form>
                <% } %>
            </td>
        </tr>
        <% } %>
        </tbody></table></div>
</div>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
