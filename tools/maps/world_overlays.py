# -*- coding: utf-8 -*-
"""Les calques « fleuves » et « lgv » de la carte du monde ( lot 153 ).

La carte du monde empruntait les couches de l Union ( lot 152 ) : le
peintre les dessinait toujours, les boutons n y changeaient rien, et
le monde n avait ni Amazone ni Shinkansen. Les deux couches vivent
maintenant dans geo.db, en lon/lat bruts comme le reste de la carte :

  - monde/fleuves : les fleuves et grands fleuves de l Union repris
    en lon/lat ( x / cos 46.245 ), plus les fleuves du monde entier
    tires de Natural Earth 10m rivers lake centerlines ( domaine
    public ), rangs 1 a 6, simplifies a 0,01 degre ( Douglas-Peucker ),
    les lignes entierement en Europe ecartees car l Union les couvre
    deja ;
  - monde/lgv : les lignes a grande vitesse de la France et de l Union
    reprises en lon/lat, plus les grandes lignes hors d Europe tracees
    a la main ( Shinkansen, lignes chinoises, KTX, THSR, Haramain, Al
    Boraq, Whoosh, Afrosiyob, Acela ).

Le trace Natural Earth derive vit gele dans world-rivers.b64 (
gzip + base64, comme les autres donnees de ce dossier ) : la base se
reconstruit sans reseau. La route artefact de Lausanne a Luxembourg
qui coupait la France ( 14 points, routes-voisins-brutes ) part au
passage, et l anneau de la Corse rejoint les frontieres des regions.
L empreinte de meta et le manifeste versions.json se gravent a la fin,
la copie installee de l utilisateur se rafraichit seule.

Usage :
  python tools/maps/world_overlays.py [chemin de geo.db]
      applique les quatre changements a la base ( defaut
      assets/db/geo.db ), enleurs, puis grave meta + versions.json ;
  python tools/maps/world_overlays.py --frozen ne_10m.zip
      regenere world-rivers.b64 depuis le zip Natural Earth.

SPDX-License-Identifier: MIT.
"""
import base64
import gzip
import math
import os
import sqlite3
import struct
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
DEFAUT = os.path.join(ICI, '..', '..', 'assets', 'db', 'geo.db')
FIGE = os.path.join(ICI, 'world-rivers.b64')
MAGIC = b'NE1'

COS = math.cos(46.245 * math.pi / 180.0)

# l Europe de l Union couvre deja ses fleuves : les lon/lat de ce
# cadre restent exclus du trace Natural Earth
EUROPE = (-24.0, 48.0, 30.0, 72.0)  # lon min, lon max, lat min, lat max


def blob(pts):
    """Une geometrie de features : u32 nombre de points puis paires de
    float32 absolus, le format de lib/core/database.dart."""
    b = [struct.pack('<I', len(pts))]
    for x, y in pts:
        b.append(struct.pack('<f', x))
        b.append(struct.pack('<f', y))
    return b''.join(b)


def debloc(g):
    n = struct.unpack_from('<I', g)[0]
    pts = []
    for i in range(n):
        x, y = struct.unpack_from('<ff', g, 4 + 8 * i)
        pts.append((x, y))
    return pts


def boite(pts):
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    return min(xs), min(ys), max(xs), max(ys)


def dp(pts, eps):
    """Douglas-Peucker sur des couples ( lon, lat ), epsilon en
    degres, recursif, deterministe."""
    if len(pts) < 3:
        return pts
    x0, y0 = pts[0]
    x1, y1 = pts[-1]
    dx, dy = x1 - x0, y1 - y0
    L = dx * dx + dy * dy
    best, cut = -1.0, 0
    for i in range(1, len(pts) - 1):
        px, py = pts[i]
        if L < 1e-12:
            d = math.hypot(px - x0, py - y0)
        else:
            t = max(0.0, min(1.0, ((px - x0) * dx + (py - y0) * dy) / L))
            d = math.hypot(px - x0 - t * dx, py - y0 - t * dy)
        if d > best:
            best, cut = d, i
    if best <= eps:
        return [pts[0], pts[-1]]
    return dp(pts[:cut + 1], eps)[:-1] + dp(pts[cut:], eps)


