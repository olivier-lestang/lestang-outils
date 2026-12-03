# -*- coding: utf-8 -*-
"""Les lignes a grande vitesse du monde entier ( lot 159 ).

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
  - les gares : le lot 156 gravait des points de station et la
    requete attrapait le metro et le tram avec ( vingt points pour
    le seul maglev de Shanghai, dont la moitie de stations de
    metro ). Le lot 159 grave les BORDURES des batiments : les
    polygones building=train_station et les aires railway=station,
    hors metro, tram, monorail et funiculaire, a moins de deux
    kilometres d un troncon garde. Une gare sans batiment dans OSM
    ne grave rien : elle reste sur sa ligne coloree, comme
    Lorraine TGV sur le site. Le format du gel passe de LG1 a LG2,
    le champ info des bulles part avec les points.

Les LGV de la France et de l Union restent celles de la base,
converties en lon/lat comme au lot 153 : la couche monde/lgv se
reconstruit ENTIEREMENT a chaque passage ( idempotent ), les gares
vivent dans features, couche monde/lgv-gares ( des anneaux ), et le
--ecrire efface aussi les points monde/lgv-stations du lot 156.
La gravure ne garde que les gares desservies ( lot 170 ) : un
batiment dont un sommet vit a moins de cent cinquante metres d un
segment du trace, la colle de deux kilometres du gel gardait aussi
les batiments qui longent la ligne sans l emprunter.

Usage :
  python tools/maps/world_lgv.py --telecharger
      interroge Overpass ( miroirs en cascade, reprises ) et
      regenere world-lgv.b64 ; a lancer une fois, sur une machine
      connectee, avec de la patience ( quelques minutes ) ;
  python tools/maps/world_lgv.py --gares-seules
      garde les lignes du gel actuel et ne retélécharge que les
      batiments de gares : la voie du lot 159, quand les lignes
      sont deja gelees ;
  python tools/maps/world_lgv.py [--telecharger|--gares-seules]
      --cache dossier
      garde chaque reponse brute d Overpass dans le dossier : une
      relance reprend la ou la precedente s est arretee, pratique
      quand les miroirs tombent ;
  python tools/maps/world_lgv.py
      tour a blanc : lit world-lgv.b64, imprime les comptages par
      pays et n ecrit rien ;
  python tools/maps/world_lgv.py --ecrire [chemin de geo.db]
      grave monde/lgv et monde/lgv-gares ( defaut
      assets/db/geo.db ), ne grave que les gares desservies ( colle
      de cent cinquante metres, lot 170 ), efface
      monde/lgv-stations, puis meta + versions.json.

SPDX-License-Identifier: MIT.
"""
import base64
import gzip
import hashlib
import json
import math
import os
import sys
import time
import urllib.parse
import urllib.request

ICI = os.path.dirname(os.path.abspath(__file__))
FIGE = os.path.join(ICI, 'world-lgv.b64')
MAGIC = 'LG2'
DP_EPS = 0.01      # degres, la maille des fleuves du lot 153
GARE_KM = 2.0      # une gare colle a son trace a moins de deux km
DESSERVIE_KM = 0.15  # une gare desservie touche son trace : 150 m
CELL = 0.05        # la maille de la grille de collage, en degres

# les modes urbains ne sont pas des gares de grandes lignes : le
# lot 156 les attrapait parce que leurs stations portent aussi
# railway=station ( vingt points autour du maglev de Shanghai,
# dont des stations de metro )
URBAIN = ('subway', 'light_rail', 'tram', 'monorail', 'funicular')

MIROIRS = [
    'https://overpass.kumi.systems/api/interpreter',
    'https://overpass-api.de/api/interpreter',
    'https://overpass.private.coffee/api/interpreter',
    'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
]

# le miroir du dernier succes : la requete suivante l essaie en
# premier, un miroir qui repond reste devant
_gagnant = [0]

