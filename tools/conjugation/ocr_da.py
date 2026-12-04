#!/usr/bin/env python3
# OCR maison du « Dictionarul Academiei » ( DA, 1913-1949, sous la
# direction de Sextil Pușcariu, Academia Romana, domaine public ).
# Les scans viennent de l edition numerique anastatique CLRE
# ( dlr1.solirom.ro, images cflr-scans.solirom.ro, libres d acces ) :
# l edition ne fournit AUCUNE couche texte, l OCR est donc faite
# localement avec Tesseract ( modele ron, tessdata_best ), coquilles
# conservees tel quel comme pour Petrocchi/Figueiredo/Sanders.
#
# Les verbes viennent de la base de langue du depot,
# assets/db/conjugation_ro.db ( chaque langue a sa base, il n y a
# plus d atelier workshop.db ), et les definitions DA y sont
# gravees par « apply » ( table definitions + chaine payload defs
# lue par l app, source « Dictionarul Academiei (1913-1949) », AJOUT en fin,
# la definition native ro. Wiktionary reste en tete ).
#
# Phases ( toutes reprises sur cache, chaque appel redemarre ou il
# etait ) :
#   index    charge l index des vedettes CLRE, matche les verbes
#            roumains de la base ( orthographe moderne et
#            variantes DA : « abori » -> « aborî », accents
#            d intensite ABOLÍ, i/î, a/ă/â confondus au repli ),
#            telecharge en // les fiches ( siglum DA, etiquette
#            verbale « vb. » ) puis les entrees XHTML ( pages
#            scannees par entree ).
#   ocr      telecharge et OCRe en // les pages manquantes
#   ocr4     idem en PSM 4 ( repli, melange parfois les colonnes )
#   extract  decoupe les textes par vedette, garde 1-3 sens,
#            coquilles conservees -> tools/da_verbes.json
#   retry    re-OCRe les pages des echecs ( da_echecs.json ) puis
#            relance extract : a lancer apres un remplacement de
#            ron.traineddata ( tessdata_best conseille ).
#   apply    grave les definitions dans conjugation_ro.db.
#            Sans --ecrire : tour a blanc.
#
# Parallelisme :
#   - chaque process Tesseract est limite a UN fil via
#     OMP_THREAD_LIMIT=1, sinon Tesseract ouvre n fils et les
#     instances se marchent dessus ( mesure : 25 s -> 6,6 s par
#     page en mono-fil ) ;
#   - le ThreadPool fait tourner THREADS_OCR pages a la fois
#     ( defaut : le nombre de coeurs, plafonne a 12 car un
#     Tesseract ron prend ~0,8-1 Go de RAM sur ces pages :
#     au-dela on depasse 16 Go ; THREADS_OCR=8 pour plafonner ) ;
#   - un meme script peut tourner en plusieurs exemplaires
#     simultanes, chacun sur sa tranche : « ocr 0 0/4 »,
#     « ocr 0 1/4 »... n tranches se partagent les pages sans
#     se toucher ( chaque page n est ecrite que par l ouvrier
#     de sa tranche ; les deja-faites sont sautees ).
# Usage :
#   python3 tools/conjugation/ocr_da.py index
#   python3 tools/conjugation/ocr_da.py ocr [N] [k/n]     N pages max, tranche
#   python3 tools/conjugation/ocr_da.py ocr4 [N] [k/n]
#   python3 tools/conjugation/ocr_da.py extract
#   python3 tools/conjugation/ocr_da.py apply [conjugation_ro.db] [--ecrire]
# Variable d environnement TESSERACT : binaire tesseract si hors
# PATH ( ex. Windows : C:\Program Files\Tesseract-OCR\tesseract.exe ).
# SPDX-License-Identifier : MIT
import concurrent.futures as cf
import difflib
import json
import os
import re
import shutil
import sqlite3
import subprocess
import sys
import time
import urllib.request

ICI = os.path.dirname(os.path.abspath(__file__))
# lot 196: the OCR of the DA lives in temp/da_ocr ( dev only )
DA = os.path.join(ICI, '..', '..', 'temp', 'da_ocr')
PAGES = os.path.join(DA, 'pages')
BASE_RO = os.path.join(ICI, '..', '..', 'assets', 'db', 'conjugation_ro.db')
ENTREES = 'https://solirom-cflr.gitlab.io/data/'
RECORDS = ('https://solirom-clre.gitlab.io/backends/dlr1/'
           'indexes/so-json-remote-fs/%s/%d.json')
