# L atelier eclate : depuis le lot 107, les neuf bases par langue
# assets/db/conjugation_{xx}.db SONT l atelier. L ancien
# tools/workshop.db ( 81 Mo, toutes langues ) a ete divise puis
# supprime : chaque base se gere et s edite directement dans un GUI
# SQLite, et l export regenere son payload ( les quatre chaines
# compactes que l app charge ), les cles de conjugaison de
# tools/raw.json ( transport des cartes et des donnees ) et
# assets/db/sources.json ( la liste transportee des sources
# d attribution, chargee par l app pour controler les id cites ).
#
#   verify    : compare le schema des bases a SCHEMA ( erreur bloquante
#               si les neuf ne portent pas les memes tables et
#               colonnes ), les tables sources a sources.json, puis
#               les chaines reconstruites des tables au payload de
#               chaque base et aux cles de raw.json
#   export    : regenere le payload depuis les tables, met a jour
#               raw.json et sources.json ( ecrit seulement ce qui
#               a change )
#   import lg : SECOURS seulement : reconstruit une base depuis
#               raw.json et sources.json. Les classes grammaticales
#               et les commentaires de verbes ( « Orthographe
#               post-1990 »... ) ne sont pas transportes par raw.json :
#               relancer tools/conjugation/classes.py apres, et n utiliser l import
#               que si la base est perdue ( l historique git des bases
#               reste la vraie sauvegarde ).
#   stats     : volumes de chaque base
#
# Usage :
#   python3 tools/conjugation/workbench.py verify   [dossier]
#   python3 tools/conjugation/workbench.py export   [dossier]
#   python3 tools/conjugation/workbench.py import fr [dossier]
#   python3 tools/conjugation/workbench.py stats    [dossier]
#
# SPDX-License-Identifier : MIT
import base64
import gzip
import json
import os
import sqlite3
import sys

import db_versions

ICI = os.path.dirname(os.path.abspath(__file__))
LG = ['fr', 'en', 'es', 'de', 'it', 'pt', 'pl', 'cs', 'ro']
PR = {'fr': 'CONJ', 'en': 'EN', 'es': 'ES', 'de': 'DE', 'it': 'IT',
      'pt': 'PT', 'pl': 'PL', 'cs': 'CS', 'ro': 'RO'}
SEC = '\x01'   # mot | definitions
SENS = '\x03'  # sens | sens
ETIQ = '\x04'  # etiquette | texte

SCHEMA = """
PRAGMA journal_mode=OFF;
CREATE TABLE payload(kind TEXT PRIMARY KEY, value TEXT);
CREATE TABLE verbs(line INTEGER, col INTEGER, verb TEXT, segment TEXT,
    verb_group INTEGER, pattern TEXT, comment TEXT,
    PRIMARY KEY(line, col));
CREATE INDEX verbs_verb ON verbs(verb);
CREATE TABLE verb_rows(line INTEGER PRIMARY KEY);
CREATE TABLE models(line INTEGER PRIMARY KEY, content TEXT);
CREATE TABLE definitions(pos INTEGER, rank INTEGER, verb TEXT, tag TEXT,
    text TEXT, source_id INTEGER, PRIMARY KEY(pos, rank));
CREATE INDEX definitions_verb ON definitions(verb);
CREATE TABLE verb_sources(pos INTEGER PRIMARY KEY, verb TEXT);
CREATE TABLE sources(id INTEGER PRIMARY KEY, name TEXT UNIQUE, characters TEXT);
CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT);
"""


def cle(p, quoi):
    """Cle brute : CONJ_* pour le fr, sinon <LG>_* ; VSRC toujours <LG>_."""
    if p == 'CONJ':
        return ('FR_' if quoi == 'VSRC_STR' else 'CONJ_') + quoi
    return p + '_' + quoi


def chemin_base(dossier, lg):
    return os.path.join(dossier, 'conjugation_%s.db' % lg)


def chemin_sources(dossier):
    return os.path.join(dossier, 'sources.json')


def lit_sources_json(dossier):
    """La liste transportee des sources : None si le fichier manque."""
    chemin = chemin_sources(dossier)
    if not os.path.exists(chemin):
        return None
    brut = json.load(open(chemin, encoding='utf-8'))
    return [(s['id'], s['name'], s['characters']) for s in brut]


def table_sources(db):
    return [(i, n, c) for i, n, c in db.execute(
        'SELECT id, name, characters FROM sources ORDER BY id')]


