# -*- coding: utf-8 -*-
"""Construit assets/db/tiles.db : la geometrie monde couchee en tuiles.

Le lot 133 decoupe la couche 'frontieres' de la carte 'monde' en tuiles
geographiques, une grille de 2^z sur 2^z par niveau de zoom z = 0..8 :

  - chaque anneau est simplifie ( Douglas-Peucker ) a la precision du
    niveau, puis coupe par tuile : Sutherland-Hodgman pour le remplissage
    ( kind 'p', anneau ferme, les aretes de bord restent droites et
    restent invisibles dans la couleur du continent ), et les aretes
    ORIGINALES de l anneau pour le trait ( kind 'o', polylignes ouvertes :
    les aretes de coupe ne se tracent jamais, sinon chaque bord de
    tuile dessinerait une fausse frontiere ) ;

  - le peintre ne charge que les tuiles visibles : la carte complete ne
    passe plus par un chemin unique de plusieurs dizaines de megaoctets,
    la RAM et le CPU du rendu suivent la fenetre et non la planete ;

  - sans tiles.db l application retombe sur le tracé d avant, la tuile
    est une acceleration, jamais une dependance.

BLOB identique a features : u32 LE ( nombre de points ) puis paires
float32 LE. La table meta porte l empreinte db_versions, le manifeste
assets/db/versions.json est regenere a la fin ( toutes les bases ).

Usage : python tools/maps/build_tiles.py
SPDX-License-Identifier : MIT.
"""
import math
import os
import sqlite3
import struct
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ICI, '..'))

import db_versions

GEO = os.path.join(ICI, '..', '..', 'assets', 'db', 'geo.db')
TUILES = os.path.join(ICI, '..', '..', 'assets', 'db', 'tiles.db')

# les niveaux et leur tolerance de simplification en degres : la vue
# entiere du monde accepte un quart de degre ( moins de deux pixels a
# l echelle de la carte ), le zoom profond garde le detail du 1:10M
NIVEAUX = [0.25, 0.20, 0.15, 0.10, 0.06, 0.03, 0.015, 0.008, 0.004]

# la couche decoupee : les frontieres du monde, le cout dominant du rendu
CARTE = 'monde'
COUCHE = 'frontieres'

SCHEMA = """
PRAGMA journal_mode=OFF;
CREATE TABLE tiles(map TEXT, layer TEXT, z INTEGER, x INTEGER, y INTEGER,
                   kind TEXT, n INTEGER, geom BLOB);
CREATE INDEX tiles_case ON tiles(map, layer, z, x, y);
CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT);
"""


def lire_anneaux():
    """Les anneaux de la couche, dans l ordre de la base ( determinisme)."""
    db = sqlite3.connect('file:%s?mode=ro' % os.path.abspath(GEO), uri=True)
    lignes = db.execute(
        "SELECT label, n, geom FROM features WHERE map=? AND layer=?"
        " ORDER BY rowid", (CARTE, COUCHE)).fetchall()
    db.close()
    anneaux = []
    for label, n, geom in lignes:
        pts = struct.unpack('<%df' % (2 * n), geom[4:4 + 8 * n])
        anneaux.append((label, [(pts[2 * i], pts[2 * i + 1])
                                for i in range(n)]))
    return anneaux


def hausdorff(p, a, b):
    """Distance d un point au segment en lon/lat ( approximation plate)."""
    ax, ay = a
    bx, by = b
    dx, dy = bx - ax, by - ay
    l = dx * dx + dy * dy
    if l == 0:
        return math.hypot(p[0] - ax, p[1] - ay)
    t = max(0.0, min(1.0, ((p[0] - ax) * dx + (p[1] - ay) * dy) / l))
    return math.hypot(p[0] - (ax + t * dx), p[1] - (ay + t * dy))


def rdp(pts, eps):
    """Douglas-Peucker sur polyligne ouverte ( l anneau reste ouvert :
    le peintre referme lui-meme, la fermeture n est jamais stockee )."""
    if len(pts) < 3:
        return pts
    pile = [(0, len(pts) - 1)]
    garde = [False] * len(pts)
    garde[0] = garde[-1] = True
    while pile:
        a, b = pile.pop()
        d, k = 0.0, -1
        for i in range(a + 1, b):
            e = hausdorff(pts[i], pts[a], pts[b])
            if e > d:
                d, k = e, i
        if d > eps and k > 0:
            garde[k] = True
            pile.append((a, k))
            pile.append((k, b))
    return [p for p, g in zip(pts, garde) if g]


def simplifie_anneau(pts, eps):
    """Simplifie un anneau ferme : le point de depart reste, le point le
    plus eloigne de lui aussi, la coupure aux extremes evite qu un
    detail traverse la fermeture."""
    if len(pts) < 5 or eps <= 0:
        return pts
    k = max(range(1, len(pts)),
            key=lambda i: (pts[i][0] - pts[0][0]) ** 2 +
            (pts[i][1] - pts[0][1]) ** 2)
    haut = rdp(pts[:k + 1], eps)
    bas = rdp(pts[k:] + [pts[0]], eps)
    return haut[:-1] + bas[:-1]


