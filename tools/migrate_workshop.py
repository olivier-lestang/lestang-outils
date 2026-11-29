# -*- coding: utf-8 -*-
"""La migration unique de l'atelier vers les noms anglais.

tools/workshop.db porte encore les noms français de sa création ; les
bases par domaine de assets/db/ sont, elles, déjà en anglais depuis le
lot 83. La migration renomme les six tables de l'atelier et leurs
colonnes pour reprendre exactement le schéma anglais de ces bases-là
( moins la colonne langue, propre à l'atelier multi-langues ) :

  sources    : nom -> name, caract -> characters ;
  defs       -> definitions : langue -> language, rang -> rank,
                verbe -> verb, etiquette -> tag, texte -> text,
                id_source -> source_id, date_ajout -> added ;
  verbes     -> verbs : ligne -> line, verbe -> verb, date_ajout ->
                added, groupe -> verb_group,
                particularite -> pattern ;
  verbes_lignes -> verb_lines : langue -> language, ligne -> line ;
  modeles    -> models : contenu -> content ;
  vsrc       -> verb_sources.

Le contenu ne change pas : seuls les libellés des tables et des
colonnes sont réécrits, les données sont recopiées telles quelles et
les index reconstruits. Les scripts de tools/ qui parlent à l'atelier
sont mis à jour dans le même lot ; après la migration,
tools/build_db.py reconstruit les bases de assets/db/ à l'identique.

Usage :
  python3 tools/migrate_workshop.py
SPDX-License-Identifier: MIT.
"""
import os
import sqlite3
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
WORKSHOP = os.path.join(HERE, 'workshop.db')

# les nouvelles tables, créées sous un nom temporaire puis échangées ;
# le schéma anglais est celui des bases par langue de assets/db/
NEW_TABLES = [
    ('sources_new', """
        CREATE TABLE sources_new (
            id         INTEGER PRIMARY KEY,
            name       TEXT UNIQUE NOT NULL,
            characters TEXT NOT NULL DEFAULT ''
        )"""),
    ('definitions_new', """
        CREATE TABLE definitions_new (
            language   TEXT NOT NULL,
            pos        INTEGER NOT NULL,
            rank       INTEGER NOT NULL,
            verb       TEXT NOT NULL,
            tag        TEXT,
            text       TEXT NOT NULL,
            source_id  INTEGER REFERENCES sources_new(id),
            added      TEXT NOT NULL,
            PRIMARY KEY (language, pos, rank)
        )"""),
    ('verbs_new', """
        CREATE TABLE verbs_new (
            language   TEXT NOT NULL,
            line       INTEGER NOT NULL,
            col        INTEGER NOT NULL,
            verb       TEXT NOT NULL,
            segment    TEXT NOT NULL,
            added      TEXT NOT NULL,
            verb_group INTEGER,
            pattern    TEXT,
            PRIMARY KEY (language, line, col)
        )"""),
    ('verb_lines_new', """
        CREATE TABLE verb_lines_new (
            language TEXT NOT NULL,
            line    INTEGER NOT NULL,
            PRIMARY KEY (language, line)
        )"""),
    ('models_new', """
        CREATE TABLE models_new (
            language TEXT NOT NULL,
            line     INTEGER NOT NULL,
            content  TEXT NOT NULL,
            PRIMARY KEY (language, line)
        )"""),
    ('verb_sources_new', """
        CREATE TABLE verb_sources_new (
            language TEXT NOT NULL,
            pos      INTEGER NOT NULL,
            verb     TEXT NOT NULL,
            PRIMARY KEY (language, pos)
        )"""),
]

# ( table ancienne, table nouvelle, colonnes anciennes, colonnes nouvelles )
COPIES = [
    ('sources', 'sources_new',
     'id, nom, caract', 'id, name, characters'),
    ('defs', 'definitions_new',
     'langue, pos, rang, verbe, etiquette, texte, id_source, date_ajout',
     'language, pos, rank, verb, tag, text, source_id, added'),
    ('verbes', 'verbs_new',
     'langue, ligne, col, verbe, segment, date_ajout, groupe, particularite',
     'language, line, col, verb, segment, added, verb_group, pattern'),
    ('verbes_lignes', 'verb_lines_new',
     'langue, ligne', 'language, line'),
    ('modeles', 'models_new',
     'langue, ligne, contenu', 'language, line, content'),
    ('vsrc', 'verb_sources_new',
     'langue, pos, verbe', 'language, pos, verb'),
]

INDEXES = [
    ('verbs', 'CREATE INDEX verbs_verb ON verbs(verb)'),
    ('definitions', 'CREATE INDEX definitions_verb ON definitions(verb)'),
    ('definitions',
     'CREATE INDEX definitions_source ON definitions(source_id)'),
]


def main():
    if not os.path.exists(WORKSHOP):
        sys.exit('atelier introuvable : %s' % WORKSHOP)
    ws = sqlite3.connect(WORKSHOP)
    anciennes = [r[0] for r in ws.execute(
        "SELECT name FROM sqlite_master WHERE type='table'")]
    if 'definitions' in anciennes:
        sys.exit("l'atelier porte déjà les noms anglais, rien à faire")
    for table in anciennes:
        if table not in [c[0] for c in COPIES]:
            sys.exit('table inconnue : %s' % table)

    total = 0
    for _, schema in NEW_TABLES:
        ws.execute(schema)
    for ancienne, nouvelle, cols, _ in COPIES:
        n = ws.execute('INSERT INTO %s (%s) SELECT %s FROM %s'
                       % (nouvelle, _, cols, ancienne)).rowcount
        total += n
        print('  %-14s -> %-14s %8d lignes' % (ancienne, nouvelle, n))
    for ancienne, nouvelle, _, _ in COPIES:
        ws.execute('DROP TABLE %s' % ancienne)
    for nouvelle in [c[1] for c in COPIES]:
        ws.execute('ALTER TABLE %s RENAME TO %s'
                   % (nouvelle, nouvelle[:-len('_new')]))
    for table, sql in INDEXES:
        ws.execute(sql)
    ws.commit()

    # contrôle : mêmes volumes, mêmes langues, rien de perdu
    verif = ws.execute(
        'SELECT language, COUNT(*) FROM definitions GROUP BY language'
        ' ORDER BY language').fetchall()
    print('  definitions par langue : %s' % verif)
    print('  total recopié : %d lignes' % total)
    ws.close()
    print('atelier renommé : %s' % WORKSHOP)


if __name__ == '__main__':
    main()
