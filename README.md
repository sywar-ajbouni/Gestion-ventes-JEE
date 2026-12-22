# Gestion des ventes — Projet de fin de semestre « Développement JEE »

Application web de suivi commercial : **clients → produits → commandes → bons de livraison → factures → règlements**.

Technologies : Java 17, Jakarta EE (Servlets, JSP, JavaBeans), JDBC, Microsoft SQL Server, HTML/CSS, Apache Tomcat 11.
Aucun framework (pas de Spring, Hibernate ni JPA), conformément à l'énoncé.

## 1. Installer SQL Server et créer la base

1. Installer **SQL Server** (édition *Express* ou *Developer*) et **SQL Server Management Studio (SSMS)** ou Azure Data Studio.
   Pendant l'installation, choisir le **mode d'authentification mixte** et définir le mot de passe de `sa`.
2. Activer **TCP/IP** : *SQL Server Configuration Manager* → *SQL Server Network Configuration* → *Protocols for …* → **TCP/IP = Enabled**
   → *Propriétés → IP Addresses → IPAll* : **TCP Port = 1433** (vider « TCP Dynamic Ports »). Redémarrer le service SQL Server.
3. Dans SSMS (connecté en administrateur), exécuter dans l'ordre :
   - `database/01_schema.sql` : crée la base `gestion_ventes`, les tables, les contraintes et les 4 comptes de démarrage ;
   - `database/02_login_applicatif.sql` : crée le login SQL `ventes_app` utilisé par l'application ;
   - `database/03_extensions.sql` : crée les tables `NOTE` et `JOURNAL` (obligatoire).

   Si `01_schema.sql` est relancé, relancer ensuite `03_extensions.sql`.

## 2. Configurer la connexion

Les paramètres sont dans `src/main/resources/db.properties` :

```
db.url=jdbc:sqlserver://localhost:1433;databaseName=gestion_ventes;encrypt=true;trustServerCertificate=true
db.user=ventes_app
db.password=Ventes@2026
```

- Instance nommée (ex. `SQLEXPRESS`) : `jdbc:sqlserver://localhost\\SQLEXPRESS;databaseName=gestion_ventes;encrypt=true;trustServerCertificate=true`
- Pour utiliser `sa`, remplacer `db.user` / `db.password`.

## 3. Lancer l'application

**Option A — WAR prêt à l'emploi (le plus simple)**
1. Copier `gestion-ventes.war` dans le dossier `webapps` de Tomcat 11, puis démarrer Tomcat.
2. Pour modifier la connexion sans recompiler : éditer `webapps/gestion-ventes/WEB-INF/classes/db.properties` (après décompression par Tomcat), puis redémarrer Tomcat.
3. Ouvrir <http://localhost:8080/gestion-ventes/>

**Option B — NetBeans (projet Maven)**
1. *Fichier → Ouvrir un projet* → dossier de ce projet (il contient `pom.xml`).
2. Vérifier que le serveur Tomcat 11 est enregistré (*Services → Servers*), puis *Propriétés du projet → Run → Server*.
3. *Clean and Build*, puis *Run*. Le pilote JDBC SQL Server est téléchargé par Maven.
   (Sans Maven : le jar `lib/mssql-jdbc-12.8.1.jre11.jar` peut être ajouté manuellement à `WEB-INF/lib`.)

> Tomcat 11 utilise l'espace de noms `jakarta.*` (et non `javax.*`) : le code est déjà écrit pour cela.

## 4. Comptes de démarrage

| Profil | Email | Mot de passe |
|---|---|---|
| Administrateur | admin@ventes.tn | Admin@2026 |
| Commercial | commercial@ventes.tn | Commercial@2026 |
| Gestionnaire / magasinier | magasinier@ventes.tn | Magasin@2026 |
| Comptable | comptable@ventes.tn | Compta@2026 |

Les mots de passe sont stockés hachés (PBKDF2). L'administrateur peut créer des comptes et attribuer **plusieurs rôles** à une même personne.

## 5. Droits d'accès

