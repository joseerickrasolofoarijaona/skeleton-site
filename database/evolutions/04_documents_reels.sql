-- Évolution 04 : adaptation aux documents réels des partenaires
--  - hôtel : remise agence, taxe de séjour, petit-déjeuner, conditions, contacts
--  - véhicules : tarifs par formule (journalière en ville, hors ville, transfert, événement)
-- Montants en Ariary (MGA). Relançable sans erreur.

-- ======================= Base Hôtels =======================
USE honey_hotels;

ALTER TABLE hotel ADD COLUMN IF NOT EXISTS telephone VARCHAR(100) NULL COMMENT 'Un ou plusieurs numéros de téléphone' AFTER contact;
ALTER TABLE hotel ADD COLUMN IF NOT EXISTS email VARCHAR(150) NULL COMMENT 'Adresse e-mail de réservation' AFTER telephone;
ALTER TABLE hotel ADD COLUMN IF NOT EXISTS remise_agence_pct DECIMAL(5,2) NOT NULL DEFAULT 0 COMMENT 'Remise accordée aux agences et tour-opérateurs, en % du tarif publié' AFTER email;
ALTER TABLE hotel ADD COLUMN IF NOT EXISTS petit_dejeuner_inclus TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1 = petit-déjeuner offert dans le tarif de la chambre' AFTER remise_agence_pct;
ALTER TABLE hotel ADD COLUMN IF NOT EXISTS petit_dejeuner_personnes_max SMALLINT UNSIGNED NULL COMMENT 'Personnes par chambre qui bénéficient du petit-déjeuner offert' AFTER petit_dejeuner_inclus;
ALTER TABLE hotel ADD COLUMN IF NOT EXISTS conditions_annulation TEXT NULL COMMENT 'Conditions d''annulation' AFTER petit_dejeuner_personnes_max;
ALTER TABLE hotel ADD COLUMN IF NOT EXISTS conditions_paiement TEXT NULL COMMENT 'Conditions de paiement' AFTER conditions_annulation;

ALTER TABLE hotel DROP CONSTRAINT IF EXISTS ck_hotel_remise;
ALTER TABLE hotel ADD CONSTRAINT ck_hotel_remise CHECK (remise_agence_pct >= 0 AND remise_agence_pct <= 100);

