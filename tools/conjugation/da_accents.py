#!/usr/bin/env python3
# Restauration des accents des gloses françaises du Dictionarul
# Academiei (1913-1949) graves dans la base de langue roumaine.
# L OCR Tesseract ron ( modele standard comme tessdata_best,
# verifie sur la page d « abate » le 2026-12-01 : zero accent
# français produit par les deux modeles ) a perdu les accents
# des gloses françaises « „...“ » du DA. Ce script les
# restaure par lexique : la carte unaccente -> accentue est
# construite depuis les definitions françaises de
# assets/db/conjugation_fr.db ( 41 652 sens accentues ),
# puis appliquee aux mots ASCII des definitions du DA (
# gloses „...“ et contexte français ), avec des gardes :
#   - mot d au moins 3 lettres, sans accent ; les
#     abreviations de dictionnaire ( « Refl. », « Fig. »,
#     « Pop. »... liste ABREV ) ne touchent pas, et un point
#     final de phrase ne bloque pas la restauration ;
#   - le mot non accentue ne doit pas être un mot roumain
#     ( definitions ro. Wiktionary + infinitifs de
#     tools/dictionaries/native_ro.json et tools/da_ocr/da_verbes.json :
#     « bat », « tot », « ca » restent roumains ) ;
#   - le candidat accentue doit être unique ( « separe » a
#     deux formes possibles -> reste en place ), presente au
#     moins deux fois dans le lexique français, et sans point ;
#   - la forme non accentuee ne doit pas être elle-meme un
#     mot français courant ( « des », « sur », « passe »
#     restent : « des » peut être la vraie forme ; au pire
#     deux occurrences de bruit sont tolerees ) ;
#   - cles INTERDITES ecartees, verifiees une a une dans la
#     base le 2026-12-01 : mots roumains sans diacritique (
#     « dela » = de la, « regal », « regi », « regiment »,
#     « complement », « jure », « bati », « scene », « ecu »,
#     « alle » ), mauvais mot français restitue par l OCR (
#     « metre » = mettre, « coiter » = couter, « mere » =
#     mener ), formes ambiguues ou bruit OCR ( « fosse »,
#     « gonfle », « jetes », « delivre » ).
# Exemples restaures ( verifies un a un dans la base du
# 2026-12-01 ) : Devier -> Dévier, etre -> être, separer
# -> séparer, tete -> tête, armee -> armée, creer -> créer.
# Ne touche que les definitions DA ( ni les autres sources,
# ni les autres langues, jamais le roumain ). Idempotent.
# Sans --ecrire : tour a blanc.
#   python tools/conjugation/da_accents.py assets/db/conjugation_ro.db [--ecrire]
# SPDX-License-Identifier : MIT
import collections
import json
import os
import re
import sqlite3
import sys
import unicodedata

ICI = os.path.dirname(os.path.abspath(__file__))
SOURCE = 'Dictionarul Academiei (1913-1949)'
FR_DB = os.path.join(ICI, '..', '..', 'assets', 'db', 'conjugation_fr.db')

# Abreviations de dictionnaire que la carte ne doit jamais
# toucher ( meme sans point final ).
ABREV = {
    'refl', 'impers', 'imprs', 'vb', 'adj', 'subst', 'pron', 'adv',
    'interj', 'trans', 'intr', 'tranz', 'intranz', 'fig', 'pop',
    'fam', 'jur', 'ext', 'prep', 'conj', 'num', 'etim', 'cfr', 'cf',
    'v', 'id', 'nn', 'nr', 's', 'm', 'f', 'n', 'pl', 'pers', 'anat',
    'bot', 'zool', 'ornit', 'icht', 'ent', 'geog', 'hist', 'mil',
    'mar', 'teol', 'eccl', 'mit', 'chim', 'fiz', 'med', 'jurid',
    'com', 'fin', 'inv', 'ob', 'apoc', 'hip', 'lit', 'mitol',
    'reflpers', 'imper',
}

MOT = re.compile(r"[a-zA-ZàâçéèêëîïôûùüœÀÂÇÉÈÊËÎÏÔÛÙÜŒ]+")
ASCII = re.compile(r'\b[A-Za-z]{3,}\b')

# Cles que la carte ne doit jamais restituer ( voir en tete ).
INTERDITS = {
    'alle', 'bati', 'coiter', 'complement', 'delivre', 'dela',
    'ecu', 'fosse', 'gonfle', 'jetes', 'jure', 'mere', 'metre',
    'regal', 'regi', 'regiment', 'scene',
}


def sans_accents(s):
    return ''.join(c for c in unicodedata.normalize('NFD', s)
                   if not unicodedata.combining(c))


def mots(texte):
    for m in MOT.finditer(texte):
        yield m.group(0).lower()


