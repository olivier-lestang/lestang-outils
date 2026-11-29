# -*- coding: utf-8 -*-
"""Remplit les trois tables du HSK dans la base de l application, depuis
les fichiers transport de tools/ :
  - hsk_mots.tsv    : niveau, hanzi, pinyin, radical, sens anglais ;
  - hsk_francais.tsv: hanzi, sens francais ( CFDICT de Chine
                      Informations ) ;
  - hsk_traits.tsv  : caractere, medians des traits en base 36 (
                      Make Me a Hanzi, polices Arphic ).

Le script est idempotent : les trois tables sont recreees a chaque
appel, puis la version de la table meta passe a VERSION ( la meme valeur
que databaseVersion dans lib/database.dart : la copie installee par l
application est reprise depuis l asset si elle differe ).

Usage :
  python3 tools/hsk_to_db.py [base]      # par defaut assets/lestang_outils.db

build_db.py appelle aussi inject() : une reconstruction complete de la
base inclut le HSK.
SPDX-License-Identifier : MIT
"""
import os
import sqlite3
import sys

ICI = os.path.dirname(os.path.abspath(__file__))

# meme valeur que databaseVersion dans lib/database.dart et que build_db.py
VERSION = '1.5.67'


def _lignes(nom):
    with open(os.path.join(ICI, nom), encoding='utf-8') as f:
        for l in f:
            l = l.rstrip('\n')
            if l:
                yield l.split('\t')


def inject(db):
    """(Re)remplit les tables hsk_mots, hsk_francais et hsk_traits."""
    db.executescript('DROP TABLE IF EXISTS hsk_mots;'
                     'DROP TABLE IF EXISTS hsk_francais;'
                     'DROP TABLE IF EXISTS hsk_traits;')
    db.execute('CREATE TABLE hsk_mots(niveau INTEGER, hanzi TEXT, '
               'pinyin TEXT, radical TEXT, sens TEXT, '
               'PRIMARY KEY(niveau, hanzi))')
    db.execute('CREATE TABLE hsk_francais(hanzi TEXT PRIMARY KEY, '
               'sens TEXT)')
    db.execute('CREATE TABLE hsk_traits(car TEXT PRIMARY KEY, traits TEXT)')

    mots = [(int(c[0]), c[1], c[2], c[3], c[4])
            for c in _lignes('hsk_mots.tsv') if len(c) >= 5]
    francais = [(c[0], c[1])
                for c in _lignes('hsk_francais.tsv') if len(c) >= 2]
    traits = [(c[0], c[1])
              for c in _lignes('hsk_traits.tsv') if len(c) >= 2]
    db.executemany('INSERT INTO hsk_mots VALUES(?,?,?,?,?)', mots)
    db.executemany('INSERT INTO hsk_francais VALUES(?,?)', francais)
    db.executemany('INSERT INTO hsk_traits VALUES(?,?)', traits)
    db.execute('INSERT OR REPLACE INTO meta VALUES(?,?)',
               ('version', VERSION))
    db.commit()
    return len(mots), len(francais), len(traits)


if __name__ == '__main__':
    base = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
        ICI, '..', 'assets', 'lestang_outils.db')
    db = sqlite3.connect(base)
    n = inject(db)
    db.close()
    print('hsk_mots: %d, hsk_francais: %d, hsk_traits: %d, version: %s'
          % (n[0], n[1], n[2], VERSION))
