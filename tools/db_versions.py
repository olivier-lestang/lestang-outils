# -*- coding: utf-8 -*-
"""Les empreintes des bases de assets/db.

Le lot 83 rafraichissait la copie installee d une base ( le dossier de
l application, pas l asset embarque ) quand son meta.version differait
de la constante databaseVersion de lib/core/database.dart : la constante n a
jamais bouge depuis, la base roumaine a change cinq fois, et la copie
des premiers lancements ne s est jamais rafraichie ( le pool historique
du tirage au hasard restait vide, cf. le lot 130 ).

Ici la version d une base EST son contenu : empreinte() hache les
tables et leurs lignes ( la table meta exclue, elle porte l empreinte
elle-meme ), grave() ecrit l empreinte dans meta.version, manifeste()
embarque les empreintes de toutes les bases de assets/db dans
versions.json ; lib/core/database.dart compare la version gravee de la copie
installee a l entree du manifeste embarque et la rafraichit des qu une
base change. Plus aucune constante a tenir a jour.

SPDX-License-Identifier : MIT.
"""
import hashlib
import json
import os
import sqlite3

ICI = os.path.dirname(os.path.abspath(__file__))
MANIFESTE = os.path.join(ICI, '..', 'assets', 'db', 'versions.json')


def empreinte(chemin):
    """L empreinte du contenu logique d une base : sha256 sur 16 hex.

    Tables et colonnes dans l ordre alphabetic, lignes dans l ordre
    d insertion, la table meta exclue : deux bases au meme contenu
    logique portent la meme empreinte, meme si le fichier binaire
    differe ( vacuum, taille des pages )."""
    h = hashlib.sha256()
    db = sqlite3.connect('file:%s?mode=ro' % os.path.abspath(chemin),
                         uri=True)
    tables = [r[0] for r in db.execute(
        "SELECT name FROM sqlite_master WHERE type='table'"
        " AND name != 'meta' ORDER BY name")]
    for t in tables:
        h.update(t.encode('utf-8'))
        for c in db.execute('PRAGMA table_info(%s)' % t):
            h.update(c[1].encode('utf-8'))
        try:
            lignes = db.execute(
                'SELECT * FROM %s ORDER BY rowid' % t).fetchall()
        except sqlite3.OperationalError:
            # table WITHOUT ROWID : l ordre des lignes suit la cle
            lignes = db.execute('SELECT * FROM %s' % t).fetchall()
        for ligne in lignes:
            for v in ligne:
                h.update(b'\x00' if v is None else
                         v if isinstance(v, bytes)
                         else str(v).encode('utf-8'))
    db.close()
    return h.hexdigest()[:16]


def grave(chemin):
    """Ecrit l empreinte dans meta.version : idempotent, une base au
    contenu inchangee garde la meme empreinte."""
    db = sqlite3.connect(chemin)
    db.execute("INSERT OR REPLACE INTO meta(key, value)"
               " VALUES('version', ?)", (empreinte(chemin),))
    db.commit()
    db.close()
    return empreinte(chemin)


def lue(chemin):
    """La version gravee dans meta.version, None si absente."""
    db = sqlite3.connect(chemin)
    r = db.execute(
        "SELECT value FROM meta WHERE key='version'").fetchone()
    db.close()
    return None if r is None else r[0]


def manifeste(dossier):
    """Regenere assets/db/versions.json : une entree par base du
    dossier, l empreinte calculee depuis le contenu ( jamais lue dans
    meta, sinon une base oubliee de grave garderait une empreinte
    perimee ) ; les bases dont le meta ne porte pas encore la bonne
    empreinte se gravent au passage, si bien que meta et manifeste
    restent coherents apres chaque passage d un outil."""
    entrees = {}
    for nom in sorted(os.listdir(dossier)):
        if not nom.endswith('.db'):
            continue
        chemin = os.path.join(dossier, nom)
        e = empreinte(chemin)
        if lue(chemin) != e:
            grave(chemin)
        entrees[nom] = e
    precedent = None
    if os.path.exists(MANIFESTE):
        with open(MANIFESTE, encoding='utf-8') as f:
            precedent = f.read()
    contenu = json.dumps(entrees, indent=2, sort_keys=True,
                         ensure_ascii=False) + '\n'
    if contenu != precedent:
        with open(MANIFESTE, 'w', encoding='utf-8') as f:
            f.write(contenu)
    print('versions.json regenere : %d bases' % len(entrees))
    return entrees
