<% String pageTitle = "Règlements"; String active = "reglements"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<jsp:useBean id="filtre" class="tn.isg.ventes.model.Filtre" scope="request"/>
<jsp:setProperty name="filtre" property="*"/>
<% List<Reglement> reglements = (List<Reglement>) request.getAttribute("reglements"); boolean ecriture = AccessPolicy.canWrite(user, "reglements");
   BigDecimal total = BigDecimal.ZERO; for (Reglement r : reglements) { total = total.add(r.getMontant()); } %>
<% if (ecriture) { %><div class="page-actions"><a class="btn btn-primary" href="<%= ctx %>/reglements?action=new">+ Nouveau règlement</a></div><% } %>
<div class="card">
    <form class="filters" method="get" action="<%= ctx %>/reglements">
        <label class="field grow"><span>N° de facture, client ou référence</span>
            <input type="text" name="q" value="<jsp:getProperty name="filtre" property="QHtml"/>" placeholder="Rechercher…"></label>
        <div class="btns"><button class="btn btn-primary" type="submit">Rechercher</button>
            <a class="btn btn-outline" href="<%= ctx %>/reglements">Réinitialiser</a></div>
    </form>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>Date</th><th>Facture</th><th>Client</th><th>Mode</th><th>Référence</th><th class="num">Montant</th></tr></thead>
        <tbody>
        <% if (reglements.isEmpty()) { %><tr><td colspan="6" class="empty">Aucun règlement trouvé.</td></tr><% } %>
        <% for (Reglement r : reglements) { %>
        <tr><td><%= Fmt.date(r.getDateReglement()) %></td>
            <td><a class="link-strong" href="<%= ctx %>/factures?action=view&amp;id=<%= r.getIdFacture() %>"><%= Fmt.esc(r.getNumeroFacture()) %></a></td>
            <td><%= Fmt.esc(r.getClientNom()) %></td><td><%= Fmt.mode(r.getModeReglement()) %></td>
            <td><%= Fmt.esc(r.getReference()) %></td><td class="num"><%= Fmt.money(r.getMontant()) %></td></tr>
        <% } %>
        </tbody>
        <tfoot><tr><td colspan="5">Total</td><td class="num"><%= Fmt.money(total) %></td></tr></tfoot>
    </table></div>
</div>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
