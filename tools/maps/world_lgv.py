# -*- coding: utf-8 -*-
"""Les lignes a grande vitesse du monde entier ( lot 156 ).

Le lot 153 gravait une vingtaine de corridors traces a la main, des
lignes de trois a cinq points entre deux grandes gares : les vrais
traces vivent dans OpenStreetMap ( ODbL ), telecharges une fois puis
geles dans world-lgv.b64 ( gzip + base64, comme world-rivers.b64 ) :
  - chaque troncon railway=rail highspeed=yes ou maxspeed >= 250
    ( les Etats-Unis taguent en miles, le seuil monte a 240 km/h,
    l Acela reste la seule ligne du pays ), hors chantiers, depots
    et voies de service, simplifie a 0,01 degre ( Douglas-Peucker ) ;
  - le maglev de Shanghai, railway=monorail a 300 et 430 km/h, le
    SEUL maglev du monde en service commercial : le Chuo Shinkansen
    japonais vit comme chantier dans OSM, il ne grave rien ;
  - les gares : les noeuds railway=station a moins de deux
    kilometres d un troncon garde, le nom anglais quand il existe
    ( une vedette chinoise ou coreenne resterait muette ), le nom
    des lignes qui la servent dans info, comme les stations de
    transport de la carte de France.

Les LGV de la France et de l Union restent celles de la base,
converties en lon/lat comme au lot 153 : la couche monde/lgv se
reconstruit ENTIEREMENT a chaque passage ( idempotent ), les
gares vivent dans places, couche monde/lgv-stations.

Usage :
  python tools/maps/world_lgv.py --telecharger
      interroge Overpass ( miroirs en cascade, reprises ) et
      regenere world-lgv.b64 ; a lancer une fois, sur une machine
      connectee, avec de la patience ( quelques minutes ) ;
  python tools/maps/world_lgv.py
      tour a blanc : lit world-lgv.b64, imprime les comptages par
      pays et n ecrit rien ;
  python tools/maps/world_lgv.py --ecrire [chemin de geo.db]
      grave monde/lgv et monde/lgv-stations ( defaut
      assets/db/geo.db ), puis meta + versions.json.

SPDX-License-Identifier: MIT.
"""
import base64
import gzip
import json
import math
import os
import sys
import time
import urllib.parse
import urllib.request

ICI = os.path.dirname(os.path.abspath(__file__))
FIGE = os.path.join(ICI, 'world-lgv.b64')
MAGIC = 'LG1'
DP_EPS = 0.01      # degres, la maille des fleuves du lot 153
GARE_KM = 2.0      # une gare colle a son trace a moins de deux km
CELL = 0.05        # la maille de la grille de collage, en degres

MIROIRS = [
    'https://overpass.kumi.systems/api/interpreter',
    'https://overpass-api.de/api/interpreter',
    'https://overpass.private.coffee/api/interpreter',
    'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
]

# le miroir du dernier succes : la requete suivante l essaie en
# premier, un miroir qui repond reste devant
_gagnant = [0]

# un pays : le seuil en km/h ( le mini est local, la requete sert
# d un regex large puis le tri se fait ici ), puis ses boites (
# sud, ouest, nord, est ) ; les gros pays passent en tuiles, les
# troncons recoupes se dedupliquent par identifiant
PAYS = {
    'Chine': (250, [(17.0, 73.0, 33.0, 112.0),
                    (25.0, 95.0, 39.0, 118.0),
                    (32.0, 105.0, 45.0, 127.0),
                    (35.0, 79.0, 47.0, 105.0),
                    (38.0, 118.0, 52.0, 136.0)]),
    'Japon': (250, [(30.0, 129.0, 37.0, 137.0),
                    (35.0, 135.0, 42.0, 142.0),
                    (41.0, 140.0, 46.0, 146.0)]),
    'Coree': (250, [(33.0, 124.5, 38.7, 129.6)]),
    'Taiwan': (250, [(21.8, 118.0, 26.0, 122.5)]),
    'Turquie': (250, [(36.0, 26.0, 41.5, 45.0)]),
    'Arabie saoudite': (250, [(16.0, 34.0, 28.0, 48.0)]),
    'Maroc': (250, [(28.0, -13.0, 36.0, -1.0)]),
    'Ouzbekistan': (250, [(36.5, 55.0, 45.5, 70.0)]),
    'Indonesie': (250, [(-8.0, 105.0, -5.5, 110.0)]),
    'Etats-Unis': (240, [(35.0, -85.0, 45.0, -65.0)]),
    'Royaume-Uni': (250, [(50.0, -3.0, 53.5, 1.5)]),
    'Russie': (250, [(52.0, 29.0, 62.0, 50.0)]),
    'Inde': (250, [(18.0, 68.0, 24.5, 76.0)]),
}