INDEX = ('https://solirom-clre.gitlab.io/backends/dlr1/'
         'indexes/s-json-remote-fs/index.json')
SOURCE = 'Dictionarul Academiei (1913-1949)'
JOUR = '2026-11-30'
TESSERACT = os.environ.get('TESSERACT', 'tesseract')
THREADS_INDEX = 16        # fiches et entrees, requetes legeres
THREADS_OCR = int(os.environ.get('THREADS_OCR') or 0) or min(
    os.cpu_count() or 2, 12)

os.makedirs(PAGES, exist_ok=True)


def telecharge(url, essais=3):
    for i in range(essais):
        try:
            with urllib.request.urlopen(
                    urllib.request.Request(
                        url, headers={'User-Agent': 'lestang-outils/ocr'}),
                    timeout=60) as r:
                return r.read()
        except Exception:
            if i == essais - 1:
                raise
            time.sleep(1 + i)


def fichier(nom):
    return os.path.join(DA, nom)


def existe(nom):
    return os.path.exists(fichier(nom))


def ecrit(nom, data):
    with open(fichier(nom), 'w', encoding='utf-8') as f:
        if nom.endswith('.json'):
            json.dump(data, f, ensure_ascii=False, indent=1)
        else:
            f.write(data)


def lit(nom):
    with open(fichier(nom), encoding='utf-8') as f:
        return json.load(f) if nom.endswith('.json') else f.read()


def plie(s):
    """minuscules, diacritiques s/t et a/ă/â et i/î confondus,
    accents d intensite ( ABOLÍ -> aboli ) retires."""
    s = s.lower()
    for a, b in (('ș', 's'), ('ş', 's'), ('ț', 't'), ('ţ', 't'),
                 ('ă', 'a'), ('â', 'a'), ('î', 'i'),
                 ('á', 'a'), ('é', 'e'), ('í', 'i'), ('ó', 'o'),
                 ('ú', 'u')):
        s = s.replace(a, b)
    return s


def candidats(verbe):
    """orthographe moderne puis variantes historiques les plus
    courantes du DA ( î final, î/â medials inverses par l usage )."""
    c = [verbe]
    if verbe.endswith('i'):
        c.append(verbe[:-1] + 'î')
    c.append(verbe.replace('î', 'i'))
    c.append(verbe.replace('â', 'î'))
    c.append(verbe.replace('â', 'a'))
    vus, out = set(), []
    for x in c:
        if x not in vus:
            vus.add(x)
            out.append(x)
    return out


def verbes_atelier(base=BASE_RO):
    db = sqlite3.connect(base)
    colonnes = {r[1] for r in db.execute('PRAGMA table_info(verbs)')}
    if 'language' in colonnes:
        vs = {v for (v,) in db.execute(
            "SELECT verb FROM verbs WHERE language='ro'")}
    else:
        vs = {v for (v,) in db.execute('SELECT verb FROM verbs')}
    db.close()
    return sorted(vs)


# ---------------------------------------------------------------- index

