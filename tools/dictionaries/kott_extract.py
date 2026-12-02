#!/usr/bin/env python3
# Extraction des verbes attestes dans le Cesko-nemecky slovnik
# ( Kott, 1878-1893, texte OCR de tools/kott_ocr/raw/, voir
# tools/dictionaries/kott_dl.py ) pour les 4 134 verbes de la base tcheque
# ( assets/db/conjugation_cs.db ). Modernise l orthographe pre-1953
# de Kott vers l infinitif court moderne par regles ordonnees
# ( R1 -ti -> -t, R2 ss -> s, R3 allonger la quantite, R4 e-hacek
# -> e-acute/i-acute, R6 ne-, R8 raccourcir, +var variante de
# quantite, R7 repli plie insensible aux diacritiques, +G secours
# Google ). Chaque vedette candidate est filtree : pas de mention
# de nom de la grammaire ( m., n., f. ) apres le token.
# Les attestations retenues ont ete verifiees une a une ; le tri
# preferent la vedette de debut de ligne ( tier A ), puis
# l identite, puis les regles simples. REJETS et OVERRIDES
# consignent la revue humaine du 2026-12-02.
# Sans --ecrire : tour a blanc, verifie le fichier existant
# tools/dictionaries/kott_verbes.json et signale tout ecart.
#   python tools/dictionaries/kott_extract.py [--ecrire]
# SPDX-License-Identifier : MIT
import json
import os
import re
import sqlite3
import sys
from collections import Counter, defaultdict

ICI = os.path.dirname(os.path.abspath(__file__))
KOTT = os.path.join(ICI, '..', 'kott_ocr')
RAW = os.path.join(KOTT, 'raw')
BASE_CS = os.path.join(ICI, '..', '..', 'assets', 'db', 'conjugation_cs.db')
SORTIE = os.path.join(ICI, 'kott_verbes.json')

# Attestations ecartees a la main : la regle attribue a tort la
# vedette Kott au verbe moderne ( homonymes, sens post-1893,
# saut d accent intransitif -> transitif ).
REJETS = {
    'tykat': 'tykati/týkati = concerner ( tykadlo ), pas le tutoiement',
    'zešílet': 'zesíleti = stark werden = zesílet',
    'prasit': 'prasit ( 20e s., de prase ) ; Kott n a que prášiti',
    'odminovat': 'odměňovati = remunerer, pas poser des mines',
    'zaminovat': 'zamiňovati = substituer, pas miner',
    'oblenit': 'Obleněti = couvrir ( intrans. ), transitif sans attestation',
    'sousedit': 'Souseděti = habiter, pas etre assis ensemble',
    'zlevnit': 'Zlevněti = baisser ( intrans. ), transitif du 20e s.',
    'ozdravit': 'Ozdravěti = guerir ( intrans. ), transitif du 20e s.',
    'třetit': 'attestation unique douteuse ( OCR )',
    'šiknout': 'síknouti = seknouti dialectal, pas šiknout',
}

# Attestations choisies a la main : la vedette existe mais le tri
# avait retenu un contexte moins bon ( renvoi, metallurgie ).
OVERRIDES = {
    'odbýt': ('odbyti', 'dil1'),
    'dojít': ('dojíti', 'dil3'),
    'pohanět': ('pohaněti', 'dil1'),
    'svářit': ('svářiti', 'dil3'),
    'užít': ('užíti', 'dil2'),
}

db = sqlite3.connect(BASE_CS)
MOTEURS = sorted(r[0] for r in db.execute('select distinct verb from verbs'))
ES = set(MOTEURS)
FOLD = str.maketrans('áčďéěíňóřšťúůýžÁČĎÉĚÍŇÓŘŠŤÚŮÝŽ',
                     'acdeeinorstuuyzacdeeinorstuuyz')
FOLD_ORACLE = defaultdict(list)
for v in MOTEURS:
    FOLD_ORACLE[v.lower().translate(FOLD)].append(v)


def plie(w):
    return w.lower().translate(FOLD)


VOLS = {}
for dil in range(1, 7):
    chemin = os.path.join(RAW, 'nk_dil%d.txt' % dil)
    if os.path.exists(chemin):
        VOLS['dil%d' % dil] = chemin
    else:
        print('MANQUE : %s ( relancer tools/dictionaries/kott_dl.py )' % chemin)

GOOG = {}
for nom in ('g1', 'g3', 'g4', 'g5', 'g6a', 'g6b'):
    chemin = os.path.join(RAW, 'goog_%s.txt' % nom)
    if os.path.exists(chemin):
        GOOG[nom] = chemin