def lire_shp(chemin_shp, chemin_dbf):
    """Le shapefile Natural Earth : pour chaque enregistrement, son
    scalerank et la liste de ses parties ( chacune une liste de
    couples ( lon, lat ) ). Les shapefiles polylignes se lisent par
    tranches d octets, l encodage des dbf est du latin1."""
    dbf = open(chemin_dbf, 'rb').read()
    nrec = struct.unpack_from('<I', dbf, 4)[0]
    hlen = struct.unpack_from('<H', dbf, 8)[0]
    rlen = struct.unpack_from('<H', dbf, 10)[0]
    i, champs = 32, []
    while dbf[i] != 0x0D:
        champs.append((dbf[i:i + 11].rstrip(b'\x00').decode(),
                       dbf[i + 16]))
        i += 32
    rangs = []
    off = hlen
    for r in range(nrec):
        rec = dbf[off + r * rlen:off + (r + 1) * rlen]
        p = 1
        vals = {}
        for nom, lg in champs:
            vals[nom] = rec[p:p + lg].decode('latin1').strip()
            p += lg
        try:
            rangs.append(int(vals['scalerank']))
        except ValueError:
            rangs.append(99)
    shp = open(chemin_shp, 'rb').read()
    p, out = 100, []  # l en-tete du shapefile fait cent octets
    r = 0
    while p + 8 <= len(shp) and r < len(rangs):
        taille = struct.unpack_from('>I', shp, p + 4)[0] * 2
        corps = shp[p + 8:p + 8 + taille]
        p += 8 + taille
        if struct.unpack_from('<I', corps, 0)[0] != 3:  # 3 = polyligne
            r += 1
            continue
        nb_troncons = struct.unpack_from('<I', corps, 36)[0]
        nb_pts = struct.unpack_from('<I', corps, 40)[0]
        troncons = [struct.unpack_from('<I', corps, 44 + 4 * k)[0]
                    for k in range(nb_troncons)]
        parties = []
        for k in range(nb_troncons):
            debut = troncons[k]
            fin = troncons[k + 1] if k + 1 < nb_troncons else nb_pts
            pts = [struct.unpack_from('<dd', corps,
                                      44 + 4 * nb_troncons + 16 * j)
                   for j in range(debut, fin)]
            parties.append(pts)
        out.append((rangs[r], parties))
        r += 1
    return out


def figer(zip_chemin):
    """Regenere world-rivers.b64 depuis le zip Natural Earth : rangs 1
    a 6, chaque partie simplifiee a 0,01 degre, ordre du fichier, le
    tout gele en gzip + base64 pour reconstruire sans reseau."""
    import zipfile
    zf = zipfile.ZipFile(zip_chemin)
    shp = [n for n in zf.namelist() if n.endswith('.shp')][0]
    dbf = [n for n in zf.namelist() if n.endswith('.dbf')][0]
    corps_shp = zf.read(shp)
    corps_dbf = zf.read(dbf)
    # lire_shp lit des chemins : deux fichiers temporaires suffisent
    import tempfile
    with tempfile.TemporaryDirectory() as tmp:
        ps = os.path.join(tmp, 'ne.shp')
        pd = os.path.join(tmp, 'ne.dbf')
        open(ps, 'wb').write(corps_shp)
        open(pd, 'wb').write(corps_dbf)
        entrees = lire_shp(ps, pd)
    lignes = []
    for rang, parties in entrees:
        if rang < 1 or rang > 6:
            continue
        for pts in parties:
            simple = dp(pts, 0.01)
            if len(simple) >= 2:
                lignes.append(simple)
    corps = [MAGIC, struct.pack('<H', len(lignes))]
    for ligne in lignes:
        corps.append(struct.pack('<H', len(ligne)))
        for x, y in ligne:
            corps.append(struct.pack('<ff', x, y))
    # les lignes de 76 caracteres evitent la troncature des lecteurs
    # de fichiers qui coupent au-dela de 64k ( le piege du lot 137 )
    brut = base64.b64encode(gzip.compress(b''.join(corps)))
    with open(FIGE, 'wb') as f:
        for i in range(0, len(brut), 76):
            f.write(brut[i:i + 76] + b'\n')
    print('world-rivers.b64 regenere : %d fleuves' % len(lignes))
    return lignes


def lire_figes():
    """Les fleuves geles de world-rivers.b64, listes de couples."""
    corps = gzip.decompress(
        base64.b64decode(open(FIGE, 'rb').read()))
    if corps[:3] != MAGIC:
        raise SystemExit('world-rivers.b64 : format inconnu')
    n = struct.unpack_from('<H', corps, 3)[0]
    p, lignes = 5, []
    for _ in range(n):
        m = struct.unpack_from('<H', corps, p)[0]
        p += 2
        pts = [struct.unpack_from('<ff', corps, p + 8 * k)
               for k in range(m)]
        p += 8 * m
        lignes.append(pts)
    return lignes


