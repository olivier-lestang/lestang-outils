#!/usr/bin/env python3
# Audit orthographique des sens du Dictionarul Academiei (1913-1949)
# graves dans la base de langue roumaine : harmonise les diacritiques
# avec le reste de la base ( s-cedille -> s-virgule, comme les
# definitions roumaines Wiktionary ), restaure la numerotation des
# sens degravee par l OCR ( 1° lu « 10. », « 19. », « 49. », « 1% »,
# « 2% » ), les « II. » lus « IL. », « Il. », « LI. », « LU. », les
# guillemets fermants « ( » et les coquilles OCR verifiees une a une
# sur l extraction ( tools/da_ocr/da_verbes.json, le 2026-12-01 ).
# Ne touche que les definitions DA : ni les autres sources, ni les
# autres langues. Idempotent. Sans --ecrire : tour a blanc.
#   python tools/conjugation/da_ortho.py assets/db/conjugation_ro.db [--ecrire]
# SPDX-License-Identifier : MIT
import re
import sqlite3
import sys

SOURCE = 'Dictionarul Academiei (1913-1949)'

# Coquilles litterales, verifiees une par une dans l extraction.
LITTERAUX = [
    ("€tre", "être"),            # 2 : etre
    ("€lre", "être"),            # 1 : etre ( t lu l )
    ("6tre", "être"),            # 4 : etre ( E lu 6 )
    ("6fre", "être"),            # 1
    ("Meltre", "Mettre"),        # mettre et sa famille ( 12 )
    ("meltre", "mettre"),        # ( Moeltre reste signale )
    ("cours deau", "cours d'eau"),
    ("qque part eu passant", "quelque part en passant"),
    ("novalabil", "nevalabil"),
    ("S'ubsenler?", "S'absenter?"),
    ("IÎ lui passe pre la tete", "Il lui passe par la tete"),
    ("lepădă do", "lepădă de"),
    ("& peine", "à peine"),      # 3
    ("fiatter", "flatter"),
    ("Piqurr", "Piquer"),
    ("femeea", "femeia"),
    ("armonict", "armonie"),
    ("hegarder", "regarder"),
    ("zpulser", "expulser"),
    ("lindormir", "endormir"),
    ("de c6te", "de côté"),
    ("vEnErienne", "vénérienne"),
    ("empresser (4)", "empresser (de)"),
    ("a'nu.'cunoaște", "a nu cunoaște"),
]

# Regles generales, dans l ordre d application.
REGLES = [
    # « IL. Il. LI. LU. LIL. 1LI. » = « II. » ; garde : pas de lettre
    # ni chiffre avant ( ABOLI., OLI. restent intacts ), ponctuation
    # ou fin apres.
    ('II', re.compile(r'(?<![A-Za-z0-9])(1LI|LIL|IL|Il|LI|LU)\.'
                      r'(?=[\s„“(,;:]|$)'), 'II.'),
    # Numerotation : 1° lu « 10. », « 10, », « 19. », « 49. » ;
    # garde : pas de chiffre avant ( citations « 11, 519. » ),
    # point ou virgule apres.
    ('degrés', re.compile(r'(?<!\d)([1-9])[09]([.,])'), r'\1°\2'),
    # « 1% », « 2%, », « 20%. » = 1°, 2°, 3° ( ° lu % ).
    ('%°', re.compile(r'(?<!\d)([1-9])0?%'), r'\1°'),
    # 1°—3° lu « 10—30 » ( une occurrence ).
    ('degrés—', re.compile(r'(?<!\d)([1-9])[09](—)'), r'\1°\2'),
    # point double apres un degre ( « 1°.. » ).
    ('°..', re.compile(r'°\.\.'), '°.'),
    # « a'desființa », « A'ieși » : l apostrophe parasite apres a.
    ('a\'', re.compile(r'\b([Aa])\'(?=[a-zăâîșț ])'), r'\1 '),
]

# Guillemets : l OCR a ecrit les fermants « et parfois les ouvrants
# en « : fermant apres un caractere non espace, ouvrant sinon.
FERMANT = re.compile(r'(?<=\S)“')
OUVRANT = re.compile(r'“')

# Diacritiques : le reste de la base roumaine est entierement en
# s / t a virgule, l extraction DA melait les deux systemes.
DIACRITIQUES = [('ş', 'ș'), ('ţ', 'ț'), ('Ş', 'Ș'), ('Ţ', 'Ț')]

# Motifs laisses en place mais signales dans le rapport.
SUSPECTS = ["Ca'nir'un", 'seducta', 'Moeltre', 'tIL', '€. 15',
            '€. ', 'Benierii', 'la covă', '& sou-', 'za.', 'Za.']


