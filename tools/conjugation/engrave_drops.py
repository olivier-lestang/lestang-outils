# Grave dans les donnees ce que le moteur filtrait a l affichage.
#
# Les lots 101 a 105 bloquaient les graphies mortes ( obsolete, archaic,
# dated, nonstandard, misspelling... form of X ) et les variantes mortes
# du tri par corpus dans les ensembles _duplicates et _enDrops de
# lib/features/conjugation/engines.dart : 3 420 verbes restaient dans raw.json et dans
# l atelier mais invisibles. Ce script les supprime DEFINITIVEMENT des
# deux cotes, sauvegarde integrale a l appui ( tools/conjugation/drops_backup.json
# pour raw.json, historique git pour l atelier ), et rend le filtre du
# moteur redondant : il reste en place comme filet de securite.
#
#   raw      : grave raw.json ( drops, restauration des defs des
#              verbes standards, rebouchage des defs italiennes )
#   atelier  : grave tools/workshop.db ( memes drops, memes
#              restaurations depuis le raw grave, colonne
#              verbs.comment, marque des 44 graphies rectifiees )
#
# Usage :
#   python3 tools/conjugation/engrave_drops.py raw [raw.json [data.json]]
#   python3 tools/conjugation/engrave_drops.py atelier [workshop.db [raw.json [data.json]]]
#
# IMPORTANT : l atelier ( generation dite A, riche : 21 sources,
# attributions completes par sources_defs.py, classements par
# classes.py ) ne doit JAMAIS etre re-importe depuis raw.json ( dit B,
# plus pauvre pour de/it/pt/pl ) : l import detruirait environ 800 sens
# et 9 938 attributions. Ce script grave donc l atelier EN PLACE, par
# soustraction ; l import de workshop.py reste reserve a une
# reconstruction totale. Les deux sous-commandes sont idempotentes :
# les relancer ne supprime rien de plus et ne detruit pas la
# sauvegarde. Le moteur associe les definitions par nom de verbe (
# carte defs de ConjSet.from ), l ordre des entrees n a donc aucune
# importance.
#
# SPDX-License-Identifier : MIT
import gzip
import base64
import json
import os
import re
import sqlite3
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
PR = {'fr': 'CONJ', 'en': 'EN', 'es': 'ES', 'de': 'DE', 'it': 'IT',
      'pt': 'PT', 'pl': 'PL', 'cs': 'CS', 'ro': 'RO'}
SEC = '\x01'   # mot | definitions
SENS = '\x03'  # sens | sens
ETIQ = '\x04'  # etiquette | texte

# The 44 rectified spellings of the 1990 French reform kept in the
# database ( audit of lots 104-105 : each entry carried a
# "post-1990 spelling of <modern twin>" definition, twin in the list or
# compound twin like entre-loucher ). They stay : the reform is
# official ; the atelier marks them so the language workshop can
# display the comment.
RECTIFIEES_1990 = [
    'abimer', 'acuponcturer', 'affuter', 'ambigüiser', 'argüer',
    'boursouffler', 'bruler', 'bucher', 'chainer', 'cloitrer',
    'contrattaquer', 'couter', 'crouter', 'crèneler', 'diner',
    'déboiter', 'déchainer', 'déciller', 'dégouter', 'dérèglementer',
    'désambigüiser', 'désemboiter', 'désenvouter', 'emboiter',
    'embucher', 'enchainer', 'encrouter', 'enfaiter', 'enfuter',
    'entrelouer', 'entrainer', 'entreheurter', 'envouter', 'giter',
    'gouter', 'jeuner', 'maitriser', 'mangeoter', 'murir', 'persiffler',
    'rafraichir', 'règlementer', 'trainer', 'vouter',
]

# Standard verbs whose definition, in the old extraction, kept only a
# variant sense : the senses below are the project's own redaction (
# source 'projet', cf SOURCES_CONNUES de workshop.py ). rain ( en ) et
# stutzen ( de ) portent deja de vraies definitions de raw.json et de
# l atelier : le script les laisse tranquilles.
DEFS_PROJET = {
    'en': {
        'dose': 'To give a dose (of medicine) to ; to prescribe',
        'loose': 'To set free, to untie',
        'peak': 'To reach a maximum',
        'hurdle': 'To jump over hurdles (in a race)',
        'keel': 'To fall over, to collapse (keel over)',
        'rook': 'To swindle, to cheat (someone)',
        'clout': 'To strike with the hand',
    },
}

# A definition that only points to another word : the entry is a form
# of X, not a word of its own.
VARIANTE = re.compile(
    r'(?:form|spelling)s? of\b|forme de\b|forma alternativa de\b', re.I)


