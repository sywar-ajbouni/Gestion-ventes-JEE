<% String pageTitle = "Détail de la commande"; String active = "commandes"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<jsp:useBean id="commande" class="tn.isg.ventes.model.Commande" scope="request"/>
<%
    List<BonLivraison> bons = (List<BonLivraison>) request.getAttribute("bons");
    List<Facture> factures = (List<Facture>) request.getAttribute("factures");
    List<Reglement> reglements = (List<Reglement>) request.getAttribute("reglements");
    boolean ecriture = AccessPolicy.canWrite(user, "commandes");
    boolean peutLivrer = AccessPolicy.canWrite(user, "livraisons")
            && (Commande.VALIDEE.equals(commande.getStatut()) || Commande.PARTIELLEMENT_LIVREE.equals(commande.getStatut()));
    int totQte = 0, totLiv = 0, totFac = 0;
    for (LigneCommande l : commande.getLignes()) { totQte += l.getQuantite(); totLiv += l.getQuantiteLivree(); totFac += l.getQuantiteFacturee(); }
%>
<div class="page-actions">
    <a class="btn btn-outline" href="<%= ctx %>/commandes">← Retour à la liste</a>
    <span class="spacer"></span>
    <button type="button" class="btn btn-outline" onclick="window.print()">Imprimer</button>
    <% if (ecriture && commande.isModifiable()) { %>
        <a class="btn btn-outline" href="<%= ctx %>/commandes?action=edit&amp;id=<%= commande.getId() %>">Modifier</a>
        <form class="inline" method="post" action="<%= ctx %>/commandes" data-confirm="Valider cette commande ?">
            <%= Fmt.csrf(session) %><input type="hidden" name="action" value="valider"><input type="hidden" name="id" value="<%= commande.getId() %>">
            <button class="btn btn-success" type="submit">Valider la commande</button></form>
    <% } %>
    <% if (ecriture && (Commande.BROUILLON.equals(commande.getStatut()) || Commande.VALIDEE.equals(commande.getStatut()))) { %>
        <form class="inline" method="post" action="<%= ctx %>/commandes" data-confirm="Annuler cette commande ?">
            <%= Fmt.csrf(session) %><input type="hidden" name="action" value="annuler"><input type="hidden" name="id" value="<%= commande.getId() %>">
            <button class="btn btn-danger" type="submit">Annuler la commande</button></form>
    <% } %>
    <% if (peutLivrer) { %><a class="btn btn-primary" href="<%= ctx %>/livraisons?action=new&amp;idCommande=<%= commande.getId() %>">Établir un bon de livraison</a><% } %>
</div>

<div class="card">
    <div class="card-head"><h2>Commande <%= Fmt.esc(commande.getNumero()) %></h2><%= Fmt.badge(commande.getStatut()) %></div>
    <div class="card-body"><div class="meta">
        <div class="item"><div class="k">Client</div><div class="v"><a href="<%= ctx %>/clients?action=view&amp;id=<%= commande.getIdClient() %>"><%= Fmt.esc(commande.getClientNom()) %></a></div></div>
        <div class="item"><div class="k">Date</div><div class="v"><%= Fmt.date(commande.getDateCommande()) %></div></div>
        <div class="item"><div class="k">Créée par</div><div class="v"><%= Fmt.esc(commande.getUtilisateurNom()) %>&nbsp;</div></div>
        <div class="item"><div class="k">Reste à livrer</div><div class="v"><%= totQte - totLiv %> unité(s)</div></div>
        <div class="item"><div class="k">Reste à facturer</div><div class="v"><%= totLiv - totFac %> unité(s)</div></div>
    </div></div>
</div>

