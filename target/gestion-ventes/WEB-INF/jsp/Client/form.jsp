<% Client client0 = (Client) request.getAttribute("client"); String pageTitle = client0.getId() == 0 ? "Nouveau client" : "Modifier le client"; String active = "clients"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<jsp:useBean id="client" class="tn.isg.ventes.model.Client" scope="request"/>
<form method="post" action="<%= ctx %>/clients">
<div class="card">
    <div class="card-body">
        <%= Fmt.csrf(session) %>
        <input type="hidden" name="action" value="save">
        <input type="hidden" name="id" value="<jsp:getProperty name="client" property="id"/>">
        <div class="form-grid">
            <label class="field full"><span>Raison sociale ou nom <em>*</em></span>
                <input type="text" name="raisonSociale" maxlength="150" required value="<%= Fmt.esc(client.getRaisonSociale()) %>"></label>
            <label class="field full"><span>Adresse</span>
                <input type="text" name="adresse" maxlength="255" value="<%= Fmt.esc(client.getAdresse()) %>"></label>
            <label class="field"><span>Téléphone</span>
                <input type="text" name="telephone" maxlength="20" value="<%= Fmt.esc(client.getTelephone()) %>"></label>
            <label class="field"><span>Email</span>
                <input type="email" name="email" maxlength="150" value="<%= Fmt.esc(client.getEmail()) %>"></label>
            <label class="field"><span>Identifiant fiscal</span>
                <input type="text" name="identifiantFiscal" maxlength="40" value="<%= Fmt.esc(client.getIdentifiantFiscal()) %>">
                <small class="hint">Si applicable (clients professionnels).</small></label>
        </div>
    </div>
    <div class="card-foot">
        <button class="btn btn-primary" type="submit">Enregistrer</button>
        <a class="btn btn-outline" href="<%= ctx %>/clients">Annuler</a>
    </div>
</div>
</form>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