def phase_index():
    if not existe('index.json'):
        ecrit('index.json', telecharge(INDEX).decode('utf-8'))
    mots = json.loads(lit('index.json'))
    direct = {}
    for i, m in enumerate(mots):
        direct.setdefault(m, i)
    plies = {}
    for m, i in direct.items():
        plies.setdefault(plie(m), []).append(i)

    verbes = verbes_atelier()
    v2ids = {}
    for v in verbes:
        ids = []
        for c in candidats(v):
            if c in direct:
                ids.append(direct[c])
        if not ids:
            for i in plies.get(plie(v), []):
                ids.append(i)
        if ids:
            v2ids[v] = sorted(set(ids))
    ecrit('match.json', v2ids)
    print('verbes matches a une vedette : %d / %d'
          % (len(v2ids), len(verbes)))

    # fiches ( plusieurs vedettes par id, on garde le siglum DA
    # avec une etiquette verbale « vb. » ) ; une fiche HS ne
    # bloque pas les autres : echec -> None, retentee ensuite
    faits = lit('fiches.json') if existe('fiches.json') else {}
    faits = {k: v for k, v in faits.items() if v}

    def une_fiche(item):
        v, i = item
        chemin = '/'.join(list(str(i)[:3]))
        url = RECORDS % (chemin, i)
        try:
            recs = json.loads(telecharge(url).decode('utf-8'))
        except Exception:
            return v, i, None
        bons = [r for r in recs
                if r[0] == 'DA' and 'vb.' in r[1].replace(' ', '')]
        return v, i, bons

    reste = [(v, i) for v, is_ in v2ids.items() for i in is_
             if str(i) not in faits]
    print('fiches a telecharger : %d' % len(reste))
    ratees = 0
    with cf.ThreadPoolExecutor(THREADS_INDEX) as ex:
        for v, i, bons in ex.map(une_fiche, reste):
            if bons is None:
                ratees += 1
                continue
            faits[str(i)] = bons
    ecrit('fiches.json', faits)
    if ratees:
        print('fiches en echec ( a retenter ) : %d' % ratees)

    # verbe -> entree DA ( homonymes non verbaux ecartes par le
    # pliement de la vedette de l etiquette )
    v2entree = (lit('entrees_liens.json')
                if existe('entrees_liens.json') else {})
    for v, is_ in v2ids.items():
        if v in v2entree:
            continue
        for i in is_:
            for sigle, etiquette, url in faits.get(str(i), []):
                vedette = re.split(r'\|', etiquette)[0]
                if plie(vedette) != plie(v):
                    continue
                v2entree[v] = url.replace(ENTREES, '')
                break
            if v in v2entree:
                break
    ecrit('entrees_liens.json', v2entree)
    print('verbes avec entree DA : %d' % len(v2entree))

    # entrees XHTML -> pages scannees
    pages = (lit('entrees_pages.json')
             if existe('entrees_pages.json') else {})
    pages = {k: v for k, v in pages.items() if 'erreur' not in v}
    reste = [(v, c) for v, c in v2entree.items() if c not in pages]

    def une_entree(item):
        v, cle = item
        try:
            html = telecharge(ENTREES + cle).decode('utf-8')
        except Exception as e:
            return v, cle, {'erreur': str(e)}
        chemins = re.findall(r'data-path="([^"]+)"', html)
        return v, cle, {'pages': chemins}

    with cf.ThreadPoolExecutor(THREADS_INDEX) as ex:
        for v, cle, infos in ex.map(une_entree, reste):
            pages[cle] = infos
    ecrit('entrees_pages.json', pages)
    uniques = sorted({p for infos in pages.values()
                      for p in infos.get('pages', [])})
    ecrit('pages_uniques.json', uniques)
    print('pages uniques a OCRer : %d' % len(uniques))


# ---------------------------------------------------------------- ocr

def nom_page(url):
    m = re.search(r'/(A\d+)/scans/(\d+)/(\w+)\.(?:webp|png|jpg)', url)
    if not m:
        raise ValueError('URL de page inattendue : ' + url)
    return '%s_%s_%s' % (m.group(1), m.group(2), m.group(3))


def ocr_fichier(url, dest_txt, psm):
    """Telecharge une page ( si besoin ) et l OCRe vers dest_txt.
    Retourne ( nom, etat ). Le process Tesseract est limite a un
    fil : c est le ThreadPool qui porte le parallelisme."""
    nom = nom_page(url)
    if os.path.exists(dest_txt):
        return nom, 'cache'
    ext = url.rsplit('.', 1)[-1]
    tmp = os.path.join(PAGES, nom + '.tmp.' + ext)
    if not os.path.exists(tmp):
        with open(tmp, 'wb') as f:
            f.write(telecharge(url))
    try:
        r = subprocess.run(
            [TESSERACT, tmp, 'stdout', '-l', 'ron', '--psm', str(psm)],
            capture_output=True, text=True, timeout=240,
            env=dict(os.environ, OMP_THREAD_LIMIT='1'))
    finally:
        if os.path.exists(tmp):
            os.remove(tmp)
    if r.returncode != 0:
        return nom, 'erreur: ' + r.stderr.strip()[:120]
    with open(dest_txt, 'w', encoding='utf-8') as f:
        f.write(r.stdout)
    return nom, 'ok'


def tesseract_dispo():
    """True si le binaire TESSERACT existe ( PATH, chemin complet
    ou variable d environnement ). Windows : si tesseract.exe
    n apparait pas, installer le build UB Mannheim ( le pack
    standard inclut le roumain ron ) et, si l installeur ne
    modifie pas le PATH, faire
    set TESSERACT=C:\\Program Files\\Tesseract-OCR\\tesseract.exe ."""
    chemin = shutil.which(TESSERACT)
    if chemin:
        return True
    return os.path.isfile(TESSERACT)