def fusionne_sources(refs, tab, lg):
    """La reference commune des sources des bases : l UNION. Depuis le
    lot 108 la source 22 ( Dictionarul Academiei ) ne vit que dans la
    base du roumain, les tables sources des neuf bases ne sont plus
    identiques ; un meme id qui porte deux noms ou deux jeux de
    caracteres selon la base reste une erreur bloquante. refs vaut
    None au premier passage."""
    par_id = {i: (n, c) for i, n, c in (refs or [])}
    for i, n, c in tab:
        if i in par_id and par_id[i] != (n, c):
            sys.exit('%s : la source %d (%s) contredit une autre base'
                     % (lg, i, n))
        par_id[i] = (n, c)
    return [(i, n, c) for i, (n, c) in sorted(par_id.items())]


def ecrit_sources_json(dossier, sources):
    """N ecrit que si le contenu change."""
    if lit_sources_json(dossier) == sources:
        return False
    contenu = [{'id': i, 'name': n, 'characters': c}
               for i, n, c in sources]
    with open(chemin_sources(dossier), 'w', encoding='utf-8') as f:
        json.dump(contenu, f, ensure_ascii=False, indent=2)
    return True


def schema_attendu():
    """Tables et colonnes de reference, lues depuis SCHEMA lui-meme :
    les neuf bases doivent porter exactement ce schema."""
    ref = sqlite3.connect(':memory:')
    ref.executescript(SCHEMA)
    tables = {}
    for (t,) in ref.execute(
            "SELECT name FROM sqlite_master WHERE type='table' "
            "ORDER BY name"):
        tables[t] = [(r[1], r[2], r[3], r[5])
                     for r in ref.execute('PRAGMA table_info(%s)' % t)]
    ref.close()
    return tables


def schema_de(base):
    tables = {}
    for (t,) in base.execute(
            "SELECT name FROM sqlite_master WHERE type='table' "
            "ORDER BY name"):
        tables[t] = [(r[1], r[2], r[3], r[5])
                     for r in base.execute('PRAGMA table_info(%s)' % t)]
    return tables


def chaines(db):
    """Reconstruit les quatre chaines depuis les tables de la base."""
    lignes = [r[0] for r in db.execute(
        'SELECT line FROM verb_rows ORDER BY line')]
    grps = {}
    for ligne, col, seg in db.execute(
            'SELECT line, col, segment FROM verbs ORDER BY line, col'):
        grps.setdefault(ligne, {})[col] = seg
    s_verbs = '\n'.join(
        ','.join(v for _, v in sorted(grps.get(l, {}).items()))
        for l in lignes)
    s_tpl = '\n'.join(r[0] for r in db.execute(
        'SELECT content FROM models ORDER BY line'))
    s_vsrc = '\n'.join(r[0] for r in db.execute(
        'SELECT verb FROM verb_sources ORDER BY pos'))
    ent = {}
    for pos, rang, verbe, et, tx in db.execute(
            'SELECT pos, rank, verb, tag, text FROM definitions '
            'ORDER BY pos, rank'):
        sens = (ETIQ.join([et, tx]) if et is not None else tx)
        ent.setdefault(pos, []).append((verbe, sens))
    # une definition gravee apres la premiere position de son verbe se
    # fond dans le bloc de ce verbe : les 1896 definitions du
    # Dictionarul Academiei du roumain vivent aux positions 6640 et
    # suivantes, l application lit un bloc par verbe et la definition
    # du dictionnaire historique suit celle du Wiktionary apres
    # SENS ; les bases ou chaque position porte un verbe unique ( les
    # huit autres langues ) ne fusionnent rien et ne changent pas
    vu = {}
    blocs = []
    for pos in sorted(ent):
        verbe = ent[pos][0][0]
        sens = [s for _, s in ent[pos]]
        if verbe in vu:
            blocs[vu[verbe]][1].extend(sens)
        else:
            vu[verbe] = len(blocs)
            blocs.append([verbe, sens])
    s_defs = '\x02'.join(v + SEC + SENS.join(s) for v, s in blocs)
    return {'tpl': s_tpl, 'verbs': s_verbs,
            'defs': s_defs, 'vsrc': s_vsrc}


def payload(db):
    return {k: v for k, v in db.execute(
        'SELECT kind, value FROM payload')}


def defs_raw(b, lg):
    """Le blob defs de raw.json, decompresse s il est en B64."""
    kb = cle(PR[lg], 'DEFS_B64')
    if kb in b:
        return gzip.decompress(
            base64.b64decode(b[kb])).decode('utf-8'), kb, True
    ks = cle(PR[lg], 'DEFS_STR')
    return b[ks], ks, False


