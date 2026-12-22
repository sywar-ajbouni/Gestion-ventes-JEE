/* ============================================================================
   Projet JEE - Gestion des ventes
   Script de creation de la base de donnees (Microsoft SQL Server)
   A executer avec SSMS, Azure Data Studio ou sqlcmd (le mot-cle GO separe les lots).
   ATTENTION : le script supprime et recree les tables (donnees existantes perdues).
   ============================================================================ */

IF DB_ID(N'gestion_ventes') IS NULL
    CREATE DATABASE gestion_ventes;
GO

USE gestion_ventes;
GO

/* ---------- Suppression des tables (ordre inverse des dependances) ---------- */
DROP TABLE IF EXISTS NOTE;       -- creees par 03_extensions.sql (a relancer ensuite)
DROP TABLE IF EXISTS JOURNAL;
DROP TABLE IF EXISTS REGLEMENT;
DROP TABLE IF EXISTS LIGNE_FACTURE;
DROP TABLE IF EXISTS FACTURE;
DROP TABLE IF EXISTS LIGNE_BL;
DROP TABLE IF EXISTS BON_LIVRAISON;
DROP TABLE IF EXISTS LIGNE_COMMANDE;
DROP TABLE IF EXISTS COMMANDE;
DROP TABLE IF EXISTS PRODUIT;
DROP TABLE IF EXISTS CLIENT;
DROP TABLE IF EXISTS UTILISATEUR;
GO

/* ---------- UTILISATEUR ---------- */
CREATE TABLE UTILISATEUR (
    id_utilisateur  INT IDENTITY(1,1) NOT NULL,
    nom             NVARCHAR(80)  NOT NULL,
    prenom          NVARCHAR(80)  NOT NULL,
    email           VARCHAR(150)  NOT NULL,
    mot_de_passe    VARCHAR(255)  NOT NULL,          -- PBKDF2-SHA256 (sel:hash en Base64)
    role            VARCHAR(100)  NOT NULL,          -- ADMIN, COMMERCIAL, MAGASINIER, COMPTABLE (plusieurs possibles, separes par des virgules)
    actif           BIT           NOT NULL CONSTRAINT DF_UTILISATEUR_actif DEFAULT 1,
    CONSTRAINT PK_UTILISATEUR PRIMARY KEY (id_utilisateur),
    CONSTRAINT UQ_UTILISATEUR_email UNIQUE (email)
);
GO

/* ---------- CLIENT ---------- */
CREATE TABLE CLIENT (
    id_client           INT IDENTITY(1,1) NOT NULL,
    raison_sociale      NVARCHAR(150) NOT NULL,
    adresse             NVARCHAR(255) NULL,
    telephone           VARCHAR(30)   NULL,
    email               VARCHAR(150)  NULL,
    identifiant_fiscal  VARCHAR(40)   NULL,
    actif               BIT           NOT NULL CONSTRAINT DF_CLIENT_actif DEFAULT 1,
    CONSTRAINT PK_CLIENT PRIMARY KEY (id_client)
);
GO

/* ---------- PRODUIT ---------- */
CREATE TABLE PRODUIT (
    id_produit      INT IDENTITY(1,1) NOT NULL,
    reference       VARCHAR(40)   NOT NULL,
    designation     NVARCHAR(200) NOT NULL,
    prix_ht         DECIMAL(14,3) NOT NULL,
    taux_tva        DECIMAL(5,2)  NOT NULL,
    quantite_stock  INT           NOT NULL CONSTRAINT DF_PRODUIT_stock DEFAULT 0,
    actif           BIT           NOT NULL CONSTRAINT DF_PRODUIT_actif DEFAULT 1,
    CONSTRAINT PK_PRODUIT PRIMARY KEY (id_produit),
    CONSTRAINT UQ_PRODUIT_reference UNIQUE (reference),
    CONSTRAINT CK_PRODUIT_prix  CHECK (prix_ht >= 0),
    CONSTRAINT CK_PRODUIT_tva   CHECK (taux_tva >= 0 AND taux_tva <= 100),
    CONSTRAINT CK_PRODUIT_stock CHECK (quantite_stock >= 0)
);
GO

