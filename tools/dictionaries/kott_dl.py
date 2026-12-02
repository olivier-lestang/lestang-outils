#!/usr/bin/env python3
# Telechargeur reproductible du Cesko-nemecky slovnik ( Kott,
# 1878-1893 ) : dily 1 a 6 numerises par la Bibliotheque nationale
# de Tchequie sur Kramerius 5 ( flux TEXT_OCR, ~7 080 pages ),
# plus, avec --goog, les six scans Google de secours d
# archive.org. Reprenable : chaque page est mise en cache dans
# tools/kott_ocr/pages/dil{N}/{idx}.bin, le texte assemble est
# ecrit dans tools/kott_ocr/raw/nk_dil{N}.txt. Encodage melange
# des flux ( UTF-16LE BOM selon le volume, sinon UTF-8-sig ),
# decode ici. Un flux qui commence par « { » est une page sans
# OCR : mise en cache vide, comptee a l assemblage.
# Le dil 7 ( Dodatky O-Z ) n est numerise nulle part : ses pages
# manquent, voir le README du lot d attestation.
#   python tools/dictionaries/kott_dl.py [--goog]
# SPDX-License-Identifier : MIT
import json
import os
import sys
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor

ICI = os.path.dirname(os.path.abspath(__file__))
KOTT = os.path.join(ICI, '..', 'kott_ocr')
PAGES = os.path.join(KOTT, 'pages')
RAW = os.path.join(KOTT, 'raw')

API = 'https://kramerius5.nkp.cz/search/api/v5.0/item/'

# Unites Kramerius ( monographie, exemplaire de la NK ) et pages.
# NB : les doublons de8bb63c.. ( dil 1 ) et 2871f5fa.. ( dil 5 ),
# utilises pendant l exploration, ont disparu du catalogue NK
# ( reponse vide ) : seuls les uuid ci-dessous sont stables.
DILY = {
    1: '72748b80-049d-11dd-9172-000d606f5dc6',   # A-M, 1878 : 1092 p.
    2: '9a69d590-1c0e-11dd-b5a8-000d606f5dc6',   # N-P, 1880 : 1274 p.
    3: '03a84110-008d-11dd-b365-000d606f5dc6',   # Q-S, 1882 : 996 p.
    4: 'f2ca3750-11e3-11dd-beb4-000d606f5dc6',   # T-Y : 1260 p.
    5: '46587290-057f-11dd-a42b-000d606f5dc6',   # Z-Z ( haceks ) : 1236 p.
    6: '18b40310-07ad-11dd-8ccf-000d606f5dc6',   # Dodatky D-N : 1222 p.
}

# Secours : memes volumes, scans Google d archive.org ( texte djvu ).
GOOG = {
    'g1': 'eskonmeckslovnk02kottgoog',
    'g3': 'eskonmeckslovnk00kottgoog',
    'g4': 'eskonmeckslovnk00unkngoog',
    'g5': 'eskonmeckslovnk04kottgoog',
    'g6a': 'eskonmeckslovnk01kottgoog',
    'g6b': 'eskonmeckslovnk05kottgoog',
}


def get(url, essais=4, timeout=60):
    for i in range(essais):
        try:
            return urllib.request.urlopen(url, timeout=timeout).read()
        except Exception as e:
            print('  essai %d : %s' % (i + 1, e))
            time.sleep(3)
    return None


def pages_de(dil, uuid):
    brut = get(API + 'uuid:' + uuid + '/children')
    if brut is None:
        print('dil %d : API injoignable' % dil)
        return []
    enfants = json.loads(brut)
    return [x['pid'] for x in enfants if x.get('model') == 'page']


def telecharge(tache):
    url, chemin = tache
    for essai in range(3):
        try:
            brut = urllib.request.urlopen(url, timeout=30).read()
            if brut[:1] == b'{':
                open(chemin, 'wb').write(b'')     # page sans OCR
            else:
                open(chemin, 'wb').write(brut)
            return True
        except Exception:
            time.sleep(2)
    return False


def decode(brut):
    if brut[:2] == b'\xff\xfe':
        return brut.decode('utf-16', errors='replace')
    if brut[:2] == b'\xfe\xff':
        return brut.decode('utf-16-be', errors='replace')
    if brut[:3] == b'\xef\xbb\xbf':
        return brut.decode('utf-8-sig', errors='replace')
    try:
        return brut.decode('utf-8')
    except UnicodeDecodeError:
        return brut.decode('utf-16-le', errors='replace')


def telecharge_dily():
    taches = []
    for dil, uuid in sorted(DILY.items()):
        dossier = os.path.join(PAGES, 'dil%d' % dil)
        os.makedirs(dossier, exist_ok=True)
        pids = pages_de(dil, uuid)
        print('dil %d : %d pages' % (dil, len(pids)))
        for i, pid in enumerate(pids):
            chemin = os.path.join(dossier, '%04d.bin' % i)
            if os.path.exists(chemin):
                continue                          # deja en cache
            url = API + pid.replace(':', '%3A') + '/streams/TEXT_OCR'
            taches.append((url, chemin))
    print('a telecharger : %d pages' % len(taches))
    t0 = time.time()
    ok = 0
    with ThreadPoolExecutor(max_workers=10) as ex:
        for i, res in enumerate(ex.map(telecharge, taches)):
            ok += 1 if res else 0
            if (i + 1) % 500 == 0:
                print('%d/%d (%.0fs)' % (i + 1, len(taches),
                                         time.time() - t0), flush=True)
    print('terminees : %d/%d en %.0fs' % (ok, len(taches),
                                          time.time() - t0))


def assemble_dily():
    os.makedirs(RAW, exist_ok=True)
    for dil in sorted(DILY):
        dossier = os.path.join(PAGES, 'dil%d' % dil)
        if not os.path.isdir(dossier):
            print('dil %d : aucune page en cache' % dil)
            continue
        indices = sorted(int(f[:-4]) for f in os.listdir(dossier)
                         if f.endswith('.bin'))
        n_ok = n_sans = 0
        trous = [i for a, b in zip(indices, indices[1:]) if b > a + 1]
        sortie = os.path.join(RAW, 'nk_dil%d.txt' % dil)
        with open(sortie, 'w', encoding='utf-8') as out:
            for idx in indices:
                brut = open(os.path.join(dossier, '%04d.bin' % idx),
                            'rb').read()
                if not brut or brut[:1] == b'{':
                    n_sans += 1                   # sans OCR
                    continue
                out.write(decode(brut).replace('\r', ''))
                out.write('\n')
                n_ok += 1
        if trous:
            print('dil %d : ATTENTION, pages manquantes : %s'
                  % (dil, trous))
        print('dil %d : %d pages ok, %d sans OCR -> %s'
              % (dil, n_ok, n_sans, sortie))


def telecharge_goog():
    os.makedirs(RAW, exist_ok=True)
    for nom, item in GOOG.items():
        sortie = os.path.join(RAW, 'goog_%s.txt' % nom)
        if os.path.exists(sortie) and os.path.getsize(sortie) > 0:
            print('%s : deja telecharge' % nom)
            continue
        url = ('https://archive.org/download/%s/%s_djvu.txt'
               % (item, item))
        brut = get(url, timeout=120)
        if brut is None:
            print('%s : ECHEC, relancer plus tard' % nom)
            continue
        open(sortie, 'wb').write(brut)
        print('%s : %d octets' % (nom, len(brut)))


if __name__ == '__main__':
    if '--goog' in sys.argv[1:]:
        telecharge_goog()
    telecharge_dily()
    assemble_dily()