def verifier(dossier, chemin_brut):
    attendu = schema_attendu()
    sources_transport = lit_sources_json(dossier)
    b = json.load(open(chemin_brut, encoding='utf-8'))
    tout_ok = True
    refs_union = None
    for lg in LG:
        db = sqlite3.connect(chemin_base(dossier, lg))
        # les neuf bases doivent porter les memes tables et colonnes :
        # une base au schema divergent bloque tout le build
        if schema_de(db) != attendu:
            tout_ok = False
            print('%s : SCHEMA DIVERGENT ( tables ou colonnes '
                  'differentes de SCHEMA )' % lg)
            db.close()
            continue
        # les tables sources se fusionnent : depuis le lot 108 la
        # source 22 ( Dictionarul Academiei ) ne vit que dans la base
        # du roumain, un meme id qui contredit une autre base reste
        # une erreur bloquante
        refs_union = fusionne_sources(refs_union, table_sources(db), lg)
        s = chaines(db)
        pay = payload(db)
        diffs = [k for k in s if pay.get(k) != s[k]]
        raw = {'tpl': b[cle(PR[lg], 'TPL_STR')],
               'verbs': b[cle(PR[lg], 'VERBS_STR')],
               'vsrc': b[cle(PR[lg], 'VSRC_STR')]}
        raw['defs'] = defs_raw(b, lg)[0]
        diffs += ['raw.json:' + k for k in s if raw[k] != s[k]]
        db.close()
        if diffs:
            tout_ok = False
            print('%s : DIVERGENCE %s' % (lg, ', '.join(diffs)))
        else:
            print('%s : schema, sources, tables, payload et raw.json '
                  'concordent' % lg)
    if refs_union is not None and sources_transport is None:
        tout_ok = False
        print('sources.json absent : lancer python3 tools/conjugation/workbench.py '
              'export')
    elif refs_union is not None and sources_transport != refs_union:
        tout_ok = False
        print('sources.json divergent de l union des tables sources : '
              'lancer python3 tools/conjugation/workbench.py export')
    if not tout_ok:
        sys.exit(1)
    print('les neuf bases portent le meme schema, les memes sources et '
          'concordent totalement avec raw.json.')


def exporte(dossier, chemin_brut):
    b = json.load(open(chemin_brut, encoding='utf-8'))
    brut_modifie = False
    refs_sources = None
    for lg in LG:
        db = sqlite3.connect(chemin_base(dossier, lg))
        # les sources des neuf bases se fusionnent : un meme id doit
        # porter le meme nom et le meme jeu de caracteres partout
        refs_sources = fusionne_sources(refs_sources, table_sources(db),
                                        lg)
        s = chaines(db)
        pay = payload(db)
        ecrits = []
        for k in ('tpl', 'verbs', 'defs', 'vsrc'):
            if pay.get(k) != s[k]:
                if k in pay:
                    db.execute('UPDATE payload SET value=? WHERE kind=?',
                               (s[k], k))
                else:
                    db.execute('INSERT INTO payload VALUES(?,?)',
                               (k, s[k]))
                ecrits.append('payload:' + k)
        # raw.json : les cles de conjugaison suivent les tables
        cle_defs_b64, cle_defs_str = cle(PR[lg], 'DEFS_B64'), cle(PR[lg], 'DEFS_STR')
        texte_raw, ks, etait_b64 = defs_raw(b, lg)
        if s['defs'] != texte_raw:
            if etait_b64:
                # mtime=0 : le blob B64 reste deterministe d un export a
                # l autre ( l entete gzip ne porte pas la date )
                b[cle_defs_b64] = base64.b64encode(
                    gzip.compress(s['defs'].encode('utf-8'), 6,
                                  mtime=0)).decode()
                b.pop(cle_defs_str, None)
            else:
                b[cle_defs_str] = s['defs']
            ecrits.append('raw.json:defs')
            brut_modifie = True
        for k, c in (('tpl', 'TPL_STR'), ('verbs', 'VERBS_STR'),
                     ('vsrc', 'VSRC_STR')):
            if s[k] != b[cle(PR[lg], c)]:
                b[cle(PR[lg], c)] = s[k]
                ecrits.append('raw.json:' + k)
                brut_modifie = True
        db.commit()
        # l empreinte du contenu se grave dans meta.version : l
        # application compare la version de la copie installee au
        # manifeste embarque et la rafraichit ( cf. db_versions.py )
        db.close()
        db_versions.grave(chemin_base(dossier, lg))
        print('%s : %s' % (lg, ', '.join(ecrits) if ecrits
                          else 'identique ( rien a ecrire )'))
    if ecrit_sources_json(dossier, refs_sources):
        print('sources.json regenere : %s' % chemin_sources(dossier))
    if brut_modifie:
        with open(chemin_brut, 'w', encoding='utf-8') as f:
            json.dump(b, f, ensure_ascii=False, separators=(', ', ': '))
        print('raw.json regenere : %s' % chemin_brut)
    else:
        print('raw.json inchange.')
    db_versions.manifeste(dossier)


