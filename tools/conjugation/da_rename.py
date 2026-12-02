#!/usr/bin/env python3
# Renomme la source du Dictionarul Academiei dans conjugation_ro.db :
# « DA 1913-1949 » ( gravée par les premieres applications de
# tools/conjugation/ocr_da.py ) devient « Dictionarul Academiei (1913-1949) »
# ( le nom complet attendu par le tableau Informations de l app ).
# Met a jour la table sources, l etiquette des definitions et la
# chaine payload defs. Idempotent. Sans argument : tour a blanc.
#   python tools/conjugation/da_rename.py assets/db/conjugation_ro.db [--ecrire]
# SPDX-License-Identifier : MIT
import sqlite3
import sys

ANCIEN = 'DA 1913-1949'
NOUVEAU = 'Dictionarul Academiei (1913-1949)'


def renomme(base, ecrire):
    db = sqlite3.connect(base)
    cur = db.cursor()
    n = cur.execute('SELECT COUNT(*) FROM sources WHERE name=?',
                    (ANCIEN,)).fetchone()[0]
    if not n:
        print('rien a faire : %s absent de la table sources' % ANCIEN)
        db.close()
        return
    # payload : l etiquette voyage dans la chaine defs lue par l app
    defs = cur.execute(
        "SELECT value FROM payload WHERE kind='defs'").fetchone()[0]
    occ = defs.count('\x01' + ANCIEN + '\x04') + \
        defs.count('\x03' + ANCIEN + '\x04')
    print('%d source(s), %d etiquettes dans le payload' % (n, occ))
    if not ecrire:
        print('tour a blanc : relancer avec --ecrire')
        db.close()
        return
    cur.execute('UPDATE sources SET name=? WHERE name=?', (NOUVEAU, ANCIEN))
    cur.execute('UPDATE definitions SET tag=? WHERE tag=?',
                (NOUVEAU, ANCIEN))
    defs = defs.replace('\x01' + ANCIEN + '\x04',
                        '\x01' + NOUVEAU + '\x04')
    defs = defs.replace('\x03' + ANCIEN + '\x04',
                        '\x03' + NOUVEAU + '\x04')
    cur.execute("UPDATE payload SET value=? WHERE kind='defs'", (defs,))
    db.commit()
    r = cur.execute('SELECT id, name FROM sources WHERE name=?',
                    (NOUVEAU,)).fetchone()
    print('OK : id %d, %s' % r)
    db.close()


if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if a != '--ecrire']
    if not args:
        print(__doc__)
        sys.exit(1)
    renomme(args[0], '--ecrire' in sys.argv)
