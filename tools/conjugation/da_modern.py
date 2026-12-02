#!/usr/bin/env python3
# Modernisation de l'orthographe roumaine des sens du Dictionarul
# Academiei (1913-1949) graves dans la base de langue roumaine :
# l orthographe de 1904 devient celle d aujourd hui, la ou la
# langue a vraiment change. Le français des gloses reste tel
# quel ( il est historique ). Version 2 : les regles aux motifs
# impossibles en français ( a-breve, i-circonflexe, s/t a
# virgule ) s appliquent aussi DANS les guillemets, qui
# recouvrent autant les gloses françaises que les citations
# roumaines du DA ( renvois « „A nimici/a anulă... »,
# « (pe lăngă cinevă) » ) ; seul « Trans. » corrige son P mal
# OCrise meme dans une glose française ( marque de region,
# pas d orthographe française ). Regles verifiees une a une
# sur l extraction ( tools/da_ocr/da_verbes.json, le
# 2026-12-01 ) :
#   ( 1 ) diacritiques a virgule ( meme carte que da_ortho.py,
#       le script reste autonome et idempotent ) ;
#   ( 2 ) elisions a l ancienne : într'o, într'un, printr',
#       dintr', intr'o -> trait d union moderne ( într-o... ) ;
#   ( 3 ) mots roumains impossibles en français ( partout,
#       guillemets compris ) : la famille des pronoms en
#       -va de 1904, a-breve parfois lu a-circonflexe (
#       cinevă/cinevâ, cuivă, undevă, cevă, altcevă,
#       altcinevă -> cineva, cuiva, undeva, ceva, altceva,
#       altcineva ), oaricine -> oricine, cînd -> când,
#       sânt -> sunt, sânteți -> sunteți, ete. -> etc.,
#       Prans -> Trans, ș'au -> s-au ;
#   ( 4 ) hors gloses françaises seulement : aci -> aici,
#       pre/po -> pe ( garde : preț « prix » et ses derives
#       ne bougent pas, l apostrophe refuse « pre- » des
#       troncations ) ;
#   ( 5 ) infinitifs a l ancienne apres « a/A (+ se, nu, o,
#       le, i, și) » : « a luă » -> « a lua », « a aveă » ->
#       « a avea », « a stă » -> « a sta », partout ( le
#       a-breve final n existe pas en français ), SEULEMENT
#       si le verbe moderne existe dans les lexiques du depot
#       ( tools/dictionaries/native_ro.json et tools/da_ocr/da_verbes.json,
#       a lancer de la racine du depot ) ; sinon le mot reste
#       en place et passe dans le rapport.
# Ne touche que les definitions DA : ni les autres sources, ni
# les autres langues. Idempotent. Sans --ecrire : tour a blanc.
#   python tools/conjugation/da_modern.py assets/db/conjugation_ro.db [--ecrire]
# SPDX-License-Identifier : MIT
import json
import os
import re
import sqlite3
import sys

SOURCE = 'Dictionarul Academiei (1913-1949)'

# Meme carte que da_ortho.py : le script peut se lancer seul.
DIACRITIQUES = [('ş', 'ș'), ('ţ', 'ț'), ('Ş', 'Ș'), ('Ţ', 'Ț')]

# Elisions a l ancienne -> trait d union moderne ( introuvables
# en français, appliquees partout ).
ELISIONS = [
    ("într'o", 'într-o'), ("Într'o", 'Într-o'),
    ("într'un", 'într-un'), ("Într'un", 'Într-un'),
    ("printr'o", 'printr-o'), ("printr'un", 'printr-un'),
    ("dintr'o", 'dintr-o'), ("dintr'un", 'dintr-un'),
    ("intr'o", 'într-o'), ("intr'un", 'într-un'),
]

# Mots litteraux dont le motif ne peut pas être du français
# ( a-breve, i-circonflexe, s/t a virgule, ou mot sans
# equivalent français ) : appliques PARTOUT, guillemets
# compris, car les guillemets du DA recouvrent aussi des
# citations roumaines. La famille des pronoms en -va de 1904
# finit en a-breve, parfois lu a-circonflexe par l OCR (
# cinevă/cinevâ, cuivă, undevă, cevă, altcevă, altcinevă ->
# cineva, cuiva, undeva, ceva, altceva, altcineva ). « Prans »
# garde son sens de marque de region ( Trans. ) meme dans
# une glose française.
MOTS_GLOBAL = [
    (r'\b(altcinev|altcev|cinev|cuiv|undev|cev)[ăâ]\b', r'\1a'),
    (r'\boaricine\b', 'oricine'),
    (r'\bcînd\b', 'când'),
    (r'\b([Ss])ânteți\b', r'\1unteți'),
    (r'\b([Ss])ânt\b', r'\1unt'),
    (r"\bete\b(?=[.,])", 'etc'),
    (r'\bPrans\b', 'Trans'),
    (r"\bș'au\b", 's-au'),
]

