<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" isErrorPage="true" import="tn.isg.ventes.util.Fmt" %>
<%
    String ctx = request.getContextPath();
    Throwable cause = (Throwable) request.getAttribute("jakarta.servlet.error.exception");
    if (cause == null) { cause = exception; }
    Throwable root = cause;
    while (root != null && root.getCause() != null) { root = root.getCause(); }
    response.setStatus(500);
%>
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Erreur · Gestion des ventes</title>
    <link rel="stylesheet" href="<%= ctx %>/css/style.css?v=4">
</head>
<body class="login-body">
<div class="error-card">
    <div class="error-code">500</div>
    <h1>Une erreur est survenue</h1>
    <p class="muted">Le traitement a échoué. Si le problème persiste, vérifiez que SQL Server est démarré et que les paramètres de <code>db.properties</code> sont corrects.</p>
    <% if (root != null) { %><pre class="error-detail"><%= Fmt.esc(root.getClass().getSimpleName() + " : " + root.getMessage()) %></pre><% } %>
    <a class="btn btn-primary" href="<%= ctx %>/dashboard">Retour au tableau de bord</a>
</div>
</body>
</html>
