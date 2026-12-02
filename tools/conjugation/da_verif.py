#!/usr/bin/env python3
# Diagnostic du tirage au hasard roumain : verifie que la source
# Dictionarul Academiei est bien declaree une seule fois, que les
# lignes de la table definitions portent la bonne etiquette, que
# le payload defs contient les sens DA sous le nouveau nom ( et
# pas sous l ancien ), et echantillonne le pool historique que
# l app lit. Lecture seule, ne change rien.
#   python tools/conjugation/da_verif.py assets/db/conjugation_ro.db
# SPDX-License-Identifier : MIT
import random
import sqlite3
import sys

ANCIEN = 'DA 1913-1949'
NOUVEAU = 'Dictionarul Academiei (1913-1949)'


def main(base):
    db = sqlite3.connect(base)
    cur = db.cursor()

    print('== sources ==')
    for ident, nom in cur.execute('SELECT id, name FROM sources'):
        marque = ' <-- ANCIEN NOM' if nom == ANCIEN else ''
        print('  id %d : %s%s' % (ident, nom, marque))

    print('== table definitions, par etiquette ==')
    for tag, n in cur.execute(
            'SELECT tag, COUNT(*) FROM definitions GROUP BY tag'):
        print('  %-38s %d' % (tag, n))

    defs = cur.execute(
        "SELECT value FROM payload WHERE kind='defs'").fetchone()[0]
    anciens = defs.count('\x01' + ANCIEN + '\x04') + \
        defs.count('\x03' + ANCIEN + '\x04')
    nouveaux = defs.count('\x01' + NOUVEAU + '\x04') + \
        defs.count('\x03' + NOUVEAU + '\x04')
    print('== payload defs ==')
    print('  segments DA ancien nom : %d' % anciens)
    print('  segments DA nouveau nom : %d' % nouveaux)

    print('== pool historique ( la requete de l app ) ==')
    historic = [r[0] for r in cur.execute(
        "SELECT DISTINCT d.verb FROM definitions d JOIN sources s"
        " ON s.id = d.source_id WHERE s.name NOT LIKE '%Wiktionary%'"
        " AND s.name NOT LIKE '%Wiktionnaire%'")]
    print('  %d verbes' % len(historic))
    sans_wikt = 0
    # verbes du pool sans definition Wiktionary : l entree du
    # payload ne commence pas par l etiquette Wiktionary
    par_verbe = {}
    for p in defs.split('\x02'):
        k = p.split('\x01')
        if len(k) == 2 and k[0]:
            par_verbe[k[0]] = k[1]
    for v in historic:
        blob = par_verbe.get(v, '')
        if not blob.startswith('ro. Wiktionary\x04'):
            sans_wikt += 1
    print('  verbes du pool SANS definition Wiktionary : %d'
          % sans_wikt)

    print('== echantillon de 8 verbes du pool ==')
    hasard = random.Random(1913)
    for v in hasard.sample(historic, min(8, len(historic))):
        blob = par_verbe.get(v, '')
        n_da = blob.count('\x03' + NOUVEAU + '\x04') + \
            (1 if blob.startswith(NOUVEAU + '\x04') else 0)
        n_da_a = blob.count('\x03' + ANCIEN + '\x04') + \
            (1 if blob.startswith(ANCIEN + '\x04') else 0)
        wikt = blob.startswith('ro. Wiktionary\x04')
        print('  %-16s sens DA nouveau=%d ancien=%d wikt=%s'
              % (v, n_da, n_da_a, 'oui' if wikt else 'NON'))
    db.close()
    print('fin : lecture seule, rien n a ete modifie')


if __name__ == '__main__':
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(1)
    main(sys.argv[1])