# Mots appliques uniquement hors gloses françaises ( entre „
# et ”/“ ) : « aci » pourrait être un « ici » français mal
# OCrise, « pre » et « po » des « par/près/pe » français.
MOTS_HORS_GLOSES = [
    (r'\baci\b', 'aici'),
    (r'\bpre\b(?!-)', 'pe'),
    (r'\bpo\b(?!-)', 'pe'),
]

# Infinitif a l ancienne : « a luă », « a se așeză », « A
# umpleă », « a stă ». Le candidat moderne doit exister dans
# les lexiques, sinon le mot reste en place ( garde ). Le
# a-breve final n existe pas en français : regle globale.
INFINITIF = re.compile(
    r'\b([aA])((?:\s+(?:se|nu|o|le|i|și))*)\s+([a-zăâîșț]+)ă\b')

# Glose française du DA : entre „ et ” ( ou “ si l OCR a garde
# le fermant anglais ; fermant non ferme : tout ce qui suit
# l ouvrant est epargne ). Le groupe garde les gloses dans
# le decoupage.
FRANCAIS = re.compile(r'(„[^”“]*[”“]?)')

# Motifs laisses en place mais signales dans le rapport.
SUSPECTS = [
    (r'\badevă\b', 'adevă ( troncation probable de adevărat )'),
    (r'\bînvă\b', 'învă ( troncation probable )'),
    (r'\bîntovă\b', 'întovă ( troncation probable )'),
    (r'\bnăvă\b', 'năvă ( troncation probable )'),
    (r'\bîmpovă\b', 'împovă ( troncation probable )'),
    (r'\bzdravă\b', 'zdravă ( troncation probable )'),
    (r'\brevă\b', 'revă ( troncation probable )'),
    (r'\bcovă\b', 'covă ( « la covă », page a revoir )'),
    (r'[a-zăâîșț](?:cinevă|cevă|cuivă|undevă)\b',
     'mot roumain colle avant ( OCR : pecevă = pe ceva ), a revoir'),
    (r'\bcinevă[a-zăâîșț]',
     'mot roumain colle apres ( OCR : cinevăs. ), a revoir'),
    (r"\bntr'", "elision inconnue ntr'"),
    (r"\b[aA] mă\b", 'a mă'),
    (r"\b[aA] [a-zăâîșț]*ă\b", 'infinitif non reconnu'),
]


def charge_lexique():
    """Infinitifs modernes des lexiques du depot ( a lancer de
    la racine ). Renvoie ( lexique, lexiques_lus )."""
    verbes = set()
    lus = []
    for chemin in ('tools/dictionaries/native_ro.json',
                   'tools/da_ocr/da_verbes.json'):
        if os.path.exists(chemin):
            with open(chemin, encoding='utf-8') as f:
                cles = json.load(f).keys()
            verbes |= {c.lower() for c in cles}
            lus.append(chemin)
    return verbes, lus


def corrige(texte, lexique, manques):
    """Renvoie (texte corrige, {regle: nombre})."""
    comptes = {}

    def note(cle, nombre=1):
        comptes[cle] = comptes.get(cle, 0) + nombre

    # 1. diacritiques d'abord ( les regles suivantes ecrivent
    #    s / t a virgule ).
    for avant, apres in DIACRITIQUES:
        if avant in texte:
            note('diacritiques', texte.count(avant))
            texte = texte.replace(avant, apres)
    # 2. elisions.
    for avant, apres in ELISIONS:
        if avant in texte:
            note('elisions', texte.count(avant))
            texte = texte.replace(avant, apres)
    # 3. mots roumains impossibles en français, guillemets
    #    compris.
    for motif, apres in MOTS_GLOBAL:
        texte, n = re.subn(motif, apres, texte)
        if n:
            note('mots', n)
    # 4. infinitifs, partout ( garde lexique ).
    def infinitif(m):
        mot = m.group(3)
        if mot.endswith('e'):
            candidat = mot[:-1] + 'ea'
        else:
            candidat = mot + 'a'
        if candidat.lower() in lexique:
            note('infinitifs')
            return m.group(0)[:-len(mot) - 1] + candidat
        manques.append(mot)
        return m.group(0)
    texte = INFINITIF.sub(infinitif, texte)
    # 5. aci et pre, hors gloses françaises.
    morceaux = FRANCAIS.split(texte)
    for i in range(0, len(morceaux), 2):
        if not morceaux[i]:
            continue
        for motif, apres in MOTS_HORS_GLOSES:
            morceaux[i], n = re.subn(motif, apres, morceaux[i])
            if n:
                note('mots', n)
    return ''.join(morceaux), comptes


