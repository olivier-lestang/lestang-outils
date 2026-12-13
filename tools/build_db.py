# -*- coding: utf-8 -*-
"""
Construit les bases par domaine de assets/db/ depuis raw.json (l'extraction
des constantes de donnees du projet vibetab) :
  - geo.db : features, places puis countries ( via build_countries ) ;
  - hsk.db : recopie tel quel, la base du chinois est sa propre source
    de verite ( les fichiers transport hsk_*.tsv n existent plus ).

Depuis le lot 107, les bases de conjugaison ne se construisent plus ici :
assets/db/conjugation_{xx}.db EST l atelier, on l edite directement ( GUI
SQLite ) et tools/conjugation/workbench.py regenere son payload, les cles de
conjugaison de raw.json et assets/db/sources.json ; en cas de base
perdue, tools/conjugation/workbench.py import <langue> la reconstruit depuis raw.json
et sources.json ( classes grammaticales a recalculer, commentaires de
verbes non transportes ).

L'ancienne base unique assets/lestang_outils.db ne se reconstruit plus :
tools/migrate_dbs.py l'a separee une fois. SPDX-License-Identifier: MIT.

Les geometries vivent dans le plan propre de chaque carte, comme dans le
fichier HTML d origine :
  - carte « france » : x = lon * cos(46.245 degres), y = lat ; les donnees
    sources sont en milliemes ( routes, contours ) ou dix-milliemes
    ( LGV, transports ) de degre ;
  - carte « union » : x = lon * cos(46.245 degres), y = lat ;
  - carte « monde » : lon, lat bruts.
BLOB geometry : u32 LE (nombre de points) puis paires float32 LE.
"""
import base64
import gzip
import json
import math
import os
import shutil
import sqlite3
import struct
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ICI, 'maps'))

import db_versions
import build_countries
import world_borders_10m
import world_countries_110m
import union_countries_ne
import world_overlays
import world_lgv
SORTIES = os.path.join(ICI, '..', 'assets', 'db')

# meme valeur que databaseVersion dans lib/core/database.dart
VERSION = '1.6.0'

GEO_SCHEMA = """
PRAGMA journal_mode=OFF;
CREATE TABLE features(map TEXT, layer TEXT, label TEXT, n INTEGER, geom BLOB);
CREATE INDEX features_map_layer ON features(map, layer);
CREATE TABLE places(map TEXT, layer TEXT, name TEXT, x REAL, y REAL, info TEXT);
CREATE INDEX places_map_layer ON places(map, layer);
CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT);
"""


COS = math.cos(46.245 * math.pi / 180.0)


def blob(pts):
    b = [struct.pack('<I', len(pts))]
    for x, y in pts:
        # Float32 : precision native de l ecran, la donnee source est deja
        # en milliemes de degre, aucune perte visible a l affichage.
        b.append(struct.pack('<f', x))
        b.append(struct.pack('<f', y))
    return b''.join(b)


def deltas_seg(seg, unite, cosmo):
    """Un segment : premier point absolu, suivants en deltas."""
    pts, px, py = [], 0.0, 0.0
    for k, p in enumerate(seg.split(',')):
        c = p.split(' ')
        if len(c) < 2:
            continue
        try:
            dx, dy = int(c[0]), int(c[1])
        except ValueError:
            continue
        if k == 0:
            px, py = dx / unite, dy / unite
        else:
            px += dx / unite
            py += dy / unite
        pts.append((px * cosmo, py))
    return pts


def cordes(brut):
    """FR_JOINTS_STR : id -> points absolus en milliemes de degre."""
    cache = {}
    for e in brut['FR_JOINTS_STR'].split(';'):
        i = e.find('=')
        if i < 1:
            continue
        pts, x, y = [], 0, 0
        for k, p in enumerate(e[i + 1:].split(',')):
            s = p.split(' ')
            if len(s) < 2:
                continue
            try:
                dx, dy = int(s[0]), int(s[1])
            except ValueError:
                continue
            if k:
                x += dx
                y += dy
            else:
                x, y = dx, dy
            pts.append((x, y))
        if len(pts) > 1:
            cache[e[:i]] = pts
    return cache


def points_corde(joint, tok):
    """Points absolus d'une corde citee; tiret final = ordre inverse."""
    if tok.endswith('-'):
        base = joint.get(tok[:-1])
        return list(reversed(base)) if base else []
    return joint.get(tok) or []


