<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" import="tn.isg.ventes.util.Fmt" %>
<% String ctx = request.getContextPath(); String err = (String) request.getAttribute("error"); String email = (String) request.getAttribute("email"); %>
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Connexion · Gestion des ventes</title>
    <link rel="icon" type="image/png" href="<%= ctx %>/css/img/logo.png">
    <link rel="stylesheet" href="<%= ctx %>/css/style.css?v=4">
</head>
<body class="login-body">
<div class="login-shell">

    <!-- Panneau gauche : formulaire de connexion -->
    <section class="login-panel">
        <div class="login-brand">
            <img src="<%= ctx %>/css/img/logo.png" alt="Logo GV">
            <span>Gestion<br>des ventes</span>
        </div>

        <div class="login-form-wrap">
            <div class="login-avatar">
                <svg width="36" height="36" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="8" r="4"/><path d="M4 21c0-4.4 3.6-7 8-7s8 2.6 8 7"/></svg>
            </div>
            <h1 class="login-title">Connexion</h1>
            <p class="login-sub">Identifiez-vous pour accéder à l'application.</p>

            <% if (err != null) { %><div class="alert alert-danger"><%= Fmt.esc(err) %></div><% } %>

            <form method="post" action="<%= ctx %>/login" autocomplete="on">
                <div class="pill-field">
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="8" r="4"/><path d="M4 21c0-4.4 3.6-7 8-7s8 2.6 8 7"/></svg>
                    <input type="email" name="email" placeholder="Adresse email" value="<%= Fmt.esc(email) %>" required autofocus>
                </div>
                <div class="pill-field">
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="11" width="16" height="10" rx="2"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/></svg>
                    <input type="password" name="motDePasse" placeholder="Mot de passe" required>
                </div>
                <button type="submit" class="btn-pill">SE CONNECTER</button>
            </form>
        </div>

        <div class="login-dots"><i></i><i></i><i></i></div>
    </section>

    <!-- Panneau droit : image d'accueil (css/img/login-bg.jpg) -->
    <section class="login-art" aria-hidden="true"></section>

</div>
</body>
</html>