CREATE TABLE IF NOT EXISTS frais_hotel (
    id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
    id_hotel    INT UNSIGNED NOT NULL,
    libelle     VARCHAR(100) NOT NULL COMMENT 'Ex. Vignette et taxe de séjour',
    montant     DECIMAL(12,2) NOT NULL COMMENT 'Montant en Ariary (MGA), non soumis à la remise',
    unite       VARCHAR(20) NOT NULL DEFAULT 'nuitee' COMMENT 'nuitee, personne_nuitee ou sejour',
    cree_le     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    modifie_le  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_frais_hotel_libelle (id_hotel, libelle),
    CONSTRAINT ck_frais_montant CHECK (montant >= 0),
    CONSTRAINT ck_frais_unite CHECK (unite IN ('nuitee', 'personne_nuitee', 'sejour')),
    CONSTRAINT fk_frais_hotel FOREIGN KEY (id_hotel) REFERENCES hotel (id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE OR REPLACE VIEW v_tarifs_hotel AS
SELECT
    h.id                                AS hotel_id,
    CONCAT('HOT-', LPAD(h.id, 5, '0'))  AS hotel_code,
    h.code_externe                      AS hotel_code_externe,
    h.nom                               AS hotel_nom,
    h.localisation                      AS destination,
    h.categorie                         AS categorie,
    h.actif                             AS hotel_actif,
    h.remise_agence_pct                 AS remise_agence_pct,
    h.petit_dejeuner_inclus             AS petit_dejeuner_inclus,
    tc.id                               AS type_chambre_id,
    tc.code_externe                     AS type_chambre_code_externe,
    tc.libelle                          AS type_chambre,
    tc.capacite                         AS capacite,
    s.id                                AS saison_id,
    s.libelle                           AS saison,
    s.date_debut                        AS saison_debut,
    s.date_fin                          AS saison_fin,
    t.prix_nuitee                       AS prix_nuitee_mga,
    ROUND(t.prix_nuitee * (100 - h.remise_agence_pct) / 100, 2) AS prix_agence_mga,
    t.modifie_le                        AS tarif_modifie_le
FROM hotel h
JOIN type_chambre tc ON tc.id_hotel = h.id
JOIN tarif t         ON t.id_type_chambre = tc.id
JOIN saison s        ON s.id = t.id_saison AND s.id_hotel = h.id;

CREATE OR REPLACE VIEW v_frais_hotel AS
SELECT
    h.id                                AS hotel_id,
    CONCAT('HOT-', LPAD(h.id, 5, '0'))  AS hotel_code,
    h.code_externe                      AS hotel_code_externe,
    h.nom                               AS hotel_nom,
    h.actif                             AS hotel_actif,
    f.id                                AS frais_id,
    f.libelle                           AS libelle,
    f.montant                           AS montant_mga,
    f.unite                             AS unite,
    f.modifie_le                        AS frais_modifie_le
FROM hotel h
JOIN frais_hotel f ON f.id_hotel = h.id;

-- ====================== Base Véhicules ======================
USE honey_vehicules;

ALTER TABLE loueur ADD COLUMN IF NOT EXISTS conditions TEXT NULL COMMENT 'Conditions des tarifs (ex. hors carburant, plein/replein)' AFTER email;

INSERT IGNORE INTO type_vehicule (libelle, ordre) VALUES ('SUV', 5);

CREATE TABLE IF NOT EXISTS formule_vehicule (
    id       INT UNSIGNED NOT NULL AUTO_INCREMENT,
    libelle  VARCHAR(60) NOT NULL,
    ordre    SMALLINT UNSIGNED NOT NULL DEFAULT 99,
    PRIMARY KEY (id),
    UNIQUE KEY uq_formule_vehicule_libelle (libelle)
) ENGINE=InnoDB;

INSERT IGNORE INTO formule_vehicule (id, libelle, ordre) VALUES
    (1, 'Journalière en ville', 1), (2, 'Hors ville', 2), (3, 'Transfert', 3), (4, 'Événement', 4);

ALTER TABLE tarif_vehicule ADD COLUMN IF NOT EXISTS id_formule INT UNSIGNED NOT NULL DEFAULT 1 COMMENT 'Formule de location (liste formule_vehicule)' AFTER id_saison_vehicule;
ALTER TABLE tarif_vehicule ADD COLUMN IF NOT EXISTS a_partir_de TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1 = prix minimum (à partir de), le prix final varie' AFTER prix_journalier;
ALTER TABLE tarif_vehicule ADD COLUMN IF NOT EXISTS tout_compris TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1 = prix annoncé tout compris' AFTER prix_journalier;

ALTER TABLE tarif_vehicule DROP FOREIGN KEY IF EXISTS fk_tv_formule;
ALTER TABLE tarif_vehicule ADD CONSTRAINT fk_tv_formule FOREIGN KEY (id_formule)
    REFERENCES formule_vehicule (id) ON UPDATE CASCADE ON DELETE RESTRICT;

-- Un prix par véhicule, saison, formule et option chauffeur
CREATE UNIQUE INDEX IF NOT EXISTS uq_tv_vehicule_saison_formule_chauffeur
    ON tarif_vehicule (id_vehicule, id_saison_vehicule, id_formule, inclus_chauffeur);
ALTER TABLE cotation_vehicule DROP FOREIGN KEY IF EXISTS fk_cv_tarif;
DROP INDEX IF EXISTS uq_tv_vehicule_saison_chauffeur ON tarif_vehicule;

-- Liaison souple de la cotation : elle ne dépend plus d'une ligne de tarif précise
ALTER TABLE cotation_vehicule DROP FOREIGN KEY IF EXISTS fk_cv_vehicule;
ALTER TABLE cotation_vehicule ADD CONSTRAINT fk_cv_vehicule FOREIGN KEY (id_vehicule) REFERENCES vehicule (id);
ALTER TABLE cotation_vehicule DROP FOREIGN KEY IF EXISTS fk_cv_saison;
ALTER TABLE cotation_vehicule ADD CONSTRAINT fk_cv_saison FOREIGN KEY (id_saison_vehicule) REFERENCES saison_vehicule (id);

CREATE OR REPLACE VIEW v_tarifs_vehicule AS
SELECT
    l.id                                AS loueur_id,
    CONCAT('LOU-', LPAD(l.id, 5, '0'))  AS loueur_code,
    l.code_externe                      AS loueur_code_externe,
    l.nom                               AS loueur_nom,
    l.localisation                      AS loueur_ville,
    l.conditions                        AS loueur_conditions,
    l.actif                             AS loueur_actif,
    v.id                                AS vehicule_id,
    CONCAT('VEH-', LPAD(v.id, 5, '0'))  AS vehicule_code,
    v.code_externe                      AS vehicule_code_externe,
    v.modele                            AS modele,
    v.categorie                         AS type_vehicule,
    v.capacite_passagers                AS capacite_passagers,
    v.climatisation                     AS climatisation,
    v.actif                             AS vehicule_actif,
    sv.id                               AS saison_id,
    sv.libelle                          AS saison,
    sv.date_debut                       AS saison_debut,
    sv.date_fin                         AS saison_fin,
    f.libelle                           AS formule,
    tv.inclus_chauffeur                 AS inclus_chauffeur,
    tv.a_partir_de                      AS a_partir_de,
    tv.tout_compris                     AS tout_compris,
    tv.prix_journalier                  AS prix_journalier_mga,
    tv.modifie_le                       AS tarif_modifie_le
FROM loueur l
JOIN vehicule v          ON v.id_loueur = l.id
JOIN tarif_vehicule tv   ON tv.id_vehicule = v.id
JOIN saison_vehicule sv  ON sv.id = tv.id_saison_vehicule AND sv.id_loueur = l.id
JOIN formule_vehicule f  ON f.id = tv.id_formule;
