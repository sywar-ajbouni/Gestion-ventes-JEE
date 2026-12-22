<% String pageTitle = "Nouveau bon de livraison"; String active = "livraisons"; %>
<%@ include file="/WEB-INF/jsp/layout/header.jspf" %>
<% Commande commande = (Commande) request.getAttribute("commande");
   List<Commande> aPreparer = (List<Commande>) request.getAttribute("aPreparer"); %>
<% if (commande == null) { %>
<div class="card">
    <div class="card-head"><h2>Commandes à préparer</h2><span class="muted">Choisissez la commande à livrer</span></div>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>Numéro</th><th>Date</th><th>Client</th><th>Statut</th><th class="num">Total TTC</th><th></th></tr></thead>
        <tbody>
        <% if (aPreparer.isEmpty()) { %><tr><td colspan="6" class="empty">Aucune commande à préparer : seules les commandes validées ou partiellement livrées peuvent être livrées.</td></tr><% } %>
        <% for (Commande c : aPreparer) { %>
        <tr><td><a class="link-strong" href="<%= ctx %>/commandes?action=view&amp;id=<%= c.getId() %>"><%= Fmt.esc(c.getNumero()) %></a></td>
            <td><%= Fmt.date(c.getDateCommande()) %></td><td><%= Fmt.esc(c.getClientNom()) %></td><td><%= Fmt.badge(c.getStatut()) %></td>
            <td class="num"><%= Fmt.money(c.getMontantTtc()) %></td>
            <td class="actions"><a class="btn btn-primary btn-sm" href="<%= ctx %>/livraisons?action=new&amp;idCommande=<%= c.getId() %>">Préparer la livraison</a></td></tr>
        <% } %>
        </tbody></table></div>
</div>
<% } else { %>
<form method="post" action="<%= ctx %>/livraisons">
<%= Fmt.csrf(session) %>
<input type="hidden" name="action" value="save">
<input type="hidden" name="idCommande" value="<%= commande.getId() %>">
<div class="card">
    <div class="card-head"><h2>Commande <%= Fmt.esc(commande.getNumero()) %></h2><%= Fmt.badge(commande.getStatut()) %></div>
    <div class="card-body"><div class="meta">
        <div class="item"><div class="k">Client</div><div class="v"><%= Fmt.esc(commande.getClientNom()) %></div></div>
        <div class="item"><div class="k">Date de la commande</div><div class="v"><%= Fmt.date(commande.getDateCommande()) %></div></div>
        <div class="item"><div class="k">Date du bon de livraison</div><div class="v"><%= Fmt.date(LocalDate.now()) %></div></div>
    </div></div>
</div>
<div class="card">
    <div class="card-head"><h2>Quantités à livrer</h2><span class="muted">Une livraison partielle est possible : laissez 0 pour ne pas livrer une ligne.</span></div>
    <div class="table-wrap"><table class="table">
        <thead><tr><th>Référence</th><th>Désignation</th><th class="num">Commandé</th><th class="num">Déjà livré</th><th class="num">Reste à livrer</th><th class="num">Quantité à livrer</th></tr></thead>
        <tbody>
        <% for (LigneCommande l : commande.getLignes()) { %>
        <tr><td><%= Fmt.esc(l.getReference()) %></td><td><%= Fmt.esc(l.getDesignation()) %></td>
            <td class="num"><%= l.getQuantite() %></td><td class="num"><%= l.getQuantiteLivree() %></td><td class="num"><strong><%= l.getResteALivrer() %></strong></td>
            <td class="num"><% if (l.getResteALivrer() > 0) { %><input class="qty-input" type="number" name="qte_<%= l.getId() %>" min="0" max="<%= l.getResteALivrer() %>" step="1" value="<%= l.getResteALivrer() %>"><% } else { %><span class="muted">Soldée</span><% } %></td></tr>
        <% } %>
        </tbody></table></div>
    <div class="card-foot">
        <button class="btn btn-primary" type="submit">Établir le bon de livraison</button>
        <a class="btn btn-outline" href="<%= ctx %>/commandes?action=view&amp;id=<%= commande.getId() %>">Annuler</a>
    </div>
</div>
</form>
<% } %>
<%@ include file="/WEB-INF/jsp/layout/footer.jspf" %>
