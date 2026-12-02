# -*- coding: utf-8 -*-
"""La migration unique vers les bases par domaine de assets/db/.

L'ancienne base unique assets/lestang_outils.db se sépare en :
  - assets/db/conjugation_{xx}.db : neuf bases, une par langue de
    conjugation ; chacune porte la table payload ( les quatre chaînes
    compactes que l'application lit, ex- conj_raw ) et les tables
    normalisées de l'atelier tools/workshop.db pour cette langue
    seule, en noms anglais ( verbs, verb_rows, models, definitions,
    verb_sources, sources ) ;
  - assets/db/geo.db : les cartes ( features, ex- geo ; places,
    ex- points ) et les pays ( countries, ex- pays ), noms anglais ;
  - assets/db/hsk.db : le chinois ( hsk_words, hsk_french,
    hsk_strokes ), noms anglais.

Chaque base porte sa table meta : la valeur version doit rester égale
à databaseVersion dans lib/core/database.dart, l'application recopie
l'asset quand elle diffère.

Sources lues : assets/lestang_outils.db ( payload, geo, points, pays,
hsk_* ) et tools/workshop.db ( tables normalisées ). La table pays
manquante demande tools/maps/build_countries.py, les tables hsk_*
manquantes demandent tools/hsk_to_db.py : lancez-les d'abord, une
base fraîchement clonée ne les contient pas.

Après la migration, les fichiers de transport du HSK
( tools/hsk_*.tsv ) et tools/hsk_to_db.py ne servent plus :
assets/db/hsk.db devient la source de vérité, la reconstruction
complète ( tools/build_db.py ) la recopie telle quelle.

Usage :
  python3 tools/migrate_dbs.py
SPDX-License-Identifier: MIT
"""
import os
import sqlite3
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OLD = os.path.join(HERE, '..', 'assets', 'lestang_outils.db')
WORKSHOP = os.path.join(HERE, 'workshop.db')
OUT = os.path.join(HERE, '..', 'assets', 'db')

# même valeur que databaseVersion dans lib/core/database.dart
VERSION = '1.6.0'

CONJ_SCHEMA = """
PRAGMA journal_mode=OFF;
CREATE TABLE payload(kind TEXT PRIMARY KEY, value TEXT);
CREATE TABLE verbs(line INTEGER, col INTEGER, verb TEXT, segment TEXT,
    added TEXT, verb_group INTEGER, pattern TEXT, PRIMARY KEY(line, col));
CREATE INDEX verbs_verb ON verbs(verb);
CREATE TABLE verb_rows(line INTEGER PRIMARY KEY);
CREATE TABLE models(line INTEGER PRIMARY KEY, content TEXT);
CREATE TABLE definitions(pos INTEGER, rank INTEGER, verb TEXT, tag TEXT,
    text TEXT, source_id INTEGER, added TEXT, PRIMARY KEY(pos, rank));
CREATE INDEX definitions_verb ON definitions(verb);
CREATE TABLE verb_sources(pos INTEGER PRIMARY KEY, verb TEXT);
CREATE TABLE sources(id INTEGER PRIMARY KEY, name TEXT UNIQUE, characters TEXT);
CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT);
"""

GEO_SCHEMA = """
PRAGMA journal_mode=OFF;
CREATE TABLE features(map TEXT, layer TEXT, label TEXT, n INTEGER, geom BLOB);
CREATE INDEX features_map_layer ON features(map, layer);
CREATE TABLE places(map TEXT, layer TEXT, name TEXT, x REAL, y REAL, info TEXT);
CREATE INDEX places_map_layer ON places(map, layer);
CREATE TABLE countries(code TEXT PRIMARY KEY, name TEXT, population INTEGER,
    languages TEXT, currencies TEXT, area REAL, calling_codes TEXT, flag TEXT);
CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT);
"""

HSK_SCHEMA = """
PRAGMA journal_mode=OFF;
CREATE TABLE hsk_words(level INTEGER, hanzi TEXT, pinyin TEXT,
    radical TEXT, meaning TEXT, PRIMARY KEY(level, hanzi));
CREATE TABLE hsk_french(hanzi TEXT PRIMARY KEY, meaning TEXT);
CREATE TABLE hsk_strokes(character TEXT PRIMARY KEY, strokes TEXT);
CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT);
"""


def copy(db_in, db_out, src_sql, out_sql, args=()):
    """Recopie les lignes d'une requête source vers une insertion."""
    rows = db_in.execute(src_sql, args).fetchall()
    db_out.executemany(out_sql, rows)
    return len(rows)


def tables(db):
    return {r[0] for r in db.execute(
        "SELECT name FROM sqlite_master WHERE type='table'")}