# le maglev de Shanghai : la seule ligne a sustention magnetique en
# service commercial au monde, railway=monorail dans OSM
MAGLEV = ('Chine ( maglev )', (30.8, 121.3, 31.5, 122.0))


def requete(q):
    """Un POST Overpass : les miroirs tombent en cascade, seize
    essais au total ; un essai ne garde jamais la main plus de
    quatre minutes ( un miroir muet rend la main en une minute et
    demie, une grosse tuile de la Chine garde le temps de
    repondre )."""
    corps = urllib.parse.urlencode({'data': q}).encode('utf-8')
    derniere = None
    for essai in range(1, 17):
        i = (_gagnant[0] + essai - 1) % len(MIROIRS)
        url = MIROIRS[i]
        if essai <= 3:
            delai = 90
        elif essai <= 8:
            delai = 150
        else:
            delai = 240
        try:
            rq = urllib.request.Request(
                url, corps,
                {'User-Agent': 'lestang-outils/1.0 ( LGV du monde )'})
            with urllib.request.urlopen(rq, timeout=delai) as r:
                _gagnant[0] = i
                return json.loads(r.read().decode('utf-8'))
        except Exception as e:
            derniere = e
            print('  miroir muet ( %s ), essai %d a %d s : %s'
                  % (url.split('/')[2], essai, delai, e))
            time.sleep(min(20, 2 * essai))
    raise SystemExit('Overpass ne repond plus : %s' % derniere)


def regex_vitesse(mini):
    """Le regex cote serveur, large : le tri fin se fait ici. Le
    suffixe mph reste accepte, les valeurs a trois chiffres et plus
    se ramennent en km/h a la lecture."""
    if mini <= 240:
        return '^(1[5-9][0-9]|2[0-9]{2}|[3-9][0-9]{2})( mph)?$'
    return '^(2[4-9][0-9]|[3-9][0-9]{2})( mph)?$'


def en_kmh(brut, pays):
    """La balise maxspeed en km/h : les miles se convertissent, les
    Etats-Unis taguent en miles meme sans le suffixe."""
    v = str(brut).strip()
    n = ''
    for c in v:
        if c.isdigit():
            n += c
        else:
            break
    if not n:
        return 0.0
    miles = v.lower().endswith('mph') or pays == 'Etats-Unis'
    return int(n) * (1.609 if miles else 1.0)


def garde(tags, pays, mini):
    """Vrai quand le troncon est une ligne a grande vitesse en
    service : highspeed=yes suffit ( les troncons lents d un
    Shinkansen gardent leur ligne ), sinon la vitesse lue doit
    depasser le seuil ; les voies de service, les depots, les
    chantiers et les lignes mortes partent."""
    if tags.get('railway') != 'rail':
        return False
    if tags.get('highspeed') != 'yes':
        if 'maxspeed' not in tags:
            return False
        if en_kmh(tags['maxspeed'], pays) < mini:
            return False
    if tags.get('service') in ('siding', 'spur', 'yard',
                               'crossover', 'industry'):
        return False
    if tags.get('usage') in ('industrial', 'military', 'test',
                             'tourism'):
        return False
    if tags.get('construction') or tags.get('disused') == 'yes' \
            or tags.get('abandoned') == 'yes':
        return False
    return True


def nom_de(tags):
    """Le nom d affichage : l anglais d abord, la vedette locale
    sinon, la ligne sans nom reste muette."""
    return (tags.get('name:en') or tags.get('name') or '').strip()


def boite_txt(boite):
    return '(%s,%s,%s,%s)' % boite


