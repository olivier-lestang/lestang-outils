#!/usr/bin/env python3
"""Prepares tools/maps/union-countries-ne.b64: the outlines of every
   country of the European window at the three Natural Earth scales
   ( 1:110M, 1:50M, 1:10M ), from the admin_0_countries GeoJSON of the
   Natural Earth vector repository ( public domain ).
   The five hand digitised layers of raw.json ( UE_MEMBERS_STR,
   UE_OTHERS_STR, UE_HORSNE_STR, UE_HORS2_STR, UE_HORS3_STR ) drew
   five outlines that never sat on each other, the borders of the
   card zigzagged along whichever layer painted last; one source at
   three scales replaces them, the scales answer the bar of the map
   ( lot 172 ).
   Every country keeps its outer rings only ( the holes of the
   enclaves never paint ), clipped to the window lon -12..42,
   lat 33..68, projected x = lon * cos(46.245 degres), y = lat like
   the France card; the rings of the countries wider than the
   window ( Russia, Algeria ) close along its edges, four degres
   beyond the bounds of the card, the sewing never shows.
   The binary payload counts one section per scale, in the order
   110m, 50m, 10m: uint32 rings, then per ring uint8 label length +
   ISO 3166-1 alpha-2 label + uint32 points + float32 pairs.
   The section gzip + base64 travels as one file,
   union-countries-ne.b64, beside this script.
   Kosovo reads XK, Northern Cyprus and Antarctica stay out; the
   ISO_A2_EH field of Natural Earth labels every other country,
   the ADM0_A3 overrides catch the older quirks of the field.
   Usage: python3 tools/maps/union_borders_ne_prepare.py
   SPDX-License-Identifier: MIT."""
import base64
import gzip
import json
import math
import os
import struct
import sys
import tempfile
import urllib.request

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(ICI, 'union-countries-ne.b64')

COS = math.cos(math.radians(46.245))
FENETRE = (-12.0, 42.0, 33.0, 68.0)

# les etiquettes: ISO_A2_EH d abord, les anomalies connues ensuite
RECTIFS = {
    'KOS': 'XK',      # Kosovo
    'FRA': 'FR',      # ISO_A2 -99 dans les vieilles versions
    'NOR': 'NO',
    'CYN': None,      # Chypre du Nord ecartee
    'ATA': None,      # Antarctique
}
ECARTS = {None, '', '-99'}

URLS = [
    ('110m', 'ne_110m_admin_0_countries.geojson'),
    ('50m', 'ne_50m_admin_0_countries.geojson'),
    ('10m', 'ne_10m_admin_0_countries.geojson'),
]
DEPOT = ('https://raw.githubusercontent.com/nvkelso/'
         'natural-earth-vector/master/geojson/')


def telecharge(url, chemin):
    if os.path.exists(chemin) and os.path.getsize(chemin) > 1000:
        return chemin
    print('  telecharge %s' % os.path.basename(url))
    prov = chemin + '.part'
    with urllib.request.urlopen(url) as r, open(prov, 'wb') as f:
        f.write(r.read())
    os.replace(prov, chemin)
    return chemin


def etiquette(proprietes):
    """l ISO alpha-2 du pays, None quand la feature s ecarte"""
    iso = proprietes.get('ISO_A2_EH') or proprietes.get('ISO_A2')
    if iso in ECARTS or not isinstance(iso, str) or len(iso) != 2:
        iso = RECTIFS.get(proprietes.get('ADM0_A3'))
    if iso in ECARTS:
        return None
    return iso


def coupe(anneau):
    """Sutherland-Hodgman contre le rectangle de la fenetre, la liste
    des sommets ( lon, lat ) ou [] quand l anneau reste dehors"""
    lonMin, lonMax, latMin, latMax = FENETRE
    poly = anneau
    for bord in range(4):
        sortie = []
        n = len(poly)
        if not n:
            return []
        for i in range(n):
            cour = poly[i]
            prec = poly[(i - 1) % n]
            ax, ay = prec
            bx, by = cour
            if bord == 0:
                dedans, avant = bx >= lonMin, ax >= lonMin
                couper = lambda: (lonMin, ay + (by - ay) * (lonMin - ax) / (bx - ax))
            elif bord == 1:
                dedans, avant = bx <= lonMax, ax <= lonMax
                couper = lambda: (lonMax, ay + (by - ay) * (lonMax - ax) / (bx - ax))
            elif bord == 2:
                dedans, avant = by >= latMin, ay >= latMin
                couper = lambda: (ax + (bx - ax) * (latMin - ay) / (by - ay), latMin)
            else:
                dedans, avant = by <= latMax, ay <= latMax
                couper = lambda: (ax + (bx - ax) * (latMax - ay) / (by - ay), latMax)
            if dedans:
                if not avant:
                    sortie.append(couper())
                sortie.append(cour)
            elif avant:
                sortie.append(couper())
        poly = sortie
    propre = []
    for p in poly:
        if propre and propre[-1] == p:
            continue
        propre.append(p)
    if len(propre) > 1 and propre[0] == propre[-1]:
        propre.pop()
    return propre


def gravure_anneau(label, sommets):
    """uint8 longueur + label + uint32 nombre + paires float32"""
    corps = bytes([len(label)]) + label.encode('ascii') + struct.pack(
        '<I', len(sommets))
    for lon, lat in sommets:
        corps += struct.pack('<ff', lon * COS, lat)
    return corps


def section(echelle, chemin):
    """les anneaux externes d une echelle, coupes et projetes"""
    brut = json.load(open(chemin, encoding='utf-8'))
    anneaux = []
    for f in brut['features']:
        geo = f.get('geometry')
        if not geo:
            continue
        label = etiquette(f.get('properties') or {})
        if label is None:
            continue
        polygons = ([geo['coordinates']] if geo['type'] == 'Polygon'
                     else geo['coordinates'])
        for poly in polygons:
            anneau = poly[0]
            if len(anneau) < 4:
                continue
            sommets = coupe(anneau)
            if len(sommets) >= 4:
                anneaux.append(gravure_anneau(label, sommets))
    entete = struct.pack('<I', len(anneaux))
    return entete + b''.join(anneaux)


def main():
    print('Union Natural Earth : preparation des pays a trois echelles')
    dossier = tempfile.gettempdir()
    blob = b''
    for echelle, nom in URLS:
        chemin = telecharge(DEPOT + nom, os.path.join(dossier, nom))
        morceau = section(echelle, chemin)
        blob += morceau
        i, anneaux, sommets = 4, 0, 0
        while i < len(morceau):
            n = morceau[i]
            i += 1 + n
            sommets += struct.unpack_from('<I', morceau, i)[0]
            i += 4 + 8 * struct.unpack_from('<I', morceau, i)[0]
            anneaux += 1
        print('  %s : %d anneaux, %d sommets' % (echelle, anneaux, sommets))
    texte = base64.b64encode(gzip.compress(blob, 9)).decode()
    with open(SORTIE, 'w') as f:
        f.write(texte)
    print('Union Natural Earth : %d octets graves dans %s'
          % (len(texte), os.path.basename(SORTIE)))


if __name__ == '__main__':
    main()