# le dossier du cache des reponses brutes ( option --cache ), nul
# par defaut
_cache = [None]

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
    repondre ). Avec --cache, la reponse gele et la relance
    repart de la sans reposer la question."""
    if _cache[0]:
        p = os.path.join(_cache[0],
                         hashlib.md5(q.encode('utf-8')).hexdigest()
                         + '.json')
        if os.path.exists(p):
            with open(p, 'rb') as f:
                return json.loads(f.read().decode('utf-8'))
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
                reponse = json.loads(r.read().decode('utf-8'))
            if _cache[0]:
                with open(p, 'wb') as f:
                    f.write(json.dumps(reponse).encode('utf-8'))
            return reponse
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


def gare_garde(tags):
    """Vrai quand le batiment est une gare de grandes lignes : le
    metro, le tram, le monorail et le funiculaire portent aussi
    railway=station ou building=train_station, leurs balises
    station=* ou railway=* les trahissent."""
    if tags.get('station') in URBAIN or tags.get('railway') in URBAIN:
        return False
    return True


def nom_de(tags):
    """Le nom d affichage : l anglais d abord, la vedette locale
    sinon, la ligne sans nom reste muette."""
    return (tags.get('name:en') or tags.get('name') or '').strip()


def boite_txt(boite):
    return '(%s,%s,%s,%s)' % boite


def anneau_de(el):
    """Les anneaux d un batiment de gare : le way est son propre
    anneau, la relation multipolygone prete ceux de ses membres
    externes ( les cours internes se remplissent, la carte garde
    la bordure vue de loin ). Le point final qui boucle l anneau
    part : le peintre ferme tout seul."""
    if el.get('type') == 'way':
        brute = [el.get('geometry', [])]
    else:
        brute = [m.get('geometry', []) for m in el.get('members', [])
                 if m.get('type') == 'way'
                 and m.get('role', 'outer') != 'inner']
    anneaux = []
    for geom in brute:
        pts = [(round(g['lon'], 6), round(g['lat'], 6))
               for g in geom]
        if len(pts) > 1 and pts[0] == pts[-1]:
            pts = pts[:-1]
        if len(pts) >= 3:
            anneaux.append(pts)
    return anneaux


def telecharger(gares_seules=False):
    """Interroge Overpass pays par pays puis fige le resultat ;
    gares_seules garde les lignes du gel actuel ( LG1 ou LG2 ) et
    ne retélécharge que les batiments."""
    from world_overlays import dp
    lignes, gares = [], []
    vus_troncons, vus_sorties = set(), set()
    gelees = None
    if gares_seules:
        if not os.path.exists(FIGE):
            raise SystemExit('world-lgv.b64 manque : lancez'
                             ' --telecharger sur une machine'
                             ' connectee')
        gelees = lire_figes()
        lignes = gelees['lignes']
        print('lignes reprises du gel : %d' % len(lignes))

    def lignes_de(pays):
        if gelees is None:
            return None
        return [l for l in lignes if l['pays'] == pays]

    def chercher(pays, mini, boites, monorail=False):
        total, total_gares = 0, 0
        nos_lignes = lignes_de(pays) or []
        vus_batiments = set()
        for boite in boites:
            bb = boite_txt(boite)
            if gelees is None:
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
                        ok = en_kmh(
                            el.get('tags', {}).get('maxspeed', ''),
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
                                       'nom': nom_de(
                                           el.get('tags', {})),
                                       'pts': simple})
                    total += 1
            # les gares de la boite : les batiments, ways et
            # relations, leurs anneaux se collent apres au reseau
            # du pays par la grille de cellules
            q = ('[out:json][timeout:300];'
                 '(way["building"="train_station"]%s;'
                 'way["railway"="station"]%s;'
                 'relation["building"="train_station"]%s;'
                 'relation["railway"="station"]%s;);'
                 'out geom;' % (bb, bb, bb, bb))
            r = requete(q)
            for el in r.get('elements', []):
                if el.get('type') not in ('way', 'relation'):
                    continue
                if (el['type'], el['id']) in vus_batiments:
                    continue
                tags = el.get('tags', {})
                if not gare_garde(tags):
                    continue
                vus_batiments.add((el['type'], el['id']))
                for pts in anneau_de(el):
                    nos_lignes.append({'gare': True, 'pays': pays,
                                       'id': (el['type'], el['id']),
                                       'nom': nom_de(tags),
                                       'pts': pts})
        # le collage : un batiment garde quand un de ses sommets
        # vit a moins de deux kilometres d un troncon ; la grille
        # couvre les sommets ET les segments ( la simplification
        # de Douglas-Peucker allonge les segments, un batiment
        # entre deux sommets espaces doit trouver sa ligne ), la
        # distance se mesure au segment, pas au sommet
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
            proche = False
            for x, y in g['pts']:
                cx, cy = int(math.floor(x / CELL)), \
                    int(math.floor(y / CELL))
                for dx in (-1, 0, 1):
                    if proche:
                        break
                    for dy in (-1, 0, 1):
                        for i in grille.get((cx + dx, cy + dy), ()):
                            l = nos_lignes[i]
                            for k in range(len(l['pts']) - 1):
                                if dist_seg_km(x, y,
                                               l['pts'][k][0],
                                               l['pts'][k][1],
                                               l['pts'][k + 1][0],
                                               l['pts'][k + 1][1]) \
                                        <= GARE_KM:
                                    proche = True
                                    break
                            if proche:
                                break
                        if proche:
                            break
            if not proche:
                continue
            # une gare deja gravee par un autre panier pays ne se
            # grave pas deux fois ( Shanghai telechargee par la
            # Chine puis par le maglev )
            sx = sum(p[0] for p in g['pts']) / len(g['pts'])
            sy = sum(p[1] for p in g['pts']) / len(g['pts'])
            cle = (g['nom'], round(sx, 4), round(sy, 4))
            if cle in vus_sorties:
                continue
            vus_sorties.add(cle)
            gares.append({'pays': pays, 'nom': g['nom'],
                          'pts': [list(p) for p in g['pts']]})
            total_gares += 1
        if gelees is None:
            lignes.extend([l for l in nos_lignes if 'gare' not in l])
        print('%s : %d troncons, %d gares'
              % (pays, len([l for l in nos_lignes
                            if 'gare' not in l]), total_gares))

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


def gares_desservies(lignes, gares):
    """Les gares dont un sommet touche un segment du trace a moins
    de cent cinquante metres ( lot 170 ) : la grille couvre les
    sommets ET les segments comme au telechargement, la distance
    se mesure au segment, pas au sommet."""
    grille = {}
    for i, pts in enumerate(lignes):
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
    gardees = []
    for g in gares:
        proche = False
        for x, y in g['pts']:
            cx, cy = int(math.floor(x / CELL)), \
                int(math.floor(y / CELL))
            for dx in (-1, 0, 1):
                if proche:
                    break
                for dy in (-1, 0, 1):
                    for i in grille.get((cx + dx, cy + dy), ()):
                        pts = lignes[i]
                        for k in range(len(pts) - 1):
                            if dist_seg_km(x, y,
                                           pts[k][0], pts[k][1],
                                           pts[k + 1][0],
                                           pts[k + 1][1]) \
                                    <= DESSERVIE_KM:
                                proche = True
                                break
                        if proche:
                            break
                    if proche:
                        break
            if proche:
                break
        if proche:
            gardees.append(g)
    return gardees


def lire_figes():
    """Les lignes et les gares gelees de world-lgv.b64 : LG1 (
    les points du lot 156 ) et LG2 ( les batiments du lot 159 )
    se lisent tous les deux, la gravure demande LG2."""
    with open(FIGE, 'rb') as f:
        brut = f.read()
    lignes = brut.split(b'\n')
    if lignes[0].decode('ascii', 'replace').strip() not in ('LG1',
                                                            'LG2'):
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
    total_pts, total_sommets = 0, 0
    for pays in list(PAYS) + [MAGLEV[0]]:
        tr, pts = par_pays.get(pays, [0, 0])
        total_pts += pts
        nb = len([g for g in data['gares'] if g['pays'] == pays])
        so = sum(len(g.get('pts', []))
                 for g in data['gares'] if g['pays'] == pays)
        total_sommets += so
        print('%-18s %5d troncons %8d points %5d gares'
              % (pays, tr, pts, nb))
    print('total : %d lignes, %d points, %d gares, %d sommets'
          % (len(data['lignes']), total_pts, len(data['gares']),
             total_sommets))
    print('gravure : monde/lgv recoit ces lignes plus celles de la'
          ' France et de l Union, monde/lgv-gares les %d bordures'
          % len(data['gares']))


def ecrire(chemin):
    """Grave monde/lgv ( France + Union + le monde ), les bordures
    monde/lgv-gares, efface les points monde/lgv-stations du lot
    156, ne garde que les gares desservies ( 150 m de colle, lot
    170 ), puis meta + versions.json."""
    import sqlite3
    from world_overlays import blob, debloc, en_lalon
    data = lire_figes()
    if 'pts' not in (data['gares'][0] if data['gares'] else
                     {'pts': []}):
        raise SystemExit('world-lgv.b64 : format LG1, les gares ne'
                         ' sont que des points ; lancez'
                         ' --gares-seules ou --telecharger')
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

    # 2. les gares : seules les desservies ( lot 170 ) ; la colle
    # de deux kilometres du gel gardait aussi les batiments qui
    # longent la ligne sans l emprunter, la gravure resserre sur
    # le trace lui-meme
    trace = [debloc(g) for (g,) in db.execute(
        "SELECT geom FROM features WHERE map='monde'"
        " AND layer='lgv'")]
    gardees = gares_desservies(trace, data['gares'])
    print('gares desservies : %d gardees sur %d ( colle de cent'
          ' cinquante metres )' % (len(gardees), len(data['gares'])))
    db.execute("DELETE FROM features WHERE map='monde'"
               " AND layer='lgv-gares'")
    for g in gardees:
        pts = [(p[0], p[1]) for p in g['pts']]
        db.execute("INSERT INTO features(map, layer, label, n,"
                    " geom) VALUES('monde','lgv-gares',?,?,?)",
                    (g['nom'], len(pts), blob(pts)))
    nb = db.execute("SELECT count(*) FROM features WHERE"
                    " map='monde' AND layer='lgv-gares'"
                    ).fetchone()[0]
    partis = db.execute("DELETE FROM places WHERE map='monde'"
                        " AND layer='lgv-stations'"
                        ).rowcount
    print('monde/lgv-gares : %d bordures, %d points de station'
          ' effaces' % (nb, partis))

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
    gares_seules = '--gares-seules' in args
    if '--cache' in args:
        i = args.index('--cache')
        if i + 1 >= len(args):
            raise SystemExit('--cache demande un dossier')
        _cache[0] = args[i + 1]
        if not os.path.isdir(_cache[0]):
            os.makedirs(_cache[0])
    if '--telecharger' in args:
        telecharger()
    elif gares_seules:
        telecharger(gares_seules=True)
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
