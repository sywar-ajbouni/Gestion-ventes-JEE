/* ============================================================================
   Extensions : notes entre utilisateurs et journal d'activite
   A executer apres 01_schema.sql et 02_login_applicatif.sql (la base gestion_ventes doit exister).
   Ce script peut etre relance : il recree uniquement NOTE et JOURNAL.
   ============================================================================ */
USE gestion_ventes;
GO

DROP TABLE IF EXISTS NOTE;
DROP TABLE IF EXISTS JOURNAL;
GO

/* ---------- NOTE : message laisse par un utilisateur sur une commande ou une facture ---------- */
CREATE TABLE NOTE (
    id_note         INT IDENTITY(1,1) NOT NULL,
    type_document   VARCHAR(20)    NOT NULL,            -- COMMANDE ou FACTURE
    id_document     INT            NOT NULL,
    id_utilisateur  INT            NOT NULL,
    contenu         NVARCHAR(1000) NOT NULL,
    date_creation   DATETIME2(0)   NOT NULL CONSTRAINT DF_NOTE_date DEFAULT SYSDATETIME(),
    CONSTRAINT PK_NOTE PRIMARY KEY (id_note),
    CONSTRAINT FK_NOTE_utilisateur FOREIGN KEY (id_utilisateur) REFERENCES UTILISATEUR (id_utilisateur),
    CONSTRAINT CK_NOTE_type CHECK (type_document IN ('COMMANDE','FACTURE'))
);
CREATE INDEX IX_NOTE_document ON NOTE (type_document, id_document);
GO

/* ---------- JOURNAL : historique des operations (qui a fait quoi, quand) ---------- */
CREATE TABLE JOURNAL (
    id_journal      INT IDENTITY(1,1) NOT NULL,
    date_action     DATETIME2(0)  NOT NULL CONSTRAINT DF_JOURNAL_date DEFAULT SYSDATETIME(),
    id_utilisateur  INT           NULL,
    action          VARCHAR(30)   NOT NULL,             -- CREATION, MODIFICATION, VALIDATION, ANNULATION, ...
    type_objet      VARCHAR(30)   NULL,                 -- CLIENT, PRODUIT, COMMANDE, BON_LIVRAISON, FACTURE, UTILISATEUR
    id_objet        INT           NULL,
    details         NVARCHAR(300) NULL,
    CONSTRAINT PK_JOURNAL PRIMARY KEY (id_journal),
    CONSTRAINT FK_JOURNAL_utilisateur FOREIGN KEY (id_utilisateur) REFERENCES UTILISATEUR (id_utilisateur)
);
CREATE INDEX IX_JOURNAL_date ON JOURNAL (date_action DESC);
GO
