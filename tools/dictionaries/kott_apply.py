#!/usr/bin/env python3
# Grave assets/db/kott.db : les attestations tcheques du Cesko-
# nemecky slovnik ( Kott, 1878-1893, domaine public ) extraites
# par tools/dictionaries/kott_extract.py dans tools/dictionaries/kott_verbes.json ( 3 594
# vedettes {kott, dil, regle} ). Une base a part, comme geo.db :
# le workbench verify exige un schema identique sur les neuf
# bases de conjugaison, la table Kott n a donc pas sa place dans
# conjugation_cs.db ; l ecran de conjugation y lit la vedette
# atteste de son badge, le tirage au hasard du tcheque pioche
# dans le pool historique etendu des verbes attestes ( UNION
# dans lib/core/database.dart ).
# Sans --ecrire : tour a blanc, verifie le JSON, le garde-fou
# ( chaque verbe atteste existe dans conjugation_cs.db ) et, si
# kott.db existe deja, sa conformite au JSON. Avec --ecrire :
# grave la base, l empreinte ( tools/db_versions.py ) et le
# manifeste assets/db/versions.json. Idempotent : regrave du
# contenu identique, meme empreinte, manifeste inchange.
#   python tools/dictionaries/kott_apply.py [--ecrire]
# SPDX-License-Identifier : MIT
import json
import os
import sqlite3
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ICI, '..'))

import db_versions

JSON = os.path.join(ICI, 'kott_verbes.json')
ASSETS = os.path.join(ICI, '..', '..', 'assets', 'db')
BASE_CS = os.path.join(ASSETS, 'conjugation_cs.db')
BASE_KOTT = os.path.join(ASSETS, 'kott.db')


def charge():
    """Le JSON des attestations, verifie contre la base tcheque."""
    if not os.path.exists(JSON):
        sys.exit('MANQUE : %s ( relancer tools/dictionaries/kott_extract.py )' % JSON)
    jeu = json.load(open(JSON, encoding='utf-8'))
    if not jeu:
        sys.exit('%s est vide' % JSON)
    db = sqlite3.connect(BASE_CS)
    connus = {r[0] for r in db.execute('select distinct verb from verbs')}
    db.close()
    # garde-fou : le badge et le pool ne parlent que de verbes reels
    orphelins = sorted(set(jeu) - connus)
    if orphelins:
        sys.exit('verbes attestes absents de la base tcheque : %s'
                 % ', '.join(orphelins[:10]))
    return jeu


def verifie(jeu):
    """Compare une base kott.db existante au JSON : CONFORME ou ecart."""
    if not os.path.exists(BASE_KOTT):
        return False
    db = sqlite3.connect(BASE_KOTT)
    lignes = {r[0]: (r[1], r[2], r[3]) for r in
              db.execute('SELECT verb, kott, dil, regle FROM kott')}
    db.close()
    attendu = {v: (j['kott'], j['dil'], j['regle'])
               for v, j in jeu.items()}
    if lignes != attendu:
        diff = {v for v in set(lignes) | set(attendu)
                if lignes.get(v) != attendu.get(v)}
        sys.exit('ECARTS (%d) entre kott.db et le JSON : %s'
                 % (len(diff), ', '.join(sorted(diff)[:10])))
    return True


def grave(jeu):
    """( Re )ecrit kott.db depuis le JSON : deux gravures du meme
    JSON donnent le meme contenu logique, donc la meme empreinte."""
    if os.path.exists(BASE_KOTT):
        os.remove(BASE_KOTT)
    db = sqlite3.connect(BASE_KOTT)
    db.execute('CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT)')
    db.execute('CREATE TABLE kott (verb TEXT PRIMARY KEY,'
               ' kott TEXT, dil INTEGER, regle TEXT)')
    db.executemany('INSERT INTO kott (verb, kott, dil, regle)'
                   ' VALUES (?, ?, ?, ?)',
                   [(v, j['kott'], j['dil'], j['regle'])
                    for v, j in jeu.items()])
    db.commit()
    db.close()


if __name__ == '__main__':
    jeu = charge()
    dily = {}
    for j in jeu.values():
        dily[j['dil']] = dily.get(j['dil'], 0) + 1
    print('attestations : %d verbes ( par dil : %s )'
          % (len(jeu), dict(sorted(dily.items()))))
    if '--ecrire' in sys.argv[1:]:
        grave(jeu)
        empreinte = db_versions.grave(BASE_KOTT)
        print('grave : %s ( empreinte %s )' % (BASE_KOTT, empreinte))
        db_versions.manifeste(ASSETS)
    else:
        if verifie(jeu):
            print('CONFORME : %s correspond au JSON' % BASE_KOTT)
        else:
            print('tour a blanc ( --ecrire pour ecrire %s )' % BASE_KOTT)