def seg_avec_cordes(seg, joint, unite, cosmo):
    """Un segment pouvant citer des cordes @xxx (points absolus herites)."""
    pts, px, py = [], 0.0, 0.0
    init = False
    for p in seg.split(','):
        if p.startswith('@'):
            ch = points_corde(joint, p[1:])
            for a in ch:
                px, py = a[0] / unite, a[1] / unite
                pts.append((px * cosmo, py))
            init = True
            continue
        c = p.split(' ')
        if len(c) < 2:
            continue
        try:
            dx, dy = int(c[0]), int(c[1])
        except ValueError:
            continue
        if init or pts:
            px += dx / unite
            py += dy / unite
        else:
            px, py = dx / unite, dy / unite
        pts.append((px * cosmo, py))
    return pts


def traces(chaine, joint, unite, cosmo):
    """';' segments, chacun pouvant citer des cordes."""
    out = []
    for seg in chaine.split(';'):
        if not seg.strip():
            continue
        pts = seg_avec_cordes(seg, joint, unite, cosmo)
        if len(pts) > 1:
            out.append(pts)
    return out


def contour_pays(e, joint, cosmo):
    """Entree « CLE=points,points,... » avec cordes citees, unite 1000."""
    i = e.find('=')
    if i < 1:
        return None, None
    cle = e[:i]
    return cle, seg_avec_cordes(e[i + 1:], joint, 1000.0, cosmo)


def dissolution_anneaux(anneaux, groupe=None):
    """Dissolution par annulation d'aretes ( lot 166 ).

    Les anneaux d'un maillage topologique partagent leurs sommets :
    chaque arete interieure possede sa jumelle opposee chez le
    voisin. Les jumelles d'un meme groupe s'annulent, les aretes
    restantes se cousent en anneaux : la frontiere produite herite
    les sommets du maillage et se superpose au pixel pres a ses
    composantes. groupe(cle) donne la cle de regroupement ( la
    region d'un departement ) ; les aretes interieures a un meme
    groupe disparaissent. Retourne { groupe : [ anneaux ] } ; la cle
    '*' groupe tout le maillage quand groupe vaut None."""
    fwd = {}
    for cle, rr in anneaux.items():
        g = '*' if groupe is None else groupe(cle)
        for p in rr:
            for j in range(len(p)):
                a = (round(p[j][0], 6), round(p[j][1], 6))
                b = (round(p[(j + 1) % len(p)][0], 6),
                     round(p[(j + 1) % len(p)][1], 6))
                fwd[(a, b, g)] = fwd.get((a, b, g), 0) + 1
    restantes = []
    for (a, b, g), n in fwd.items():
        if fwd.get((b, a, g), 0) > 0:
            continue  # arete interieure au groupe : annulee
        for _ in range(n):
            restantes.append((a, b, g))
    sortantes = {}
    for i, (a, b, g) in enumerate(restantes):
        sortantes.setdefault((a, g), []).append(i)
    pris = [False] * len(restantes)
    out = {}
    for i, (a, b, g) in enumerate(restantes):
        if pris[i]:
            continue
        pris[i] = True
        anneau = [a, b]
        while True:
            suivant = None
            for k in sortantes.get((anneau[-1], g), ()):
                if not pris[k]:
                    suivant = k
                    break
            if suivant is None:
                break  # pointe de raccord ouverte : on garde ce qui existe
            pris[suivant] = True
            bout = restantes[suivant][1]
            if bout == anneau[0]:
                break  # boucle fermee
            anneau.append(bout)
        out.setdefault(g, []).append(anneau)
    return out