def sh_rect(anneau, w, e, s, n):
    """Sutherland-Hodgman contre un rectangle : le resultat est ferme,
    les aretes ajoutees le long du bord restent droites."""
    p = list(anneau)
    for (axe, bornes) in ((0, (w, e)), (1, (s, n))):
        for cote in (0, 1):
            if not p:
                break
            q = []
            m = len(p)
            for i in range(m):
                c = p[i]
                d = p[(i + 1) % m]
                cs = c[axe] <= bornes[cote] if cote else c[axe] >= bornes[0]
                ds = d[axe] <= bornes[cote] if cote else d[axe] >= bornes[0]
                if cs and ds:
                    q.append(d)
                elif cs != ds:
                    t = (bornes[cote] - c[axe]) / (d[axe] - c[axe])
                    x = c[0] + (d[0] - c[0]) * t
                    y = c[1] + (d[1] - c[1]) * t
                    q.append((x, y))
                    if ds:
                        q.append(d)
            p = q
    return p


def sont_sur_bord(a, b, w, e, s, n, tol=1e-7):
    """Une arete du resultat SH coupee le long du bord de la tuile ?
    Les deux bouts sur la meme ligne de bord : arete de coupe, le
    bord droit d un continent est une vraie arete seulement si la
    source elle-meme la dessinait... et alors elle suit exactement
    le bord, invisible au trait pres."""
    return ((abs(a[0] - w) < tol and abs(b[0] - w) < tol) or
            (abs(a[0] - e) < tol and abs(b[0] - e) < tol) or
            (abs(a[1] - s) < tol and abs(b[1] - s) < tol) or
            (abs(a[1] - n) < tol and abs(b[1] - n) < tol))


def traits_originaux(frag, w, e, s, n):
    """Les polylignes ouvertes du fragment qui ne sont pas des aretes de
    coupe : le trait des tuiles ne dessine que la vraie frontiere."""
    morceaux = []
    cour = []
    m = len(frag)
    for i in range(m):
        a = frag[i]
        b = frag[(i + 1) % m]
        if sont_sur_bord(a, b, w, e, s, n):
            if len(cour) >= 2:
                morceaux.append(cour)
            cour = []
            continue
        if not cour:
            cour = [a, b]
        else:
            cour.append(b)
    if len(cour) >= 2:
        morceaux.append(cour)
    # le fragment entier d un seul tenant est un anneau ferme : le point
    # de depart revient a la fin, le trait referme comme le tracé d avant
    if len(morceaux) == 1 and len(morceaux[0]) == m:
        morceaux[0] = morceaux[0] + [morceaux[0][0]]
    return morceaux


def blob(pts):
    return struct.pack('<I', len(pts)) + struct.pack(
        '<%df' % (2 * len(pts)), *[c for p in pts for c in p])


def construis():
    anneaux = lire_anneaux()
    if os.path.exists(TUILES):
        os.remove(TUILES)
    db = sqlite3.connect(TUILES)
    db.executescript(SCHEMA)
    total = 0
    for z, eps in enumerate(NIVEAUX):
        g = 1 << z
        pas_lon = 360.0 / g
        pas_lat = 180.0 / g
        lignes = []
        for label, pts in anneaux:
            simple = simplifie_anneau(pts, eps)
            if len(simple) < 3:
                continue
            # les anneaux qui debordent de l antimeridien existent aussi
            # de l autre cote du globe : la copie decalee de 360 degres
            # remplit les tuiles ouest, la mer de Bering ne disparait
            # plus a l ouest du point de couture
            for k in (-360, 0, 360):
                lo = [p[0] + k for p in simple]
                if max(lo) < -180.0 or min(lo) > 180.0:
                    continue
                decal = [(p[0] + k, p[1]) for p in simple]
                la = [p[1] for p in decal]
                x0 = min(max(int((min(lo) + 180.0) / pas_lon), 0), g - 1)
                x1 = min(max(int((max(lo) + 180.0) / pas_lon), 0), g - 1)
                y0 = min(max(int((min(la) + 90.0) / pas_lat), 0), g - 1)
                y1 = min(max(int((max(la) + 90.0) / pas_lat), 0), g - 1)
                for x in range(x0, x1 + 1):
                    for y in range(y0, y1 + 1):
                        w = -180.0 + x * pas_lon
                        e = w + pas_lon
                        s = -90.0 + y * pas_lat
                        n = s + pas_lat
                        frag = sh_rect(decal, w, e, s, n)
                        if len(frag) < 3:
                            continue
                        lignes.append((CARTE, COUCHE, z, x, y, 'p',
                                       len(frag), blob(frag)))
                        for morceau in traits_originaux(frag, w, e, s, n):
                            lignes.append((CARTE, COUCHE, z, x, y, 'o',
                                           len(morceau), blob(morceau)))
        db.executemany(
            'INSERT INTO tiles(map, layer, z, x, y, kind, n, geom)'
            ' VALUES(?,?,?,?,?,?,?,?)', lignes)
        total += len(lignes)
        print('z=%d : %d lignes' % (z, len(lignes)))
    db.commit()
    db.close()
    print('tiles.db : %d lignes, %.1f Mo'
          % (total, os.path.getsize(TUILES) / 1e6))
    db_versions.manifeste(os.path.join(ICI, '..', 'assets', 'db'))
    print('empreinte tiles.db : %s' % db_versions.lue(TUILES))


if __name__ == '__main__':
    construis()
