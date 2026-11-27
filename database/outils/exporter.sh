#!/usr/bin/env bash
# Régénère schema_complet.sql, donnees_reference.sql et donnees_demo.sql depuis les bases en service.
# GARDE-FOU : refuse de s'exécuter si les bases contiennent autre chose que les données de démonstration,
# pour ne jamais publier de vraies données de partenaires.
# Usage : bash database/outils/exporter.sh
set -euo pipefail
cd "$(dirname "$0")/.."
MDB=${MDB:-"sudo mariadb"}
DUMP=${DUMP:-$(command -v mariadb-dump || command -v mysqldump)}
DUMPCMD=${DUMPCMD:-"sudo $DUMP"}

HORS_H=$($MDB -N -B -e "SELECT COUNT(*) FROM honey_hotels.hotel WHERE remarques IS NULL OR remarques NOT LIKE 'Données de test%'")
HORS_V=$($MDB -N -B -e "SELECT COUNT(*) FROM honey_vehicules.loueur WHERE remarques IS NULL OR remarques NOT LIKE 'Données de test%'")
if [ "$HORS_H" != "0" ] || [ "$HORS_V" != "0" ]; then
  echo "REFUS : les bases contiennent $HORS_H hôtel(s) et $HORS_V loueur(s) qui ne sont pas des données de démonstration."
  echo "Pour ne pas publier de vraies données, rien n'a été généré."
  exit 1
fi

tables() {
  $MDB -N -B -e "SELECT GROUP_CONCAT(TABLE_NAME ORDER BY TABLE_NAME SEPARATOR ' ') FROM information_schema.TABLES WHERE TABLE_SCHEMA='$1' AND TABLE_TYPE='BASE TABLE'"
}
sans() { tr ' ' '\n' | grep -vxE "$1" | tr '\n' ' '; }

TH=$(tables honey_hotels)
TV=$(tables honey_vehicules)
REF_H="destination categorie_hotel equipement"
REF_V="type_vehicule formule_vehicule"
DEMO_H=$(echo "$TH" | sans "destination|categorie_hotel|equipement")
DEMO_V=$(echo "$TV" | sans "type_vehicule|formule_vehicule")

{
  echo "-- Honey Group : structure complète des deux bases (indépendantes)."
  echo "-- Générée depuis les bases testées. Ordre d'installation :"
  echo "--   schema_complet.sql, donnees_reference.sql, donnees_demo.sql (facultatif), utilisateur.sql"
  echo "CREATE DATABASE IF NOT EXISTS honey_hotels CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
  echo "USE honey_hotels;"
  $DUMPCMD --no-data --skip-add-drop-table --skip-comments honey_hotels $TH | sed 's/^CREATE TABLE /CREATE TABLE IF NOT EXISTS /'
  echo "CREATE DATABASE IF NOT EXISTS honey_vehicules CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
  echo "USE honey_vehicules;"
  $DUMPCMD --no-data --skip-add-drop-table --skip-comments honey_vehicules $TV | sed 's/^CREATE TABLE /CREATE TABLE IF NOT EXISTS /'
  cat vues_cotation.sql
} > schema_complet.sql

{
  echo "-- Honey Group : listes de référence (destinations, catégories, équipements, types et formules de véhicule)."
  echo "-- Obligatoires : la base refuse les valeurs absentes de ces listes."
  echo "USE honey_hotels;"
  $DUMPCMD --no-create-info --complete-insert --insert-ignore --skip-comments --skip-add-locks honey_hotels $REF_H
  echo "USE honey_vehicules;"
  $DUMPCMD --no-create-info --complete-insert --insert-ignore --skip-comments --skip-add-locks honey_vehicules $REF_V
} > donnees_reference.sql

{
  echo "-- Honey Group : données de démonstration (noms, contacts et prix INVENTÉS). Facultatif."
  echo "USE honey_hotels;"
  $DUMPCMD --no-create-info --complete-insert --skip-comments --skip-add-locks honey_hotels $DEMO_H
  echo "USE honey_vehicules;"
  $DUMPCMD --no-create-info --complete-insert --skip-comments --skip-add-locks honey_vehicules $DEMO_V
} > donnees_demo.sql

echo "schema_complet.sql, donnees_reference.sql et donnees_demo.sql régénérés."