def phase_ocr(limite, psm=3, tranche=None):
    """OCR en // des pages encore manquantes. tranche « k/n » : ne
    traite que les pages d index i verifiant i % n == k, pour
    lancer n scripts en meme temps ( chaque process garde ses
    pages, pas de collision : le fichier temporaire d une page
    n est ecrit que par l ouvrier de sa tranche )."""
    uniques = lit('pages_uniques.json')
    if not tesseract_dispo():
        print('ERREUR : binaire Tesseract introuvable ( %r ).' % TESSERACT)
        print('Installer Tesseract ( UB Mannheim sur Windows, le pack'
              ' inclut le modele ron ) puis, si besoin :')
        print('  set TESSERACT=C:\\Program Files\\Tesseract-OCR\\'
              'tesseract.exe')
        sys.exit(2)
    sous = PAGES if psm == 3 else PAGES + '4'
    os.makedirs(sous, exist_ok=True)
    reste = [u for u in uniques
             if not os.path.exists(
                 os.path.join(sous, nom_page(u) + '.txt'))]
    if tranche:
        k, n = (int(x) for x in tranche.split('/'))
        reste = [u for j, u in enumerate(reste) if j % n == k]
    print('pages restantes : %d / %d%s'
          % (len(reste), len(uniques),
             ' ( tranche %s )' % tranche if tranche else ''))
    todo = reste if not limite else reste[:limite]
    fait, err = 0, 0
    t0 = time.time()
    with cf.ThreadPoolExecutor(THREADS_OCR) as ex:
        for nom, etat in ex.map(
                lambda u: ocr_fichier(
                    u, os.path.join(sous, nom_page(u) + '.txt'), psm),
                todo):
            fait += 1
            if etat.startswith('erreur'):
                err += 1
            if fait % 20 == 0 or fait == len(todo):
                m, s = divmod(time.time() - t0, 60)
                print('  %d/%d  (%dmin%02ds, %d erreurs)'
                      % (fait, len(todo), int(m), int(s), err))
                sys.stdout.flush()
    print('OCR : %d pages, %d erreurs' % (fait, err))


# ---------------------------------------------------------------- extr.

# marqueurs de classe grammaticale tels que l OCR les lit :
# « vb. » souvent rendu « tb. », « îb. », « ob. », « -:b. »...
# le point est parfois avale ( « vb IV » ) et le numeral I lu «|» ;
# sans point, un espace est exige et la virgule refusee, sinon
# tout « ...ti, » serait un marqueur
CLASSE = re.compile(r'[vVtTuTîÎoO1-][bvbhi]\.\s*[IVX0-9,|]|'
                    r'[vVtTuTîÎoO1-][bvbhi][.,]\s*[IVX0-9|]|'
                    r'[vVtTuTîÎoO1-][bvbhi]\s+[IVX0-9|]')
# classe au numeral deconfait ( « vb. la » pour « vb. Ia » )
WEAK_CLASSE = re.compile(r'[vVtTuTîÎoO1-][bvbhi]\.?\s*[lI1]\w{0,2}\b')
# debut d article voisin : capitales suivies d un marqueur de classe
VOISIN = re.compile(
    r'\n\s*[A-ZĂÂÎȘȚŞŢÁÉÍÓÚ]{2,}[A-ZĂÂÎȘȚŞŢÁÉÍÓÚa-zăâîșțşţ]*'
    r'(?:,\s*-\w{1,3})?\s+'
    r'(?:[vVtTuTîÎoO1-][bvbhi]\.?\s*[IVX0-9]|s\.\s*[aifmn]|adj\.|'
    r'subst\.|num\.|adv\.|prep\.|pron\.|interj\.)', re.IGNORECASE)
# frontieres internes : sens numeros « || 2° », intros « — Trans. »
SENS2 = re.compile(r'\|\|\s*\d|—\s*(?:Trans|Intrans|Refl|Fig|Spec|'
                   r'P\.\s*ext|Rar)\b')