/* ---------- COMMANDE ---------- */
CREATE TABLE COMMANDE (
    id_commande     INT IDENTITY(1,1) NOT NULL,
    numero          VARCHAR(40)   NOT NULL,
    date_commande   DATE          NOT NULL,
    statut          VARCHAR(25)   NOT NULL CONSTRAINT DF_COMMANDE_statut DEFAULT 'BROUILLON',
    id_client       INT           NOT NULL,
    id_utilisateur  INT           NOT NULL,
    CONSTRAINT PK_COMMANDE PRIMARY KEY (id_commande),
    CONSTRAINT UQ_COMMANDE_numero UNIQUE (numero),
    CONSTRAINT FK_COMMANDE_client FOREIGN KEY (id_client) REFERENCES CLIENT (id_client),
    CONSTRAINT FK_COMMANDE_utilisateur FOREIGN KEY (id_utilisateur) REFERENCES UTILISATEUR (id_utilisateur),
    CONSTRAINT CK_COMMANDE_statut CHECK (statut IN ('BROUILLON','VALIDEE','PARTIELLEMENT_LIVREE','LIVREE','ANNULEE'))
);
GO

/* ---------- LIGNE_COMMANDE : le prix et la TVA sont conserves dans la ligne ---------- */
CREATE TABLE LIGNE_COMMANDE (
    id_ligne          INT IDENTITY(1,1) NOT NULL,
    id_commande       INT           NOT NULL,
    id_produit        INT           NOT NULL,
    quantite          INT           NOT NULL,
    prix_unitaire_ht  DECIMAL(14,3) NOT NULL,
    taux_tva          DECIMAL(5,2)  NOT NULL,
    CONSTRAINT PK_LIGNE_COMMANDE PRIMARY KEY (id_ligne),
    CONSTRAINT FK_LIGNE_COMMANDE_commande FOREIGN KEY (id_commande) REFERENCES COMMANDE (id_commande),
    CONSTRAINT FK_LIGNE_COMMANDE_produit FOREIGN KEY (id_produit) REFERENCES PRODUIT (id_produit),
    CONSTRAINT CK_LIGNE_COMMANDE_quantite CHECK (quantite > 0),
    CONSTRAINT CK_LIGNE_COMMANDE_prix CHECK (prix_unitaire_ht >= 0),
    CONSTRAINT CK_LIGNE_COMMANDE_tva CHECK (taux_tva >= 0 AND taux_tva <= 100)
);
GO

/* ---------- BON_LIVRAISON : une commande peut avoir plusieurs BL (livraisons partielles) ---------- */
CREATE TABLE BON_LIVRAISON (
    id_bl         INT IDENTITY(1,1) NOT NULL,
    numero        VARCHAR(40) NOT NULL,
    date_bl       DATE        NOT NULL,
    statut        VARCHAR(10) NOT NULL CONSTRAINT DF_BL_statut DEFAULT 'VALIDE',
    id_commande   INT         NOT NULL,
    CONSTRAINT PK_BON_LIVRAISON PRIMARY KEY (id_bl),
    CONSTRAINT UQ_BON_LIVRAISON_numero UNIQUE (numero),
    CONSTRAINT FK_BL_commande FOREIGN KEY (id_commande) REFERENCES COMMANDE (id_commande),
    CONSTRAINT CK_BL_statut CHECK (statut IN ('VALIDE','ANNULE'))
);
GO

/* ---------- LIGNE_BL : quantite effectivement livree pour une ligne de commande ---------- */
CREATE TABLE LIGNE_BL (
    id_ligne_bl        INT IDENTITY(1,1) NOT NULL,
    id_bl              INT NOT NULL,
    id_ligne_commande  INT NOT NULL,
    quantite_livree    INT NOT NULL,
    CONSTRAINT PK_LIGNE_BL PRIMARY KEY (id_ligne_bl),
    CONSTRAINT FK_LIGNE_BL_bl FOREIGN KEY (id_bl) REFERENCES BON_LIVRAISON (id_bl),
    CONSTRAINT FK_LIGNE_BL_ligne_commande FOREIGN KEY (id_ligne_commande) REFERENCES LIGNE_COMMANDE (id_ligne),
    CONSTRAINT CK_LIGNE_BL_quantite CHECK (quantite_livree > 0)
);
GO

/* ---------- FACTURE ---------- */
CREATE TABLE FACTURE (
    id_facture    INT IDENTITY(1,1) NOT NULL,
    numero        VARCHAR(40)   NOT NULL,
    date_facture  DATE          NOT NULL,
    montant_ht    DECIMAL(14,3) NOT NULL,
    montant_tva   DECIMAL(14,3) NOT NULL,
    montant_ttc   DECIMAL(14,3) NOT NULL,
    statut        VARCHAR(25)   NOT NULL CONSTRAINT DF_FACTURE_statut DEFAULT 'NON_REGLEE',
    CONSTRAINT PK_FACTURE PRIMARY KEY (id_facture),
    CONSTRAINT UQ_FACTURE_numero UNIQUE (numero),
    CONSTRAINT CK_FACTURE_statut CHECK (statut IN ('NON_REGLEE','PARTIELLEMENT_REGLEE','REGLEE','ANNULEE'))
);
GO