def corrige(texte):
    """Renvoie (texte corrige, {regle: nombre}, listes modifiees)."""
    comptes = {}
    exemples = []

    def note(avant, apres, cle):
        comptes[cle] = comptes.get(cle, 0) + 1
        if len(exemples) < 12:
            exemples.append((avant, apres))

    # 1. diacritiques d'abord, les litteraux sont ecrits en
    #    s / t a virgule.
    for avant, apres in DIACRITIQUES:
        if avant in texte:
            note(avant, apres, 'diacritiques')
            texte = texte.replace(avant, apres)
    # 2. litteraux ( les exceptions protegent les references de
    #    page « MARCOVICI, €. 15/ » et « €. » du €-remplacement ).
    protege = 'MARCOVICI, €. 15/'
    if protege in texte:
        texte = texte.replace(protege, '\x00MARCO\x00')
    if '€. ' in texte:
        texte = texte.replace('€. ', '\x00EURPT\x00')
    for avant, apres in LITTERAUX:
        if avant in texte:
            note(avant, apres, 'litteraux')
            texte = texte.replace(avant, apres)
    # 3. € = e accent grave des gloses francaises.
    if '€' in texte:
        note('€', 'é', 'e euro')
        texte = texte.replace('€', 'é')
    if '\x00MARCO\x00' in texte:
        texte = texte.replace('\x00MARCO\x00', protege)
    if '\x00EURPT\x00' in texte:
        texte = texte.replace('\x00EURPT\x00', '€. ')
    # 4. regles a regex.
    for nom, motif, apres in REGLES:
        def remplace(m, _a=apres):
            return m.expand(_a)
        nouveau = motif.sub(remplace, texte)
        if nouveau != texte:
            comptes[nom] = comptes.get(nom, 0) + \
                len(motif.findall(texte))
            if len(exemples) < 12:
                exemples.append((texte[:40], nouveau[:40]))
            texte = nouveau
    # 5. guillemets : fermant apres un mot, ouvrant apres un espace.
    if '“' in texte:
        avant = texte
        texte = FERMANT.sub('”', texte)
        texte = OUVRANT.sub('„', texte)
        note(avant[:40], texte[:40], 'guillemets')
    # 6. espaces doubles.
    if '  ' in texte:
        note('  ', ' ', 'espaces')
        texte = re.sub(r'  +', ' ', texte)
    return texte, comptes, exemples


def corrige_base(base, ecrire):
    db = sqlite3.connect(base)
    cur = db.cursor()
    colonnes = [r[1] for r in cur.execute(
        'PRAGMA table_info(definitions)')]
    avec_langue = 'language' in colonnes
    total = {}
    exemples = []
    modifies = 0

    # 1. table normalisee.
    rangs = cur.execute('SELECT rowid, text FROM definitions '
                        'WHERE tag=?', (SOURCE,)).fetchall()
    for rowid, texte in rangs:
        corrige_, comptes, ex = corrige(texte)
        if corrige_ != texte:
            modifies += 1
            for k, v in comptes.items():
                total[k] = total.get(k, 0) + v
            exemples.append((texte, corrige_))
            if ecrire:
                cur.execute('UPDATE definitions SET text=? '
                            'WHERE rowid=?', (corrige_, rowid))

    # 2. chaine payload defs : seuls les segments DA.
    defs = cur.execute(
        "SELECT value FROM payload WHERE kind='defs'").fetchone()[0]
    motif = re.compile('(' + re.escape(SOURCE) +
                       r'\x04)([^\x02\x03]*)')
    payload_modifs = 0

    def segment(m):
        nonlocal payload_modifs
        etiquette, texte = m.group(1), m.group(2)
        corrige_, comptes, ex = corrige(texte)
        if corrige_ != texte:
            payload_modifs += 1
            for k, v in comptes.items():
                total[k] = total.get(k, 0) + v
            exemples.append((texte, corrige_))
        return etiquette + corrige_

    nouveau_defs = motif.sub(segment, defs)
    motif1 = re.compile(r'(\x01' + re.escape(SOURCE) +
                       r'\x04)([^\x02\x03]*)')

    def segment1(m):
        nonlocal payload_modifs
        etiquette, texte = m.group(1), m.group(2)
        corrige_, comptes, ex = corrige(texte)
        if corrige_ != texte:
            payload_modifs += 1
            for k, v in comptes.items():
                total[k] = total.get(k, 0) + v
            exemples.append((texte, corrige_))
        return etiquette + corrige_

    nouveau_defs = motif1.sub(segment1, nouveau_defs)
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
    for avant, apres in exemples[:12]:
        print('  - %s' % avant[:70])
        print('    %s' % apres[:70])
    if not ecrire:
        print('tour a blanc : relancer avec --ecrire')
    else:
        print('OK, mode : ECRITURE')


def rapport(base):
    """Liste les suspects laisses en place ( a revoir a la main,
    avec la page CLRE correspondante )."""
    db = sqlite3.connect(base)
    cur = db.cursor()
    restes = []
    for (texte,) in cur.execute(
            'SELECT text FROM definitions WHERE tag=?', (SOURCE,)):
        for motif in SUSPECTS:
            if motif in texte:
                restes.append((motif, texte[:60]))
        if '...' in texte:
            restes.append(('troncature', texte[:60]))
        if texte.count('„') != texte.count('”'):
            restes.append(('guillemets non apparies', texte[:60]))
    db.close()
    if restes:
        print('suspects restants (%d) :' % len(restes))
        for motif, texte in restes[:20]:
            print('  [%s] %s' % (motif, texte))


if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if a != '--ecrire']
    if not args:
        print(__doc__)
        sys.exit(1)
    corrige_base(args[0], '--ecrire' in sys.argv)
    rapport(args[0])