def bloques(engines):
    """The blocked sets of lib/features/conjugation/engines.dart : _duplicates + _enDrops."""
    src = open(engines, encoding='utf-8').read()
    out = {}
    i = src.index('_duplicates = <String, Set<String>>{')
    j = src.index('\n  };', i)
    bloc = src[i:j]
    for m in re.finditer(r"'(\w+)': \{", bloc):
        lg = m.group(1)
        z = bloc.index('\n    },', m.end())
        out[lg] = set(re.findall(r"'([^']+)'", bloc[m.end():z]))
    k = src.index('_enDrops = <String>{')
    l = src.index('\n  };', k)
    out['en'] = set(re.findall(r"'([^']+)'", src[k:l]))
    return out


def cle(p, quoi):
    """Cle brute : CONJ_* pour le fr, sinon <LG>_* ; VSRC toujours <LG>_."""
    if p == 'CONJ':
        return ('FR_' if quoi == 'VSRC_STR' else 'CONJ_') + quoi
    return p + '_' + quoi


def defs_texte(b, lg):
    """Le blob defs decompile ( decompresse si B64 )."""
    k = cle(PR[lg], 'DEFS_B64')
    if k in b:
        return gzip.decompress(
            base64.b64decode(b[k])).decode('utf-8'), True
    return b[cle(PR[lg], 'DEFS_STR')], False


def a_du_texte(entree):
    """Une entree de defs a-t-elle au moins un sens non vide ?"""
    _, _, reste = entree.partition(SEC)
    for sens in reste.split(SENS):
        if sens.split(ETIQ, 1)[-1].strip():
            return True
    return False


def engrave(chemin_brut, chemin_engines, chemin_data, chemin_backup):
    drop = bloques(chemin_engines)
    print('filtres du moteur : %s'
          % ', '.join('%s %d' % (l, len(drop[l])) for l in PR))
    b = json.load(open(chemin_brut, encoding='utf-8'))
    data = json.load(open(chemin_data, encoding='utf-8'))

    # la sauvegarde : on la recharge si elle existe ( idempotence )
    if os.path.exists(chemin_backup):
        backup = json.load(open(chemin_backup, encoding='utf-8'))
    else:
        backup = {'verbs': {}, 'defs': {}, 'vsrc': {}, 'restored': {}}

    for lg in PR:
        blk = drop[lg]
        # verbes : on retire le segment entier ( les segments pl/cs/ro
        # portent des champs apres ':' )
        n_v = 0
        lignes = []
        for grp in b[cle(PR[lg], 'VERBS_STR')].split('\n'):
            garde = []
            for s in (x for x in grp.split(',') if x):
                if s.split(':')[0] in blk:
                    backup['verbs'].setdefault(lg, []).append(s)
                    n_v += 1
                else:
                    garde.append(s)
            lignes.append(','.join(garde))
        b[cle(PR[lg], 'VERBS_STR')] = '\n'.join(lignes)

        # defs : on retire l entree du verbe bloque
        texte, etait_b64 = defs_texte(b, lg)
        garde, n_d = [], 0
        for e in (x for x in texte.split('\x02') if x):
            if e.split(SEC, 1)[0] in blk:
                backup['defs'].setdefault(lg, {})[e.split(SEC, 1)[0]] = e
                n_d += 1
            else:
                garde.append(e)

        # rebouchage : les defs que raw.json avait perdues mais que
        # test/data.json garde encore ; sans elles, l app afficherait
        # des verbes sans definition ( 240 pronominaux italiens du
        # genre accalorarsi ). On ne rebouche que les verbes visibles
        # et les entrees avec du vrai texte : les coquilles vides du
        # polonais ( stawić, zbić... etiquette sans texte ) restent
        # dehors, le moteur les affiche comme absentes, ce qui est le
        # cas depuis l origine
        present = set(e.split(SEC, 1)[0] for e in garde)
        verbes = set()
        for grp in b[cle(PR[lg], 'VERBS_STR')].split('\n'):
            for s in grp.split(','):
                if s:
                    verbes.add(s.split(':')[0])
        n_b = 0
        for e in data[lg]['defs'].split('\x02'):
            if not e:
                continue
            v = e.split(SEC, 1)[0]
            if (v not in present and v not in blk and v in verbes
                    and a_du_texte(e)):
                garde.append(e)
                n_b += 1

        # restauration des defs des verbes standards ( lot 103 ) :
        # on ne remplace que si le premier sens est un renvoi
        n_r = 0
        for w, sens in DEFS_PROJET.get(lg, {}).items():
            neuf = w + SEC + 'projet' + ETIQ + sens
            k = next((i for i, e in enumerate(garde)
                      if e.split(SEC, 1)[0] == w), None)
            if k is None:
                garde.append(neuf)
                n_r += 1
                continue
            vieux = garde[k]
            corps = vieux.split(SENS)[0].split(ETIQ, 1)[-1]
            if VARIANTE.search(corps):
                backup['restored'].setdefault(lg, {})[w] = vieux
                garde[k] = neuf
                n_r += 1
            # sinon : une vraie definition existe deja, on n ecrase pas

        nouveau = '\x02'.join(garde)
        for e in garde:
            v, _, reste = e.partition(SEC)
            assert reste, 'sens absent pour %r' % v
            for sens in reste.split(SENS):
                for ch in (SEC, '\x02', SENS):
                    assert ch not in sens, 'controle %r dans %r' % (ch, v)
        if nouveau != texte:
            if etait_b64:
                b[cle(PR[lg], 'DEFS_B64')] = base64.b64encode(
                    gzip.compress(nouveau.encode('utf-8'), 6)).decode()
                b.pop(cle(PR[lg], 'DEFS_STR'), None)
            else:
                b[cle(PR[lg], 'DEFS_STR')] = nouveau

        # vsrc : on retire les lignes des verbes bloques
        n_s = 0
        vs = []
        for ligne in b[cle(PR[lg], 'VSRC_STR')].split('\n'):
            if not ligne:
                continue
            if ligne in blk:
                backup['vsrc'].setdefault(lg, []).append(ligne)
                n_s += 1
            else:
                vs.append(ligne)
        b[cle(PR[lg], 'VSRC_STR')] = '\n'.join(vs)

        print('%s : %d segments, %d defs, %d vsrc retires ; '
              '%d defs recuperees, %d defs restaurees'
              % (lg, n_v, n_d, n_s, n_b, n_r))

    with open(chemin_brut, 'w', encoding='utf-8') as f:
        json.dump(b, f, ensure_ascii=False, separators=(', ', ': '))
    with open(chemin_backup, 'w', encoding='utf-8') as f:
        json.dump(backup, f, ensure_ascii=False, indent=1)
    print('raw.json grave : %s' % chemin_brut)
    print('sauvegarde    : %s' % chemin_backup)


