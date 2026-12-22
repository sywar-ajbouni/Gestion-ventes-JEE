<% String pageTitle = "Nouveau règlement"; String active = "reglements"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<jsp:useBean id="reglement" class="tn.isg.ventes.model.Reglement" scope="request"/>
<% List<Facture> factures = (List<Facture>) request.getAttribute("factures"); %>
<form method="post" action="<%= ctx %>/reglements">
<div class="card">
    <div class="card-body">
        <%= Fmt.csrf(session) %>
        <input type="hidden" name="action" value="save">
        <div class="form-grid">
            <label class="field full"><span>Facture <em>*</em></span>
                <select name="idFacture" id="selFacture" required>
                    <option value="">— Choisir une facture —</option>
                    <% for (Facture f : factures) { %>
                    <option value="<%= f.getId() %>" data-reste="<%= Fmt.plain(f.getResteAPayer()) %>" <%= f.getId() == reglement.getIdFacture() ? "selected" : "" %>>
                        <%= Fmt.esc(f.getNumero() + " · " + f.getClientNom() + " · reste " + Fmt.money(f.getResteAPayer())) %></option>
                    <% } %>
                </select>
                <small class="hint" id="resteInfo"></small></label>
            <label class="field"><span>Date du règlement <em>*</em></span>
                <input type="date" name="dateReglement" required value="<%= Fmt.iso(reglement.getDateReglement()) %>"></label>
            <label class="field"><span>Montant (TND) <em>*</em></span>
                <input type="number" id="champMontant" name="montant" min="0.001" step="0.001" required
                       value="<%= reglement.getMontant().signum() > 0 ? Fmt.plain(reglement.getMontant()) : "" %>"></label>
            <label class="field"><span>Mode de règlement <em>*</em></span>
                <select name="modeReglement">
                    <% for (String m : Reglement.MODES) { %><option value="<%= m %>" <%= m.equals(reglement.getModeReglement()) ? "selected" : "" %>><%= Fmt.mode(m) %></option><% } %>
                </select></label>
            <label class="field"><span>Référence (n° de chèque, de virement…)</span>
                <input type="text" name="reference" maxlength="60" value="<%= Fmt.esc(reglement.getReference()) %>"></label>
        </div>
    </div>
    <div class="card-foot">
        <button class="btn btn-primary" type="submit">Enregistrer le règlement</button>
        <a class="btn btn-outline" href="<%= ctx %>/reglements">Annuler</a>
    </div>
</div>
</form>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