| Fonction | Admin | Commercial | Magasinier | Comptable |
|---|:-:|:-:|:-:|:-:|
| Utilisateurs et rôles | ✔ gérer | | | |
| Clients | consulter | ✔ gérer | consulter | consulter |
| Produits et stock | consulter | ✔ gérer | ✔ gérer | consulter |
| Commandes | consulter | ✔ gérer | consulter | consulter |
| Bons de livraison | consulter | consulter | ✔ gérer | consulter |
| Factures | consulter | consulter | — | ✔ gérer |
| Règlements | consulter | — | — | ✔ gérer |

Le contrôle est centralisé dans `filter/AuthFilter` et `util/AccessPolicy` ; une fonction non autorisée renvoie la page « Accès refusé ».

## 6. Structure du projet

```
src/main/java/tn/isg/ventes/
  model/     JavaBeans : Utilisateur, Client, Produit, Commande, LigneCommande, BonLivraison, LigneBL, Facture, LigneFacture, Reglement
  dao/       Accès aux données JDBC (DriverManager, PreparedStatement, ResultSet, transactions)
  servlet/   Contrôleurs (HttpServlet, doGet/doPost, RequestDispatcher.forward, HttpSession)
  filter/    AuthFilter : authentification, droits par profil, jeton anti-CSRF
  util/      Db (connexion/transactions), Fmt, Montant, Numero, PasswordUtil, AccessPolicy
src/main/webapp/WEB-INF/jsp/   Pages JSP (présentation uniquement : aucun SQL, aucune logique métier)
src/main/webapp/WEB-INF/web.xml  Configuration (accueil, session, pages d'erreur)
database/  Scripts SQL Server
docs/      Conception (MCD, dictionnaire des données), plan et résultats des tests, déclaration d'usage de l'IA
test/      Captures d'écran des scénarios de test
```

## 7. Scénarios de test obligatoires (§ 9 de l'énoncé)

1. **Commercial** : créer un client (menu Clients) et plusieurs produits (Produits) → ils apparaissent dans les listes.
2. **Commercial** : Commandes → *Nouvelle commande* avec au moins 2 produits → les totaux HT / TVA / TTC se calculent.
3. *Enregistrer et valider*, puis **Magasinier** : Bons de livraison → *Nouveau* → choisir la commande → livrer une partie des quantités (BL partiel). Le statut passe à « Partiellement livrée » et le stock diminue.
4. Créer un 2ᵉ BL pour le solde ; tenter de dépasser la quantité restante → refus avec message. La commande passe à « Livrée ».
5. **Comptable** : Factures → *Nouvelle facture* → cocher les BL → les quantités livrées sont facturées. Une 2ᵉ tentative sur les mêmes BL est refusée (déjà facturés).
6. **Comptable** : Règlements → règlement partiel → le reste à payer est mis à jour, statut « Partiellement réglée ».
7. Règlement du solde → statut « Réglée ».
8. Opérations interdites : règlement supérieur au solde ou nul, quantité négative, livraison excessive (refusés avec message) ; accès à une fonction sans droit (ex. magasinier sur `/factures`) → « Accès refusé ».

Pour vérifier la cohérence côté base : `SELECT * FROM COMMANDE; SELECT * FROM LIGNE_BL; SELECT * FROM FACTURE; SELECT * FROM REGLEMENT;`

## 8. Dépannage

| Message | Cause probable |
|---|---|
| *The TCP/IP connection to the host localhost, port 1433 has failed* | SQL Server arrêté, TCP/IP désactivé ou mauvais port (étape 1.2) |
| *Login failed for user 'ventes_app'* | Script `02_login_applicatif.sql` non exécuté, ou mode d'authentification mixte non activé |
| *Cannot open database "gestion_ventes"* | Script `01_schema.sql` non exécuté |
| *PKIX path building failed / SSL* | Conserver `trustServerCertificate=true` dans `db.url` |
| Page blanche / 404 sur `/gestion-ventes` | Le WAR n'est pas déployé : consulter `logs/catalina.out` |
| Erreur `javax.servlet` | Tomcat 9 ou antérieur : ce projet requiert Tomcat 10+ (testé pour Tomcat 11) |