# etymologies « — N. din », « — Derivat din »
ETYM = re.compile(r'—\s*(?:[NX][\.,]?\s*(?:din|de\s)|Derivat|Probabil)')
# un sens verbal du DA contient un infinitif « A face ... »
INF = re.compile(r'(?:^|[^a-zăâîșțşţ])A\s[a-zăâîșțşţ]{2,}')
# renvoi a un autre article : « v. bătători. », « ș. d. v. înnăbuşi »
# l OCR lit parfois la virgule a la place du point « v, înholbă, »
REDIR = re.compile(r'\bv[.,;:]\s*[a-zăâîșțşţ]{3,}|[șs]\.\s*d\.\s*v\.')
# serie de gloses fran9aises numerotees : le DA definit parfois
# les sens par de simples gloses « 1. Embrener. 2, S'embrener »
GLOSES = re.compile(r'\d+\s*[.°,]\s*[A-ZÀ-ÿÉ]\w{2,}\b')


def texte_pages(cle, psm=3):
    """Textes OCR des pages d une entree ; le mode principal ( PSM 3 )
    est cache dans da_ocr/pages/, le repli ( PSM 4 ) dans pages4/
    ( calcule et cache page par page, en // )."""
    sous = PAGES if psm == 3 else PAGES + '4'
    os.makedirs(sous, exist_ok=True)
    infos = lit('entrees_pages.json')[cle]
    urls = infos.get('pages', [])
    a_faire = [(u, os.path.join(sous, nom_page(u) + '.txt'))
               for u in urls
               if not os.path.exists(
                   os.path.join(sous, nom_page(u) + '.txt'))]
    if a_faire and psm != 3:      # le repli calcule, le principal attend
        with cf.ThreadPoolExecutor(THREADS_OCR) as ex:
            list(ex.map(lambda t: ocr_fichier(t[0], t[1], psm),
                        a_faire))
    out = []
    for u in urls:
        p = os.path.join(sous, nom_page(u) + '.txt')
        if os.path.exists(p):
            out.append(open(p, encoding='utf-8').read())
    return out


def _localise(texte, vedette):
    """Cherche la vedette en capitales dans l OCR : passage exact
    puis passage flou ( coquilles de l OCR ). Retourne le meilleur
    match et sa note, ou ( None, -99 )."""
    plie_v = plie(vedette)
    best, note_best = None, -99
    for flou in (False, True):
        if flou and best is not None and note_best >= 0:
            break          # trouve exact plausible : pas de flou
        motif = (r'([A-ZĂÂÎȘȚŞŢÁÉÍÓÚ]{2,}[A-ZĂÂÎȘȚŞŢÁÉÍÓÚ'
                 r'a-zăâîșțşţ]*)' if not flou else
                 r'([A-ZĂÂÎȘȚŞŢÁÉÍÓÚ][A-Za-zăâîșțşţÁÉÍÓÚĂÂÎȘȚŞŢ]{2,})')
        for m in re.finditer(motif, texte):
            c = plie(m.group(1))
            if c != plie_v:
                if not flou:
                    continue
                apres0 = texte[m.end():m.end() + 90]
                seuil = 0.74 if CLASSE.search(apres0[:30]) else 0.78
                if difflib.SequenceMatcher(
                        None, c, plie_v).ratio() < seuil:
                    continue
            apres = texte[m.end():m.end() + 90]
            note = 0
            avant = texte[max(0, m.start() - 1):m.start()]
            if avant in ('\n', ' ', ''):
                note += 1                       # debut de ligne
            if CLASSE.search(apres[:30]):
                note += 5
            if re.search(r'\b[IVX]{1,4}\b\s*[,.]?\s*[„"]', apres):
                note += 2
            if '„' in apres[:60]:
                note += 1
            if re.search(r'\bs\.\s*[aifmn]\b|\badj\.|\bsubst\.|'
                         r'\bprep\.|\bpron\.', apres[:30]):
                note -= 5                        # article non verbal
            if flou and not CLASSE.search(apres[:30]):
                # marqueur de classe defigure ( « +, IV*. 1° » ) :
                # sauvetage si numeral de conjugaison + sens nume-
                # rote ou glose entre guillemets suivent la vedette
                if re.search(r'\s*[+§&£,;.]\s*[IVX]{1,4}\*?\s*[,.]',
                              apres[:14]) and (
                        re.search(r'\d\s*[°*.)]', apres[:40])
                        or '„' in apres[:60]):
                    note += 3
                elif WEAK_CLASSE.match(apres.lstrip()[:12]):
                    note += 3     # « vb. la » : numeral Ia deconfait
                else:
                    note -= 3    # le flou exige un marqueur de classe
            if note > note_best or (
                    note == note_best and m is not best and
                    best is not None and (
                        # egalite : l occurrence suivie d un infi-
                        # nitif « A ... » gagne sur une citation
                        (INF.search(apres[:90]) and not INF.search(
                            texte[best.end():best.end() + 90]))
                        or (CLASSE.search(apres[:30]) and not
                            CLASSE.search(
                                texte[best.end():best.end() + 30])))):
                best, note_best = m, note
        if flou and note_best >= 0:
            break
    return best, note_best