def telecharger():
    """Interroge Overpass pays par pays puis fige le resultat."""
    from world_overlays import dp
    lignes, gares = [], []
    vus_troncons, vus_sorties = set(), set()

    def chercher(pays, mini, boites, monorail=False):
        total, total_gares = 0, 0
        nos_lignes = []
        vus_noeuds = set()
        for boite in boites:
            bb = boite_txt(boite)
            if monorail:
                q = ('[out:json][timeout:300];'
                     'way["railway"="monorail"]["maxspeed"~"%s"]%s;'
                     'out geom;' % (regex_vitesse(mini), bb))
            else:
                q = ('[out:json][timeout:300];'
                     '(way["railway"="rail"]["highspeed"="yes"]%s;'
                     'way["railway"="rail"]["maxspeed"~"%s"]%s;);'
                     'out geom;'
                     % (bb, regex_vitesse(mini), bb))
            r = requete(q)
            for el in r.get('elements', []):
                if el.get('type') != 'way':
                    continue
                if el['id'] in vus_troncons:
                    continue
                if monorail:
                    ok = en_kmh(el.get('tags', {}).get('maxspeed', ''),
                                pays) >= mini
                else:
                    ok = garde(el.get('tags', {}), pays, mini)
                if not ok:
                    continue
                pts = [(g['lon'], g['lat'])
                       for g in el.get('geometry', [])]
                if len(pts) < 2:
                    continue
                vus_troncons.add(el['id'])
                simple = dp(pts, DP_EPS)
                if len(simple) < 2:
                    continue
                nos_lignes.append({'pays': pays,
                                   'nom': nom_de(el.get('tags', {})),
                                   'pts': simple})
                total += 1
            # les gares de la boite : elles se collent apres au
            # reseau du pays, par une grille de cellules
            q = ('[out:json][timeout:300];'
                 'node["railway"~"^(station|halt)$"]%s;out;' % bb)
            r = requete(q)
            for el in r.get('elements', []):
                if el.get('type') != 'node' or el['id'] in vus_noeuds:
                    continue
                vus_noeuds.add(el['id'])
                nos_lignes.append({'gare': True, 'pays': pays,
                                   'id': el['id'],
                                   'nom': nom_de(el.get('tags', {})),
                                   'x': el['lon'], 'y': el['lat']})
        # le collage : chaque gare garde les lignes a moins de deux
        # kilometres, leurs noms rejoignent info ; la grille couvre
        # les sommets ET les segments ( la simplification de
        # Douglas-Peucker allonge les segments, une gare entre deux
        # sommets espaces doit trouver sa ligne ), la distance se
        # mesure au segment, pas au sommet
        grille = {}
        for i, l in enumerate(nos_lignes):
            if 'gare' in l:
                continue
            pts = l['pts']
            for x, y in pts:
                c = (int(math.floor(x / CELL)), int(math.floor(y / CELL)))
                grille.setdefault(c, []).append(i)
            for k in range(len(pts) - 1):
                x1, y1 = pts[k]
                x2, y2 = pts[k + 1]
                pas = max(1, int(math.hypot(x2 - x1, y2 - y1)
                                 / (CELL / 2.0)))
                for s in range(1, pas):
                    x = x1 + (x2 - x1) * s / pas
                    y = y1 + (y2 - y1) * s / pas
                    c = (int(math.floor(x / CELL)),
                         int(math.floor(y / CELL)))
                    grille.setdefault(c, []).append(i)
        for g in [l for l in nos_lignes if 'gare' in l]:
            cx, cy = int(math.floor(g['x'] / CELL)), \
                int(math.floor(g['y'] / CELL))
            proches = set()
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    for i in grille.get((cx + dx, cy + dy), ()):
                        l = nos_lignes[i]
                        d = min(dist_seg_km(g['x'], g['y'],
                                            l['pts'][k][0], l['pts'][k][1],
                                            l['pts'][k + 1][0],
                                            l['pts'][k + 1][1])
                                for k in range(len(l['pts']) - 1))
                        if d <= GARE_KM:
                            proches.add(i)
            if not proches:
                continue
            # une gare deja gravee par un autre panier pays ne se
            # grave pas deux fois ( Shanghai telechargee par la
            # Chine puis par le maglev )
            cle = (g['nom'], round(g['x'], 4), round(g['y'], 4))
            if cle in vus_sorties:
                continue
            vus_sorties.add(cle)
            noms = []
            for i in proches:
                n = nos_lignes[i]['nom']
                if n and n not in noms:
                    noms.append(n)
            gares.append({'pays': pays, 'nom': g['nom'],
                          'x': round(g['x'], 6), 'y': round(g['y'], 6),
                          'info': ', '.join(noms[:3])})
            total_gares += 1
        lignes.extend([l for l in nos_lignes if 'gare' not in l])
        print('%s : %d troncons, %d gares'
              % (pays, total, total_gares))

    for pays, (mini, boites) in PAYS.items():
        chercher(pays, mini, boites)
    chercher(MAGLEV[0], 300, [MAGLEV[1]], monorail=True)

    corps = json.dumps({'lignes': lignes, 'gares': gares},
                       ensure_ascii=False, indent=1)
    brut = base64.b64encode(gzip.compress(corps.encode('utf-8')))
    with open(FIGE, 'wb') as f:
        f.write(MAGIC.encode('ascii') + b'\n')
        for i in range(0, len(brut), 76):
            f.write(brut[i:i + 76] + b'\n')
    print('world-lgv.b64 regenere : %d lignes, %d gares, %d octets'
          % (len(lignes), len(gares), os.path.getsize(FIGE)))


def dist_seg_km(px, py, x1, y1, x2, y2):
    """Distance approchee d un point a un segment, en kilometres (
    equirectangulaire : le collage des gares n a pas besoin de la
    grande precision )."""
    mx = (x1 + x2 + 2.0 * px) / 4.0 * math.pi / 180.0
    kx, ky = 111.32 * math.cos(mx), 110.57
    ax, ay = (px - x1) * kx, (py - y1) * ky
    bx, by = (x2 - x1) * kx, (y2 - y1) * ky
    L = bx * bx + by * by
    if L < 1e-12:
        return math.hypot(ax, ay)
    t = max(0.0, min(1.0, (ax * bx + ay * by) / L))
    return math.hypot(ax - t * bx, ay - t * by)


