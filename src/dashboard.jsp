<% String pageTitle = "Tableau de bord"; String active = "dashboard"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<jsp:useBean id="stats" class="tn.isg.ventes.model.Statistiques" scope="request"/>
<% boolean voirFactures = AccessPolicy.canRead(user, "factures");
   boolean voirReglements = AccessPolicy.canRead(user, "reglements"); %>
<div class="kpis">
    <div class="kpi">
        <div class="label">Commandes</div>
        <div class="value"><jsp:getProperty name="stats" property="nbCommandes"/></div>
        <div class="sub">hors commandes annulées</div>
    </div>
    <div class="kpi navy">
        <div class="label">Montant des ventes (TTC)</div>
        <div class="value"><%= Fmt.money(stats.getMontantVentes()) %> <small>TND</small></div>
        <div class="sub">commandes validées, en livraison ou livrées</div>
    </div>
    <% if (voirFactures) { %>
    <div class="kpi amber">
        <div class="label">Factures non réglées</div>
        <div class="value"><jsp:getProperty name="stats" property="nbFacturesNonReglees"/></div>
        <div class="sub">reste à payer : <%= Fmt.money(stats.getResteAPayer()) %> TND</div>
    </div>
    <% } %>
    <% if (voirReglements) { %>
    <div class="kpi green">
        <div class="label">Règlements enregistrés</div>
        <div class="value"><jsp:getProperty name="stats" property="nbReglements"/></div>
        <div class="sub">total encaissé : <%= Fmt.money(stats.getMontantReglements()) %> TND</div>
    </div>
    <% } %>
</div>

<div class="<%= voirFactures ? "grid-2" : "" %>">
    <div class="card">
        <div class="card-head"><h2>Dernières commandes</h2>
            <a class="btn btn-outline btn-sm" href="<%= ctx %>/commandes">Tout voir</a></div>
        <div class="table-wrap"><table class="table">
            <thead><tr><th>Numéro</th><th>Client</th><th>Statut</th><th class="num">Total TTC</th></tr></thead>
            <tbody>
            <% if (stats.getDernieresCommandes().isEmpty()) { %><tr><td colspan="4" class="empty">Aucune commande.</td></tr><% } %>
            <% for (Commande c : stats.getDernieresCommandes()) { %>
            <tr>
                <td><a class="link-strong" href="<%= ctx %>/commandes?action=view&amp;id=<%= c.getId() %>"><%= Fmt.esc(c.getNumero()) %></a></td>
                <td><%= Fmt.esc(c.getClientNom()) %></td>
                <td><%= Fmt.badge(c.getStatut()) %></td>
                <td class="num"><%= Fmt.money(c.getMontantTtc()) %></td>
            </tr>
            <% } %>
            </tbody></table></div>
    </div>
    <% if (voirFactures) { %>
    <div class="card">
        <div class="card-head"><h2>Factures à encaisser</h2>
            <% if (AccessPolicy.canRead(user, "factures")) { %><a class="btn btn-outline btn-sm" href="<%= ctx %>/factures">Tout voir</a><% } %></div>
        <div class="table-wrap"><table class="table">
            <thead><tr><th>Numéro</th><th>Client</th><th>Statut</th><th class="num">Reste à payer</th></tr></thead>
            <tbody>
            <% if (stats.getFacturesImpayees().isEmpty()) { %><tr><td colspan="4" class="empty">Aucune facture en attente de règlement.</td></tr><% } %>
            <% for (Facture f : stats.getFacturesImpayees()) { %>
            <tr>
                <td><% if (AccessPolicy.canRead(user, "factures")) { %><a class="link-strong" href="<%= ctx %>/factures?action=view&amp;id=<%= f.getId() %>"><%= Fmt.esc(f.getNumero()) %></a><% } else { %><%= Fmt.esc(f.getNumero()) %><% } %></td>
                <td><%= Fmt.esc(f.getClientNom()) %></td>
                <td><%= Fmt.badge(f.getStatut()) %></td>
                <td class="num"><%= Fmt.money(f.getResteAPayer()) %></td>
            </tr>
            <% } %>
            </tbody></table></div>
    </div>
    <% } %>
</div>


<% boolean voirJournal = AccessPolicy.canRead(user, "journal"); %>
<div class="<%= voirJournal ? "grid-2" : "" %>">
    <div class="card">
        <div class="card-head"><h2>Alerte stock bas</h2>
            <span class="badge <%= stats.getProduitsStockBas().isEmpty() ? "badge-success" : "badge-danger" %>">seuil : <%= stats.getSeuilStock() %> unités ou moins</span></div>
        <div class="table-wrap"><table class="table">
            <thead><tr><th>Référence</th><th>Désignation</th><th class="num">Stock</th><th>État</th></tr></thead>
            <tbody>
            <% if (stats.getProduitsStockBas().isEmpty()) { %><tr><td colspan="4" class="empty">Aucun produit en stock bas.</td></tr><% } %>
            <% for (Produit p : stats.getProduitsStockBas()) { %>
            <tr><td><a class="link-strong" href="<%= ctx %>/produits?q=<%= java.net.URLEncoder.encode(p.getReference(), java.nio.charset.StandardCharsets.UTF_8) %>"><%= Fmt.esc(p.getReference()) %></a></td>
                <td><%= Fmt.esc(p.getDesignation()) %></td>
                <td class="num"><strong><%= p.getQuantiteStock() %></strong></td>
                <td><% if (p.getQuantiteStock() <= 0) { %><span class="badge badge-danger">Rupture</span><% } else { %><span class="badge badge-warn">Stock bas</span><% } %></td></tr>
            <% } %>
            </tbody></table></div>
    </div>
    <% if (voirJournal) { %>
    <div class="card">
        <div class="card-head"><h2>Dernières activités</h2>
            <a class="btn btn-outline btn-sm" href="<%= ctx %>/journal">Journal complet</a></div>
        <div class="table-wrap"><table class="table">
            <thead><tr><th>Date</th><th>Utilisateur</th><th>Action</th><th>Objet</th></tr></thead>
            <tbody>
            <% if (stats.getDernieresActivites().isEmpty()) { %><tr><td colspan="4" class="empty">Aucune activité enregistrée.</td></tr><% } %>
            <% for (Activite a : stats.getDernieresActivites()) { %>
            <tr><td class="nowrap"><%= Fmt.dateHeure(a.getDateAction()) %></td>
                <td><%= Fmt.esc(a.getUtilisateurNom()) %></td>
                <td><%= Fmt.actionBadge(a.getAction()) %></td>
                <td><%= Fmt.objetHtml(ctx, user, a) %></td></tr>
            <% } %>
            </tbody></table></div>
    </div>
    <% } %>
</div>

<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