/* ---------- LIGNE_FACTURE : quantites facturees = quantites livrees (ligne de BL) ---------- */
CREATE TABLE LIGNE_FACTURE (
    id_ligne_facture   INT IDENTITY(1,1) NOT NULL,
    id_facture         INT           NOT NULL,
    id_ligne_bl        INT           NOT NULL,
    quantite_facturee  INT           NOT NULL,
    prix_unitaire_ht   DECIMAL(14,3) NOT NULL,
    taux_tva           DECIMAL(5,2)  NOT NULL,
    CONSTRAINT PK_LIGNE_FACTURE PRIMARY KEY (id_ligne_facture),
    CONSTRAINT FK_LIGNE_FACTURE_facture FOREIGN KEY (id_facture) REFERENCES FACTURE (id_facture),
    CONSTRAINT FK_LIGNE_FACTURE_ligne_bl FOREIGN KEY (id_ligne_bl) REFERENCES LIGNE_BL (id_ligne_bl),
    CONSTRAINT CK_LIGNE_FACTURE_quantite CHECK (quantite_facturee > 0)
);
GO

/* ---------- REGLEMENT : plusieurs reglements possibles pour une facture ---------- */
CREATE TABLE REGLEMENT (
    id_reglement    INT IDENTITY(1,1) NOT NULL,
    date_reglement  DATE          NOT NULL,
    montant         DECIMAL(14,3) NOT NULL,
    mode_reglement  VARCHAR(20)   NOT NULL,
    reference       NVARCHAR(60)  NULL,
    id_facture      INT           NOT NULL,
    CONSTRAINT PK_REGLEMENT PRIMARY KEY (id_reglement),
    CONSTRAINT FK_REGLEMENT_facture FOREIGN KEY (id_facture) REFERENCES FACTURE (id_facture),
    CONSTRAINT CK_REGLEMENT_montant CHECK (montant > 0),
    CONSTRAINT CK_REGLEMENT_mode CHECK (mode_reglement IN ('ESPECES','VIREMENT','CHEQUE','AUTRE'))
);
GO

/* ---------- Index sur les cles etrangeres ---------- */
CREATE INDEX IX_COMMANDE_client       ON COMMANDE (id_client);
CREATE INDEX IX_LIGNE_COMMANDE_cmd    ON LIGNE_COMMANDE (id_commande);
CREATE INDEX IX_BL_commande           ON BON_LIVRAISON (id_commande);
CREATE INDEX IX_LIGNE_BL_bl           ON LIGNE_BL (id_bl);
CREATE INDEX IX_LIGNE_BL_ligne_cmd    ON LIGNE_BL (id_ligne_commande);
CREATE INDEX IX_LIGNE_FACTURE_facture ON LIGNE_FACTURE (id_facture);
CREATE INDEX IX_LIGNE_FACTURE_ligne_bl ON LIGNE_FACTURE (id_ligne_bl);
CREATE INDEX IX_REGLEMENT_facture     ON REGLEMENT (id_facture);
GO

/* ---------- Comptes de demarrage (un par profil) ----------
   admin@ventes.tn        / Admin@2026       (Administrateur)
   commercial@ventes.tn   / Commercial@2026  (Commercial)
   magasinier@ventes.tn   / Magasin@2026     (Gestionnaire / magasinier)
   comptable@ventes.tn    / Compta@2026      (Comptable)
   Les mots de passe sont haches (PBKDF2) : changez-les depuis l'application. */
INSERT INTO UTILISATEUR (nom, prenom, email, mot_de_passe, role, actif) VALUES
    (N'Admin', N'Systeme', 'admin@ventes.tn', '1HhIQMu4YZrCIF0K+xEYkg==:YCjPsoaf8DXhld3aRBTdzZYgTlqmnACKznJiAcwelI0=', 'ADMIN', 1),
    (N'Ben Salah', N'Sami', 'commercial@ventes.tn', 'M++7KZRGgF/GPbT1gKvZLA==:XdkD+CD9gQKfL3vKZtgldGloFFyFUKTNkaH8u/r95Io=', 'COMMERCIAL', 1),
    (N'Trabelsi', N'Nour', 'magasinier@ventes.tn', '9uUm62EcqX3CGfCEDTftjw==:hagLYZy+T4Gkp8oqmLOEj+FYqOa94ie/I0ZuWFWJRqk=', 'MAGASINIER', 1),
    (N'Gharbi', N'Leila', 'comptable@ventes.tn', 'oZ4yOfXLeAEJE4dsdpUZdw==:UejcftmoiLkZbj8bJ0hqFevEtnhMQrbz9j+pTSuOrGg=', 'COMPTABLE', 1);
GO
