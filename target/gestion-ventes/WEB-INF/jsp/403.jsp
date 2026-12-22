<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" isErrorPage="true" %>
<% String ctx = request.getContextPath(); %>
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Accès refusé · Gestion des ventes</title>
    <link rel="stylesheet" href="<%= ctx %>/css/style.css?v=4">
</head>
<body class="login-body">
<div class="error-card">
    <div class="error-code">403</div>
    <h1>Accès refusé</h1>
    <p class="muted">Vous n'avez pas les droits nécessaires pour accéder à cette fonctionnalité.</p>
    <a class="btn btn-primary" href="<%= ctx %>/dashboard">Retour au tableau de bord</a>
</div>
</body>
</html>