if not GOOG:
    print('ATTENTION : aucun scan Google de secours '
           '( --goog de tools/dictionaries/kott_dl.py ), ~14 verbes de moins')

LETTRES = ('a-zA-Z'
           'áčďéěíňóřšťúůýžÁČĎÉĚÍŇÓŘŠŤÚŮÝŽ')
TOKRE = re.compile('[' + LETTRES + ']{3,}')
CES = re.compile('(?<=[%s])-+\\s*\\n\\s*(?=[%s])' % (LETTRES, LETTRES))
CES2 = re.compile('(?<=[%s])-\\s+(?=[%s])' % (LETTRES, LETTRES))
NOM = re.compile(r'^\s*[,;]?\s*(?:[a-zěéíýáůo]{1,4}\s*[,;]\s*){0,2}[mfn]\.')

COURT = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o',
         'ý': 'y', 'ú': 'u', 'ů': 'u', 'ě': 'e'}
LONG = {'a': 'á', 'e': 'é', 'i': 'í', 'o': 'ó', 'y': 'ý', 'u': 'ú'}
NORM_Q = str.maketrans('áéíóýúů', 'aeioyuu')


def variante_quantite(a, b):
    return a != b and a.translate(NORM_Q) == b.translate(NORM_Q)


def variantes(x):
    exactes, formes = [], []

    def push(c, r):
        exactes.append((c, r))
        if c not in formes:
            formes.append(c)

    if x in ES:
        push(x, 'identite')
    r = None
    if x.endswith('ti'):
        r = x[:-2] + 't'
    elif x.endswith('ci'):
        r = x[:-2] + 'ct'
    elif x.endswith('cti'):
        r = x[:-3] + 'ct'
    elif x.endswith('t'):
        r = x
    if r:
        push(r, 'R1')
        m = re.search(r'([áéíóýúůě])([bcčdďfghjklmnňpqrřsštťvzž]*)$', r)
        if m:
            push(r[:m.start(1)] + COURT[m.group(1)] + m.group(2), 'R8')
        m = re.search(r'([aeiyou])([bcčdďfghjklmnňpqrřsštťvzž]*)$', r)
        if m:
            push(r[:m.start(1)] + LONG[m.group(1)] + m.group(2), 'R3')
        if 'ě' in r:
            push(r.replace('ě', 'é'), 'R4é')
            push(r.replace('ě', 'í'), 'R4í')
        if 'ss' in r:
            push(r.replace('ss', 's'), 'R2')
    return exactes, formes


def modernise(tok):
    tl = tok.lower()
    out, formes = [], []
    ex, fm = variantes(tl)
    formes.extend(fm)
    for c, reg in ex:
        if c in ES:
            out.append((c, reg))
            break
    if tl.startswith('ne'):
        ex2, fm2 = variantes(tl[2:])
        formes.extend(fm2)
        for c, reg in ex2:
            if c in ES:
                out.append((c, 'R6+' + reg))
                break
    return out, formes


toutes = defaultdict(list)
vus = set()


def note(v, kott, vol, reg, tier, ctx, ambigu=0):
    cle = (v, kott, vol, reg)
    if cle in vus:
        return
    vus.add(cle)
    toutes[v].append({'kott': kott, 'vol': vol, 'regle': reg,
                      'tier': tier, 'ctx': ctx, 'ambigu': ambigu})