# les grandes lignes a grande vitesse hors d Europe, tracees a la
# main : quelques points chacune, le monde se lit au niveau du
# continent, la France et l Union vivent deja dans la base
LGV_MONDE = [
    # Japon : Tokaido, Sanyo, Kyushu, Tohoku
    [(139.77, 35.68), (137.4, 34.7), (136.9, 35.17), (135.76, 35.0),
     (135.5, 34.7)],
    [(135.5, 34.7), (133.93, 34.66), (132.46, 34.4), (130.42, 33.59)],
    [(130.42, 33.59), (130.69, 32.81), (130.56, 31.6)],
    [(139.77, 35.68), (140.88, 38.26), (141.13, 39.7), (140.74, 40.82)],
    # Coree : Seoul - Busan
    [(126.97, 37.57), (127.43, 36.32), (128.6, 35.87), (129.08, 35.18)],
    # Taiwan : Taipei - Zuoying
    [(121.56, 25.03), (120.67, 24.15), (120.31, 22.69)],
    # Turquie : Ankara - Istanbul, Ankara - Konya
    [(32.86, 39.93), (30.52, 39.78), (28.98, 41.01)],
    [(32.86, 39.93), (32.49, 37.87)],
    # Arabie : Haramain, La Mecque - Medine
    [(39.83, 21.42), (39.19, 21.48), (39.61, 24.47)],
    # Maroc : Al Boraq, Tanger - Casablanca
    [(-5.83, 35.77), (-6.83, 34.02), (-7.59, 33.57)],
    # Indonesie : Whoosh, Jakarta - Bandung
    [(106.85, -6.2), (107.61, -6.92)],
    # Ouzbekistan : Afrosiyob, Tachkent - Boukhara
    [(69.28, 41.31), (66.94, 39.65), (64.42, 39.77)],
    # Etats-Unis : Acela, Boston - Washington
    [(-71.06, 42.36), (-74.01, 40.71), (-75.16, 39.95),
     (-76.61, 39.29), (-77.04, 38.9)],
    # Chine : Beijing - Shanghai, Beijing - Guangzhou,
    # Harbin - Dalian, Zhengzhou - Xi an, Chengdu - Chongqing,
    # Guiyang - Guangzhou, Lanzhou - Urumqi, Shanghai - Kunming
    [(116.4, 39.9), (117.0, 36.65), (118.8, 32.06), (121.47, 31.23)],
    [(116.4, 39.9), (113.63, 34.75), (114.3, 30.6), (112.94, 28.23),
     (113.26, 23.13)],
    [(126.53, 45.8), (125.32, 43.88), (123.43, 41.8), (121.61, 38.91)],
    [(113.63, 34.75), (108.94, 34.34)],
    [(104.07, 30.57), (106.55, 29.56)],
    [(106.63, 26.65), (110.29, 25.27), (113.26, 23.13)],
    [(103.83, 36.06), (98.49, 39.74), (87.62, 43.83)],
    [(121.47, 31.23), (120.15, 30.27), (115.89, 28.68),
     (112.94, 28.23), (106.63, 26.65), (102.72, 25.04)],
]


def en_lalon(pts):
    """Les couches de la France et de l Union vivent en x = lon *
    cos 46.245, y = lat : la carte du monde reprend des lon/lat."""
    return [(x / COS, y) for x, y in pts]


def hors_europe(pts):
    """Vrai quand la ligne echappe au cadre europeen couvert par l
    Union : le trace Natural Earth garde le reste du monde. Seule
    une ligne ENTIEREMENT dans le cadre part : le Nil pousse jusqu a
    la latitude de la Mediterranee, l ecluser le coupait du Nil."""
    bx0, by0, bx1, by1 = boite(pts)
    return not (bx0 >= EUROPE[0] and bx1 <= EUROPE[1] and
                by0 >= EUROPE[2] and by1 <= EUROPE[3])