def charge_cartes(base):
    """Construit ( carte de restauration, candidats,
    mots roumains, frequences françaises ) depuis les
    bases du depot."""
    # lexique français
    if not os.path.exists(FR_DB):
        print('ERREUR : %s introuvable ( base française du'
              ' depot ).' % FR_DB)
        sys.exit(1)
    freq = collections.Counter()
    db = sqlite3.connect(FR_DB)
    for (t,) in db.execute('SELECT text FROM definitions'):
        freq.update(mots(t))
    db.close()

    # mots roumains : defs ro. Wiktionary de la base visee +
    # infinitifs des lexiques du depot.
    roumains = set()
    db = sqlite3.connect(base)
    for (t,) in db.execute(
            "SELECT text FROM definitions WHERE tag='ro. Wiktionary'"):
        roumains.update(mots(t))
    db.close()
    for chemin in ('tools/dictionaries/native_ro.json',
                   'tools/da_ocr/da_verbes.json'):
        if os.path.exists(chemin):
            with open(chemin, encoding='utf-8') as f:
                roumains |= {c.lower()
                             for c in json.load(f).keys()}

    # candidats : unaccente -> compteur des formes accentuees.
    cands = collections.defaultdict(collections.Counter)
    for w, n in freq.items():
        if any(c in w for c in 'éèêëàâçôûùïîœ'):
            if '.' in w:
                continue
            cands[sans_accents(w).replace('œ', 'oe')
                  .replace('æ', 'ae')][w] += n
    # carte : candidat unique et assez frequent ; la forme
    # non accentuee n est pas un mot français courant ( au
    # plus deux occurrences de bruit tolerees ).
    carte = {k: next(iter(c.keys()))
             for k, c in cands.items()
             if len(c) == 1
             and next(iter(c.values())) >= 2
             and freq.get(k, 0) <= 2}
    return carte, cands, roumains, freq


def corrige(texte, carte, roumains, freq, appliques):
    """Renvoie (texte corrige, nombre de mots restaures)."""
    nombre = 0

    def remplace(m):
        nonlocal nombre
        w = m.group(0)
        k = w.lower()
        if k in ABREV or k in INTERDITS or k in roumains:
            return w
        c = carte.get(k)
        if c:
            appliques[(k, c)] += 1
            nombre += 1
            if w.isupper():
                return c.upper()
            if w[0].isupper():
                return c.capitalize()
            return c
        return w
    corrige_ = ASCII.sub(remplace, texte)
    return corrige_, nombre


def corrige_base(base, ecrire, carte, roumains, freq):
    db = sqlite3.connect(base)
    cur = db.cursor()
    appliques = collections.Counter()
    modifies = 0
    restaures = 0

    rangs = cur.execute('SELECT rowid, text FROM definitions '
                        'WHERE tag=?', (SOURCE,)).fetchall()
    for rowid, texte in rangs:
        corrige_, n = corrige(texte, carte, roumains, freq,
                              appliques)
        if corrige_ != texte:
            modifies += 1
            restaures += n
            if ecrire:
                cur.execute('UPDATE definitions SET text=? '
                            'WHERE rowid=?', (corrige_, rowid))

    defs = cur.execute(
        "SELECT value FROM payload WHERE kind='defs'").fetchone()[0]
    payload_modifs = 0

    def segment(m):
        nonlocal restaures, payload_modifs
        etiquette, texte = m.group(1), m.group(2)
        corrige_, n = corrige(texte, carte, roumains, freq,
                              appliques)
        if corrige_ != texte:
            payload_modifs += 1
            restaures += n
        return etiquette + corrige_

    motif = re.compile('(\\x01?' + re.escape(SOURCE) +
                      '\\x04)([^\\x02\\x03]*)')
    nouveau = motif.sub(segment, defs)
    if ecrire and nouveau != defs:
        cur.execute("UPDATE payload SET value=? WHERE kind='defs'",
                    (nouveau,))
    if ecrire:
        db.commit()
    db.close()

    print('%d definitions DA, %d modifiees, %d segments du'
          ' payload, %d mots restaures' %
          (len(rangs), modifies, payload_modifs, restaures))
    for (a, c), n in sorted(appliques.items(), key=lambda x: -x[1]):
        print('  %-14s -> %-14s %d' % (a, c, n))
    if not ecrire:
        print('tour a blanc : relancer avec --ecrire')
    else:
        print('OK, mode : ECRITURE')


def rapport(base, roumains, freq, cands):
    """Liste les mots laisses sans accent parce que leur
    forme non accentuee est aussi un mot français courant
    ou ambigu ( a trancher a la main si besoin )."""
    db = sqlite3.connect(base)
    cur = db.cursor()
    laisses = collections.Counter()
    for (texte,) in cur.execute(
            'SELECT text FROM definitions WHERE tag=?', (SOURCE,)):
        for m in ASCII.finditer(texte):
            k = m.group(0).lower()
            if k in roumains or k in ABREV or k in INTERDITS:
                continue
            if any(n >= 2 for n in cands.get(k, {}).values()) \
                    and (k not in cands or freq.get(k, 0) > 2):
                laisses[k] += 1
    db.close()
    if laisses:
        print('formes laissées ( mot français courant ou'
              ' ambigu, a trancher a la main ) :')
        for k, n in laisses.most_common(12):
            formes = ', '.join(sorted(cands.get(k, {})))
            print('  %-14s %d   candidats : %s' % (k, n, formes))


if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if a != '--ecrire']
    if not args:
        print(__doc__)
        sys.exit(1)
    carte, cands, roumains, freq = charge_cartes(args[0])
    print('carte de restauration : %d mots ; mots roumains'
          ' connus : %d' % (len(carte), len(roumains)))
    corrige_base(args[0], '--ecrire' in sys.argv, carte, roumains,
                 freq)
    rapport(args[0], roumains, freq, cands)
