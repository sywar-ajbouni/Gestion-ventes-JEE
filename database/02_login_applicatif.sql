/* ============================================================================
   Login SQL utilise par l'application (db.properties : db.user / db.password).
   Prerequis : SQL Server en "mode d'authentification mixte" (SQL Server + Windows).
   A executer apres 01_schema.sql, avec un compte administrateur (sa ou Windows).
   ============================================================================ */
USE master;
GO
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'ventes_app')
    CREATE LOGIN ventes_app WITH PASSWORD = N'Ventes@2026', CHECK_POLICY = OFF;
GO
USE gestion_ventes;
GO
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'ventes_app')
    CREATE USER ventes_app FOR LOGIN ventes_app;
GO
ALTER ROLE db_owner ADD MEMBER ventes_app;
GO
