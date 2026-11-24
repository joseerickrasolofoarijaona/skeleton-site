#!/usr/bin/env python3
"""Exporte une vue de lecture en CSV (UTF-8 avec BOM, séparateur « ; », ouvrable dans Excel).

Usage (depuis backend/, environnement activé) :
    python ../database/import/exporter_csv.py v_tarifs_hotel fichier.csv
    python ../database/import/exporter_csv.py --tous dossier
Les montants sont en Ariary (MGA).
"""
import argparse
import csv
import os
from pathlib import Path

import MySQLdb
from dotenv import load_dotenv

load_dotenv(Path(__file__).resolve().parents[2] / "backend" / ".env")

VUES = {
    "v_tarifs_hotel": "honey_hotels",
    "v_supplements_hotel": "honey_hotels",
    "v_frais_hotel": "honey_hotels",
    "v_equipements_hotel": "honey_hotels",
    "v_tarifs_vehicule": "honey_vehicules",
}


def valeur(v):
    if v is None:
        return ""
    if isinstance(v, (bytes, bytearray)):
        return v.decode("utf-8")
    return v


def exporter(vue, fichier):
    cnx = MySQLdb.connect(host=os.environ.get("DB_HOST", "localhost"), user=os.environ["DB_USER"],
                          passwd=os.environ["DB_PASSWORD"], db=VUES[vue], charset="utf8mb4")
    cur = cnx.cursor()
    cur.execute(f"SELECT * FROM {vue}")          # le nom de la vue vient d'une liste fixe
    colonnes = [c[0] for c in cur.description]
    lignes = cur.fetchall()
    with open(fichier, "w", encoding="utf-8-sig", newline="") as f:
        ecrivain = csv.writer(f, delimiter=";")
        ecrivain.writerow(colonnes)
        for ligne in lignes:
            ecrivain.writerow([valeur(v) for v in ligne])
    cnx.close()
    return len(lignes)


def main():
    p = argparse.ArgumentParser(description="Export CSV des vues de lecture.")
    p.add_argument("vue", nargs="?", choices=sorted(VUES))
    p.add_argument("fichier", nargs="?")
    p.add_argument("--tous", metavar="DOSSIER", help="exporte toutes les vues dans ce dossier")
    a = p.parse_args()
    if a.tous:
        dossier = Path(a.tous)
        dossier.mkdir(parents=True, exist_ok=True)
        for vue in sorted(VUES):
            n = exporter(vue, dossier / f"{vue}.csv")
            print(f"{vue}.csv : {n} ligne(s) exportée(s)")
    elif a.vue and a.fichier:
        print(f"{exporter(a.vue, a.fichier)} ligne(s) exportée(s) dans {a.fichier}")
    else:
        p.error("indiquez une vue et un fichier, ou --tous DOSSIER")


if __name__ == "__main__":
    main()
