# Lot 107 : migration unique des neuf bases par langue vers le format
# de workbench.py :
#   1. la table definitions est reconstruite depuis le payload defs :
#      l ancien atelier stockait l etiquette de domaine dans tag et la
#      source dans source_id, le payload affiche porte le nom de la
#      source dans tag et le texte integral ; source_id de l atelier
#      est conserve par ( verbe, rang ), les lignes hors payload ( au
#      texte vide : transvect en, dix verbes pl ) disparaissent ;
#   2. la colonne added des deux tables disparait : les dates d ajout
#      par lot ne servaient que l atelier historique et rien ne les
#      recalcule ;
#   3. assets/db/sources.json est cree : la liste transportee des
#      sources d attribution, identique dans les neuf bases.
# Apres ce script, python3 tools/conjugation/workbench.py verify passe et l export
# devient la voie canonique : editer une table dans un GUI SQLite,
# puis python3 tools/conjugation/workbench.py export.
#
# Idempotent : relancer sur une base deja migree ne change rien.
#
# Usage : python3 tools/conjugation/reconcile_defs.py [dossier des bases]
# SPDX-License-Identifier : MIT
import os
import sqlite3
import sys

import workbench
import db_versions

ICI = os.path.dirname(os.path.abspath(__file__))
SEC = workbench.SEC
SENS = workbench.SENS
ETIQ = workbench.ETIQ


def lit_payload(db):
    """Les entrees du payload defs : [ ( verbe, [ ( tag, text ) ] ) ]."""
    texte = db.execute(
        "SELECT value FROM payload WHERE kind='defs'").fetchone()[0]
    entrees = []
    for e in texte.split('\x02'):
        if not e:
            continue
        verbe, _, reste = e.partition(SEC)
        sens = []
        for s in reste.split(SENS):
            if ETIQ in s:
                et, _, tx = s.partition(ETIQ)
                sens.append((et, tx))
            else:
                sens.append((None, s))
        entrees.append((verbe, sens))
    return entrees


def reconcile(chemin, lg):
    db = sqlite3.connect(chemin)
    entrees = lit_payload(db)
    # la colonne added disparait des deux tables ( lot 107 )
    for table in ('verbs', 'definitions'):
        colonnes = [r[1] for r in
                    db.execute('PRAGMA table_info(%s)' % table)]
        if 'added' in colonnes:
            db.execute('ALTER TABLE %s DROP COLUMN added' % table)
    # anciennes lignes par verbe, en ordre pos/rank, pour conserver
    # les source_id de l atelier
    anciens = {}
    for verbe, sid in db.execute(
            'SELECT verb, source_id FROM definitions '
            'ORDER BY pos, rank'):
        anciens.setdefault(verbe, []).append(sid)
    anciens_nb = sum(len(v) for v in anciens.values())
    sources = {n: i for i, n in db.execute('SELECT id, name FROM sources')}
    conserves, depuis_etiquette, sans_source, reutilises = 0, 0, 0, 0
    db.execute('DELETE FROM definitions')
    for pos, (verbe, sens) in enumerate(entrees):
        file_attente = anciens.get(verbe, [])
        for rang, (et, tx) in enumerate(sens):
            if rang < len(file_attente):
                sid = file_attente[rang]
                reutilises += 1
            else:
                sid = None
            if sid is None and et is not None:
                sid = sources.get(et)
                if sid is not None:
                    depuis_etiquette += 1
            if sid is None:
                sans_source += 1
            else:
                conserves += 1
            db.execute('INSERT INTO definitions VALUES(?,?,?,?,?,?)',
                       (pos, rang, verbe, et, tx, sid))
    hors = anciens_nb - reutilises
    db.commit()
    # la reconstruction laisse des pages vides : le fichier se compacte
    db.execute('VACUUM')
    db.close()
    nb_sens = sum(len(s) for _, s in entrees)
    print('%s : %d sens reconstruits, %d source_id conserves, '
          '%d depuis l etiquette, %d sans source, %d lignes retirees'
          % (lg, nb_sens, conserves, depuis_etiquette, sans_source, hors))
    return sans_source


def principal(dossier):
    total_orphelins = 0
    for lg in workbench.LG:
        chemin = workbench.chemin_base(dossier, lg)
        if not os.path.exists(chemin):
            sys.exit('base introuvable : %s' % chemin)
        total_orphelins += reconcile(chemin, lg)
    # sources.json suit la migration : les sources des neuf bases se
    # fusionnent ( depuis le lot 108 la source du Dictionarul
    # Academiei ne vit que dans la base du roumain )
    refs = None
    for lg in workbench.LG:
        db = sqlite3.connect(workbench.chemin_base(dossier, lg))
        tab = workbench.table_sources(db)
        db.close()
        refs = workbench.fusionne_sources(refs, tab, lg)
    if workbench.ecrit_sources_json(dossier, refs):
        print('sources.json regenere : %s'
              % workbench.chemin_sources(dossier))
    print('neuf bases migrees vers le format de workbench.py.')
    if total_orphelins:
        print('ATTENTION : %d sens sans source, verifiez la table sources'
              % total_orphelins)
    # chaque base migree porte l empreinte de son contenu, le manifeste
    # embarque la regroupe ( cf. db_versions.py )
    for lg in workbench.LG:
        db_versions.grave(workbench.chemin_base(dossier, lg))
    db_versions.manifeste(dossier)


if __name__ == '__main__':
    principal(sys.argv[1] if len(sys.argv) > 1 else
              os.path.join(ICI, '..', '..', 'assets', 'db'))
