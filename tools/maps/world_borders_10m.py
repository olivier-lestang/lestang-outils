#!/usr/bin/env python3
"""Rebuilds the world border layer of geo.db at the 1:10M
   precision: Natural Earth 1:10M country rings simplified with a
   0.008 degree Douglas-Peucker tolerance, about 218 000 vertices,
   twenty times the 110M layer it replaces; the holes keep their
   orientation so the filled land still shows them.
   The compressed layer travels as base64 fragments
   ( world-borders-10m.b64.part* ) joined here.
   Usage: python3 tools/maps/world_borders_10m.py [path of geo.db]
   SPDX-License-Identifier: MIT."""
import base64
import glob
import gzip
import os
import sqlite3
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_DB = os.path.join(HERE, '..', '..', 'assets', 'db', 'geo.db')
PREFIX = os.path.join(HERE, 'world-borders-10m.b64')
VERSION = '1.6.0'


def payload():
    """the base64 layer: one file, or the fragments joined in order"""
    if os.path.exists(PREFIX):
        text = open(PREFIX).read()
    else:
        parts = sorted(glob.glob(PREFIX + '.part*'))
        if not parts:
            sys.exit('no base64 layer found next to this script')
        text = ''.join(open(p).read() for p in parts)
    return gzip.decompress(base64.b64decode(text.strip()))


def fill(path):
    """(Re)writes the 1:10M world border layer of geo.db at path."""
    data = payload()
    rings = []
    i = 0
    while i < len(data):
        n = struct.unpack_from('<i', data, i)[0]
        rings.append(data[i:i + 4 + 8 * n])
        i += 4 + 8 * n
    c = sqlite3.connect(path)
    c.execute("delete from features where map='monde' and layer='frontieres'")
    c.executemany(
        "insert into features(map, layer, label, n, geom)"
        " values('monde','frontieres','',?,?)",
        [(struct.unpack_from('<i', r, 0)[0], r) for r in rings])
    c.commit()
    c.close()
    return len(rings), sum(
        struct.unpack_from('<i', r, 0)[0] for r in rings)


def main():
    db = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_DB
    rings, vertices = fill(db)
    c = sqlite3.connect(db)
    c.execute("insert or replace into meta values('version', ?)", (VERSION,))
    c.commit()
    c.close()
    c = sqlite3.connect(db)
    c.execute('vacuum')
    c.close()
    print('world borders rebuilt: %d rings, %d vertices, base %s' % (
        rings, vertices, VERSION))


if __name__ == '__main__':
    main()
