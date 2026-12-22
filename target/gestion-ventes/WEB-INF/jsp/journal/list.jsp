<% String pageTitle = "Journal d'activité"; String active = "journal"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<jsp:useBean id="filtre" class="tn.isg.ventes.model.Filtre" scope="request"/>
<jsp:setProperty name="filtre" property="*"/>
<% List<Activite> activites = (List<Activite>) request.getAttribute("activites"); %>
<div class="card">
    <form class="filters" method="get" action="<%= ctx %>/journal">
        <label class="field grow"><span>Utilisateur, action ou détail</span>
            <input type="text" name="q" value="<jsp:getProperty name="filtre" property="QHtml"/>" placeholder="Rechercher…"></label>
        <label class="field"><span>Du</span><input type="date" name="dateDebut" value="<%= Fmt.esc(filtre.getDateDebut()) %>"></label>
        <label class="field"><span>Au</span><input type="date" name="dateFin" value="<%= Fmt.esc(filtre.getDateFin()) %>"></label>
        <div class="btns"><button class="btn btn-primary" type="submit">Filtrer</button>
            <a class="btn btn-outline" href="<%= ctx %>/journal">Réinitialiser</a></div>
    </form>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>Date et heure</th><th>Utilisateur</th><th>Action</th><th>Objet</th><th>Détails</th></tr></thead>
        <tbody>
        <% if (activites.isEmpty()) { %><tr><td colspan="5" class="empty">Aucune activité enregistrée.</td></tr><% } %>
        <% for (Activite a : activites) { %>
        <tr><td class="nowrap"><%= Fmt.dateHeure(a.getDateAction()) %></td>
            <td><%= Fmt.esc(a.getUtilisateurNom()) %></td>
            <td><%= Fmt.actionBadge(a.getAction()) %></td>
            <td><%= Fmt.objetHtml(ctx, user, a) %></td>
            <td class="muted"><%= Fmt.esc(a.getDetails()) %></td></tr>
        <% } %>
        </tbody></table></div>
    <div class="card-foot muted">Les 300 opérations les plus récentes sont affichées.</div>
</div>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