def cause_echec(texte, vedette):
    """Cause d echec pour da_echecs.json : vedette introuvable
    ( meme en flou ) ou localisee mais aucun sens valide."""
    best, note = _localise(texte, vedette)
    if best is None or note < 0:
        return 'vedette_introuvable'
    return 'aucun_sens_valide'


def extrait_sens(texte, vedette, max_sens=3):
    """Localise la vedette en capitales dans l OCR de ses pages.
    Les articles homonymes ( substantifs, formes dialectales )
    brouillent les pistes : chaque occurrence est notee ( marqueur
    de classe, numeral romain de conjugaison, glose etrangere,
    debut de ligne, penalite article non verbal ) et la meilleure
    gagne. On coupe aux sens numeros « || 2° », aux intros
    « — Trans. » et a l etymologie « — N. din ... ». Un sens ne
    garde que ses premieres phrases et doit contenir un infinitif
    roumain. Si l OCR a defigure la vedette ( ÎMDBLĂNI pour
    ÎMBLĂNI ), un second passage flou ( similarite >= 0.82 apres
    pliage ) recupere les coquilles ; il exige un marqueur de
    classe pour ne pas confondre les articles. Coquilles
    conservees."""
    best, note_best = _localise(texte, vedette)
    if best is None or note_best < 0:
        return None
    bout = texte[best.start():]
    bornes = []
    for rx in (VOISIN, ETYM):
        m = rx.search(bout, 5)
        if m:
            bornes.append(m.start())
    bout = bout[:min(bornes)] if bornes else bout[:3000]
    bout = ' '.join(l.strip() for l in bout.splitlines() if l.strip())
    bout = re.sub(r'(\w)-\s*\n?\s*(\w)', r'\1\2', bout)
    sens = []
    for m in SENS2.split(bout)[:max_sens]:
        # en tete : vedette + classe + glose etrangere « Aborder »
        # separes du corps par un tiret : on demarre apres le
        # premier tiret, MAIS seulement s il precede un infinitif
        # « A ... », un sens numero ou une parenthese ( le tiret
        # des derives « bombat, - adj. » ne doit pas couper )
        tiret = None
        for t in re.finditer(r'[—–-]\s', m[:180]):
            if re.match(r'(?:A\s[a-zăâîșțşţ]|\(|\d)', m[t.end():]):
                tiret = t
                break
        corps = m[tiret.end():] if tiret else m
        corps = re.sub(r'^[A-ZĂÂÎȘȚŞŢÁÉÍÓÚ]+\s+\S{1,4}[.,]\s*\d*\s*',
                       '', corps)
        corps = re.sub(r'^\d+\s*[°*°.)]*\s*', '', corps)
        corps = corps.strip(' ,;:|')
        phrases = re.split(r'(?<=\.)\s+(?=[A-ZĂÂÎȘȚŞŢ„"(\d])', corps)
        s = None
        garde = []
        for p in phrases:
            garde.append(p)
            cand = re.sub(r'\s+', ' ', ' '.join(garde)).strip(' ,;')
            renvoi = bool(REDIR.search(cand))
            if renvoi and not INF.search(cand):
                # renvoi « v. bătători. » : plus court mais valide
                if len(cand) >= 6 and len(cand.split()) >= 2:
                    s = cand
                break
            if INF.search(cand) and len(cand) >= 25 \
                    and len(cand.split()) >= 4:
                s = cand           # accumulate jusqu a l infinitif
                break
            if len(cand) >= 400:
                break
        if s is None:
            # gloses fran9aises numerotees seules ( ex. regionalismes )
            if len(GLOSES.findall(corps)) >= 2 and len(corps) >= 20:
                s = corps
        if s:
            sens.append(s[:280])
    return sens or None


