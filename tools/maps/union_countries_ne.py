#!/usr/bin/env python3
"""Rebuilds the country layers of the Union card of geo.db from the
   Natural Earth scales ( lot 176 ): six layers replace the five hand
   digitised ones of raw.json, membres-110m, membres-50m, membres-10m
   and autres-110m, autres-50m, autres-10m, one ISO 3166-1 alpha-2
   label per ring; the painter of the card answers the scale of its
   bar, the coarse outlines at rest, the fine ones on the approach.
   The compressed layer travels as one base64 file
   ( union-countries-ne.b64 ) built by union_borders_ne_prepare.py
   from the Natural Earth GeoJSONs; the file never travels in the
   depot, the gravure builds it once on the machine that runs it.
   Usage: python3 tools/maps/union_countries_ne.py [path of geo.db]
   SPDX-License-Identifier: MIT."""
import base64
import gzip
import os
import sqlite3
import struct
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
CHEMIN = os.path.join(ICI, 'union-countries-ne.b64')
DB_DEFAUT = os.path.join(ICI, '..', '..', 'assets', 'db', 'geo.db')

MEMBRES = set('AT BE BG CY CZ DE DK EE ES FI FR GR HR HU IE IT LT LU '
              'LV MT NL PL PT RO SE SI SK'.split())
ECHELLES = ('110m', '50m', '10m')
ANCIENNES = ('members', 'others', 'hors-ue', 'hors-ue-2', 'hors-ue-3')


def charge():
    """the decoded payload, built once by the prepare when missing"""
    if not os.path.exists(CHEMIN):
        print('  union-countries-ne.b64 absent : telechargement Natural Earth')
        sys.path.insert(0, ICI)
        import union_borders_ne_prepare
        union_borders_ne_prepare.main()
    return gzip.decompress(base64.b64decode(open(CHEMIN).read().strip()))


def fill(path):
    """(Re)writes the six country layers of the Union card."""
    data = charge()
    c = sqlite3.connect(path)
    for couche in ANCIENNES:
        c.execute("delete from features where map='european-union' and layer=?",
                  (couche,))
    i = 0
    total, sommets = 0, 0
    for echelle in ECHELLES:
        membres, autres = [], []
        n = struct.unpack_from('<I', data, i)[0]
        i += 4
        for _ in range(n):
            l = data[i]
            i += 1
            label = data[i:i + l].decode('ascii')
            i += l
            compte = struct.unpack_from('<I', data, i)[0]
            i += 4
            geom = struct.pack('<I', compte) + data[i:i + 8 * compte]
            i += 8 * compte
            (membres if label in MEMBRES else autres).append(
                (label, compte, geom))
            sommets += compte
        for couche, rangs in (('membres-' + echelle, membres),
                             ('autres-' + echelle, autres)):
            c.executemany(
                "insert into features(map, layer, label, n, geom)"
                " values('european-union',?,?,?,?)",
                [(couche, r[0], r[1], r[2]) for r in rangs])
            total += len(rangs)
    c.commit()
    c.close()
    return total, sommets


def main():
    db = sys.argv[1] if len(sys.argv) > 1 else DB_DEFAUT
    couches, sommets = fill(db)
    print('UE pays Natural Earth : %d anneaux, %d sommets' % (
        couches, sommets))


if __name__ == '__main__':
    main()
