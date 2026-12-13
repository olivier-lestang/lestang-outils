#!/usr/bin/env python3
"""Rebuilds the world country layer of geo.db at the 1:110M
   precision: the outer rings of Natural Earth admin_0_countries,
   about 12 000 vertices, one ISO 3166-1 alpha-2 label per ring.
   The layer never paints: the tap of the world card reads it to
   name the country under the finger and to fill the table of the
   selected countries. The compressed layer travels as one base64
   file ( world-countries-110m.b64 ) decoded here.
   Usage: python3 tools/maps/world_countries_110m.py [path of geo.db]
   SPDX-License-Identifier: MIT."""
import base64
import gzip
import os
import sqlite3
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_DB = os.path.join(HERE, '..', '..', 'assets', 'db', 'geo.db')
PATH = os.path.join(HERE, 'world-countries-110m.b64')
VERSION = '1.6.0'


def fill(path):
    """(Re)writes the 1:110M world country layer of geo.db at path."""
    data = gzip.decompress(base64.b64decode(open(PATH).read().strip()))
    rows = []
    i = 0
    while i < len(data):
        n = struct.unpack_from('<H', data, i)[0]
        i += 2
        label = data[i:i + n].decode('ascii')
        i += n
        count = struct.unpack_from('<I', data, i)[0]
        i += 4
        rows.append((label, count,
                     struct.pack('<I', count) + data[i:i + 8 * count]))
        i += 8 * count
    c = sqlite3.connect(path)
    c.execute("delete from features where map='world' and layer='countries'")
    c.executemany(
        "insert into features(map, layer, label, n, geom)"
        " values('world','countries',?,?,?)",
        rows)
    c.commit()
    c.close()
    return len(rows), sum(r[1] for r in rows)


def main():
    db = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_DB
    rings, vertices = fill(db)
    print('world countries rebuilt: %d rings, %d vertices' % (
        rings, vertices))


if __name__ == '__main__':
    main()