def passe(vol, chemin, tier_A_seulement=False, suffixe='',
          nouveaux_seulement=None):
    brut = open(chemin, encoding='utf-8', errors='replace').read()
    corpus = [brut, CES2.sub('', CES.sub('', brut))]
    for ci, texte in enumerate(corpus):
        for seg in re.split(r'[\n|]', texte):
            toks = list(TOKRE.finditer(seg))
            for k, m in enumerate(toks):
                t = m.group(0)
                if t[-1] not in ('t', 'i', 'j', 'c'):
                    continue
                if tier_A_seulement and not (k == 0 and ci == 0):
                    break
                apres = seg[m.end():m.end() + 18]
                if NOM.match(apres):
                    continue
                tier = 'A' if (k == 0 and ci == 0) else 'B'
                res, formes = modernise(t)
                if not res and t.endswith('či') and len(t) > 4:
                    res2, formes2 = modernise(t[:-2] + 'ci')
                    if res2:
                        res = [(v, reg + '+č') for v, reg in res2]
                        formes = formes2
                if nouveaux_seulement is not None:
                    res = [(v, reg) for v, reg in res
                           if v not in nouveaux_seulement]
                ctx = seg[max(0, m.start() - 32):m.end() + 42]
                ctx = ctx.replace('\n', ' ').strip()
                for v, reg in res:
                    note(v, t, vol, reg + suffixe, tier, ctx)
                    for jumeau in FOLD_ORACLE.get(plie(v), []):
                        if jumeau != v and variante_quantite(jumeau, v):
                            note(jumeau, t, vol, reg + '+var', tier, ctx)
                if formes:
                    for f in formes:
                        fp = plie(f)
                        if len(fp) < 4:
                            continue
                        cands = FOLD_ORACLE.get(fp)
                        if cands:
                            if nouveaux_seulement is not None:
                                cands = [v for v in cands
                                         if v not in nouveaux_seulement]
                                if not cands:
                                    continue
                            for v in cands:
                                note(v, t, vol, 'R7' + suffixe, tier, ctx,
                                     ambigu=1 if len(cands) > 1 else 0)
                            break


ORDRE = {'R1': 0, 'identite': 1, 'R2': 2, 'R8': 3, 'R6+R1': 4, 'R3': 5,
         'R4é': 6, 'R4í': 7, 'R6+identite': 8, 'R6+R3': 9,
         'R1+var': 10, 'R8+var': 11, 'R6+R8': 12, 'R3+var': 13,
         'R3+č': 14, 'R7': 15}


def cle_tri(a):
    base = a['regle'].replace('+G', '').replace('+č', '')
    base = base.replace('+var', '')
    return (ORDRE.get(base, 20),
            1 if a['tier'] == 'B' else 0, a['ambigu'])


def dil_de(vol):
    return int(vol[3]) if vol.startswith('dil') else int(vol[1])


def extrait():
    for vol, chemin in sorted(VOLS.items()):
        passe(vol, chemin)
    deja = set(toutes)
    for vol, chemin in sorted(GOOG.items()):
        passe(vol, chemin, tier_A_seulement=True, suffixe='+G',
              nouveaux_seulement=deja)

    jeu = {}
    for v, lst in toutes.items():
        lst.sort(key=cle_tri)
        a = lst[0]
        if v in OVERRIDES:
            kf, vol = OVERRIDES[v]
            cand = [x for x in lst
                    if x['kott'].lower() == kf and x['vol'] == vol]
            if not cand:
                sys.exit('OVERRIDE introuvable : %s (%s, %s)' % (v, kf, vol))
            a = min(cand, key=cle_tri)
        jeu[v] = {'kott': a['kott'], 'dil': dil_de(a['vol']),
                  'regle': a['regle']}
    for v in REJETS:
        jeu.pop(v, None)
    return dict(sorted(jeu.items()))


if __name__ == '__main__':
    jeu = extrait()
    manquants = len(MOTEURS) - len(jeu)
    print('dily NK : %d, secours Google : %d' % (len(VOLS), len(GOOG)))
    print('verbes attestes : %d / %d ( %.1f %% ), manquants : %d'
          % (len(jeu), len(MOTEURS), 100.0 * len(jeu) / len(MOTEURS),
             manquants))
    print('par regle :', dict(Counter(x['regle'] for x in jeu.values())
                              .most_common()))
    print('par dil   :', dict(sorted(Counter(x['dil'] for x in jeu.values())
                                      .items())))
    assert set(jeu) <= ES, 'verbe hors base !'
    assert all(1 <= x['dil'] <= 6 for x in jeu.values()), 'dil !'
    assert all(x['kott'] for x in jeu.values()), 'kott vide !'
    if '--ecrire' in sys.argv[1:]:
        with open(SORTIE, 'w', encoding='utf-8') as f:
            json.dump(jeu, f, ensure_ascii=False, indent=1)
        print('ecrit : %s' % SORTIE)
    elif os.path.exists(SORTIE):
        avec = json.load(open(SORTIE, encoding='utf-8'))
        if avec == jeu:
            print('CONFORME : %s correspond au corpus' % SORTIE)
        else:
            diff = {v for v in set(avec) | set(jeu)
                    if avec.get(v) != jeu.get(v)}
            print('ECARTS (%d) :' % len(diff))
            for v in sorted(diff)[:10]:
                print('  %s : %s / %s' % (v, avec.get(v), jeu.get(v)))
            sys.exit(1)
    else:
        print('tour a blanc ( --ecrire pour ecrire %s )' % SORTIE)