def phase_extract():
    liens = lit('entrees_liens.json')
    infos_pages = lit('entrees_pages.json')
    out, attente, secours, echecs = {}, [], 0, 0
    causes = {}
    for v, cle in sorted(liens.items()):
        ps = infos_pages[cle].get('pages', [])
        if not ps or not all(os.path.exists(
                os.path.join(PAGES, nom_page(u) + '.txt')) for u in ps):
            attente.append(v)               # OCR principal pas fini
            continue
        sens = extrait_sens('\n=====\n'.join(texte_pages(cle)), v)
        if not sens:
            # seconde chance : PSM 4 lit mieux certaines vedettes
            # italiques ; il melange parfois les colonnes, on ne
            # l utilise qu en repli
            sens = extrait_sens('\n=====\n'.join(
                texte_pages(cle, psm=4)), v)
            if sens:
                secours += 1
        if sens:
            out[v] = sens
        else:
            echecs += 1
            causes[v] = cause_echec(
                '\n=====\n'.join(texte_pages(cle)), v)
    ecrit('da_verbes.json', out)
    ecrit('da_echecs.json', {'attente': attente, 'causes': causes})
    print('verbes extraits : %d ( dont %d par OCR de secours PSM 4 )'
          % (len(out), secours))
    print('pages encore manquantes : %d verbes, echecs : %d'
          % (len(attente), echecs))
    for c in sorted({c for c in causes.values()}):
        n = sum(1 for x in causes.values() if x == c)
        print('  %-22s %d' % (c, n))


# ---------------------------------------------------------------- retry

def phase_retry():
    """Re-OCRe les pages des verbes en echec ( da_echecs.json ),
    en PSM 3 puis PSM 4, puis relance extract. A lancer apres un
    remplacement du modele ron.traineddata ( UB Mannheim embarque
    le modele standard ; tessdata_best lit nettement mieux le
    Dictionarul Academiei ) : re-OCRer uniquement les ~250 pages
    des echecs suffit, le cache des autres est conserve."""
    if not tesseract_dispo():
        print('ERREUR : binaire Tesseract introuvable.')
        sys.exit(2)
    echecs = lit('da_echecs.json').get('causes', {})
    if not echecs:
        print('da_echecs.json : aucun echec enregistre ( extract ? )')
        return
    liens = lit('entrees_liens.json')
    infos_pages = lit('entrees_pages.json')
    pages = set()
    for v in echecs:
        cle = liens.get(v)
        if cle:
            pages.update(infos_pages[cle].get('pages', []))
    pages = sorted(pages)
    if not pages:
        print('aucune page a re-OCRe.')
        return
    for sous in (PAGES, PAGES + '4'):
        os.makedirs(sous, exist_ok=True)
        # une meme page peut venir de deux URL ( webp et png ) :
        # deduplication par fichier, sinon le second remove echoue
        cible = sorted({os.path.join(sous, nom_page(u) + '.txt')
                        for u in pages
                        if os.path.exists(
                            os.path.join(sous, nom_page(u) + '.txt'))})
        for p in cible:
            os.remove(p)
    print('pages a re-OCRe : %d ( x2 : PSM 3 puis PSM 4 )' % len(pages))
    for sous, psm in ((PAGES, 3), (PAGES + '4', 4)):
        t0 = time.time()
        with cf.ThreadPoolExecutor(THREADS_OCR) as ex:
            list(ex.map(
                lambda u: ocr_fichier(
                    u, os.path.join(sous, nom_page(u) + '.txt'), psm),
                pages))
        print('  PSM %d : %d pages en %ds'
              % (psm, len(pages), int(time.time() - t0)))
    phase_extract()


# ---------------------------------------------------------------- apply

