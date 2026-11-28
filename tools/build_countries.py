#!/usr/bin/env python3
"""Creates the pays table in the embedded base from the frozen
   tools/countries.json: every ISO 3166-1 alpha-2 country and
   territory, English name, population, official languages,
   currencies, area in km2, telephone calling codes, and the flag
   as an SVG document (uncompressed, ready for a vector renderer).
   Data sources: Wikidata (CC0) and the flag-icons collection (MIT).
   Usage: python3 tools/build_countries.py [path of the base]
   SPDX-License-Identifier: MIT."""
import base64
import gzip
import json
import os
import sqlite3
import sys

# the three list columns travel as compact JSON arrays: the Dart side
# decodes them with dart:convert, safer than a split on a separator


def json_list(values):
    return json.dumps(values, ensure_ascii=False, separators=(',', ':'))

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_DB = os.path.join(HERE, '..', 'assets', 'lestang_outils.db')
SOURCE = os.path.join(HERE, 'countries.json')
VERSION = '1.5.66'


def flag_svg(entry):
    """decoded SVG document, or None when the flag is missing"""
    blob = entry.get('drapeau')
    if not blob:
        return None
    return gzip.decompress(base64.b64decode(blob)).decode()


def main():
    db = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_DB
    rows = json.load(open(SOURCE))
    c = sqlite3.connect(db)
    c.execute('drop table if exists pays')
    c.execute(
        'create table pays('
        'code TEXT PRIMARY KEY, nom TEXT, population INTEGER,'
        ' langues TEXT, monnaies TEXT, superficie REAL,'
        ' indicatifs TEXT, drapeau TEXT)')
    c.executemany(
        'insert into pays(code, nom, population, langues, monnaies,'
        ' superficie, indicatifs, drapeau) values(?,?,?,?,?,?,?,?)',
        [(
            e['c2'],
            e['nom'],
            e['population'],
            json_list(e['langues']),
            json_list(e['monnaies']),
            e['superficie'],
            json_list(e['indicatifs']),
            flag_svg(e),
        ) for e in rows])
    c.execute("update meta set valeur=? where cle='version'", (VERSION,))
    c.commit()
    c.close()
    c = sqlite3.connect(db)
    c.execute('vacuum')
    c.close()
    flags = sum(1 for e in rows if e.get('drapeau'))
    print('pays table built: %d entries, %d flags, base %s' % (
        len(rows), flags, db))


if __name__ == '__main__':
    main()