def corrige_base(base, ecrire, lexique):
    db = sqlite3.connect(base)
    cur = db.cursor()
    total = {}
    manques = []
    modifies = 0

    # 1. table normalisee.
    rangs = cur.execute('SELECT rowid, text FROM definitions '
                        'WHERE tag=?', (SOURCE,)).fetchall()
    for rowid, texte in rangs:
        corrige_, comptes = corrige(texte, lexique, manques)
        if corrige_ != texte:
            modifies += 1
            for k, v in comptes.items():
                total[k] = total.get(k, 0) + v
            if ecrire:
                cur.execute('UPDATE definitions SET text=? '
                            'WHERE rowid=?', (corrige_, rowid))

    # 2. chaine payload defs : seuls les segments DA.
    defs = cur.execute(
        "SELECT value FROM payload WHERE kind='defs'").fetchone()[0]
    payload_modifs = 0

    def segment(m):
        nonlocal payload_modifs
        etiquette, texte = m.group(1), m.group(2)
        corrige_, comptes = corrige(texte, lexique, manques)
        if corrige_ != texte:
            payload_modifs += 1
            for k, v in comptes.items():
                total[k] = total.get(k, 0) + v
        return etiquette + corrige_

    motif = re.compile('(\\x01?' + re.escape(SOURCE) +
                      '\\x04)([^\\x02\\x03]*)')
    nouveau_defs = motif.sub(segment, defs)
    if ecrire and nouveau_defs != defs:
        cur.execute("UPDATE payload SET value=? WHERE kind='defs'",
                    (nouveau_defs,))
    if ecrire:
        db.commit()
    db.close()

    print('%d definitions DA, %d modifiees, %d segments du payload'
          % (len(rangs), modifies, payload_modifs))
    for k in sorted(total):
        print('  %-14s %5d' % (k, total[k]))
    if manques:
        uniques = sorted(set(manques))
        print('infinitifs laisses en place (%d occurrences,'
              ' %d mots : verbe moderne introuvable dans les'
              ' lexiques ) :' % (len(manques), len(uniques)))
        for mot in uniques[:15]:
            print('  - %s' % mot)
    if not ecrire:
        print('tour a blanc : relancer avec --ecrire')
    else:
        print('OK, mode : ECRITURE')


def rapport(base):
    """Liste les motifs laisses en place ( a revoir a la main,
    avec la page CLRE correspondante )."""
    db = sqlite3.connect(base)
    cur = db.cursor()
    restes = []
    for (texte,) in cur.execute(
            'SELECT text FROM definitions WHERE tag=?', (SOURCE,)):
        for motif, etiquette in SUSPECTS:
            for _ in re.finditer(motif, texte):
                restes.append((etiquette, texte[:60]))
    db.close()
    # L'infinitif non reconnu domine la liste : on compte sans
    # repeter chaque texte.
    if restes:
        print('suspects restants (%d occurrences) :' % len(restes))
        vus = set()
        for etiquette, texte in restes:
            if len(vus) < 20 and texte not in vus:
                vus.add(texte)
                print('  [%s] %s' % (etiquette, texte))


if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if a != '--ecrire']
    if not args:
        print(__doc__)
        sys.exit(1)
    lexique, lus = charge_lexique()
    if not lexique:
        print('AVERTISSEMENT : aucun lexique trouve ( lancer de'
              ' la racine du depot ), la regle des infinitifs'
              ' est desactivee.')
    else:
        print('lexique : %d verbes ( %s )' %
              (len(lexique), ', '.join(lus)))
    corrige_base(args[0], '--ecrire' in sys.argv, lexique)
    rapport(args[0])