<div class="card">
    <div class="card-head"><h2>Lignes et avancement</h2></div>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>Référence</th><th>Désignation</th><th class="num">Qté commandée</th><th class="num">Prix HT</th><th class="num">TVA</th><th class="num">Total HT</th>
            <th class="num">Livré</th><th class="num">Reste à livrer</th><th class="num">Facturé</th><th class="num">Reste à facturer</th></tr></thead>
        <tbody>
        <% if (commande.getLignes().isEmpty()) { %><tr><td colspan="10" class="empty">Cette commande ne contient aucune ligne.</td></tr><% } %>
        <% for (LigneCommande l : commande.getLignes()) { %>
        <tr><td><%= Fmt.esc(l.getReference()) %></td><td><%= Fmt.esc(l.getDesignation()) %></td>
            <td class="num"><%= l.getQuantite() %></td><td class="num"><%= Fmt.money(l.getPrixUnitaireHt()) %></td>
            <td class="num"><%= l.getTauxTva().stripTrailingZeros().toPlainString() %> %</td><td class="num"><%= Fmt.money(l.getMontantHt()) %></td>
            <td class="num"><%= l.getQuantiteLivree() %></td><td class="num"><%= l.getResteALivrer() %></td>
            <td class="num"><%= l.getQuantiteFacturee() %></td><td class="num"><%= l.getResteAFacturer() %></td></tr>
        <% } %>
        </tbody></table></div>
    <div class="totals-wrap"><div class="totals">
        <div class="row"><span>Total HT</span><span><%= Fmt.money(commande.getMontantHt()) %> TND</span></div>
        <div class="row"><span>TVA</span><span><%= Fmt.money(commande.getMontantTva()) %> TND</span></div>
        <div class="row total"><span>Total TTC</span><span><%= Fmt.money(commande.getMontantTtc()) %> TND</span></div>
    </div></div>
</div>

<div class="card">
    <div class="card-head"><h2>Bons de livraison</h2></div>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>Numéro</th><th>Date</th><th>Statut</th><th class="num">Quantité livrée</th></tr></thead>
        <tbody>
        <% if (bons.isEmpty()) { %><tr><td colspan="4" class="empty">Aucun bon de livraison.</td></tr><% } %>
        <% for (BonLivraison b : bons) { %>
        <tr><td><a class="link-strong" href="<%= ctx %>/livraisons?action=view&amp;id=<%= b.getId() %>"><%= Fmt.esc(b.getNumero()) %></a></td>
            <td><%= Fmt.date(b.getDateBl()) %></td><td><%= Fmt.badge(b.getStatut()) %></td><td class="num"><%= b.getQuantiteTotale() %></td></tr>
        <% } %>
        </tbody></table></div>
</div>

<% if (AccessPolicy.canRead(user, "factures")) { %>
<div class="card">
    <div class="card-head"><h2>Factures liées</h2></div>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>Numéro</th><th>Date</th><th>Statut</th><th class="num">Total TTC</th><th class="num">Réglé</th><th class="num">Reste à payer</th></tr></thead>
        <tbody>
        <% if (factures.isEmpty()) { %><tr><td colspan="6" class="empty">Aucune facture.</td></tr><% } %>
        <% for (Facture f : factures) { %>
        <tr><td><a class="link-strong" href="<%= ctx %>/factures?action=view&amp;id=<%= f.getId() %>"><%= Fmt.esc(f.getNumero()) %></a></td>
            <td><%= Fmt.date(f.getDateFacture()) %></td><td><%= Fmt.badge(f.getStatut()) %></td>
            <td class="num"><%= Fmt.money(f.getMontantTtc()) %></td><td class="num"><%= Fmt.money(f.getMontantRegle()) %></td>
            <td class="num"><%= Fmt.money(f.getResteAPayer()) %></td></tr>
        <% } %>
        </tbody></table></div>
</div>
<% if (AccessPolicy.canRead(user, "reglements")) { %>
<div class="card">
    <div class="card-head"><h2>Règlements</h2></div>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>Date</th><th>Facture</th><th>Mode</th><th>Référence</th><th class="num">Montant</th></tr></thead>
        <tbody>
        <% if (reglements.isEmpty()) { %><tr><td colspan="5" class="empty">Aucun règlement.</td></tr><% } %>
        <% for (Reglement r : reglements) { %>
        <tr><td><%= Fmt.date(r.getDateReglement()) %></td><td><%= Fmt.esc(r.getNumeroFacture()) %></td>
            <td><%= Fmt.mode(r.getModeReglement()) %></td><td><%= Fmt.esc(r.getReference()) %></td><td class="num"><%= Fmt.money(r.getMontant()) %></td></tr>
        <% } %>
        </tbody></table></div>
</div>
<% } %>
<% } %>
<% String noteType = "COMMANDE"; int noteDoc = commande.getId(); %>
<%@ include file="/WEB-INF/jsp/layout/notes.jspf" %>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