def phase_apply(base, ecrire):
    """Grave les sens DA dans la base de langue roumaine ( par
    defaut assets/db/conjugation_ro.db ) :
      - table normalisee definitions ( pos, rank, verb, tag, text,
        source_id ) ; le format avec colonne language de l ancien
        atelier reste accepte ;
      - chaine payload defs lue par l app : « verbe \\x01 eti-
        quette \\x04 texte » puis chaque sens supplementaire en
        « \\x03 etiquette \\x04 texte », entrees separees par
        \\x02 ( cf. conjugation_fr.db : Wiktionnaire puis
        Academie puis Littre ) ; l entree DA est AJOUTEE en fin
        de liste, la definition native ro. Wiktionary reste en
        tete ; vsrc : le verbe y est ajoute s il manque."""
    sens = lit('da_verbes.json')
    db = sqlite3.connect(base)
    cur = db.cursor()
    colonnes = [r[1] for r in cur.execute(
        'PRAGMA table_info(definitions)')]
    avec_langue = 'language' in colonnes
    deja = {n for (n,) in cur.execute('SELECT name FROM sources')}
    caract = ('Dictionarul Academiei ( DA, 1913-1949, dir. Sextil '
              'Pușcariu, Academia Romana ), domaine public ; edition '
              'anastatique CLRE dlr1.solirom.ro, OCR maison Tesseract '
              'modele ron ( 2026-11-30 ), coquilles conservees')
    if SOURCE not in deja and ecrire:
        cur.execute('INSERT INTO sources(name, characters) '
                    'VALUES(?,?)', (SOURCE, caract))
    id_s = {n: i for i, n in cur.execute('SELECT id, name FROM sources')}
    existants = {(v, s) for (v, s) in cur.execute(
        'SELECT verb, tag FROM definitions')}
    a_ajouter = {v: sens[v] for v in sens if (v, SOURCE) not in existants}
    bilans = len(a_ajouter)
    exemples = []
    if not ecrire:
        for v in sorted(a_ajouter)[:5]:
            exemples.append('%s : %s'
                            % (v, ' | '.join(a_ajouter[v])[:100]))
    else:
        for v, senss in sorted(a_ajouter.items()):
            pos = cur.execute('SELECT COALESCE(MAX(pos),-1)+1 FROM '
                              'definitions').fetchone()[0]
            for rg, s in enumerate(senss):
                if avec_langue:
                    cur.execute(
                        'INSERT INTO definitions VALUES(?,?,?,?,?,?,?,?)',
                        ('ro', pos, rg, v, SOURCE, s, id_s[SOURCE], JOUR))
                else:
                    cur.execute(
                        'INSERT INTO definitions VALUES(?,?,?,?,?,?)',
                        (pos, rg, v, SOURCE, s, id_s[SOURCE]))
        if not avec_langue:
            # chaine defs du payload : l app ne lit qu elle
            defs = cur.execute(
                "SELECT value FROM payload WHERE kind='defs'"
            ).fetchone()[0]
            entrees = defs.split('\x02')
            rang = {}
            for i, e in enumerate(entrees):
                rang[e.split('\x01', 1)[0]] = i
            for v, senss in sorted(a_ajouter.items()):
                morceaux = ['\x03%s\x04%s' % (SOURCE, s) for s in senss]
                if v in rang:
                    entrees[rang[v]] += ''.join(morceaux)
                else:
                    rang[v] = len(entrees)
                    entrees.append(v + '\x01%s\x04%s' % (SOURCE, senss[0])
                                   + ''.join(morceaux[1:]))
            cur.execute("UPDATE payload SET value=? WHERE kind='defs'",
                        ('\x02'.join(entrees),))
            vsrc = cur.execute(
                "SELECT value FROM payload WHERE kind='vsrc'"
            ).fetchone()[0]
            presents = set(vsrc.split('\n'))
            manquants = sorted(v for v in a_ajouter
                               if v not in presents)
            if manquants:
                cur.execute("UPDATE payload SET value=? WHERE "
                            "kind='vsrc'",
                            (vsrc + '\n' + '\n'.join(manquants),))
        db.commit()
    db.close()
    print('%s : %d definitions DA ( ajout, la def ro. Wiktionary '
          'reste en tete ) dans %s' % (SOURCE, bilans, base))
    for e in exemples:
        print('   ', e)
    print('mode : %s' % ('ECRITURE' if ecrire else 'lecture seule'))


if __name__ == '__main__':
    if len(sys.argv) < 2 or sys.argv[1] not in (
            'index', 'ocr', 'ocr4', 'extract', 'retry', 'apply'):
        print(__doc__)
        sys.exit(1)
    if sys.argv[1] == 'index':
        phase_index()
    elif sys.argv[1] in ('ocr', 'ocr4'):
        tranche = None
        for a in sys.argv[3:]:
            if re.fullmatch(r'\d+/\d+', a):
                tranche = a
        phase_ocr(int(sys.argv[2]) if len(sys.argv) > 2
                  and sys.argv[2].isdigit() else 0,
                  psm=3 if sys.argv[1] == 'ocr' else 4,
                  tranche=tranche)
    elif sys.argv[1] == 'extract':
        phase_extract()
    elif sys.argv[1] == 'retry':
        phase_retry()
    else:
        args = [a for a in sys.argv[2:] if a != '--ecrire']
        base = args[0] if args else os.path.normpath(BASE_RO)
        phase_apply(base, '--ecrire' in sys.argv)
