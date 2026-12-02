#!/usr/bin/env python3
"""Creates the countries table of the geo.db base from the frozen
   tools/maps/countries.json: every ISO 3166-1 alpha-2 country and
   territory, English name, population, official languages,
   currencies, area in km2, telephone calling codes, and the flag
   as an SVG document (uncompressed, ready for a vector renderer).
   Data sources: Wikidata (CC0) and the flag-icons collection (MIT).
   Usage: python3 tools/maps/build_countries.py [path of geo.db]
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
DEFAULT_DB = os.path.join(HERE, '..', '..', 'assets', 'db', 'geo.db')
SOURCE = os.path.join(HERE, 'countries.json')
VERSION = '1.6.0'


def flag_svg(entry):
    """decoded SVG document, or None when the flag is missing"""
    blob = entry.get('drapeau')
    if not blob:
        return None
    return gzip.decompress(base64.b64decode(blob)).decode()


def fill(db):
    """(Re)fills the countries table of an open geo.db connection."""
    rows = json.load(open(SOURCE))
    db.execute('drop table if exists countries')
    db.execute(
        'create table countries('
        'code TEXT PRIMARY KEY, name TEXT, population INTEGER,'
        ' languages TEXT, currencies TEXT, area REAL,'
        ' calling_codes TEXT, flag TEXT)')
    db.executemany(
        'insert into countries(code, name, population, languages,'
        ' currencies, area, calling_codes, flag) values(?,?,?,?,?,?,?,?)',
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
    return len(rows), sum(1 for e in rows if e.get('drapeau'))


def main():
    db = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_DB
    entries, flags = fill(sqlite3.connect(db))
    c = sqlite3.connect(db)
    c.execute("insert or replace into meta values('version', ?)",
              (VERSION,))
    c.commit()
    c.close()
    c = sqlite3.connect(db)
    c.execute('vacuum')
    c.close()
    print('countries table built: %d entries, %d flags, base %s' % (
        entries, flags, db))


if __name__ == '__main__':
    main()
