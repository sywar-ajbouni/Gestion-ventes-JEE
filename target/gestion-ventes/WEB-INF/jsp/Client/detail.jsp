<% String pageTitle = "Fiche client"; String active = "clients"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<jsp:useBean id="client" class="tn.isg.ventes.model.Client" scope="request"/>
<% List<Commande> commandes = (List<Commande>) request.getAttribute("commandes");
   List<Facture> factures = (List<Facture>) request.getAttribute("factures"); %>
<div class="page-actions">
    <a class="btn btn-outline" href="<%= ctx %>/clients">← Retour à la liste</a>
    <% if (AccessPolicy.canWrite(user, "clients")) { %><a class="btn btn-outline" href="<%= ctx %>/clients?action=edit&amp;id=<%= client.getId() %>">Modifier</a><% } %>
</div>
<div class="card">
    <div class="card-head"><h2><%= Fmt.esc(client.getRaisonSociale()) %></h2><%= Fmt.actifBadge(client.isActif()) %></div>
    <div class="card-body"><div class="meta">
        <div class="item"><div class="k">Adresse</div><div class="v"><%= Fmt.esc(client.getAdresse()) %>&nbsp;</div></div>
        <div class="item"><div class="k">Téléphone</div><div class="v"><%= Fmt.esc(client.getTelephone()) %>&nbsp;</div></div>
        <div class="item"><div class="k">Email</div><div class="v"><%= Fmt.esc(client.getEmail()) %>&nbsp;</div></div>
        <div class="item"><div class="k">Identifiant fiscal</div><div class="v"><%= Fmt.esc(client.getIdentifiantFiscal()) %>&nbsp;</div></div>
    </div></div>
</div>
<div class="card">
    <div class="card-head"><h2>Historique des commandes</h2></div>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>Numéro</th><th>Date</th><th>Statut</th><th class="num">Total HT</th><th class="num">Total TTC</th></tr></thead>
        <tbody>
        <% if (commandes.isEmpty()) { %><tr><td colspan="5" class="empty">Aucune commande pour ce client.</td></tr><% } %>
        <% for (Commande c : commandes) { %>
        <tr><td><a class="link-strong" href="<%= ctx %>/commandes?action=view&amp;id=<%= c.getId() %>"><%= Fmt.esc(c.getNumero()) %></a></td>
            <td><%= Fmt.date(c.getDateCommande()) %></td><td><%= Fmt.badge(c.getStatut()) %></td>
            <td class="num"><%= Fmt.money(c.getMontantHt()) %></td><td class="num"><%= Fmt.money(c.getMontantTtc()) %></td></tr>
        <% } %>
        </tbody></table></div>
</div>
<% if (AccessPolicy.canRead(user, "factures")) { %>
<div class="card">
    <div class="card-head"><h2>Historique des factures</h2></div>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>Numéro</th><th>Date</th><th>Statut</th><th class="num">Total TTC</th><th class="num">Réglé</th><th class="num">Reste à payer</th></tr></thead>
        <tbody>
        <% if (factures.isEmpty()) { %><tr><td colspan="6" class="empty">Aucune facture pour ce client.</td></tr><% } %>
        <% for (Facture f : factures) { %>
        <tr><td><a class="link-strong" href="<%= ctx %>/factures?action=view&amp;id=<%= f.getId() %>"><%= Fmt.esc(f.getNumero()) %></a></td>
            <td><%= Fmt.date(f.getDateFacture()) %></td><td><%= Fmt.badge(f.getStatut()) %></td>
            <td class="num"><%= Fmt.money(f.getMontantTtc()) %></td><td class="num"><%= Fmt.money(f.getMontantRegle()) %></td>
            <td class="num"><%= Fmt.money(f.getResteAPayer()) %></td></tr>
        <% } %>
        </tbody></table></div>
</div>
<% } %>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
