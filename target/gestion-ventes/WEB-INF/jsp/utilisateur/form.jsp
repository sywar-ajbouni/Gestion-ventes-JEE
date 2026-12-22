<% Utilisateur utilisateur0 = (Utilisateur) request.getAttribute("utilisateur"); String pageTitle = utilisateur0.getId() == 0 ? "Nouvel utilisateur" : "Modifier l'utilisateur"; String active = "utilisateurs"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<jsp:useBean id="utilisateur" class="tn.isg.ventes.model.Utilisateur" scope="request"/>
<% boolean creation = utilisateur.getId() == 0; %>
<form method="post" action="<%= ctx %>/utilisateurs">
<div class="card">
    <div class="card-body">
        <%= Fmt.csrf(session) %>
        <input type="hidden" name="action" value="save">
        <input type="hidden" name="id" value="<jsp:getProperty name="utilisateur" property="id"/>">
        <div class="form-grid">
            <label class="field"><span>Nom <em>*</em></span>
                <input type="text" name="nom" maxlength="80" required value="<%= Fmt.esc(utilisateur.getNom()) %>"></label>
            <label class="field"><span>Prénom <em>*</em></span>
                <input type="text" name="prenom" maxlength="80" required value="<%= Fmt.esc(utilisateur.getPrenom()) %>"></label>
            <label class="field"><span>Adresse email <em>*</em></span>
                <input type="email" name="email" maxlength="150" required value="<%= Fmt.esc(utilisateur.getEmail()) %>"></label>
            <label class="field"><span>Mot de passe <%= creation ? "<em>*</em>" : "" %></span>
                <input type="password" name="motDePasse" minlength="8" autocomplete="new-password" <%= creation ? "required" : "" %>>
                <small class="hint"><%= creation ? "8 caractères minimum." : "Laisser vide pour conserver le mot de passe actuel." %></small></label>
            <div class="field full"><span>Rôles <em>*</em></span>
                <div class="checks">
                <% for (String r : Utilisateur.ROLES) { %>
                    <label class="check"><input type="checkbox" name="role" value="<%= r %>" <%= utilisateur.hasRole(r) ? "checked" : "" %>> <%= Utilisateur.libelleRole(r) %></label>
                <% } %>
                </div>
                <small class="hint">Une même personne peut cumuler plusieurs rôles.</small></div>
            <div class="field full"><label class="check"><input type="checkbox" name="actif" <%= utilisateur.isActif() ? "checked" : "" %>> Compte actif</label></div>
        </div>
    </div>
    <div class="card-foot">
        <button class="btn btn-primary" type="submit">Enregistrer</button>
        <a class="btn btn-outline" href="<%= ctx %>/utilisateurs">Annuler</a>
    </div>
</div>
</form>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
