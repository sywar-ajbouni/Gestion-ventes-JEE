<% String pageTitle = "Détail de la facture"; String active = "factures"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<jsp:useBean id="facture" class="tn.isg.ventes.model.Facture" scope="request"/>
<% boolean ecriture = AccessPolicy.canWrite(user, "factures");
   boolean annulee = Facture.ANNULEE.equals(facture.getStatut());
   boolean aRegler = AccessPolicy.canWrite(user, "reglements") && (Facture.NON_REGLEE.equals(facture.getStatut()) || Facture.PARTIELLEMENT_REGLEE.equals(facture.getStatut())); %>
<div class="page-actions">
    <a class="btn btn-outline" href="<%= ctx %>/factures">← Retour à la liste</a>
    <span class="spacer"></span>
    <button type="button" class="btn btn-outline" onclick="window.print()">Imprimer</button>
    <% if (aRegler) { %><a class="btn btn-primary" href="<%= ctx %>/reglements?action=new&amp;idFacture=<%= facture.getId() %>">Enregistrer un règlement</a><% } %>
    <% if (ecriture && !annulee && facture.getReglements().isEmpty()) { %>
    <form class="inline" method="post" action="<%= ctx %>/factures" data-confirm="Annuler cette facture ? Ses quantités redeviendront facturables.">
        <%= Fmt.csrf(session) %><input type="hidden" name="action" value="annuler"><input type="hidden" name="id" value="<%= facture.getId() %>">
        <button class="btn btn-danger" type="submit">Annuler la facture</button></form>
    <% } %>
</div>
<div class="card">
    <div class="card-head"><h2>Facture <%= Fmt.esc(facture.getNumero()) %></h2><%= Fmt.badge(facture.getStatut()) %></div>
    <div class="card-body"><div class="meta">
        <div class="item"><div class="k">Date</div><div class="v"><%= Fmt.date(facture.getDateFacture()) %></div></div>
        <div class="item"><div class="k">Client</div><div class="v"><a href="<%= ctx %>/clients?action=view&amp;id=<%= facture.getIdClient() %>"><%= Fmt.esc(facture.getClientNom()) %></a></div></div>
        <div class="item"><div class="k">Total TTC</div><div class="v"><%= Fmt.money(facture.getMontantTtc()) %> TND</div></div>
        <div class="item"><div class="k">Déjà réglé</div><div class="v"><%= Fmt.money(facture.getMontantRegle()) %> TND</div></div>
        <div class="item"><div class="k">Reste à payer</div><div class="v"><%= Fmt.money(annulee ? Montant.ZERO : facture.getResteAPayer()) %> TND</div></div>
    </div></div>
</div>
<div class="card">
    <div class="card-head"><h2>Lignes facturées</h2></div>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>BL</th><th>Référence</th><th>Désignation</th><th class="num">Qté facturée</th><th class="num">Prix HT</th><th class="num">TVA</th><th class="num">Total HT</th><th class="num">Total TTC</th></tr></thead>
        <tbody>
        <% for (LigneFacture l : facture.getLignes()) { %>
        <tr><td><a href="<%= ctx %>/livraisons?action=view&amp;id=<%= l.getIdBl() %>"><%= Fmt.esc(l.getNumeroBl()) %></a></td>
            <td><%= Fmt.esc(l.getReference()) %></td><td><%= Fmt.esc(l.getDesignation()) %></td>
            <td class="num"><%= l.getQuantiteFacturee() %></td><td class="num"><%= Fmt.money(l.getPrixUnitaireHt()) %></td>
            <td class="num"><%= l.getTauxTva().stripTrailingZeros().toPlainString() %> %</td>
            <td class="num"><%= Fmt.money(l.getMontantHt()) %></td><td class="num"><%= Fmt.money(l.getMontantTtc()) %></td></tr>
        <% } %>
        </tbody></table></div>
    <div class="totals-wrap"><div class="totals">
        <div class="row"><span>Total HT</span><span><%= Fmt.money(facture.getMontantHt()) %> TND</span></div>
        <div class="row"><span>TVA</span><span><%= Fmt.money(facture.getMontantTva()) %> TND</span></div>
        <div class="row total"><span>Total TTC</span><span><%= Fmt.money(facture.getMontantTtc()) %> TND</span></div>
    </div></div>
</div>
<% if (AccessPolicy.canRead(user, "reglements")) { %>
<div class="card">
    <div class="card-head"><h2>Règlements</h2></div>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>Date</th><th>Mode</th><th>Référence</th><th class="num">Montant</th></tr></thead>
        <tbody>
        <% if (facture.getReglements().isEmpty()) { %><tr><td colspan="4" class="empty">Aucun règlement enregistré.</td></tr><% } %>
        <% for (Reglement r : facture.getReglements()) { %>
        <tr><td><%= Fmt.date(r.getDateReglement()) %></td><td><%= Fmt.mode(r.getModeReglement()) %></td>
            <td><%= Fmt.esc(r.getReference()) %></td><td class="num"><%= Fmt.money(r.getMontant()) %></td></tr>
        <% } %>
        </tbody></table></div>
</div>
<% } %>
<% String noteType = "FACTURE"; int noteDoc = facture.getId(); %>
<%@ include file="/WEB-INF/jsp/layout/notes.jspf" %>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
