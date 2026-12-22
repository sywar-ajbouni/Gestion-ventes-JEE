<% String pageTitle = "Factures"; String active = "factures"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<jsp:useBean id="filtre" class="tn.isg.ventes.model.Filtre" scope="request"/>
<jsp:setProperty name="filtre" property="*"/>
<% List<Facture> factures = (List<Facture>) request.getAttribute("factures"); boolean ecriture = AccessPolicy.canWrite(user, "factures"); %>
<% if (ecriture) { %><div class="page-actions"><a class="btn btn-primary" href="<%= ctx %>/factures?action=new">+ Nouvelle facture</a></div><% } %>
<div class="card">
    <form class="filters" method="get" action="<%= ctx %>/factures">
        <label class="field grow"><span>Numéro ou client</span>
            <input type="text" name="q" value="<jsp:getProperty name="filtre" property="QHtml"/>" placeholder="Rechercher…"></label>
        <label class="field"><span>Statut de règlement</span>
            <select name="statut"><option value="">Tous</option>
            <% for (String s : Facture.STATUTS) { %><option value="<%= s %>" <%= s.equals(filtre.getStatut()) ? "selected" : "" %>><%= Fmt.statutLabel(s) %></option><% } %>
            </select></label>
        <div class="btns"><button class="btn btn-primary" type="submit">Filtrer</button>
            <a class="btn btn-outline" href="<%= ctx %>/factures">Réinitialiser</a></div>
    </form>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>Numéro</th><th>Date</th><th>Client</th><th>Statut</th><th class="num">Total TTC</th><th class="num">Réglé</th><th class="num">Reste à payer</th><th></th></tr></thead>
        <tbody>
        <% if (factures.isEmpty()) { %><tr><td colspan="8" class="empty">Aucune facture trouvée.</td></tr><% } %>
        <% for (Facture f : factures) { %>
        <tr><td><a class="link-strong" href="<%= ctx %>/factures?action=view&amp;id=<%= f.getId() %>"><%= Fmt.esc(f.getNumero()) %></a></td>
            <td><%= Fmt.date(f.getDateFacture()) %></td><td><%= Fmt.esc(f.getClientNom()) %></td><td><%= Fmt.badge(f.getStatut()) %></td>
            <td class="num"><%= Fmt.money(f.getMontantTtc()) %></td><td class="num"><%= Fmt.money(f.getMontantRegle()) %></td>
            <td class="num"><%= Fmt.money(Facture.ANNULEE.equals(f.getStatut()) ? Montant.ZERO : f.getResteAPayer()) %></td>
            <td class="actions"><a class="btn btn-outline btn-sm" href="<%= ctx %>/factures?action=view&amp;id=<%= f.getId() %>">Détail</a></td></tr>
        <% } %>
        </tbody></table></div>
</div>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
