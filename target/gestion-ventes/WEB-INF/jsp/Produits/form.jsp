<% Produit produit0 = (Produit) request.getAttribute("produit"); String pageTitle = produit0.getId() == 0 ? "Nouveau produit" : "Modifier le produit"; String active = "produits"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<jsp:useBean id="produit" class="tn.isg.ventes.model.Produit" scope="request"/>
<form method="post" action="<%= ctx %>/produits">
<div class="card">
    <div class="card-body">
        <%= Fmt.csrf(session) %>
        <input type="hidden" name="action" value="save">
        <input type="hidden" name="id" value="<jsp:getProperty name="produit" property="id"/>">
        <input type="hidden" name="stockInitial" value="<%= request.getParameter("stockInitial") != null ? Fmt.esc(request.getParameter("stockInitial")) : String.valueOf(produit.getQuantiteStock()) %>">
        <div class="form-grid">
            <label class="field"><span>Référence <em>*</em></span>
                <input type="text" name="reference" maxlength="40" required value="<%= Fmt.esc(produit.getReference()) %>"></label>
            <label class="field"><span>Désignation <em>*</em></span>
                <input type="text" name="designation" maxlength="200" required value="<%= Fmt.esc(produit.getDesignation()) %>"></label>
            <label class="field"><span>Prix unitaire HT (TND) <em>*</em></span>
                <input type="number" name="prixHt" min="0" step="0.001" required value="<%= Fmt.plain(produit.getPrixHt()) %>"></label>
            <label class="field"><span>Taux de TVA (%) <em>*</em></span>
                <input type="number" name="tauxTva" min="0" max="100" step="0.01" required value="<%= produit.getTauxTva().stripTrailingZeros().toPlainString() %>"></label>
            <label class="field"><span>Quantité en stock <em>*</em></span>
                <input type="number" name="quantiteStock" min="0" step="1" required value="<jsp:getProperty name="produit" property="quantiteStock"/>"></label>
        </div>
    </div>
    <div class="card-foot">
        <button class="btn btn-primary" type="submit">Enregistrer</button>
        <a class="btn btn-outline" href="<%= ctx %>/produits">Annuler</a>
    </div>
</div>
</form>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