def remplir(chemin):
    if not os.path.exists(FIGE):
        raise SystemExit(
            'world-rivers.b64 manque : lancez --frozen avec le zip '
            'Natural Earth ne_10m_rivers_lake_centerlines.zip')
    fleuves_ne = lire_figes()
    db = sqlite3.connect(chemin)

    # 1. la route artefact de Lausanne a Luxembourg qui coupait la
    # France : quatorze points entre deux bords de l est du pays
    cible = db.execute(
        "SELECT rowid, geom FROM features WHERE map='european-union'"
        " AND layer='raw-neighbour-roads' AND n=14").fetchall()
    partis = 0
    for rid, g in cible:
        pts = debloc(g)
        x0, y0, x1, y1 = boite(pts)
        if 3.6 < x0 and x1 < 4.6 and 46.3 < y0 and y1 < 49.7:
            db.execute('DELETE FROM features WHERE rowid=?', (rid,))
            partis += 1
    print('routes artefacts supprimees : %d' % partis)

    # 2. l anneau de la Corse rejoint les frontieres des regions :
    # la couche regions n avait que 26 anneaux, la Corse manquait
    nb_regions = db.execute(
        "SELECT count(*) FROM features WHERE map='france'"
        " AND layer='regions'").fetchone()[0]
    if nb_regions < 27:
        corse = None
        for label, n, g in db.execute(
                "SELECT label, n, geom FROM features WHERE"
                " map='france' AND layer='outline'"):
            pts = debloc(g)
            x0, y0, x1, y1 = boite(pts)
            if 5.5 < x0 and x1 < 6.8 and 41.0 < y0 and y1 < 43.4:
                corse = (label, pts)
                break
        if corse is None:
            raise SystemExit('le contour de la Corse est introuvable')
        db.execute(
            "INSERT INTO features(map, layer, label, n, geom)"
            " VALUES('france', 'regions', ?, ?, ?)",
            (corse[0], len(corse[1]), blob(corse[1])))
        print('corse ajoutee aux regions : %d frontiere(s)' % (nb_regions + 1))
    else:
        print('corse deja present dans les regions')

    # 3. monde/fleuves : les fleuves de l Union en lon/lat plus les
    # fleuves du monde entier de Natural Earth, l Europe reste a l
    # Union, chaque passage remplace la couche entiere
    db.execute("DELETE FROM features WHERE map='world'"
               " AND layer='rivers'")
    total = 0
    for couche in ('rivers', 'main-rivers'):
        for label, n, g in db.execute(
                "SELECT label, n, geom FROM features WHERE"
                " map='european-union' AND layer=?", (couche,)):
            pts = en_lalon(debloc(g))
            db.execute(
                "INSERT INTO features(map, layer, label, n, geom)"
                " VALUES('world', 'rivers', ?, ?, ?)",
                (label, len(pts), blob(pts)))
            total += 1
    ne = 0
    for pts in fleuves_ne:
        if not hors_europe(pts):
            continue
        db.execute(
            "INSERT INTO features(map, layer, label, n, geom)"
            " VALUES('world', 'rivers', '', ?, ?)",
            (len(pts), blob(pts)))
        ne += 1
    print('monde/fleuves : %d lignes ( dont %d Natural Earth )'
          % (total + ne, ne))

    # 4. monde/lgv : les LGV de la France et de l Union en lon/lat
    # plus les grandes lignes hors d Europe tracees a la main
    db.execute("DELETE FROM features WHERE map='world' AND layer='lgv'")
    total = 0
    for carte in ('france', 'european-union'):
        for label, n, g in db.execute(
                "SELECT label, n, geom FROM features WHERE map=?"
                " AND layer='lgv'", (carte,)):
            pts = en_lalon(debloc(g))
            db.execute(
                "INSERT INTO features(map, layer, label, n, geom)"
                " VALUES('world', 'lgv', ?, ?, ?)",
                (label, len(pts), blob(pts)))
            total += 1
    for pts in LGV_MONDE:
        db.execute(
            "INSERT INTO features(map, layer, label, n, geom)"
            " VALUES('world', 'lgv', '', ?, ?)",
            (len(pts), blob(pts)))
        total += 1
    print('monde/lgv : %d lignes' % total)

    db.commit()

    # 5. l empreinte de meta et le manifeste versions.json : la copie
    # installee de l utilisateur se rafraichit au premier lancement
    db.close()
    outils = os.path.abspath(os.path.join(ICI, '..'))
    sys.path.insert(0, outils)
    import db_versions
    db_versions.manifeste(
        os.path.join(outils, '..', 'assets', 'db'))


if __name__ == '__main__':
    if len(sys.argv) > 1 and sys.argv[1] == '--frozen':
        figer(sys.argv[2])
    else:
        remplir(sys.argv[1] if len(sys.argv) > 1 else DEFAUT)