def collage_bords(anneaux, tolerance=0.002, pas=0.1):
    """Retourne colle(x, y) ( lot 166 ) : le point projete sur la
    bordure du maillage la plus proche quand il est assez proche,
    sinon None. Un sommet d'une autre couche qui suit une frontiere
    s'y colle : le fleuve qui trace une limite et le contour d'une
    ville possee sur une bordure se superposent au trait. Les
    coordonnees vivent dans le plan reduit ( degres fois COS ), la
    tolerance 0.002 vaut ~220 metres."""
    aretes = []
    cases = {}
    for rr in anneaux.values():
        for p in rr:
            for j in range(len(p)):
                a, b = p[j], p[(j + 1) % len(p)]
                i = len(aretes)
                aretes.append((a, b))
                x0, x1 = sorted((a[0], b[0]))
                y0, y1 = sorted((a[1], b[1]))
                for cx in range(int(x0 / pas) - 1, int(x1 / pas) + 2):
                    for cy in range(int(y0 / pas) - 1, int(y1 / pas) + 2):
                        cases.setdefault((cx, cy), []).append(i)

    def colle(px, py):
        cx, cy = int(px / pas), int(py / pas)
        meilleur, proj = tolerance, None
        for i in cases.get((cx, cy), ()):
            (ax, ay), (bx, by) = aretes[i]
            dx, dy = bx - ax, by - ay
            l = dx * dx + dy * dy
            t = 0.0 if l == 0 else max(0.0, min(1.0,
                ((px - ax) * dx + (py - ay) * dy) / l))
            qx, qy = ax + t * dx, ay + t * dy
            d = math.hypot(px - qx, py - qy)
            if d < meilleur:
                meilleur, proj = d, (qx, qy)
        return proj

    return colle


