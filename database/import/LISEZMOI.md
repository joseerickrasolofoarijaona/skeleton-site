# Import et export de tarifs en CSV

Les fichiers `modele_*.csv` sont des **modèles inventés** qui suivent la structure des documents des partenaires
(tarifs agences, formules des loueurs). Recopiez un modèle, remplacez les lignes d'exemple par vos données
(une ligne = un tarif), en **CSV UTF-8, séparateur point-virgule** (format d'Excel en français).
Une colonne vide ne modifie pas la valeur déjà enregistrée : inutile de répéter les informations du partenaire à chaque ligne.

Mettez vos fichiers réels dans `database/import/prive/` : ce dossier n'est jamais publié sur GitHub.

## Les quatre types d'import

    hotels_tarifs     un prix de nuitée par type de chambre et par saison
    hotels_pensions   les suppléments de pension (par nuit et par chambre)
    hotels_frais      les frais obligatoires (vignette, taxe de séjour) : unite = nuitee, personne_nuitee ou sejour
    vehicules_tarifs  un prix journalier par véhicule, saison et formule

Hôtels : le prix saisi est le **tarif publié** ; la remise agence (`remise_agence_pct`, par exemple 10) est
enregistrée à part et le prix agence est calculé dans la vue `v_tarifs_hotel` (colonne `prix_agence_mga`).
Si l'hôtel n'a qu'un tarif annuel, utilisez une saison « Toute l'année 2026 » du 2026-01-01 au 2026-12-31.
Équipements : séparés par une barre verticale (`Piscine|Wi-Fi`).
Ordre conseillé : `hotels_tarifs`, puis `hotels_pensions` et `hotels_frais`.

Véhicules : `formule` = Journalière en ville (par défaut), Hors ville, Transfert ou Événement.
`a_partir_de` : oui si c'est un prix minimum. `tout_compris` : oui si le prix annoncé est tout compris.
`avec_chauffeur` : oui ou non (vide = non). Les conditions du loueur (hors carburant...) vont dans `conditions`.

Montants en **Ariary (MGA)**, sans symbole. Dates : AAAA-MM-JJ ou JJ/MM/AAAA.
Les destinations, catégories d'hôtel, types de véhicule et formules doivent exister dans les listes de référence.

## Lancer un import (depuis backend/, environnement activé)

Testez d'abord sans rien enregistrer :

    python ../database/import/importer.py hotels_tarifs ../database/import/prive/mon_fichier.csv --simulation

Si la simulation réussit, relancez la même commande **sans** `--simulation`.
Si une seule ligne est invalide, **rien n'est enregistré** et le script indique les lignes à corriger.
Relancer l'import d'un même fichier met à jour les données sans créer de doublons.

## Exporter vers le système de cotation

    python ../database/import/exporter_csv.py v_tarifs_hotel export.csv
    python ../database/import/exporter_csv.py --tous dossier_export

Vues exportables : `v_tarifs_hotel`, `v_supplements_hotel`, `v_frais_hotel`, `v_equipements_hotel`, `v_tarifs_vehicule`.
Le fichier est un CSV UTF-8 avec séparateur point-virgule, ouvrable dans Excel.