def id_source(db, etiquette):
    if etiquette is None:
        return None
    r = db.execute('SELECT id FROM sources WHERE name=?',
                  (etiquette,)).fetchone()
    return r[0] if r else None


def gravure_atelier(chemin_db, chemin_engines, chemin_brut, chemin_data):
    """Grave l atelier en place : soustraction, jamais d import."""
    drop = bloques(chemin_engines)
    b = json.load(open(chemin_brut, encoding='utf-8'))
    data = json.load(open(chemin_data, encoding='utf-8'))
    db = sqlite3.connect(chemin_db)
    tables = [r[0] for r in db.execute(
        "SELECT name FROM sqlite_master WHERE type='table'")]
    if 'verbs' not in tables:
        db.close()
        sys.exit('atelier en noms francais : lancer tools/migrate_workshop.py')
    cols = [r[1] for r in db.execute('PRAGMA table_info(verbs)')]
    if 'comment' not in cols:
        db.execute('ALTER TABLE verbs ADD COLUMN comment TEXT')
        db.commit()
        print('colonne verbs.comment ajoutee')

    # 1. les drops : memes verbes, memes defs, memes vsrc que raw
    for lg in PR:
        blk = drop[lg]
        q = ','.join('?' * len(blk))
        n_v = db.execute(
            'DELETE FROM verbs WHERE language=? AND verb IN (%s)' % q,
            (lg, *blk)).rowcount
        n_d = db.execute(
            'DELETE FROM definitions WHERE language=? AND verb IN (%s)' % q,
            (lg, *blk)).rowcount
        n_s = db.execute(
            'DELETE FROM verb_sources WHERE language=? AND verb IN (%s)' % q,
            (lg, *blk)).rowcount
        db.commit()
        print('%s : atelier %d verbes, %d sens, %d vsrc retires'
              % (lg, n_v, n_d, n_s))

    # 2. restauration des defs des verbes standards : on recopie
    # l entree du raw grave ( la source 'projet' des lots 103-106 )
    n_r = 0
    for lg in DEFS_PROJET:
        texte, _ = defs_texte(b, lg)
        entries = {e.split(SEC, 1)[0]: e for e in texte.split('\x02') if e}
        for w in sorted(DEFS_PROJET[lg]):
            e = entries.get(w)
            if e is None:
                continue
            vieux = db.execute(
                'SELECT pos, text FROM definitions WHERE language=? AND '
                'verb=? ORDER BY rank LIMIT 1', (lg, w)).fetchone()
            if vieux is None:
                continue
            if not VARIANTE.search(vieux[1] or ''):
                continue  # une vraie definition existe deja
            pos, ajoute = vieux[0], db.execute(
                'SELECT added FROM definitions WHERE language=? AND verb=? '
                'ORDER BY rank LIMIT 1', (lg, w)).fetchone()[0]
            db.execute('DELETE FROM definitions WHERE language=? AND verb=?',
                       (lg, w))
            for rang, sens in enumerate(e.partition(SEC)[2].split(SENS)):
                if ETIQ in sens:
                    et, _, tx = sens.partition(ETIQ)
                else:
                    et, tx = None, sens
                db.execute(
                    'INSERT INTO definitions VALUES(?,?,?,?,?,?,?,?)',
                    (lg, pos, rang, w, et, tx, id_source(db, et), ajoute))
            n_r += 1
    db.commit()
    print('%d defs de verbes standards restaurees depuis le raw grave' % n_r)

    # 3. rebouchage : les defs que l atelier n a jamais eues mais que
    # test/data.json garde ( les 240 pronominaux italiens )
    n_b = 0
    for lg in PR:
        connus = set(r[0] for r in db.execute(
            'SELECT verb FROM definitions WHERE language=?', (lg,)))
        visibles = set(r[0] for r in db.execute(
            'SELECT verb FROM verbs WHERE language=?', (lg,)))
        ajd = None
        for e in data[lg]['defs'].split('\x02'):
            if not e:
                continue
            v = e.split(SEC, 1)[0]
            if v in connus or v not in visibles or not a_du_texte(e):
                continue
            if ajd is None:
                from datetime import date
                ajd = date.today().isoformat()
            pos = 1 + db.execute(
                'SELECT MAX(pos) FROM definitions WHERE language=?',
                (lg,)).fetchone()[0]
            for rang, sens in enumerate(e.partition(SEC)[2].split(SENS)):
                if ETIQ in sens:
                    et, _, tx = sens.partition(ETIQ)
                else:
                    et, tx = None, sens
                db.execute(
                    'INSERT INTO definitions VALUES(?,?,?,?,?,?,?,?)',
                    (lg, pos, rang, v, et, tx, id_source(db, et), ajd))
            n_b += 1
    db.commit()
    print('%d defs recuperees de test/data.json dans l atelier' % n_b)

    # 4. les 44 graphies rectifiees de 1990
    n_c = 0
    for v in RECTIFIEES_1990:
        n_c += db.execute(
            "UPDATE verbs SET comment='Orthographe post-1990' "
            'WHERE language=? AND verb=?', ('fr', v)).rowcount
    db.commit()
    print('%d graphies rectifiees marquees sur %d attendues'
          % (n_c, len(RECTIFIEES_1990)))
    total = db.execute(
        'SELECT COUNT(*) FROM verbs WHERE comment IS NOT NULL').fetchone()[0]
    print('verbes commentes dans l atelier : %d' % total)
    for lg in PR:
        n = db.execute('SELECT COUNT(*) FROM verbs WHERE language=?',
                       (lg,)).fetchone()[0]
        d = db.execute(
            'SELECT COUNT(*) FROM definitions WHERE language=? AND '
            'source_id IS NULL', (lg,)).fetchone()[0]
        print('  %s : %d verbes, %d sens sans source' % (lg, n, d))
    db.close()
    print('atelier grave : %s' % chemin_db)


if __name__ == '__main__':
    quoi = sys.argv[1] if len(sys.argv) > 1 else 'raw'
    if quoi == 'raw':
        engrave(
            sys.argv[2] if len(sys.argv) > 2 else os.path.join(ICI, '..', 'raw.json'),
            os.path.join(ICI, '..', '..', 'lib', 'features', 'conjugation', 'engines.dart'),
            sys.argv[3] if len(sys.argv) > 3 else
            os.path.join(ICI, '..', '..', 'test', 'data.json'),
            os.path.join(ICI, 'drops_backup.json'))
    elif quoi == 'atelier':
        gravure_atelier(
            sys.argv[2] if len(sys.argv) > 2 else
            os.path.join(ICI, 'workshop.db'),
            os.path.join(ICI, '..', '..', 'lib', 'features', 'conjugation', 'engines.dart'),
            sys.argv[3] if len(sys.argv) > 3 else
            os.path.join(ICI, '..', 'raw.json'),
            sys.argv[4] if len(sys.argv) > 4 else
            os.path.join(ICI, '..', '..', 'test', 'data.json'))
    else:
        sys.exit('usage : engrave_drops.py raw|atelier [fichiers...]')