def principal(brut, dossier):
    os.makedirs(dossier, exist_ok=True)
    # la base se reconstruit de zero : une copie anterieure ne survit
    # pas, ses tables rendraient executescript en echec
    if os.path.exists(os.path.join(dossier, 'geo.db')):
        os.remove(os.path.join(dossier, 'geo.db'))
    db = sqlite3.connect(os.path.join(dossier, 'geo.db'))
    db.executescript(GEO_SCHEMA)

    def geom(carte, couche, pts, etiquette=''):
        if len(pts) > 1:
            db.execute('INSERT INTO features VALUES(?,?,?,?,?)',
                       (carte, couche, etiquette, len(pts), blob(pts)))

    def pt(carte, couche, nom, x, y, info=''):
        db.execute('INSERT INTO places VALUES(?,?,?,?,?,?)',
                   (carte, couche, nom, x, y, info))

    joint = cordes(brut)

    # ---------------------------------------------- carte de France
    # contours administratifs reels (milliemes, premier absolu puis deltas)
    anneaux_dept = {}
    for e in brut['FR_DEPTS_GEOM_STR'].split(';'):
        eq = e.find('=')
        if eq < 1:
            continue
        code = e[:eq]
        pts, x, y = [], 0, 0
        for k, p in enumerate(e[eq + 1:].split(',')):
            s = p.split(' ')
            if len(s) < 2:
                continue
            try:
                dx, dy = int(s[0]), int(s[1])
            except ValueError:
                continue
            if k:
                x += dx
                y += dy
            else:
                x, y = dx, dy
            pts.append((x / 1000.0 * COS, y / 1000.0))
        if len(pts) > 3:
            geom('france', 'departments', pts, code)
            anneaux_dept.setdefault(code, []).append(pts)
    region_dept = {}
    for e in brut['FR_DEPTS_STR'].split(';'):
        f = e.split('|')
        if len(f) >= 3:
            pt('france', 'prefecture-seats', f[1], float(f[2]) * COS, float(f[3]),
               'code=%s;region=%s' % (f[0], f[4] if len(f) > 4 else ''))
        if len(f) >= 5:
            region_dept[f[0]] = f[4]
    # lot 166 : les regions et le contour heritent des sommets des
    # departements ( dissolution par annulation d'aretes ). Les
    # numerisations separees FR_REGION_BORDERS_STR et FR_OUTER_STR ne
    # se superposaient jamais a leurs composantes ; les frontieres
    # derivees suivent le maillage au pixel pres.
    regions = dissolution_anneaux(
        anneaux_dept, lambda c: region_dept.get(c, c))
    n = 0
    for r in sorted(regions):
        for p in regions[r]:
            geom('france', 'regions', p)
            n += 1
    print('  FR regions dissoutes : %d anneaux' % n)
    n = 0
    for p in dissolution_anneaux(anneaux_dept)['*']:
        geom('france', 'outline', p)
        n += 1
    print('  FR contour dissous : %d anneaux' % n)
    # le collage des sommets proches d'une bordure de departement :
    # les fleuves qui tracent une limite et les contours des villes
    # qui touchent une frontiere s'y superposent ( lot 166 )
    colle = collage_bords(anneaux_dept)

    def colles(pts):
        out, dernier = [], None
        for (x, y) in pts:
            q = colle(x, y)
            if q is None:
                q = (x, y)
            if q != dernier:
                out.append(q)
                dernier = q
        return out
    for couche, cle in [('motorways', 'FR_AUT_STR'), ('national-roads', 'FR_RN_STR')]:
        n = 0
        for seg in brut[cle].split(';'):
            p = deltas_seg(seg, 10000.0, COS)
            if len(p) > 1:
                geom('france', couche, p)
                n += 1
        print('  FR %s : %d chaines' % (couche, n))
    n = 0
    for seg in brut['FR_RD_STR'].split(';'):
        p = deltas_seg(seg, 10000.0, COS)
        if len(p) > 1:
            geom('france', 'departmental-roads', p)
            n += 1
    print('  FR departementales : %d chaines' % n)
    for couche, cle, unite in [('rivers', 'FR_FLV_STR', 1000.0),
                               ('eez', 'FR_ZEE_STR', 1000.0),
                               ('lgv', 'FR_LGV_STR', 1000.0)]:
        for seg in brut[cle].split(';'):
            pts = deltas_seg(seg, unite, COS)
            if couche == 'rivers':
                pts = colles(pts)  # lot 166 : colle aux bordures proches
            geom('france', couche, pts)
    for e in brut['FR_LGV_STATIONS_STR'].split(';'):
        f = e.split('|')
        if len(f) >= 3:
            pt('france', 'lgv-stations', f[0], float(f[1]) * COS, float(f[2]))
    for couche, cle in [('cities', 'FR_TOWNS_STR'), ('big-cities', 'FR_CITIES_STR')]:
        for e in brut[cle].split(';'):
            f = e.split('|')
            if len(f) >= 4:
                pt('france', couche, f[0], float(f[1]) * COS, float(f[2]), 'pop=' + f[3])
    # PATCH234 du web : les contours des communes de plus de 10 000
    # habitants ( frCommunes de geo-france.js ), milliemes de degre,
    # premier point absolu puis deltas ; la case « Villes » de la carte
    # de France les trace, violet discret au zoom approche
    for e in brut['FR_COMMUNES_STR'].split(';'):
        i = e.find('=')
        if i < 1:
            continue
        tete = e[:i].split('|')
        p = deltas_seg(e[i + 1:], 1000.0, COS)
        p = colles(p)  # lot 166 : les villes se posent sur les bordures
        if len(p) > 4:
            geom('france', 'municipalities', p,
                 tete[1] if len(tete) > 1 else tete[0])

    def reseaux(chaine, couche, avec_badge):
        n = 0
        for e in chaine.split(';'):
            f = e.split('|')
            besoin = 4 if avec_badge else 3
            if len(f) < besoin:
                continue
            etiquette = f[0] + '|' + f[1] + ('|' + f[2] if avec_badge else '')
            for seg in f[besoin - 1].split('&'):
                p = deltas_seg(seg, 10000.0, COS)
                if len(p) > 1:
                    geom('france', couche, p, etiquette)
                    n += 1
        print('  FR %s : %d tracons' % (couche, n))

    reseaux(brut['FR_TransportsParis_Str'], 'paris', False)
    reseaux(brut['FR_TransportsVilles_Str'], 'city-transports', True)
    for couche, cle in [('stations', 'FR_TransportsVilles_Stations_Str'),
                        ('paris-stations', 'FR_TransportsParis_Stations_Str')]:
        for e in brut[cle].split(';'):
            f = e.split('|')
            if len(f) >= 3:
                pt('france', couche, f[0], float(f[1]) * COS, float(f[2]),
                   '|'.join(f[3:]))

    # neighbouring countries behind the territory of the France card
    # ( the PATCH230 of the web ): one contour per country, the map
    # draws the layer before the departements
    if 'FR_NAT_STR' in brut:
        n = 0
        for e in brut['FR_NAT_STR'].split(';'):
            iso, p = contour_pays(e, joint, COS)
            if iso and len(p) > 2:
                geom('france', 'neighbours', p, iso)
                n += 1
        print('  voisins de la France : %d contours' % n)

    # ---------------------------------------------- carte de l Union
    # lot 176 : les pays passent a Natural Earth a trois echelles,
    # union_countries_ne les grave depuis son fichier b64 ; les cinq
    # numerisations de raw.json ( membres, autres, hors-ue 2 et 3 )
    # ne se superposaient jamais, leurs traces en zigzag laissent
    # la place aux contours admin_0_countries coupes a la fenetre
    # de la carte, la gravure telecharge les GeoJSON une premiere
    # fois quand le fichier b64 manque
    for e in brut['UE_ZEE_STR'].split(';'):
        iso, p = contour_pays(e, joint, COS)
        if iso and len(p) > 2:
            geom('european-union', 'eez', p, iso)
    # lot 169 : les routes des voisins arrivent d une numerisation a
    # parfois corrompue, des chaines tirees au cordeau sur des
    # centaines de kilometres ( l artefact Luxembourg-Jura de la carte
    # de l Europe ) ; une vraie nationale marche par pas de 1 a 3 km,
    # au dela de 25 km par segment la chaine est un artefact.
    RoutesPropres = 0
    def routes_propres(pts):
        # None quand la chaine moyenne depasse le seuil, les points
        # sinon ; le plan reduit compte les kilometres au rythme des
        # 111 km par degre.
        nonlocal RoutesPropres
        if len(pts) > 2:
            d = sum(math.hypot(pts[k + 1][0] - pts[k][0],
                               pts[k + 1][1] - pts[k][1])
                    for k in range(len(pts) - 1))
            if d / (len(pts) - 1) > 0.225:
                RoutesPropres += 1
                return None
        return pts
    for couche, cle, unite in [
            ('rivers', 'UE_RIVERS_STR', 1000.0),
            ('main-rivers', 'UE_MAJ_STR', 1000.0),
            ('eroutes', 'UE_EROADS_STR', 1000.0),
            ('raw-neighbour-roads', 'FR_NAT_ROADS_STR', 1000.0),
            ('lgv', 'UE_LGV_STR', 10000.0)]:
        for seg in brut[cle].split(';'):
            if '=' in seg.split(',')[0] and couche == 'raw-neighbour-roads':
                i = seg.find('=')
                j = seg.find('=', i + 1)
                corps = seg[j + 1:] if j > i else seg[i + 1:]
                for morceau in corps.split(';'):
                    p = routes_propres(deltas_seg(morceau, unite, COS))
                    if p:
                        geom('european-union', couche, p)
            elif couche == 'raw-neighbour-roads':
                # les chaines nues passent le meme crible
                p = routes_propres(deltas_seg(seg, unite, COS))
                if p:
                    geom('european-union', couche, p)
            else:
                geom('european-union', couche, deltas_seg(seg, unite, COS))
    print('  UE routes voisins epurees : %d chaines tombees' % RoutesPropres)
    for e in brut['UE_LGV_STATIONS_STR'].split(';'):
        f = e.split('|')
        if len(f) >= 3:
            pt('european-union', 'lgv-stations', f[0], float(f[1]) * COS, float(f[2]))
    for couche, cle, mini in [('cities', 'UE_CITIES_STR', 0),
                              ('capitals', 'UE_CAPS_STR', 0)]:
        for e in brut[cle].split(';'):
            f = e.split('|')
            if couche == 'cities' and len(f) >= 4:
                pt('european-union', 'cities', f[0], float(f[1]) * COS, float(f[2]), 'pop=' + f[3])
            elif couche == 'capitals' and len(f) >= 3:
                pt('european-union', 'capitals', f[2], float(f[0]) * COS, float(f[1]),
                   'pop=' + (f[5] if len(f) > 5 else ''))
    for cle, couche in [('FR_AUT_REF_STR', 'refs-aut'), ('FR_RN_REF_STR', 'refs-rn'),
                        ('FR_RD_REF_STR', 'refs-rd'), ('UE_ER_REF_STR', 'refs-er')]:
        if cle not in brut:
            continue
        for e in brut[cle].split(';'):
            f = e.split('|')
            if f[0].strip().isdigit():
                pt('european-union', couche, 'index:' + f[0], 0.0, 0.0, f[1])
    noms_er = [n for n in brut['UE_ER_NAMES_STR'].split(',') if n]
    for i, n in enumerate(noms_er):
        db.execute('INSERT INTO places VALUES(?,?,?,?,?,?)',
                   ('european-union', 'eroute-names', n, 0.0, 0.0, str(i)))

    # ---------------------------------------------- carte du monde
    n = 0
    for e in brut['WM_BORDERS_STR'].split('|'):
        pts = []
        for p in e.split(' '):
            c = p.split(',')
            if len(c) < 2:
                continue
            try:
                lon, lat = float(c[0]), float(c[1])
            except ValueError:
                continue
            pts.append((lon, lat))
        if len(pts) > 1:
            geom('world', 'borders', pts)
            n += 1
    print('  Monde : %d contours' % n)
    for e in brut['UE_CITIES_STR'].split(';'):
        f = e.split('|')
        if len(f) >= 4 and float(f[3]) > 900000:
            pt('world', 'cities', f[0], float(f[1]), float(f[2]), 'pop=' + f[3])
    for e in brut['FR_CITIES_STR'].split(';'):
        f = e.split('|')
        if len(f) >= 4:
            pt('world', 'cities', f[0], float(f[1]) / COS, float(f[2]), 'pop=' + f[3])

    # les pays suivent la geo : build_countries ecrit la table countries
    # puis la version de meta ( meme valeur que databaseVersion dans
    # lib/core/database.dart : la copie installee par l application est
    # reprise depuis l asset si elle differe )
    build_countries.fill(db)
    db.execute('INSERT OR REPLACE INTO meta VALUES(?,?)',
               ('version', VERSION))
    db.commit()
    db.close()

    # les frontieres du monde passent a la precision 1:10M : la couche
    # ne vit pas dans raw.json, world_borders_10m la decode depuis ses
    # fragments b64
    nb, sommets = world_borders_10m.fill(os.path.join(dossier, 'geo.db'))
    print('  Monde : %d contours 1:10M, %d sommets' % (nb, sommets))

    # les pays du monde se peerent a la precision 1:110M : la couche
    # ne se peint jamais, le clic de la carte monde la lit pour nommer
    # le pays sous le doigt et remplir le tableau des pays choisis
    nb, sommets = world_countries_110m.fill(os.path.join(dossier, 'geo.db'))
    print('  Monde : %d pays 1:110M, %d sommets' % (nb, sommets))

    # les pays de l Union suivent la geo ( lot 176 ) : la couche ne
    # vit ni dans raw.json ni dans le depot, union_countries_ne la
    # decode depuis son fichier b64 aux trois echelles 110m, 50m et
    # 10m de Natural Earth, six couches membres et autres dont le
    # peintre de la carte suit la barre
    nb, sommets = union_countries_ne.fill(os.path.join(dossier, 'geo.db'))
    print('  UE pays Natural Earth : %d contours, %d sommets' % (nb, sommets))

    # les fleuves et les lignes grande vitesse du monde ne vivent pas
    # dans raw.json ( lots 153 et 170 ) : world_overlays decode les
    # formes Natural Earth figees, world_lgv son gel OSM ; les deux
    # gravures s enchainent ici pour qu une base reconstruite reste
    # entiere, le lgv OSM ecrase le lgv grossier des overlays
    world_overlays.remplir(os.path.join(dossier, 'geo.db'))
    world_lgv.ecrire(os.path.join(dossier, 'geo.db'))

    # le HSK est sa propre source de verite : la base existante se
    # recopie telle quelle, elle ne se regenere pas
    hsk = os.path.join(dossier, 'hsk.db')
    origine = os.path.join(ICI, '..', 'assets', 'db', 'hsk.db')
    if os.path.abspath(hsk) != os.path.abspath(origine) or not os.path.exists(hsk):
        if not os.path.exists(origine):
            sys.exit('assets/db/hsk.db est absent : la base du chinois ne se '
                     'regenere pas, elle doit voyager avec le depot')
        shutil.copyfile(origine, hsk)
    print('  hsk.db recopiee ( source de verite )')

    # l empreinte du contenu se grave dans meta.version de geo et de
    # hsk ( cf. db_versions.py ), puis le manifeste versions.json
    # regroupe les bases du dossier : l application rafraichit la
    # copie installee d une base seulement quand son contenu change ;
    # sans empreinte, hsk garderait la version figee des anciens
    # builds et se recopierait a chaque lancement
    db_versions.grave(os.path.join(dossier, 'geo.db'))
    db_versions.grave(hsk)
    db_versions.manifeste(dossier)


if __name__ == '__main__':
    entree = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ICI, 'raw.json')
    dossier = sys.argv[2] if len(sys.argv) > 2 else SORTIES
    with open(entree, encoding='utf-8') as f:
        brut = json.load(f)
    principal(brut, dossier)
    print('bases ecrites dans :', dossier)