def main():
    if not os.path.exists(OLD):
        sys.exit('ancienne base introuvable : %s' % OLD)
    if not os.path.exists(WORKSHOP):
        sys.exit('atelier introuvable : %s' % WORKSHOP)
    old = sqlite3.connect(OLD)
    have = tables(old)
    manquantes = []
    if 'pays' not in have:
        manquantes.append('python3 tools/maps/build_countries.py  ( table pays )')
    for t in ('hsk_mots', 'hsk_francais', 'hsk_traits'):
        if t not in have:
            manquantes.append('python3 tools/hsk_to_db.py  ( table %s )' % t)
            break
    if manquantes:
        sys.exit('l ancienne base est incomplete, lancez d abord :\n  '
                 + '\n  '.join(manquantes))
    ws = sqlite3.connect(WORKSHOP)

    os.makedirs(OUT, exist_ok=True)
    for name in os.listdir(OUT):
        if name.endswith('.db'):
            os.remove(os.path.join(OUT, name))

    # ------------------------------ conjugation_{xx}.db, une par langue
    langues = [r[0] for r in old.execute(
        'SELECT DISTINCT langue FROM conj_raw ORDER BY langue')]
    for lg in langues:
        path = os.path.join(OUT, 'conjugation_%s.db' % lg)
        db = sqlite3.connect(path)
        db.executescript(CONJ_SCHEMA)
        n = copy(old, db,
                 'SELECT quoi, valeur FROM conj_raw WHERE langue=?',
                 'INSERT INTO payload VALUES(?,?)', (lg,))
        # les tables normalisées de l atelier, la langue seule
        n += copy(ws, db,
                  'SELECT ligne, col, verbe, segment, date_ajout, groupe,'
                  ' particularite FROM verbes WHERE langue=?',
                  'INSERT INTO verbs VALUES(?,?,?,?,?,?,?)', (lg,))
        n += copy(ws, db,
                  'SELECT ligne FROM verbes_lignes WHERE langue=?',
                  'INSERT INTO verb_rows VALUES(?)', (lg,))
        n += copy(ws, db,
                  'SELECT ligne, contenu FROM modeles WHERE langue=?',
                  'INSERT INTO models VALUES(?,?)', (lg,))
        n += copy(ws, db,
                  'SELECT pos, rang, verbe, etiquette, texte, id_source,'
                  ' date_ajout FROM defs WHERE langue=?',
                  'INSERT INTO definitions VALUES(?,?,?,?,?,?,?)', (lg,))
        n += copy(ws, db,
                  'SELECT pos, verbe FROM vsrc WHERE langue=?',
                  'INSERT INTO verb_sources VALUES(?,?)', (lg,))
        n += copy(ws, db,
                  'SELECT id, nom, caract FROM sources',
                  'INSERT INTO sources VALUES(?,?,?)')
        db.execute('INSERT INTO meta VALUES(?,?)', ('version', VERSION))
        db.commit()
        db.close()
        print('  conjugation_%s.db : %d lignes' % (lg, n))

    # ---------------------------------------------- geo.db, cartes et pays
    db = sqlite3.connect(os.path.join(OUT, 'geo.db'))
    db.executescript(GEO_SCHEMA)
    n = copy(old, db, 'SELECT carte, couche, etiquette, n, geom FROM geo',
             'INSERT INTO features VALUES(?,?,?,?,?)')
    n += copy(old, db, 'SELECT carte, couche, nom, x, y, info FROM points',
              'INSERT INTO places VALUES(?,?,?,?,?,?)')
    n += copy(old, db,
              'SELECT code, nom, population, langues, monnaies, superficie,'
              ' indicatifs, drapeau FROM pays',
              'INSERT INTO countries VALUES(?,?,?,?,?,?,?,?)')
    db.execute('INSERT INTO meta VALUES(?,?)', ('version', VERSION))
    db.commit()
    db.close()
    print('  geo.db : %d lignes ( features, places, countries )' % n)

    # -------------------------------------------------------- hsk.db
    db = sqlite3.connect(os.path.join(OUT, 'hsk.db'))
    db.executescript(HSK_SCHEMA)
    n = copy(old, db, 'SELECT niveau, hanzi, pinyin, radical, sens FROM hsk_mots',
             'INSERT INTO hsk_words VALUES(?,?,?,?,?)')
    n += copy(old, db, 'SELECT hanzi, sens FROM hsk_francais',
              'INSERT INTO hsk_french VALUES(?,?)')
    n += copy(old, db, 'SELECT car, traits FROM hsk_traits',
              'INSERT INTO hsk_strokes VALUES(?,?)')
    db.execute('INSERT INTO meta VALUES(?,?)', ('version', VERSION))
    db.commit()
    db.close()
    print('  hsk.db : %d lignes ( hsk_words, hsk_french, hsk_strokes )' % n)

    total = sum(os.path.getsize(os.path.join(OUT, f))
                for f in os.listdir(OUT) if f.endswith('.db'))
    print('migration terminee : %d bases, %.1f Mo dans assets/db/'
          % (len(langues) + 2, total / 1e6))


if __name__ == '__main__':
    main()
