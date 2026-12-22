<% String pageTitle = "Commandes"; String active = "commandes"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<jsp:useBean id="filtre" class="tn.isg.ventes.model.Filtre" scope="request"/>
<jsp:setProperty name="filtre" property="*"/>
<% List<Commande> commandes = (List<Commande>) request.getAttribute("commandes"); boolean ecriture = AccessPolicy.canWrite(user, "commandes"); %>
<% if (ecriture) { %><div class="page-actions"><a class="btn btn-primary" href="<%= ctx %>/commandes?action=new">+ Nouvelle commande</a></div><% } %>
<div class="card">
    <form class="filters" method="get" action="<%= ctx %>/commandes">
        <label class="field grow"><span>Numéro ou client</span>
            <input type="text" name="q" value="<jsp:getProperty name="filtre" property="QHtml"/>" placeholder="Rechercher…"></label>
        <label class="field"><span>Statut</span>
            <select name="statut"><option value="">Tous</option>
            <% for (String s : Commande.STATUTS) { %><option value="<%= s %>" <%= s.equals(filtre.getStatut()) ? "selected" : "" %>><%= Fmt.statutLabel(s) %></option><% } %>
            </select></label>
        <label class="field"><span>Du</span><input type="date" name="dateDebut" value="<%= Fmt.esc(filtre.getDateDebut()) %>"></label>
        <label class="field"><span>Au</span><input type="date" name="dateFin" value="<%= Fmt.esc(filtre.getDateFin()) %>"></label>
        <div class="btns"><button class="btn btn-primary" type="submit">Filtrer</button>
            <a class="btn btn-outline" href="<%= ctx %>/commandes">Réinitialiser</a></div>
    </form>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>Numéro</th><th>Date</th><th>Client</th><th>Statut</th><th class="num">Total HT</th><th class="num">Total TTC</th><th></th></tr></thead>
        <tbody>
        <% if (commandes.isEmpty()) { %><tr><td colspan="7" class="empty">Aucune commande trouvée.</td></tr><% } %>
        <% for (Commande c : commandes) { %>
        <tr>
            <td><a class="link-strong" href="<%= ctx %>/commandes?action=view&amp;id=<%= c.getId() %>"><%= Fmt.esc(c.getNumero()) %></a></td>
            <td><%= Fmt.date(c.getDateCommande()) %></td>
            <td><%= Fmt.esc(c.getClientNom()) %></td>
            <td><%= Fmt.badge(c.getStatut()) %></td>
            <td class="num"><%= Fmt.money(c.getMontantHt()) %></td>
            <td class="num"><%= Fmt.money(c.getMontantTtc()) %></td>
            <td class="actions"><a class="btn btn-outline btn-sm" href="<%= ctx %>/commandes?action=view&amp;id=<%= c.getId() %>">Détail</a></td>
        </tr>
        <% } %>
        </tbody></table></div>
</div>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
