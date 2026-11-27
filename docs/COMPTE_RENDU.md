# Compte-rendu de mission

**Stagiaire :** RASOLOFOARIJAONA José Erick (ENI, 1re année)
**Encadrant :** Robert Samson RAKOTOARISON (Gérant, Honey Group)

## Objectif

Concevoir et structurer proprement deux bases de données **séparées et indépendantes** (Hôtels et Véhicules partenaires)
d'après les MCD fournis, **reliables au système de cotation existant** sans couplage rigide (MySQL / MariaDB, échanges par
fichiers CSV et par vues SQL, codes externes facultatifs et uniques, tarifs en Ariary avec euros indicatifs).

## Livrables

- **Bases** : `database/schema_complet.sql`, `donnees_reference.sql`, `donnees_demo.sql` (inventées), `utilisateur.sql`.
- **Raccordement** : `code_externe`, dates de création et de modification, 5 vues de lecture, export CSV.
- **Qualité** : listes de référence, tests automatiques des règles, test de l'installation sur base vierge.
- **Documentation** : dictionnaire de données, MLD, diagrammes MCD, README.
- **Saisie** : import CSV avec simulation, modèles inventés calqués sur les documents des partenaires.
- **Outil de consultation** (`backend/`) : recherche, fiches avec cotation, gestion, tarifs.

## Adaptations aux documents réels des partenaires

- Hôtel : remise d'agence par hôtel (230 000 Ar publiés donnent 207 000 Ar à 10 %), frais obligatoires séparés (taxe de séjour),
  petit-déjeuner inclus, conditions d'annulation et de paiement, contacts.
- Véhicules : tarifs par formule (journalière en ville, hors ville, transfert, événement), « à partir de », « tout compris »,
  conditions du loueur (hors carburant), nouveau type SUV.

## Points à valider avec l'équipe

- La cotation doit-elle partir du prix agence (remise appliquée) ou du tarif publié ?
- La taxe de séjour est-elle par personne ou par chambre, par nuitée ?
- Les tarifs « journalière en ville » incluent-ils un chauffeur ? Que comprend « tout compris » ?
- Prix de « hors ville », « transfert » et « événement » : par jour, par trajet ou par événement ?
- Documents des partenaires coupés sur le bord droit : versions complètes à fournir.

## Limites actuelles

- Le calculateur de l'outil utilise le tarif publié et la formule « journalière en ville » ; la remise d'agence,
  la taxe de séjour et les autres formules sont stockées et exposées dans les vues, pas encore dans le calcul.
- Les données de démonstration sont inventées ; les données réelles ne sont pas publiées.