def lire_figes():
    """Les lignes et les gares gelees de world-lgv.b64."""
    with open(FIGE, 'rb') as f:
        brut = f.read()
    lignes = brut.split(b'\n')
    if lignes[0].decode('ascii', 'replace').strip() != MAGIC:
        raise SystemExit('world-lgv.b64 : format inconnu')
    corps = gzip.decompress(
        base64.b64decode(b''.join(lignes[1:])))
    return json.loads(corps.decode('utf-8'))


def comptages():
    """Le tour a blanc : les comptages par pays, rien d ecrit."""
    data = lire_figes()
    par_pays = {}
    for l in data['lignes']:
        p = par_pays.setdefault(l['pays'], [0, 0])
        p[0] += 1
        p[1] += len(l['pts'])
    for g in data['gares']:
        par_pays.setdefault(g['pays'], [0, 0])
    total_pts = 0
    for pays in list(PAYS) + [MAGLEV[0]]:
        tr, pts = par_pays.get(pays, [0, 0])
        total_pts += pts
        nb = len([g for g in data['gares'] if g['pays'] == pays])
        print('%-18s %5d troncons %8d points %5d gares'
              % (pays, tr, pts, nb))
    print('total : %d lignes, %d points, %d gares'
          % (len(data['lignes']), total_pts, len(data['gares'])))
    print('gravure : monde/lgv recoit ces lignes plus celles de la'
          ' France et de l Union, monde/lgv-stations les %d gares'
          % len(data['gares']))


def ecrire(chemin):
    """Grave monde/lgv ( France + Union + le monde ) et
    monde/lgv-stations, puis meta + versions.json."""
    import sqlite3
    from world_overlays import blob, debloc, en_lalon
    data = lire_figes()
    db = sqlite3.connect(chemin)

    # 1. monde/lgv se reconstruit en entier : les lignes de la
    # France et de l Union en lon/lat ( lot 153 ), puis le monde
    db.execute("DELETE FROM features WHERE map='monde'"
               " AND layer='lgv'")
    total_fu = 0
    for carte in ('france', 'union'):
        for label, n, g in db.execute(
                "SELECT label, n, geom FROM features WHERE"
                " map=? AND layer='lgv'", (carte,)):
            pts = en_lalon(debloc(g))
            db.execute("INSERT INTO features(map, layer, label,"
                        " n, geom) VALUES('monde','lgv',?,?,?)",
                        (label, len(pts), blob(pts)))
            total_fu += 1
    for l in data['lignes']:
        pts = [(p[0], p[1]) for p in l['pts']]
        db.execute("INSERT INTO features(map, layer, label, n,"
                    " geom) VALUES('monde','lgv',?,?,?)",
                    (l['nom'], len(pts), blob(pts)))
    total = db.execute("SELECT count(*) FROM features WHERE"
                       " map='monde' AND layer='lgv'").fetchone()[0]
    print('monde/lgv : %d lignes ( dont %d France et Union,'
          ' %d du monde )'
          % (total, total_fu, len(data['lignes'])))

    # 2. les gares : la couche de points monde/lgv-stations
    db.execute("DELETE FROM places WHERE map='monde'"
               " AND layer='lgv-stations'")
    for g in data['gares']:
        db.execute("INSERT INTO places VALUES(?,?,?,?,?,?)",
                   ('monde', 'lgv-stations', g['nom'],
                    g['x'], g['y'], g['info']))
    nb = db.execute("SELECT count(*) FROM places WHERE"
                    " map='monde' AND layer='lgv-stations'"
                    ).fetchone()[0]
    print('monde/lgv-stations : %d gares' % nb)

    db.commit()
    db.close()

    # 3. l empreinte de meta et le manifeste versions.json : la
    # copie installee de l utilisateur se rafraichit seule
    outils = os.path.abspath(os.path.join(ICI, '..'))
    sys.path.insert(0, outils)
    import db_versions
    db_versions.manifeste(os.path.join(outils, '..', 'assets', 'db'))


def main():
    args = sys.argv[1:]
    if '--telecharger' in args:
        telecharger()
    elif '--ecrire' in args:
        chemin = None
        for a in args:
            if not a.startswith('--'):
                chemin = a
        ecrire(chemin or os.path.join(ICI, '..', '..', 'assets',
                                      'db', 'geo.db'))
    else:
        if not os.path.exists(FIGE):
            raise SystemExit('world-lgv.b64 manque : lancez'
                             ' --telecharger sur une machine'
                             ' connectee')
        comptages()


if __name__ == '__main__':
    main()