def importe(lg, dossier, chemin_brut):
    """SECOURS : reconstruit la base d une langue depuis raw.json."""
    chemin = chemin_base(dossier, lg)
    b = json.load(open(chemin_brut, encoding='utf-8'))
    sources = lit_sources_json(dossier)
    if sources is None:
        sys.exit('sources.json absent a cote des bases : l import en a '
                 'besoin pour rattacher les etiquettes des sens')
    if os.path.exists(chemin):
        os.remove(chemin)
    db = sqlite3.connect(chemin)
    db.executescript(SCHEMA)
    db.executemany('INSERT INTO sources VALUES(?,?,?)', sources)
    for i, ligne in enumerate(b[cle(PR[lg], 'TPL_STR')].split('\n')):
        db.execute('INSERT INTO models VALUES(?,?)', (i, ligne))
    for i, grp in enumerate(b[cle(PR[lg], 'VERBS_STR')].split('\n')):
        db.execute('INSERT INTO verb_rows VALUES(?)', (i,))
        for j, seg in enumerate(grp.split(',')):
            if seg:
                db.execute('INSERT INTO verbs VALUES(?,?,?,?,?,?,?)',
                            (i, j, seg.split(':')[0], seg,
                             None, None, None))
    for i, v in enumerate(b[cle(PR[lg], 'VSRC_STR')].split('\n')):
        if v:
            db.execute('INSERT INTO verb_sources VALUES(?,?)', (i, v))
    texte = defs_raw(b, lg)[0]
    sans_etiquette = 0
    for pos, entree in enumerate(texte.split('\x02')):
        if not entree:
            continue
        verbe, _, reste = entree.partition(SEC)
        for rang, sens in enumerate(reste.split(SENS)):
            if ETIQ in sens:
                et, _, tx = sens.partition(ETIQ)
                id_src = db.execute('SELECT id FROM sources WHERE name=?',
                                    (et,)).fetchone()
                id_src = id_src[0] if id_src else None
            else:
                et, tx, id_src = None, sens, None
                sans_etiquette += 1
            db.execute('INSERT INTO definitions VALUES(?,?,?,?,?,?)',
                        (pos, rang, verbe, et, tx, id_src))
    pay = {'tpl': b[cle(PR[lg], 'TPL_STR')],
           'verbs': b[cle(PR[lg], 'VERBS_STR')],
           'defs': texte,
           'vsrc': b[cle(PR[lg], 'VSRC_STR')]}
    db.executemany('INSERT INTO payload VALUES(?,?)', list(pay.items()))
    db.commit()
    db.close()
    # l empreinte du contenu remplace l ancienne version figee, et le
    # manifeste embarque la regroupe avec les autres bases
    db_versions.grave(chemin)
    db_versions.manifeste(dossier)
    print('base reconstruite : %s' % chemin)
    print('ATTENTION : %d sens sans etiquette n ont pas pu etre rattaches'
          % sans_etiquette)
    print('ATTENTION : les commentaires de verbes ne sont pas transportes')
    print('relancer : python3 tools/conjugation/classes.py %s' % dossier)


def stats(dossier):
    for lg in LG:
        db = sqlite3.connect(chemin_base(dossier, lg))
        nv = db.execute('SELECT COUNT(*) FROM verbs').fetchone()[0]
        nd = db.execute('SELECT COUNT(*) FROM definitions').fetchone()[0]
        ns = db.execute('SELECT COUNT(*) FROM definitions '
                        'WHERE source_id IS NULL').fetchone()[0]
        nsr = db.execute('SELECT COUNT(*) FROM sources').fetchone()[0]
        com = db.execute('SELECT COUNT(*) FROM verbs '
                         'WHERE comment IS NOT NULL').fetchone()[0]
        print('%s : %d verbes, %d sens ( %d sans source ), '
              '%d sources, %d comments'
              % (lg, nv, nd, ns, nsr, com))
        db.close()


if __name__ == '__main__':
    quoi = sys.argv[1] if len(sys.argv) > 1 else 'verify'
    dossier = (sys.argv[2] if len(sys.argv) > 2 else
               os.path.join(ICI, '..', '..', 'assets', 'db'))
    brut = os.path.join(ICI, '..', 'raw.json')
    if quoi == 'verify':
        verifier(dossier, brut)
    elif quoi == 'export':
        exporte(dossier, brut)
    elif quoi == 'import':
        if len(sys.argv) < 3 or sys.argv[2] not in LG:
            sys.exit('usage : workbench.py import <langue> [dossier]')
        importe(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else
                os.path.join(ICI, '..', '..', 'assets', 'db'), brut)
    elif quoi == 'stats':
        stats(dossier)
    else:
        sys.exit('usage : workbench.py verify|export|import|stats'
                 ' [dossier]')
