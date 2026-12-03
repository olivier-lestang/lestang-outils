# Lestang Outils

Application multiplateformes (Windows, macOS, Linux, iOS, Android) issue du
projet web Vibetab : conjugaisons (9 langues), vocabulaire du chinois HSK
du standard 2021 (10 969 mots, pinyin, radicaux, traductions française et
anglaise, voix de l'appareil, ordre
des traits), cartes géographiques (France,
Union européenne, Monde, avec jour/nuit et cadrages outre-mer), météo
multi-sources (open-meteo, Meteo-France, wttr, met.no, IPMA, JMA, NWS, BOM,
HKO), compresseur de PDF (pdfium via `printing`, réencodage JPEG `image`),
recherche web paramétrable (47 moteurs), générateur de mot de passe,
raccourcis, réglages (langue, thème, ordre des cartes, sauvegarde).
Les données vivent dans des bases SQLite embarquées par domaine, sous
`assets/db/` : `conjugation_xx.db` (une par langue de conjugation),
`geo.db` (cartes et pays) et `hsk.db` (chinois), chacune recopiée au
premier usage dans le dossier de l'application.

## Construire et lancer

```bash
flutter pub get
flutter run -d windows    # ou -d macos / -d linux / -d ios / -d android
flutter build apk --release          # Android
flutter build windows --release      # Windows, etc.
```

Sur Windows, le module sécurisé des mots de passe ( flutter_secure_storage,
lot 152 ) demande le composant ATL de Visual Studio : Installeur Visual
Studio, Modifier, Composants individuels, cocher C++ ATL for latest
v143 build tools (x86 & x64), puis flutter clean et le build repart.
Sans ce composant, la compilation s arrête sur atlstr.h introuvable.

Les tests (moteurs de conjugaison, plus de 100 contrôles sur les données
réelles et un balayage des 60 402 verbes conjugues) :

```bash
flutter test
```

Sur Android, les boîtes de dialogue « enregistrer sous » ne sont pas
existantes : le PDF compressé et l'export des préférences passent par la
feuille de partage du système (Enregistrer dans Téléchargements, Drive,
e-mail… via `share_plus`). Sur bureau, la boîte de dialogue native est
utilisée (`file_selector`).

## Regénérer la base

Les bases par domaine ( `assets/db/` ) se reconstruisent à partir des
fichiers de données du projet web :

```bash
node tools/conjugation/extract.js <chemin-du-projet-web>/web/ tools/raw.json
python3 tools/conjugation/clean_en.py        # lexique anglais : filtre + doubles formes
python3 tools/conjugation/dedupe.py            # aucun doublon, toutes langues
# comblement des verbes sans définition depuis les Wiktionary
# monolingues ( la collecte a déjà été faite, voir le bullet
# « Comblement des définitions manquantes » ) :
python3 tools/conjugation/fill_defs.py tools/raw.json tools/conjugation/wikt_defs.json tools/conjugation/withdrawn_wikt.json tools/raw.json
python3 tools/conjugation/build_pl_cs.py
python3 tools/conjugation/build_ro.py
python3 tools/conjugation/complete_natives.py tools/raw.json
python3 tools/build_db.py
# build_db.py ecrit assets/db/geo.db ( features, places, countries,
# frontieres du monde 1:10M ) et recopie tel quel hsk.db ( la base
# du chinois est sa propre source de verite ). Depuis le lot 107 les
# neuf conjugation_xx.db ne se construisent plus ici : ce sont elles
# l atelier, voir le bloc suivant.
# La migration unique depuis l ancienne base unique :
#   python3 tools/migrate_dbs.py
# ( lit assets/lestang_outils.db, ecrit geo.db et hsk.db ; le
# glossaire de l interface suit sa propre voie : lib/l10n/*.arb puis
# python3 tools/arb_to_l10n.py )

# atelier SQL ( lot 107 ) : les neuf bases conjugation_xx.db de
# assets/db/ SONT l atelier, tables normalisees editables dans un
# GUI SQLite ; l ancien tools/workshop.db ( 81 Mo, toutes langues )
# est supprime, recuperable dans l historique git. Migration unique
# vers ce format :
#   python3 tools/conjugation/reconcile_defs.py     # une seule fois : format de
#                                      # workbench.py + sources.json
# Flux d edition, les tables sont la source de verite :
#   ... editions SQL dans conjugation_xx.db ...
#   python3 tools/conjugation/workbench.py export   # tables -> payload + cles de
#                                      # conjugaison de raw.json +
#                                      # assets/db/sources.json (
#                                      # n ecrit que ce qui a change )
#   python3 tools/conjugation/regen_test_data.py    # test/data.json depuis le brut
#   python3 tools/conjugation/workbench.py verify   # controle bloquant : schema
#                                      # des neuf bases, sources.json,
#                                      # payload, raw.json
# En cas de base perdue ( secours ) :
#   python3 tools/conjugation/workbench.py import fr  # raw.json + sources.json ->
#                                        # la base ; classes a
#                                        # recalculer, commentaires
#                                        # non transportes
#   python3 tools/conjugation/classes.py            # groupe/particularite des
#                                      # verbes, utile apres un import
# Les scripts d enrichissement historiques ( clean_texts,
# dictionaries_pd, sanders_extract, spelling, typos_ocr, add_wikt,
# dump_native, native_wikt, translate_wikt, sources_defs,
# migrate_workshop, engrave_drops, migrate_dbs ) visaient raw.json ou
# l ancien workshop : leur travail est grave dans les bases et dans
# raw.json, ils restent archives.
```

Le trajet complet des données, de chaque source à chaque table et
chaque constante, est décrit dans [`tools/data_flow.md`](tools/data_flow.md).

`extract.js` charge les scripts de données de `index.html` et vide toutes
les constantes ; `build_db.py` décode chaque format (routes, contours,
points, chaînes de conjugaison) et écrit `assets/lestang_outils.db`
(~36 Mo avant les tables des pays et du HSK).

Les filtres par dictionnaire du domaine public (Webster pour l'anglais,
Figueiredo pour le portugais, Petrocchi et Crusca pour l'italien) ont été
essayés, appliqués, puis **abandonnés comme filtres** : tous les verbes du
Wiktionary sont désormais conservés (voir « Détail du procédé »). Depuis la
version 1.3.0, Petrocchi et Figueiredo sont en revanche réutilisés comme
**source des définitions** it/pt (sans filtrer la base) via
`tools/dictionaries/dictionaries_pd.py`. Les scripts
`tools/dictionaries/filter_webster.py`, `parse_figueiredo.py`, `filter_figueiredo.py`,
`parse_petrocchi.py`, `parse_crusca.py` et `filter_italian.py` restent dans
le dépôt pour référence, avec les URLs des OCR des dictionnaires listées
plus bas.

Les langues polonaise (pl) et tchèque (cs) n'existent pas dans le moteur
web : leurs chaînes sont construites par `python3 tools/conjugation/build_pl_cs.py`
depuis les listes déjà vérifiées `tools/dictionaries/pl_ok.json` / `tools/dictionaries/cs_ok.json`
(extraction kaiki/Wiktionary vérifiée forme par forme). Le roumain (ro) est
construit de la même manière par `python3 tools/conjugation/build_ro.py` depuis
`tools/dictionaries/ro_ok_*.json` (table ro-conj complète du Wiktionary, formes copiées
verbatim).

La source de chaque verbe est stockée dans la base (ligne `vsrc` par langue :
la liste des verbes venus du Wiktionary, les autres venant du générateur
maison) et affichée sur chaque fiche de conjugaison. Pour la reconstruire
après une nouvelle extraction : extraire les données du moteur web **tel
qu'avant enrichissement** dans `tools/raw_orig.json`, puis lancer
`python3 tools/conjugation/add_vsrc.py` avant `build_db.py`.

## Architecture

- `lib/conj/` : le portage Dart fidèle des moteurs de conjugaison
  (`socle.js`, `conjugaison-{fr,en,es,de,it,pt}.js` du web, plus les moteurs
  polonais `Pl`, tchèque `Cs` et roumain `Ro` écrits pour l'app) ; la base ne stocke que
  les chaînes brutes, toutes les formes sont calculées sur l'appareil. `ecran_conjugaison.dart` est l'écran (recherche, planche de
  temps, définitions).
- `lib/database.dart` : ouverture des SQLite embarquées par domaine
  (recopiées depuis les assets au premier usage de chacune), lectures de
  conjugaison et de géographie.
- `lib/cartes/cartes_geo.dart` : cartes géographiques, rendu `CustomPaint`
  (zoom et déplacement), deux palettes clair/sombre fidèles au web.
- `lib/ecrans/` : météo (Open-Meteo, sans clé), mot de passe (100 % local,
  tirage cryptographique), raccourcis, réglages, licences.
- `lib/l10n.dart` : interface en huit langues (fr, en, es, pt, it, de,
  zh-Hans, zh-Hant), régénérée depuis les fichiers ARB de `lib/l10n/`.

## Contenu de la base

Depuis le lot 83, les données vivent dans onze bases par domaine sous
`assets/db/` : `conjugation_xx.db` (une par langue, table `payload` lue
par l'application + tables normalisées de l'atelier pour cette langue),
`geo.db` (tables `features`, `places`, `countries`) et `hsk.db`
(`hsk_words`, `hsk_french`, `hsk_strokes`).

- Conjugaison : en 19 070, it 12 429, pl 9 064, ro 6 970, fr 8 535,
  es 8 957, pt 6 084, de 4 220, cs 4 143 ; aucun doublon ; tous les verbes du
  Wiktionary sont conservés ; chaque verbe a une définition (379
  verbes restés sans définition ont été comblés depuis les Wiktionary
  monolingues et 60 mots que le Wiktionary ne définit pas comme
  verbes ont été retirés). Définitions : français
  : Académie 8e éd. + Littré ; anglais : Webster 1913 où il définit,
  sinon glossaire anglais du Wiktionary ; espagnol : Real Academia
  1913 ; de : Sanders, Wörterbuch der deutschen Sprache ( 1876, 205
  verbes, domaine public, OCR maison Tesseract modele frk 400 dpi,
  texte conservé tel quel ) sinon glossaires anglais du Wiktionary
  (CC BY-SA) ; it : Petrocchi
  1887 ( 2 397 verbes ) et pt : Figueiredo 1913 ( 3 423 verbes ), domaine
  public, OCR archive.org conservé tel quel, sinon glossaire anglais du
  Wiktionary ;
  depuis la version 1.5, chaque fiche affiche en premier la
  définition native du Wiktionary de la langue ( fr/es/it/pt/de :
  8 389 / 5 374 / 5 775 / 3 703 / 3 788 verbes, dumps Wikimedia,
  CC BY-SA 4.0 ), puis le dictionnaire du domaine public
  ( académies et Littré, RAE, Petrocchi, Figueiredo, Sanders ) ; le
  glossaire anglais du Wiktionary ne reste qu'en secours, pour les
  verbes sans article natif ( it 6 653, pt 2 376, de 431 ; sa
  traduction, étiquette « angl. Wiktionary, trad. », reste à faire ) ;
  pl/cs/ro : définitions natives du Wiktionary de la langue
  ( 4 378 / 1 931 / 5 437 verbes, dumps pl/cs/ro.wiktionary, CC BY-SA ),
  sinon glossaire anglais du Wiktionary ; les définitions traduites de
  l'anglais sont étiquetées « angl. Wiktionary, trad. ». Aucune
  numérisation de dictionnaire du domaine public ( fin 19e, début 20e ) n'a
  pas encore été intégrée pour it/pt ( la traduction des gloses anglaises
  a été préférée ) ; le Słownik warszawski, dont l'OCR archive.org est
  exploitable, est intégré depuis la version 1.5.7, le dump officiel de
  dexonline ( pour le roumain ) était
  tronqué au moment de la collecte et son site interdit le scraping ;
  le comblement « dictionnaire ancien » reste à faire si une
  numérisation libre devient disponible.
- Le lexique anglais est épuré : pas de verbe composé à trait d union
  ( air-condition, birdy-sit ) ni de terme très spécialisé
  (`tools/clean_en.py`) ; les verbes définis par le Webster's
  Revised Unabridged Dictionary ( 1913, texte du domaine public ;
  numérisation lunixbochs/webster, code MIT ) reçoivent sa définition
  (`tools/filter_webster.py`).
- France : 160 départements, 2 461 autoroutes, 2 884 nationales,
  50 984 départementales, 54 fleuves, LGV, 178 villes des transports,
  103 tronçons parisiens.
- Union : 322 contours membres, ZEE, 17 routes européennes, LGV,
  capitales et villes.
- Monde : 3 992 frontières (précision 1:10M), grandes villes.

## Licences

Code de l'application et moteurs de conjugaison (portages Dart des moteurs
du projet web pour fr/en/es/de/it/pt, moteurs `Pl`/`Cs` écrits pour l'app) :
MIT (`LICENSE`).

### Conjugaison : procédé et licences, langue par langue

| Langue | Verbes | dont Wiktionary | Procédé | Définitions |
| --- | ---: | ---: | --- | --- |
| fr | 8 535 | 1 574 | Moteur maison ; verbes enrichis depuis le Wiktionnaire (kaikki), chaque forme vérifiée, source stockée par verbe | fr. Wiktionnaire en tête (8 389 verbes, dump Wikimedia, CC BY-SA) ; Académie 8e éd. + Littré, domaine public |
| en | 19 070 | 17 427 | Moteur maison ; enrichissement Wiktionary vérifié forme par forme (doubles formes -ed/-t conservées) | Webster 1913 où il définit (domaine public, numérisation lunixbochs/webster, MIT), sinon glossaires anglais du Wiktionary, CC BY-SA 4.0 |
| es | 8 957 | 3 746 | Moteur maison ; enrichissement Wiktionary vérifié forme par forme | es. Wiktionary en tête (5 374 verbes, dump Wikimedia, CC BY-SA) ; Real Academia 1913, domaine public |
| de | 4 220 | 3 940 | Moteur maison ; enrichissement Wiktionary vérifié forme par forme | Sanders 1876 pour 205 verbes (domaine public, OCR maison Tesseract frk 400 dpi sur les PDF images archive.org ; releve revu à la main, defauts OCR conservés) ; de. Wiktionary en tête (3 788 verbes, dump Wikimedia, CC BY-SA) ; angl. Wiktionary en secours (431 verbes sans article natif) |
| it | 12 429 | 11 950 | Moteur maison ; enrichissement Wiktionary vérifié forme par forme, tous les verbes du Wiktionary conservés | it. Wiktionary en tête (5 775 verbes, dump Wikimedia, CC BY-SA) ; Petrocchi 1887 pour 2 397 verbes (domaine public, OCR archive.org) ; angl. Wiktionary en secours (6 653 verbes sans article natif) |
| pt | 6 084 | 5 600 | Moteur maison ; enrichissement Wiktionary vérifié forme par forme, tous les verbes du Wiktionary conservés | pt. Wiktionary en tête (3 703 verbes, dump Wikimedia, CC BY-SA) ; Figueiredo 1913 pour 3 423 verbes (domaine public, OCR archive.org) ; angl. Wiktionary en secours (2 376 verbes sans article natif) |
| pl | 9 064 | 9 064 | Moteur `Pl` ; extraction du Wiktionary polonais via kaikki, verbe accepté seulement si toutes les formes prédites correspondent ; 125 verbes fréquents réintégrés verbatim | Définitions natives du pl.wiktionary pour 4 378 verbes (dumps Wikimedia, CC BY-SA 4.0), sinon glossaires anglais du Wiktionary (kaikki.org), CC BY-SA 4.0 |
| cs | 4 143 | 4 143 | Moteur `Cs` ; même procédé ; 21 verbes fréquents réintégrés verbatim | Définitions natives du cs.wiktionary pour 1 931 verbes (dumps Wikimedia, CC BY-SA 4.0), sinon glossaires anglais du Wiktionary (kaikki.org), CC BY-SA 4.0 |
| ro | 6 970 | 6 970 | Moteur `Ro` ; extraction du Wiktionary via tous les wiktionary (kaikki), table de conjugaison ro-conj complète requise, toutes les formes copiées verbatim ; futur, conditionnel et parfait composé assemblés sur l'appareil depuis les auxiliaires réguliers (a vrea, a avea) | Définitions natives du ro.wiktionary pour 5 437 verbes (dumps Wikimedia, CC BY-SA 4.0), sinon glossaires anglais du Wiktionary (kaikki.org), CC BY-SA 4.0 |

Détail du procédé :

- **fr/en/es/de/it/pt** : les formes sont calculées sur l'appareil par le
  moteur maison à partir de chaînes compactes (radical + terminaisons du
  projet web Vibetab). La base a été enrichie de verbes extraits du
  Wiktionary via l'extraction kaikki.org/wiktextract : chaque forme
  extraite a été comparée à celle prédite par le moteur ; les formes ou
  verbes non conformes sont rejetés. La source de chaque verbe
  (« générateur » ou « Wiktionary ») est stockée dans la base (`vsrc`)
  et affichée sur sa fiche.
- **pl/cs** : moteurs écrits pour l'app. Extraction des Wiktionary
  polonais et tchèque via kaikki.org (wiktextract) ; un verbe n'entre
  dans la base que si 100 % des formes prédites par les règles
  (présent, passé, conditionnel, impératif) coïncident avec le Wiktionary.
  Les verbes rejetés ont été croisés avec les listes de fréquence
  OpenSubtitles (hermitdave/FrequencyWords, rang ≤ 5000) : les 146 plus
  courants (125 pl, 21 cs, dont zobaczyć, wziąć, pójść, muset…) sont
  réintégrés en « exceptions » avec indicatif, passé et impératif
  copiés verbatim du Wiktionary, le conditionnel dérivé du participe
  (conforme aux formes du Wiktionary) et, pour les rares passés
  incomplets (wziąć), les 1re/2e personnes dérivées des 3es par les
  suffixes réguliers.
- **ro** : moteur écrit pour l'app. Extraction du Wiktionary via
  l'extraction anglaise kaikki.org (wiktextract) ; un verbe n'entre
  dans la base que si sa table de conjugaison ro-conj est complète
  (présent, imparfait, parfait simple, plus-que-parfait, subjonctif,
  impératif 2e personne, participe passé, gérondif) ; toutes les formes
  sont copiées verbatim (l'impératif négatif et les formes marquées
  régionales, colloquiales ou archaïques sont écartées). Le futur
  (voi/vei/va/vom/veți/vor), le conditionnel (aș/ai/ar/am/ați/ar) et
  le parfait composé (am/ai/a/am/ați/au) sont assemblés sur l'appareil
  avec les auxiliaires réguliers (a vrea, a avea), l'infinitif porte
  la préposition « a » (a lucra) et l'infinitif passé « a fi » +
  participe. Chaque verbe retenu doit avoir un glossaire anglais ;
  les mots sans conjugaison complète ou sans définition sont écartés
  (règle « sans définition ⇒ retiré »).
- **Essais de filtrage par dictionnaire du domaine public (abandonnés)** :
  pour que chaque verbe ait une définition ancienne et libre de droits,
  plusieurs filtres ont été successivement appliqués puis retirés :
  - *EN (abandonné)* : limite au Webster 1913 des verbes qu'il définit
    ( `tools/filter_webster.py` ) - la limitation a été abandonnée, le
    Webster ne fournit plus que des définitions là où il définit ;
  - *PT (abandonné)* : remplacement des glossaires par le Novo Diccionario
    da Lingua Portugueza ( Cândido de Figueiredo, 1913 ) via
    `tools/parse_figueiredo.py` et `tools/filter_figueiredo.py`, retrait
    des 1 292 verbes absents ( controlar, vetar, detectar, financiar… ) ;
  - *IT (abandonné)* : remplacement des glossaires par le Nòvo dizionàrio
    universale ( Pietro Petrocchi, 1887 ) puis, à défaut, le Dizionario
    della Crusca ( éd. Costa-Cardinali, 1819 ) via
    `tools/parse_petrocchi.py`, `tools/parse_crusca.py` et
    `tools/filter_italian.py`, retrait des 5 611 verbes absents
    ( filmare, idrogenare, cristianizzare… ). L'OCR de l'édition
    tomaseobellini.it et celui, isolé et incomplet, de 1912 avaient été
    écartés.
  Décision finale : conserver **tous** les verbes du Wiktionary ; les
  définitions de restent les glossaires anglais (CC BY-SA 4.0) ; les
  définitions it/pt sont depuis remplacées par Petrocchi 1887 et
  Figueiredo 1913 via `tools/dictionaries_pd.py` (version 1.3.0) ;
  en allemand, l'OCR Fraktur d'archive.org étant inutilisable, un OCR
  maison ( Tesseract modele frk, tessdata_best, 400 dpi, 1 908 pages,
  sorties modulables TXT / CSV pages / CSV mots / hOCR / TSV ) a été
  produit sur les PDF images, et `tools/sanders_extract.py` (version
  1.4.0) remplace les définitions de 205 verbes par celles du Sanders
  1876 ( releve revu à la main : les têtes d'entrées perdues par l'OCR
  laissent des verbes fréquents non couverts ; la liste noire des
  gloses écartées est dans le script ) ;
  orthographe modernisée ( version 1.4.1 ) : l'app étant destinée à
  de jeunes utilisateurs, `tools/spelling.py` passe les
  définitions des trois dictionnaires PD à l'orthographe actuelle
  ( allemand : réforme de 1901 ; italien : accents de syllabe
  interne, mejjo->meglio ; portugais : norme européenne,
  graphies pre-AO90 + accents abolis en 1945/1971 ), 2 244 sens
  sur 6 937, sans toucher aux autres lots ; corrections vérifiées
  hors ligne contre LanguageTool ( de : aucune erreur ; it/pt : seuls
  des mots rares mais valides ) ; `tools/typos_ocr.py`
  ( version 1.4.2 ) corrige en outre les coquilles OCR certaines
  ( fich->sich, dur<->durch, superfice->superficie, ob jeto->objeto,
  prospector rétabli ), revues une par une en contexte ;
- **Double affichage Wiktionary + domaine public ( version 1.4.3 )** :
  pour it/pt/de, les verbes couverts par Petrocchi/Figueiredo/Sanders
  retrouvent leurs glosses anglais du Wiktionary en tête ( 8 914 sens :
  5 743 verbes restaurés depuis la brute 1.2.2, 1 238 verbes centraux
  relevés via l'API MediaWiki du Wiktionary anglais par
  `tools/add_wikt.py` ; 13 verbes niche sans glose Wikt restent
  en PD seul ), la définition native du dictionnaire du domaine public
  venant ensuite ; aucune définition n'est supprimée ;
  les six scripts de filtrage restent dans `tools/` pour référence.
- **Affichage « Wiktionary de la langue d'abord » ( version 1.5.0 )** :
  pour fr/es/it/pt/de, chaque verbe ayant un article VERBE dans le
  Wiktionary de sa langue ( dump Wikimedia, section Verbe uniquement )
  recoit en TETE de fiche ses sens natifs, étiquetés
  « fr. Wiktionnaire » / « es. » / « it. » / « pt. » / « de. Wiktionary »
  ( `tools/dump_native.py` + `tools/native_wikt.py` ; 64 035 sens :
  fr 18 898, es 11 603, it 9 769, pt 9 063, de 14 702 ). Ces verbes
  perdent leur glose anglaise ; elle ne subsiste que pour les verbes
  sans article natif ( it 6 653, pt 2 376, de 431 verbes ), rangée
  avant le dictionnaire du domaine public en attendant leur traduction
  ( etiquette prevue « angl. Wiktionary, trad. » ) ; les dictionnaires
  du domaine public suivent ensuite.
- **Lot 1 de traduction des gloses anglaises de secours
  ( version 1.5.1 )** : `tools/translate_wikt.py` applique le lot
  manuel `tools/translated_de.json` et traduit aussi les renvois
  (« alternative form of X », « obsolete spelling of X »...) par
  motifs revus ; etiquette et source « angl. Wiktionary, trad. ».
  1 517 sens traduits : allemand COMPLET ( 431 verbes : 316 gloses
  traduites a la main, 115 renvois ), it 827 et pt 259 renvois ;
  restent en anglais it 5 826 et pt 2 117 verbes a vraie glose
  ( lots suivants ).
- **Lot 2 de traduction, italien ( version 1.5.2 )** : nouveau motif
  « reflexive of X » traduit automatiquement en « Forma riflessiva
  di X » ( 895 verbes ) + lot manuel revu `tools/translated_it.json`
  ( 750 gloses courtes traduites une a une ). 1 645 sens italiens
  traduits ce lot ; restent en italien 4 181 verbes a vraie glose
  anglaise et 2 117 en portugais ( lots suivants ). Etiquette et
  source « angl. Wiktionary, trad. » ; total inchange : 176 650 sens,
  0 sans source.
- **Lot 3 de traduction, italien ( version 1.5.3 )** : lot manuel revu
  `tools/translated_it.json` : 950 gloses courtes traduites une a une
  et 14 « reflexive of X : glose » rendues en « Forma riflessiva
  di X : ... ». 964 sens italiens traduits ce lot ; restent en
  italien 3 217 verbes a vraie glose anglaise et 2 117 en
  portugais ( lots suivants ). Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 650 sens,
  0 sans source.
- **Lot 4 de traduction, italien + portugais ( version 1.5.4 )** :
  premier lot bilingue : 200 gloses italiennes et 200 portugaises,
  les plus courtes, traduites une a une ( `tools/translated_it.json`
  et nouveau `tools/translated_pt.json` ). 400 sens traduits ce
  lot ; restent en italien 3 017 verbes a vraie glose anglaise et
  1 917 en portugais ( lots suivants ). Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 650 sens,
  0 sans source.
- **Lot 5 de traduction, italien + portugais ( version 1.5.5 )** :
  suite du lot bilingue : 200 gloses italiennes et 200 portugaises
  suivantes, traduites une a une ( `tools/translated_it.json` et
  `tools/translated_pt.json` ). 400 sens traduits ce lot ; restent
  en italien 2 817 verbes a vraie glose anglaise et 1 717 en
  portugais ( lots suivants ). Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 650 sens,
  0 sans source.
- **Lot 6 de traduction, italien + portugais ( version 1.5.6 )** :
  suite : 200 gloses italiennes et 200 portugaises suivantes,
  traduites une a une ( `tools/translated_it.json` et
  `tools/translated_pt.json` ). 400 sens traduits ce lot ; restent
  en italien 2 617 verbes a vraie glose anglaise et 1 517 en
  portugais ( lots suivants ). Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 650 sens,
  0 sans source.
- **Comblement des définitions polonaises, Słownik warszawski
  ( version 1.5.7 )** : l'OCR archive.org du Słownik języka polskiego
  dit « warszawski » ( Karłowicz, Kryński, Niedźwiedzki, 1900-1927,
  8 vol., domaine public ) est en fait exploitable, contrairement au
  diagnostic initial. De nouvelles définitions natives du domaine
  public remplacent la glose anglaise de 2 245 verbes polonais
  ( 2 536 sens, au plus 3 par verbe, renvois « p. X » compris ;
  `tools/dictionaries_pd_pl.py`, etiquette et source
  « Słownik warszawski 1900 », OCR conservé tel quel, coquilles
  comprises ). Restent 2 441 verbes polonais a glose anglaise
  ( « angl. Wiktionary » ), 2 617 italiens et 1 517 portugais a
  traduire ( lots suivants ). Total : 176 941 sens ( +291, un sens
  anglais remplace par un a trois sens du dictionnaire ), 0 sans
  source.
- **Lot 7 de traduction, italien + portugais ( version 1.5.8 )** :
  suite : 200 gloses italiennes et 200 portugaises suivantes,
  traduites une a une ( `tools/translated_it.json` et
  `tools/translated_pt.json` ). 400 sens traduits ce lot ; restent
  en italien 2 417 verbes a vraie glose anglaise et 1 317 en
  portugais ( lots suivants ). Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 8 de traduction, italien + portugais ( version 1.5.9 )** :
  suite : 200 gloses italiennes et 200 portugaises suivantes,
  traduites une a une ( `tools/translated_it.json` et
  `tools/translated_pt.json` ). 400 sens traduits ce lot ; restent
  en italien 2 217 verbes a vraie glose anglaise et 1 117 en
  portugais ( lots suivants ). Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 9 de traduction, italien + portugais ( version 1.5.10 )** :
  suite : 200 gloses italiennes et 200 portugaises suivantes,
  traduites une a une ( `tools/translated_it.json` et
  `tools/translated_pt.json` ). 400 sens traduits ce lot ; restent
  en italien 2 017 verbes a vraie glose anglaise et 917 en
  portugais ( lots suivants ). Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 10 de traduction, italien + portugais ( version 1.5.11 )** :
  suite : 200 gloses italiennes et 200 portugaises suivantes,
  traduites une a une ( `tools/translated_it.json` et
  `tools/translated_pt.json` ). 400 sens traduits ce lot ; restent
  en italien 1 817 verbes a vraie glose anglaise et 717 en
  portugais ( lots suivants ). Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 11 de traduction, italien + portugais ( version 1.5.12 )** :
  suite : 200 gloses italiennes et 200 portugaises suivantes,
  traduites une a une ( `tools/translated_it.json` et
  `tools/translated_pt.json` ). 400 sens traduits ce lot ; restent
  en italien 1 617 verbes a vraie glose anglaise et 517 en
  portugais ( lots suivants ). Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 12 de traduction, italien + portugais ( version 1.5.13 )** :
  suite : 200 gloses italiennes et 200 portugaises suivantes,
  traduites une a une ( `tools/translated_it.json` et
  `tools/translated_pt.json` ). 400 sens traduits ce lot ; restent
  en italien 1 417 verbes a vraie glose anglaise et 317 en
  portugais ( lots suivants ). Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 13 de traduction, italien + portugais ( version 1.5.14 )** :
  suite : 200 gloses italiennes et 200 portugaises suivantes,
  traduites une a une ( `tools/translated_it.json` et
  `tools/translated_pt.json` ). 400 sens traduits ce lot ; restent
  en italien 1 217 verbes a vraie glose anglaise et 117 en
  portugais ( lots suivants ). Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 14 de traduction, italien + portugais ( version 1.5.15 )** :
  suite : 200 gloses italiennes et les 27 portugaises restantes a
  glose unique courte, traduites une a une ( `tools/translated_it.json`
  et `tools/translated_pt.json` ). 227 sens traduits ce lot ; restent
  en italien 1 017 verbes a vraie glose anglaise et 90 en portugais
  ( multi-sens ou gloses longues, a traiter autrement ).
  Etiquette et source « angl. Wiktionary, trad. » ; total inchange :
  176 941 sens, 0 sans source.
- **Lot 15 de traduction, italien + portugais ( version 1.5.16 )** :
  suite : 200 gloses italiennes et les 90 portugais restants,
  traduits sens par sens pour les multi-sens ( 184 sens pt,
  gloses uniques ou multiples, traductions per-sens ;
  `tools/translated_it.json` et `tools/translated_pt.json` ).
  384 sens traduits ce lot ; le portugais est EPUISE :
  0 verbe a glose anglaise restant ; restent en italien 817
  verbes a vraie glose anglaise. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 16 de traduction, italien ( version 1.5.17 )** :
  suite : 200 gloses italiennes suivantes, uniques et
  d'au plus 95 caracteres ( `tools/translated_it.json` ).
  200 sens traduits ce lot ; le portugais reste EPUISE ;
  restent en italien 613 verbes ( 641 sens ) a vraie
  glose anglaise, puis 2 441 verbes polonais.
  Etiquette et source « angl. Wiktionary, trad. » ;
  total inchange : 176 941 sens, 0 sans source.
- **Lot 17 de traduction, italien ( version 1.5.18 )** :
  suite : 200 gloses italiennes suivantes, uniques et
  d'au plus 95 caracteres ( `tools/translated_it.json` ).
  200 sens traduits ce lot ; le portugais reste EPUISE ;
  restent en italien 413 verbes ( 441 sens ) a vraie
  glose anglaise, puis 2 441 verbes polonais.
  Etiquette et source « angl. Wiktionary, trad. » ;
  total inchange : 176 941 sens, 0 sans source.
- **Lot 18 de traduction, italien ( version 1.5.19 )** :
  suite : 200 gloses italiennes suivantes, uniques et
  d'au plus 95 caracteres ( `tools/translated_it.json` ).
  200 sens traduits ce lot ; le portugais reste EPUISE ;
  restent en italien 213 verbes ( 241 sens ) a vraie glose
  anglaise : les gloses uniques courtes s'epuisent,
  restent les multi-sens et gloses longues ; puis 2 441
  verbes polonais. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 19 de traduction, italien : EPUISEMENT ( version 1.5.20 )** :
  solde italien : 213 verbes restants ( 241 sens ), traduits
  sens par sens pour les multi-sens ( 14 verbes multi-sens,
  gloses uniques ou multiples ; `tools/translated_it.json` ).
  241 sens traduits ce lot ; L'ITALIEN EST EPUISE : 0 verbe a
  glose anglaise restant ; le portugais restait deja EPUISE ;
  restent 2 441 verbes polonais a glose anglaise.
  Etiquette et source « angl. Wiktionary, trad. » ;
  total inchange : 176 941 sens, 0 sans source.
- **Lot 1 de traduction, polonais ( version 1.5.21 )** :
  suite de l'italien et du portugais ( tous deux EPUISES ) :
  200 gloses polonaises, uniques et d'au plus
  95 caracteres, traduites en polonais ( nouveau
  `tools/translated_pl.json` ; le lot manuel couvre desormais
  le polonais dans `tools/translate_wikt.py` ). En rattrapage,
  4 gloses italiennes ressiduelles d'une autre source ont
  ete traduites le meme lot ( translated_it.json ).
  204 sens traduits ce lot ; restent 2 241 verbes polonais a
  glose anglaise. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 2 de traduction, polonais ( version 1.5.22 )** :
  suite : 200 gloses polonaises suivantes, uniques et
  d'au plus 95 caracteres ( `tools/translated_pl.json` ).
  200 sens traduits ce lot ; restent 2 041 verbes
  polonais a glose anglaise. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 3 de traduction, polonais ( version 1.5.23 )** :
  suite : 200 gloses polonaises suivantes, uniques et
  d'au plus 95 caracteres ( `tools/translated_pl.json` ).
  200 sens traduits ce lot ; restent 1 841 verbes
  polonais a glose anglaise. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 4 de traduction, polonais ( version 1.5.24 )** :
  suite : 200 gloses polonaises suivantes, uniques et
  d'au plus 95 caracteres ( `tools/translated_pl.json` ).
  200 sens traduits ce lot ; restent 1 641 verbes
  polonais a glose anglaise. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 5 de traduction, polonais ( version 1.5.25 )** :
  suite : 200 gloses polonaises suivantes, uniques et
  d'au plus 95 caracteres ( `tools/translated_pl.json` ).
  200 sens traduits ce lot ; restent 1 441 verbes
  polonais a glose anglaise. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 6 de traduction, polonais ( version 1.5.26 )** :
  suite : 200 gloses polonaises suivantes, uniques et
  d'au plus 95 caracteres ( `tools/translated_pl.json` ).
  200 sens traduits ce lot ; restent 1 241 verbes
  polonais a glose anglaise. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 7 de traduction, polonais ( version 1.5.27 )** :
  suite : 200 gloses polonaises suivantes, uniques et
  d'au plus 95 caracteres ( `tools/translated_pl.json` ).
  200 sens traduits ce lot ; restent 1 041 verbes
  polonais a glose anglaise. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 8 de traduction, polonais ( version 1.5.28 )** :
  suite : 200 gloses polonaises suivantes, uniques et
  d'au plus 95 caracteres ( `tools/translated_pl.json` ).
  200 sens traduits ce lot ; restent 841 verbes
  polonais a glose anglaise. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 9 de traduction, polonais ( version 1.5.29 )** :
  suite : 200 gloses polonaises suivantes, uniques et
  d'au plus 95 caracteres ( `tools/translated_pl.json` ).
  200 sens traduits ce lot ; restent 641 verbes
  polonais a glose anglaise. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 10 de traduction, polonais ( version 1.5.30 )** :
  suite : 200 gloses polonaises suivantes, uniques et
  d'au plus 95 caracteres ( `tools/translated_pl.json` ).
  200 sens traduits ce lot ; restent 441 verbes
  polonais a glose anglaise. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 11 de traduction, polonais ( version 1.5.31 )** :
  suite : 300 gloses polonaises suivantes, uniques et
  d'au plus 95 caracteres pour la plupart ( `tools/translated_pl.json` ).
  300 sens traduits ce lot ; restent 141 verbes
  polonais a glose anglaise. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 12 de traduction, polonais ( version 1.5.32 )** :
  suite et fin : 141 dernieres gloses polonaises suivantes ( plus de
  95 caracteres ; `tools/translated_pl.json` ). 141 sens traduits ce
  lot ; polonais EPUISE. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 13 de traduction, français + extension du traducteur ( version 1.5.33 )** :
  le traducteur `tools/translate_wikt.py` couvre desormais aussi le
  tcheque et le roumain, et traite les gloses anglaises restees sans
  etiquette ( fr, es ). 300 gloses françaises traduites à la main
  ( `tools/translated_fr.json`, nouveau ) plus 1 187 renvois
  automatiques ( fr 81, es 438, cs 29, ro 639 ). 1 487 sens traduits
  ce lot ; restent 1 052 gloses françaises, 3 222 espagnoles,
  2 183 tcheques, 894 roumaines. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 14 de traduction, français ( version 1.5.34 )** :
  suite : 300 gloses françaises suivantes ( `tools/translated_fr.json`,
  600 entrees cumulees ). 300 sens traduits ce lot ; restent 752
  gloses françaises, 3 222 espagnoles, 2 183 tcheques,
  894 roumaines. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 15 de traduction, français ( version 1.5.35 )** :
  suite : 300 gloses françaises suivantes ( `tools/translated_fr.json`,
  900 entrees cumulees ). 300 sens traduits ce lot ; restent 452
  gloses françaises, 3 222 espagnoles, 2 183 tcheques,
  894 roumaines. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 16 de traduction, français ( version 1.5.36 )** :
  suite et fin : 452 gloses françaises restantes ( `tools/translated_fr.json`,
  1 352 entrees cumulees ). 452 sens traduits ce lot ; français EPUISE ;
  restent 3 222 gloses espagnoles, 2 183 tcheques,
  894 roumaines. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 17 de traduction, espagnol ( version 1.5.37 )** :
  premiere tranche espagnole : 300 gloses espagnoles
  ( `tools/translated_es.json`, 300 entrees ). 300 sens traduits
  ce lot ; restent 2 922 gloses espagnoles, 2 183 tcheques,
  894 roumaines. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 18 de traduction, espagnol ( version 1.5.38 )** :
  suite : 300 gloses espagnoles suivantes ( `tools/translated_es.json`,
  600 entrees cumulees ). 300 sens traduits ce lot ; restent 2 622
  gloses espagnoles, 2 183 tcheques, 894 roumaines. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 19 de traduction, espagnol ( version 1.5.39 )** :
  suite : 300 gloses espagnoles suivantes ( `tools/translated_es.json`,
  900 entrees cumulees ). 300 sens traduits ce lot ; restent 2 322
  gloses espagnoles, 2 183 tcheques, 894 roumaines. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 20 de traduction, espagnol ( version 1.5.40 )** :
  suite : 300 gloses espagnoles suivantes ( `tools/translated_es.json`,
  1 200 entrees cumulees ). 300 sens traduits ce lot ; restent 2 022
  gloses espagnoles, 2 183 tcheques, 894 roumaines. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 21 de traduction, espagnol ( version 1.5.41 )** :
  suite : 300 gloses espagnoles suivantes ( `tools/translated_es.json`,
  1 500 entrees cumulees ). 300 sens traduits ce lot ; restent 1 722
  gloses espagnoles, 2 183 tcheques, 894 roumaines. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 22 de traduction, espagnol ( version 1.5.42 )** :
  suite : 300 gloses espagnoles suivantes ( `tools/translated_es.json`,
  1 800 entrees cumulees ). 300 sens traduits ce lot ; restent 1 422
  gloses espagnoles, 2 183 tcheques, 894 roumaines. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 23 de traduction, espagnol ( version 1.5.43 )** :
  suite : 500 gloses espagnoles suivantes ( `tools/translated_es.json`,
  2 300 entrees cumulees ). 500 sens traduits ce lot ; restent 922
  gloses espagnoles, 2 183 tcheques, 894 roumaines. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 24 de traduction, espagnol ( version 1.5.44 )** :
  suite : 500 gloses espagnoles suivantes ( `tools/translated_es.json`,
  2 800 entrees cumulees ). 500 sens traduits ce lot ; restent 422
  gloses espagnoles, 2 183 tcheques, 894 roumaines. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 25 de traduction, espagnol ( version 1.5.45 )** :
  suite : 422 gloses espagnoles suivantes ( `tools/translated_es.json`,
  3 222 entrees cumulees ). 422 sens traduits ce lot ; espagnol EPUISE.
  Restent 2 183 gloses tcheques, 894 roumaines. Etiquette et source
  « angl. Wiktionary, trad. » ; total inchange : 176 941 sens,
  0 sans source.
- **Lot 26 de traduction, tcheque ( version 1.5.46 )** :
  suite : 500 gloses tcheques suivantes ( `tools/translated_cs.json`,
  500 entrees cumulees ). 500 sens traduits ce lot ; restent
  1 683 gloses tcheques, 894 roumaines. Espagnol EPUISE. Etiquette
  et source « angl. Wiktionary, trad. » ; total inchange :
  176 941 sens, 0 sans source.
- **Lot 27 de traduction, tcheque ( version 1.5.47 )** :
  suite : 500 gloses tcheques suivantes ( `tools/translated_cs.json`,
  1 000 entrees cumulees ). 500 sens traduits ce lot ; restent
  1 183 gloses tcheques, 894 roumaines. Etiquette
  et source « angl. Wiktionary, trad. » ; total inchange :
  176 941 sens, 0 sans source.
- **Lot 28 de traduction, tcheque ( version 1.5.48 )** :
  suite : 500 gloses tcheques suivantes ( `tools/translated_cs.json`,
  1 500 entrees cumulees ). 500 sens traduits ce lot ; restent
  683 gloses tcheques, 894 roumaines. Etiquette
  et source « angl. Wiktionary, trad. » ; total inchange :
  176 941 sens, 0 sans source.
- **Lot 29 de traduction, tcheque ( version 1.5.49 )** :
  suite : 500 gloses tcheques suivantes ( `tools/translated_cs.json`,
  2 000 entrees cumulees ). 500 sens traduits ce lot ; restent
  183 gloses tcheques, 894 roumaines. Etiquette
  et source « angl. Wiktionary, trad. » ; total inchange :
  176 941 sens, 0 sans source.
- **Lot 30 de traduction, tcheque ( version 1.5.50 )** :
  clôture : 183 gloses tcheques suivantes ( `tools/translated_cs.json`,
  2 183 entrees cumulees ). 183 sens traduits ce lot ;
  TCHEQUE EPUISE. Restent 894 gloses roumaines ( derniere langue ).
  Etiquette et source « angl. Wiktionary, trad. » ; total inchange :
  176 941 sens, 0 sans source.
- **Lot 31 de traduction, roumain ( version 1.5.51 )** :
  ouverture du roumain : 500 gloses roumaines suivantes
  ( `tools/translated_ro.json`, 500 entrees cumulees ). 500 sens traduits
  ce lot ; restent 394 gloses roumaines ( derniere langue ).
  Etiquette et source « angl. Wiktionary, trad. » ; total inchange :
  176 941 sens, 0 sans source.
- **Lot 32 de traduction, roumain ( version 1.5.52 )** :
  clôture : 394 gloses roumaines suivantes ( `tools/translated_ro.json`,
  894 entrees cumulees ). 394 sens traduits ce lot ;
  ROUMAIN EPUISE. TOUTES LES LANGUES SONT EPUISEES.
  Etiquette et source « angl. Wiktionary, trad. » ; total inchange :
  176 941 sens, 0 sans source.
- **Lot 33 de nettoyage, OCR residuel et templates ( version 1.5.53 )** :
  68 gloses retouchees ( residus OCR : Sanders 1876, Petrocchi 1887,
  Slownik warszawski 1900, ligatures du glossaire angl. Wiktionary ) et
  593 gloses italiennes normalisees ( templates wiki casses
  « {Term|...}} » convertis en etiquettes textuelles ;
  cf. tools/clean_ocr2.py ). Plus aucun residu detecte ;
  total inchange : 176 941 sens, 0 sans source.
- **Lot 108, l outil OCR du Dictionarul Academiei parle aux bases
  par langue ( outil seul )** : le lot 107 ayant supprime
  workshop.db, tools/ocr_da.py lit les verbes dans
  assets/db/conjugation_ro.db ( chaque langue a sa base ) et
  "apply" grave dans la meme base : table definitions
  ( pos, rank, verb, tag, text, source_id ) ET chaine payload
  defs lue par l app ( format verbe/\x01 etiquette/\x04 texte,
  sens suivants en \x03, entrees separees par \x02, cf.
  conjugation_fr.db ), vsrc completee si besoin ; idempotent
  ( un second --ecrire n ajoute rien ), tour a blanc sans
  --ecrire. Les autres phases sont inchangees : index ( match
  5 848 / 6 640 verbes, 1 962 entrees verbales DA, 1 723 pages
  uniques ), ocr en // ( un fil par Tesseract via
  OMP_THREAD_LIMIT, ThreadPool THREADS_OCR defaut = coeurs
  plafonne a 12 pour 16 Go, tranches "ocr 0 k/n" pour
  plusieurs scripts simultanes ), extract ( 1-3 sens par verbe,
  coquilles conservees -> tools/da_verbes.json ; localisation
  par score, repli flou pour les vedettes defigurees par l OCR,
  renvois "v. batatori" et series de gloses numerotees
  acceptees, causes d echec dans da_echecs.json ), retry ( re-
  OCR des seules pages des echecs apres remplacement du modele
  ron par tessdata_best, puis extract ). RESULTAT FINAL :
  1 850 / 1 962 verbes extraits ( 94 %, dont 228 par secours
  PSM 4 ; progression : 617 -> 1 593 -> 1 714 -> 1 835 ->
  1 850 ), 112 echecs structurels ( articles absents des pages
  de l index CLRE ou OCR illisible ), graves par "apply
  --ecrire" dans conjugation_ro.db comme source historique
  "Dictionarul Academiei (1913-1949)" ( id 22, declaree dans
  assets/db/sources.json, ligne du tableau Informations de
  l app, pool historique du tirage au hasard ro ; le renommage
  des premieres gravures est fait par tools/da_rename.py ).
  Validation bac a sable : index sur la vraie base, apply teste
  sur copie ( aboli 1 sens, aborda 2 sens, source ajoutee
  apres ro. Wiktionary dans defs et dans definitions ),
  reprise a l identique.
- **Lot 172, les pays de l Union passent a Natural Earth a trois
  echelles** : les cinq numerisations de raw.json ( membres,
  autres, hors-ue 2 et 3 ) ne se superposaient jamais et leurs
  bordures en zigzag changeaient de trace au gre du dernier layer
  peint ; elles laissent la place aux contours admin_0_countries
  de Natural Earth coupes a la fenetre de la carte ( lon -12..42,
  lat 33..68 ), graves par tools/maps/union_countries_ne.py
  depuis le b64 construit par tools/maps/union_borders_ne_prepare.py
  ( le fichier ne vit pas dans le depot, la gravure le
  telecharge une premiere fois ) : six couches membres-110m/50m/10m
  et autres-110m/50m/10m dont le peintre suit la barre, plus de
  800 km le grossier, moins de 300 le fin, le clic lit la couche
  fine, les groupes membres et etats de la legende pilotent les
  trois echelles d un coup.
- **Lot 171, le panneau lateral passe en gabarits** : l apparence
  d une categorie du panneau et de ses boutons quitte main.dart
  pour core/side_panel.dart. SideGroupTemplate accepte un titre
  facultatif ( masque pour la categorie Accueil ) et trois
  dispositions : un bouton centre par rangee dont la zone
  d appui epouse le bouton au lieu de traverser le panneau ( le
  logo seul ), deux boutons par rangee ou le bouton seul garde la
  colonne de gauche ( le Chinois HSK s aligne sur la Roumaine,
  les outils lisent Compres. de PDF puis Organiseur, QR code
  seul en dessous ), trois boutons par rangee. Chaque icone vit
  dans la meme boite de trente pixels, peinte ou materielle,
  les titres d une rangee se lisent au meme niveau. Le titre
  d un bouton lit sur deux lignes equilibrees a la maniere de
  text-wrap: balance, aucun mot ne se coupe sur deux lignes, la
  boite du titre garde sa hauteur et aligne ses lignes en haut,
  et un titre coupe finit sur un point, jamais sur les points de
  suspension de la plateforme. La categorie Reglages revient en
  bas du panneau avec les boutons Parametres, Infos et Licences,
  elle reste impossible a masquer.
- **Lot 170, les gares du monde en carres lisibles et desservies** :
  meme sous la barre des cent kilometres le contour d une gare
  couvre moins d un pixel d ecran, la carte semait des points sans
  forme le long des lignes rapides. geo_maps dessine chaque gare
  en carre de cinq pixels d ecran tant que son vrai contour reste
  plus petit que sept, le contour reprend la main a l approche du
  batiment, la forme d une gare se lit a chaque echelle et la
  carte du monde garde ses lignes seules au-dela de la barre. La
  gravure ne garde aussi que les gares desservies : la geometrie
  ne le dit pas, le Shinkansen passe sous Atami sans s y arreter
  et les corridors japonais portent leurs gares classiques cote a
  cote, seuls les services savent ou les trains s arretent. Le
  gel passe en LG3 : les relations route=train qui roulent sur
  les voies grande vitesse figent leurs points d arret ( role
  stop, platform, station ou halt ), une gare est desservie quand
  son batiment porte un role d arret ou qu un point d arret vit
  dans son anneau ou a moins de deux cent cinquante metres, le
  champ desservie voyage avec chaque bordure du gel. Et les gares
  sans batiment dans OpenStreetMap ( le Maroc, l Arabie saoudite,
  la Chine ) vivent en noeuds railway=station : leur gravure
  dessine un carre de quarante metres quand un service s y
  arrete, la vraie bordure reste le privilege des batiments.
- **Lot 169, la France sur la carte de l'Europe et routes voisines
  epurees** : la carte de l'Union emprunte la geometrie de la
  metropole a la carte de France de la base embarquee, le contour
  vert, les regions, les departements, les communes, les fleuves et
  les reseaux routiers dessinent sur le polygone grossier des
  membres ( clef fr-* dans geo_maps.dart, la geometrie se grave une
  seule fois ), les communes attendent le zoom comme sur la carte de
  France et les routes empruntees attendent la barre des 200 km ;
  les chaines corrompues des routes des voisins tombent a la gravure
  ( au-dela de 25 km par segment, l'artefact du cordeau Luxembourg
  Jura ), le runbook tools/rebuild_geo_db.ps1 suit son cours.
- **Lot 168, les gares du monde attendent la barre** : a l echelle de
  la planete un anneau de gare couvre moins d un pixel, la carte
  saupoudrait une fine poussiere violette le long des lignes rapides.
  geo_maps garde les anneaux lgv-gares sous la barre des cent
  kilometres, remplissage et trait ensemble : les bordures paraissent
  a l approche du pays et de la gare, la ligne coloree reste seule
  au reste du monde, une gare sans batiment garde sa ligne comme
  Lorraine TGV sur le site.
- **Lot 167, bordures coherentes des cartes** : les regions, le contour
  national, les fleuves et les communes ne se superposaient pas aux
  departements car regions ( FR_REGION_BORDERS_STR ) et contour
  ( FR_OUTER_STR ) etaient des numerisations independantes du maillage.
  build_db.py les remplace par une dissolution du maillage lui-meme :
  dissolution_anneaux annule les aretes jumeles ( les frontieres
  interieures partagees par deux departements ) et coud les aretes
  restantes en anneaux, par groupe de region puis pour le contour
  national ; les 13 regions ( 68 anneaux ) et le contour ( 51 anneaux,
  iles comprises ) heritent ainsi exactement les sommets du maillage,
  plus aucun decalage au pixel. collage_bords colle a 220 m pres les
  sommets des fleuves et des communes qui longent une limite de
  departement : un fleuve qui trace une frontiere la trace desormais
  exactement, une ville posee sur une bordure n'en deborde plus ; les
  communes cotieres plus fines que le maillage restent integres ( 377
  communes debordent du cote grossier, sans amputation ). Le runbook
  tools/rebuild_geo_db.ps1 verifie les comptages ( regions, contour,
  departements ) apres la gravure.
- Lot 166 : panneau lateral, pilules du site web et ascenseur gabarit.
  La categorie Accueil ne montre plus son en-tete : le bouton maison
  devient le logo de l'application sans titre, et Parametres,
  Informations et Licences s'alignent sur une meme ligne sous le
  logo ; la categorie Reglages, vide desormais, quitte le panneau
  et reste verrouillee en derniere place de l'ordre ( Accueil
  verrouillee en premiere, plus de poignee de tri pour les deux ).
  Sous Conjugaison, dans l'ordre des categories, les neuf langues
  s'affichent decalees d'une tabulation, chacune avec son
  interrupteur : une langue desactivee quitte le panneau ( cle
  langues-conj-cachees ). Les boutons en forme d'oeil et les
  interrupteurs standard sont remplaces par la pilule du site web
  ( lib/core/pill.dart, .pill de styles.css : piste 54x30, bouton
  blanc 22 px, vert degrade a l'etat actif ), et l'ascenseur des
  cartes vit dans un gabarit ( lib/core/scroll_area.dart ) qui le
  tient a 16 px de la bordure droite et etire le contenu sur toute
  la largeur de la carte : les raccourcis se centrent enfin.
- Lot 163 : les licences quittent le bouton de la barre de titre pour une carte
  Licences du panneau lateral, a droite d'Informations ; la table des sources
  s'affiche dans le bloc principal de la fenetre ( LicencesScreen, plus de
  boite flottante, plus d'AppScope ) et gagne les bibliotheques Dart
  ( pdf, printing/pdfium, image, pdfrx, share_plus, flutter_tts, sqlite3 ) ;
  clés licences et app-licences dans les 8 langues.
- **Lot 165, memoire de la carte du monde** : les tuiles chaudes de la couche
  frontieres mouraient avec leur vue mais restaient dans le LRU : la cle de
  geometrie embarque le centre recentre, la projection et la taille de la
  fenetre, chaque panoramique reconstruisait les tuiles visibles sous une
  nouvelle cle et les centaines d'entrees mortes ne partaient qu'en poussant
  le plafond de 600 : quelques secondes de navigation empilaient des centaines
  de megaoctets de Paths natifs ( la carte du monde prenait ~800 Mo de RAM ).
  Deux garde-fous dans tile_store.dart : le changement de cle vide le cache (
  _switchKey, les tuiles d'une vue perimee ne servent jamais la vue courante :
  le recentrage Equal Earth decale chaque sommet d'un montant dependant de la
  latitude, aucune matrice de canvas ne reutilise une tuile d'un autre centre )
  et le budget kTilePointBudget ( 1,2 M de sommets stockes, _TileGeom pese ses
  sommets, l'eviction suit la densite des tuiles au lieu du seul compte
  d'entrees ). Deux tests dans tiles_test ( purge a la clef perimee, budget ),
  aucune regenerance de base : tiles.db et geo.db restent inchangees.
- Lot 164 : badges des dictionnaires sous le titre du verbe ( un badge par
  dictionnaire qui possede le verbe, ordre chronologique, Wiktionary en
  dernier, kott.db pour le tcheque ) et note d'usage en infobulle sur le
  titre de chaque temps, dans la langue de la conjugaison, avec un exemple
  du domaine public ( tense_notes.dart, les 99 mode-temps des 8 langues ).
- **Lot 164, badges de dictionnaires et notes des temps** : le
  badge du Kott devient un module partage ( dictionary_badges.dart ),
  une pastille par dictionnaire qui tient le verbe, dans toutes les
  langues de conjugaison. L infobulle dit que le verbe est present
  dans le dictionnaire ( cle badge-present, {dico} remplace par le
  nom : Littré 1872, Kott 1878-1893 sous son titre
  tcheco-allemand, Academie 1932-1935... ), les pastilles suivent
  l ordre chronologique de parution et le Wiktionary ferme la
  ligne ; la phrase de source et chaque badge portent la hauteur
  kBadgeLineHeight, leurs centres verticaux coincident enfin.
  Le titre de chaque temps porte une infobulle ( tense_notes.dart )
  : le contexte d emploi dans la langue de conjugation, avec un
  exemple de la litterature du domaine public quand un sur existe
  ( Descartes, Corneille, Cervantes, Dante, Manzoni, Heine,
  Camoes, Mickiewicz... ). Deux tests : tense_notes_test ( chaque
  temps rendu par les moteurs porte sa note ) et
  dictionary_badges_test ( ordre chronologique, Wiktionary en
  dernier, un dictionnaire une seule fois ).
- **Lot 162, plein écran des blocs et grand organiseur PDF** :
  GlassCard gagne deux arguments : 'full' étire le bloc sur toute
  la zone que l'outil lui donne ( le panneau latéral et la barre
  de titre restent en dehors ), et 'animate' règle l'animation des
  changements de taille ( 250 ms, ease in out, Aligné en haut ) ;
  null ( défaut ) garde l'animation et la coupe dès que le système
  demande des animations réduites ( maybeDisableAnimationsOf, le
  commutateur Effets d'animation de Windows ), false garde les
  changements instantanés, true force l'animation ( pour les
  tests ). L'organiseur de pages passe en full : le bloc occupe
  presque toute la fenêtre. La grille zoom : Ctrl + molette ( le
  clavier matériel répond car les événements de pointeur ne portent
  pas de modificateur ) et pincement à deux doigts via un Listener
  brut qui ne vole pas le glisser-déposer des tuiles ( pas de
  reconnaissance de geste dans l'arène ), l'étalon des tuiles se
  cale entre 110 et 420 px. Le double-clic ( ou double-tap ) ouvre
  une page sur tout le bloc : balayage PageView d'une page à
  l'autre, InteractiveViewer pour pincer-zoomer dans la page, Échap
  ou le bouton de la grille en haut à droite pour revenir, pastille
  de verre ( glassFillStrong ) avec le numéro de page et le
  pivoter. Deux boutons d'export PDF : « Enregistrer les pages
  d'origine » ( les vecteurs restent, comme le lot 161 ) et
  « Enregistrer avec compression » ( chaque page rendue au DPI puis
  JPEG de la qualité, assemblées par le package pdf, le texte
  devient une image, le fichier rétrécit ) : l'option DPI/qualité
  s'applique au PDF compressé et aux JPEG, une micro-note le dit
  sous les curseurs. Tactile : cibles de 40 px pour pivoter et
  supprimer, double-tap, pincement, balayage, bouton retour.
  Glossaire : pdf-pages-aide réécrite + 5 clés ( origine,
  compression, retour, zoom, reglages-note ) dans les 8 ARB,
  l10n.dart régénéré. Version 1.7.14+162.
- **Lot 161, organiseur de pages PDF** : nouvelle carte
  'pdf-pages' de la catégorie Outils ( entre le compresseur et le QR
  code, lib/features/tools/pdf_pages.dart + pdf_pages_model.dart ),
  le compresseur du lot 72 reste intact. Le document s'ouvre par
  pdfium ( package pdfrx 3.2, licence MIT, aucune dépendance de
  production au-dessus de MIT ou Apache ), la grille de vignettes
  vivantes réordonne par glisser-déposer ( package reorderable_grid
  1.0.13, MIT ), un tap sélectionne, les petits boutons pivotent (
  90 degrés cumulés ) et suppriment. L'export PDF reconstruit un
  vrai document pdfium à partir des pages conservées, chaque page
  enveloppée dans sa rotation : les vecteurs et le texte ne
  rastérisent jamais. L'export JPEG demande un dossier, rend chaque
  page conservée au DPI choisi ( 72/96/150/220 ) puis encode en
  JPEG ( package image ) avec des noms numérotés et incrémentés
  ( document-001.jpg, document-002.jpg... ), la série saute par-
  dessus les fichiers existants du dossier. La sélection commande
  l'export quand elle existe, toutes les pages affichées sinon.
  Le modèle pur ( ordre, sélection, numérotation, BGRA vers JPEG )
  vit sans import de plugin, test/pdf_pages_test.dart le couvre
  ( 7 tests, 104 au total ) ; pdfrxFlutterInitialize s'appelle avant
  le premier PdfDocument.openFile. ATTENTION Windows : pdfrx
  construit par liens symboliques, le mode Développeur de Windows
  doit être activé avant flutter run -d windows ( sinon erreur du
  build ), la CI ubuntu n'est pas concernée. Après git pull :
  flutter pub get, flutter analyze, flutter test, puis vérif
  visuelle ( ouvrir un PDF, réordonner deux pages, en pivoter une,
  en supprimer une, exporter en PDF puis en JPEG et vérifier la
  numérotation ).
- **Lot 159, flou automatique des blocs** : l'app surveille ses
  propres frames ( le FrameTiming de dart:ui remonte à chaque
  image rendue ) au lieu de deviner la machine : une fenêtre
  glissante de 240 frames garde la moyenne, trois évaluations
  lentes de suite ( moyenne au-dessus de 24 ms ) déclarent la
  machine lente et retirent le flou translucide des blocs pour
  toute la session ( un flou qui reviendrait asphyxierait les
  frames à nouveau, l'hystérésis sert l'utilisateur ), la
  carte garde son fond translucide seul. Les réglages portent
  le choix Automatique / Activé / Désactivé ( préférence « flou »,
  automatique par défaut ) et affichent le frame time moyen en
  direct avec son fps. Le verdict se relance au prochain
  démarrage de l'app.
- **Lot 158, phase lunaire dans la météo** : huit icônes de lune
  rejoignent assets/icon/meteo/ ( nouvelle lune, croissants,
  quartiers, gibbeuses, pleine lune, mêmes relief et halo que les
  28 WMO du 155, face sombre en gris nuit ), un bouton lune dans la
  rangée des unités ajoute ou retire un bloc de phase lunaire (
  pleine lune affichée quand le bloc siège, nouvelle lune sans lui
  ) ; la phase répond toute la Terre à la fois, cycle synodique de
  29,53 jours depuis la nouvelle lune du 6 janvier 2000, huit pas
  d icône, part éclairée au cosinus, icônes dessinées de la
  convention nord ( l hémisphère sud voit la lune inversée mais la
  phase reste la même ), le vœu persiste en préférence meteo-lune,
  clés du glossaire dans les quatre langues complètes, version
  1.7.10+158.
- **Lot 157, raccourcis à leur place** : les mini blocs de tuiles se
  centrent dans le grand bloc et l'ascenseur colle à la bordure
  droite ( le GlassCard laisse son padding à l'écran ), un
  raccourci ajouté sans titre emprunte le titre du site final
  ( après les redirections, l'hôte sans www. en secours, les pages
  d'erreur ne répondent pas ), chaque tuile peut renoncer à son
  favicon pour son initiale ( les sites murés servent des
  placeholders, la case « Sans favicon » de l'édition ), et le mode
  privé du navigateur par défaut se lance vraiment : le drapeau
  Edge se corrige ( --inprivate, --in-private était ignoré ) et le
  navigateur par défaut se résout avant l'ouverture ( registre
  UserChoice de Windows, xdg-settings de Linux ).
- **Lot 156, fleuves et LGV du monde ouverts** : sur la carte du
  monde, presque chaque fleuve et chaque ligne à grande vitesse
  traînait une ligne droite en pleine mer ou en pleine terre : le
  peintre refermait chaque tracé comme un anneau ( le segment du
  dernier point revenait au premier ), une corde droite allait de
  l embouchure à la source de chaque fleuve et de Shanghai à
  Pékin pour la LGV. Les couches ouvertes ( closes: false, soit
  fleuves et lgv ) passent maintenant par le traceur des contours
  de tuiles, qui dessine une polyligne ouverte du monde sans la
  fermer et coupe à cheval sur le méridien de couture ; les
  frontières ( anneaux vrais ) gardent leur boucle. Les LGV du
  monde entier deviennent aussi précises que celles de la France :
  les corridors dessinés à la main du lot 153 laissent place aux
  vrais tracés d OpenStreetMap ( ODbL, gelés dans
  tools/maps/world-lgv.b64 par tools/maps/world_lgv.py ) : chaque
  tronçon highspeed=yes ou maxspeed >= 250 ( 240 pour l Acela,
  étiquetée en miles ), Chine, Japon, Corée, Taïwan, Turquie,
  Arabie, Maroc, Ouzbékistan, Indonésie, États-Unis, Royaume-Uni,
  Russie et Inde, simplifié à 0,01 degré ; le maglev de Shanghai
  ( seul maglev en service commercial au monde, le Chuo
  Shinkansen japonais reste un chantier ) rejoint le tracé par
  railway=monorail ; les gares à moins de deux kilomètres des
  lignes vivent dans places ( monde/lgv-stations ), le nom
  anglais quand il existe, les noms des lignes dans l info des
  bulles, aucune étiquette peinte comme les stations de France.
  RUNBOOK : python tools\maps\world_lgv.py --telecharger ( une
  fois, sur la machine connectée ) puis --ecrire, committer
  assets\db\geo.db, assets\db\versions.json et
  tools\maps\world-lgv.b64 ; sans lui la carte garde les tracés
  du lot 153, seul le correctif du peintre est actif au git pull.
- **Lot 155, icônes météo en SVG** : les émojis du ciel cèdent la place à
  29 icônes vectorielles dans assets/icon/meteo/, une par temps nommée
  wmo-<code>-<temps>.svg ( 28 codes WMO + la lune des nuits claires ),
  relief par dégradés et halo blanc pour les fonds clairs et foncés ;
  weather.dart affiche des SvgPicture.asset ( 18 px par jour, 30 px au
  bloc ) et sa table WMO devient code -> libellé, les codes 56, 57, 66
  et 67 ( verglas ) entrent à la table et au glossaire des quatre
  langues complètes, un code inattendu retombe sur l'icône de sa
  famille, version 1.7.7+155.
- **Lot 154, raccourcis centrés, triés et roulants** : les tuiles
  centrent leur icône et leur titre ( la colonne du badge collait à
  gauche quand le titre courait plus court que la tuile, le Stack
  du badge centre maintenant sa colonne ), et le titre qui déborde
  à peine rétrécit au lieu de pousser des points de suspension plus
  larges que les lettres qu'ils mangent ( nouveau module partagé
  lib/core/fit_text.dart, mesuré au TextPainter : le texte entier
  s'il tient, réduit à 86 % au minimum s'il déborde d'un poil,
  sinon l'ellipse au vrai caractère en coupant le moins de lettres ).
  La suppression d'une tuile recharge la favicon de la tuile qui
  prend sa place ( l'état du badge gardait l'icône de l'ancien
  site ). Les favicons traversent maintenant les redirections (
  leboncoin.com atterrit sur leboncoin.fr et son favicon répond ),
  lisent les pages d'erreur et les murs anti-bots qui portent leurs
  <link rel=icon> ( le 404 de boulanger pointe son paquet
  statique, le 403 de darty déclare son logo en data: ), essaient
  le domaine nu quand le www. refuse l'application (
  www.cdiscount.com répond 403, cdiscount.com répond l'icône ).
  L'en-tête gagne une liste Trier ( date d'ajout, ordre
  alphabétique ; l'alphabet ne trie que la vue, l'ordre sur le
  disque reste celui des ajouts, Déplacer s'efface le temps du
  tri alphabétique ) et une liste Affichage ( grille, liste : la
  liste épèle le domaine sous le nom ), les deux choix persistent
  entre les lancements. La zone des tuiles défile derrière un
  ascenseur qui ne se réveille que lorsque le contenu dépasse la
  carte. Clés l10n trier, trier-date, trier-alpha, affichage,
  affichage-grille, affichage-liste dans les huit ARB.
- **Lot 153, cartes corrigées et règles du monde** : la France garde sa
  métropole et la Corse vertes quand tout est décoché ( le contour du
  pays quitte le groupe des départements, la teinte voyage avec lui,
  les départements gardent leur seul trait ), les frontières des
  régions cessent de fermer leurs segments ouverts ( les accords
  droitaient des lignes à travers les régions ) et l anneau de la
  Corse rejoint la couche ( 27 frontières ). La route fantôme de
  Lausanne à Luxembourg qui traversait la France part de la carte
  d Europe. Sur la carte du monde, les boutons Fleuves et Lignes à
  grande vitesse répondent enfin ( seules les couches allumées
  atteignent le peintre, les continents restent quand Frontières
  dort ), les deux couches vivent maintenant dans la base : fleuves
  et grands fleuves de l Union repris en lon/lat, fleuves du monde
  entier tirés de Natural Earth 10m ( rangs 1 à 6, simplifiés à 0,01
  degré, l Union couvre déjà l Europe ), LGV de France et de l Union
  plus les grandes lignes hors d Europe tracées à la main (
  Shinkansen, lignes chinoises, KTX, THSR, Haramain, Al Boraq, Whoosh,
  Afrosiyob, Acela, Turquie ). Les règles s épinglent aux bords de la
  fenêtre et survivent au zoom ( elles vivaient dans le rectangle du
  globe et sortaient du cadre ), leurs graduations se posent sur le
  vrai méridien en Equal Earth ( le point du ruban lit la longitude
  du croisement, plus celle de l équateur ) et le survol d un ruban
  lit la coordonnée du point. Après git pull : python
  tools\maps\world_overlays.py puis commiter assets\db\geo.db et
  assets\db\versions.json ( sans le runbook les boutons restent
  muets sur la carte du monde, le reste est actif ). Version
  1.7.5+153, 67/67 tests.
- **Lot 152, transports, signets et mots de passe** : les transports en
  commun des cartes n apparaissent plus sous 15 km de barre ( 10 km
  avant, kTransportScaleKm, les LGV restent à toute échelle ), la carte
  d Europe reçoit son bouton Métro qui emprunte les lignes et les
  stations de la carte de France ( familles m* du seul bouton, mêmes
  critères d échelle ), la carte du monde va à la ligne avant Villes et
  gagne les boutons Fleuves et Lignes à grande vitesse ( géométrie
  empruntée des couches de l Union, projection Equal Earth ), les
  horloges des villes marquées se centrent dans la fenêtre ( le Center
  reprend toute la largeur ). Les signets importent les favoris des
  navigateurs ( Bookmarks JSON de Chrome et Edge, moz_bookmarks de
  Firefox, plus l historique ), les favicons passent la porte des
  murs anti-robots ( User-Agent de navigateur, repli sur favicon.ico
  direct quand la page ne répond pas : leboncoin, boulanger, chrono24,
  chat.mistral.ai ), un bouton Supprimer ouvre le mode effacement (
  cercle et croix transparents sur les tuiles, un clic par tuile,
  chaque suppression s écrit à la seconde, le bouton lit Suppression
  terminée et referme le mode ). La météo retire le cercle autour des
  icônes et le survol d une icône dit le temps prévu ( brouillard,
  ciel dégagé, bruine... ). Le générateur de mots de passe garde les
  20 derniers tirages des 7 derniers jours, stockés chiffrés par la
  plateforme ( flutter_secure_storage, DPAPI du compte Windows ),
  effacés d un clic. Version 1.7.4+152, 65/65 tests.
- **Lot 151, plein écran et accessibilité** : le bouton Plein écran des cartes
  poussait sa page avec le contexte du State, posé au-dessus du MaterialApp
  où aucun Navigator ne vit ( l exception Navigator operation requested ) :
  un Builder lui donne le contexte de la page, sous le Navigator.
  Accessibilité : le canvas des cartes dit son nom aux lecteurs d écran
  ( Semantics, app-france/app-union/app-monde ), le slider du soleil de la
  carte du monde s appelle Heure ( clé du glossaire dans les quatre langues
  complètes, ARB suivis, les autres retombent sur le français ), les sliders
  Qualité du PDF et Longueur du mot de passe portent leur nom, les trois
  boutons muets de la météo reçoivent leurs tooltips ( chercher une ville,
  supprimer ), les pastilles de la palette du QR annoncent leurs couleurs,
  l aperçu du QR dit ce qu il est, le logo de l accueil porte le nom
  Lestang Outils, la favicon d une tuile se tait ( le nom parle dessous )
  et la barre de lettres du HSK sort de l arbre sémantique ( la liste reste
  la route accessible ). Version 1.7.3+151, 61/61 tests.
- **Lot 150, cartes et ateliers** : la légende des cartes de France et
  d Europe se réorganise, Régions et Départements séparés en deux
  boutons, retours à la ligne après Fleuves ( transports ) et après
  Routes départementales ; Eaux territoriales devient Zone économique
  exclusive, Autres devient Autres États ( carte d Europe ), boutons
  Routes des pays voisins et Routes européennes retirés ( le bouton
  Routes départementales commande l ancienne couche voisins ). Les
  transports en commun n apparaissent sous dix kilomètres que si la
  barre d échelle lit dix kilomètres ou moins, sauf les lignes à
  grande vitesse toujours affichées ; les étiquettes des villes ne
  persistent qu à un kilomètre ou moins. Les seuils lisent la barre
  via le helper kmPerPixel, testés dans test/scale_test.dart ( 61/61 ).
  tools/ se découpe en modules : tools/maps/ ( cartes ), tools/conjugation/
  ( conjugaisons ), tools/dictionaries/ ( dictionnaires ) ; raw.json et
  raw_orig.json restent à la racine, partagés par les cartes et les
  conjugaisons ; tous les chemins des scripts, du README et de
  tools/data_flow.md suivent. Ménage du glossaire : les clés mortes
  grp-voisins, grp-eroutes et grp-transports disparaissent des huit
  langues et des ARB. Un warning invalid_null_aware_operator de
  main.dart ( herite du lot 147 ) faisait echouer la CI depuis sa
  creation : corrige, la CI passe enfin au vert. Version 1.7.2+150.
- **Lot 149, code en anglais** : tous les identifiants de code passent en
  anglais, les dossiers suivent ( lib/features/tools ex outils,
  chinese ex chinois, maps ex cartes ; conjugation l était déjà ).
  Moteur QR : generate, capacity, chooseVersion, QrResult, level,
  matrix, size, mask, finder, penalty, zigzagCells ( qr_engine.dart et
  test/qr_test.dart ) ; carte QR : _draw, _svgOf, _preview, _download,
  _pickLogo, fullPhone, postalCity, lines, scale, margin, usable.
  Cartes : currencies, area, callingCodes, others, pattern (
  geo_maps.dart, world_map.dart ) ; conjugaisons : ending, auxEtre,
  ppEndings4, ppEnding, ptEndings, vowel ( engines.dart,
  conjugation_screen.dart, verb_pdf.dart ) ; cœur : expected (
  database.dart ), badge ex pastille ( shortcuts.dart ). Les clés de
  données ne bougent pas : glossaire l10n, couches autres/pays/membres,
  gabarits finPp/finPp4/champs/nom, textes UI français figés. Version
  1.7.1+149, 57/57 tests.
- **Lot 148, hygiène** : deux warnings unused_element supprimés pour garder la CI
  au vert ( analyze --no-fatal-infos ne tolère que les infos ) :
  _present de la classe Pl dans lib/features/conjugation/engines.dart
  ( la classe appelle _present2 directement ) et la map _sources morte
  dans lib/features/tools/weather.dart ( les libellés de sources
  passent par le glossaire meteo-src-* via sourceLabel ). Aucun
  changement de comportement, 57/57 tests.
- **Lot 147, qualite de code et performances** : plus aucune globale
  mutable ( appLanguage et memoryTrimHook disparaissent ) : le
  Translator et le nouveau MemoryController ( ChangeNotifier )
  descendent de la racine via l InheritedWidget AppScope
  ( lib/core/app_scope.dart ), les ecrans sans contexte lisent
  AppScope.of(context), les autres recoivent le translator en
  parametre ( StatusBar, MapScreen, gradientAppBar, dialogues de
  map_settings, sources_box ) ; la langue se passe en parametre de
  translateIn / thousandsSeparator / groupedNumber / populationLabel /
  countryName / hskMeaning / formatInt. Gestion d etat centralisee pour
  la memoire : MemoryController.refresh() lit la machine toutes les
  5 s, trimIdle() passe par sa porte, le panneau Informations ecoute
  le controleur ( ListenableBuilder ). CI GitHub Actions
  ( .github/workflows/ci.yml : flutter analyze --no-fatal-infos +
  flutter test sur push/PR sur main ). Versionnage semantique :
  pubspec version 1.7.0+147. dartdoc /// sur l API publique de
  lib/core/. const maximal : lints prefer_const_* dans
  analysis_options.yaml et corrections. Le build racine ne recree
  plus le ThemeData a chaque navigation ( deux instances late final ),
  le logo SVG de l accueil est precharge dans main() ( rootBundle.load
  de assets/icon/app-icon.svg ), la StatusBar recoit un
  RepaintBoundary autour de son texte. Documentation du profiling
  DevTools et des isolats dans docs/PERFORMANCE.md.
- **Lot 146, architecture : arborescence en couches** : lib/ est
  reorganise en deux niveaux. lib/core/ rassemble les librairies
  partagees ( l10n.dart + l10n/, database.dart, memory.dart,
  style.dart, browser.dart, browser_import.dart, card_registry.dart,
  backup.dart, favicon.dart, glass_card.dart, floating_box.dart,
  ico.dart, numerals.dart, panel_icons.dart, cards_icons.dart,
  countries.dart, search_bar.dart, raster.dart, qr_engine.dart,
  workers.dart ) ; lib/features/ rassemble les domaines :
  conjugation/ ( ex conj/ ), cartes/ ( ex maps/ ), chinois/
  ( ex hsk/ ), outils/ ( ex screens/ ) ; lib/main.dart reste a la
  racine. Tous les imports relatifs sont devenus des imports package
  ( package:lestang_outils/... ), 61 fichiers deplaces, chaque import
  verifie resolvable par script ; tools/arb_to_l10n.py et les
  commentaires de tools/ suivent les nouveaux chemins. Aucun
  changement de code, 57/57 tests.
- **Lot 145, raccourcis : import de l historique des navigateurs** :
  nouvelle librairie browser_import.dart. Sur le bureau, les bases
  SQLite de Chrome et Edge ( %LocalAppData%\...\User Data\Default\
  History, table urls ) et de Firefox ( places.sqlite de chaque
  profil, table moz_places ) sont detectees ; la lecture copie la
  base dans le dossier temporaire d abord ( le navigateur verrouille
  la sienne ), ouvre la copie en lecture seule, ne garde que les
  visites http(s) de visit_count > 0, triees par visites. Le bouton
  « Importer l historique » de l ecran des raccourcis propose les
  navigateurs trouves, importe jusqu a 24 hotes les plus visites,
  ignore ceux deja presents, nomme la tuile du titre de la page
  ( aplati, tronque a 24 caracteres, sans tabulation qui casserait
  l enregistrement ) ou du host ; les favicons arrivent toutes seules
  par l icone de tuile existante. Android, iOS et le web n ont rien a
  importer, le bouton dit simplement qu aucun historique n est
  trouve. 4 nouvelles cles l10n dans les 8 langues, 3 tests dans
  test/browser_import_test.dart ( fausses bases Chrome et Firefox
  construites en test, lecture triee, fichier absent ), 57 tests au
  total.
- **Lot 144, charte graphique : une echelle typographique unique** :
  creation de la charte. lib/style.dart definit les dix paliers
  ( kFsMicro 10, kFsCaption 11, kFsLabel 12, kFsBody 13, kFsBodyStrong
  14, kFsSubhead 16, kFsHeading 18, kFsTitle 20, kFsScreenTitle 22,
  kFsDisplay 26 ) plus le raccourci ts ( ) ; toutes les tailles
  d interface de main.dart, search_bar.dart, des ecrans et de
  l ecran de conjugaison passent par ces constantes ( les valeurs
  intermediaires 12.5, 15, 15.5, 19, 24 sont raccrochees au palier le
  plus proche ) ; les toiles peintes ( cartes, icones, PDF, glyphes
  hanzi ) gardent leurs tailles, ce sont des dessins. Le document
  CHARTE-GRAPHIQUE.md a la racine du depot pose l echelle, les
  couleurs ( famille bleue PATCH213 ), les rayons ( 18 px ), les
  espacements ( panneau 232/320 px, cible 52 px ) et la police
  systeme. Aucun changement fonctionnel, 57 tests.
- **Lot 143, revue de code : coherence, optimisation, securite, DRY**
  : balayage de toute l application. CORRIGE : ( 1 ) BUG
  CROSS-PLATEFORME dans lib/favicon.dart, le chemin du cache
  d icone collait le dossier et le nom de fichier sans separateur
  ( fonctionnait sur Windows dont le chemin finit par un antislash,
  cassait sur Linux et macOS ) → p.join du paquet path, et le host
  d une Uri ne contient jamais de separateur, le nom reste plat ;
  ( 2 ) DRY dans l export des preferences de settings.dart, les deux
  branches du if faisaient la meme copie → une seule ligne ;
  ( 3 ) imports inutiles signales par l analyseur retires
  ( dart:typed_data de world_projection.dart, dart:ui de
  world_map.dart ). VERIFIE SANS CHANGER : aucune impression de
  debug dans lib/, les requetes SQL de database.dart sont toutes
  parametrizees ( ?, [ valeurs ] ), les fichiers ouverts viennent du
  selecteur de fichiers de l OS ( pdf, qr, import de preferences ),
  les telechargements de favicons passent par http avec timeout et
  sniffing des octets, les try/catch de lecture machine ( memoire,
  RSS ) ne laissent rien fuiter. RESTE EN BASELINE CONNU : quelques
  infos de style ( accolades, interpolation, closure ) dans
  conj/core.dart et maps/world_map.dart, conservees telles quelles
  pour ne pas faire de bruit dans l historique. flutter analyze par
  fichier = No issues sur tous les fichiers touches ; main.dart hors
  analyse ( OOM du bac a sable, syntaxe verifiee par dart format
  --output=none ) ; 54/54 tests.
- **Lot 142, raccourcis : navigateur au choix et navigation privee,
  ecran d accueil au logo** : trois demandes d Olivier. ( 1 ) LE
  NAVIGATEUR AU CHOIX : nouvelle librairie browser.dart, la liste
  des navigateurs ( defaut, Chrome, Edge, Firefox ), la detection de
  leur executable sur le bureau ( chemins d installation de Windows
  via ProgramFiles/LocalAppData, noms du PATH de Linux ) et
  l ouverture detachee avec le drapeau du mode prive ( --incognito,
  --in-private, --private-window ) ; repli sur le navigateur par
  defaut quand le navigateur nomme manque ou refuse de demarrer, et
  sur toutes les plateformes sans bureau ( Android, iOS, web ) ou
  seule l appli par defaut repond, le mode prive n y est pas
  accessible par intent. REGLAGE GLOBAL dans les parametres :
  pastilles du navigateur, interrupteur navigation privee, et
  interrupteur « Reglage par tuile » qui, desactive, fait dormir
  temporairement le reglage de chaque tuile ( toutes les tuiles
  ouvrent alors avec le navigateur global ). REGLAGE PAR TUILE : le
  menu de la tuile gagne « Navigateur de la tuile » ( heriter du
  global, ou un navigateur installe ) et « Navigation privee de la
  tuile » ( heriter, oui, non ) ; les enregistrements passent en
  champs separes par des tabulations, les anciens « nom url » se
  relisent. ( 2 ) L ECRAN D ACCUEIL : nouvelle carte « accueil » en
  tete du registre ( categorie propre, page par defaut au
  demarrage ), ecran lib/screens/home.dart = le logo de l app
  ( assets/icon/app-icon.svg, rendu par flutter_svg, 320 px au
  centre ) ; le panneau lateral s elargit de 232 a 320 px pendant
  l accueil ( AnimatedContainer ) ; un bouton home dans la barre du
  haut ramene a l accueil depuis tout autre ecran. ( 3 ) 13 nouvelles
  cles l10n dans les 8 langues, 5 tests dans test/browser_test.dart
  ( registre, lookup, reglage global, aller-retour des tuiles,
  anciens enregistrements ), 54 tests au total.
- **Lot 141, memoire : panneau dans Informations, seuil d un gigaoctet
  libre** : trois reponses aux voeux d Olivier. ( 1 ) LE PANNEAU
  MEMOIRE : l ecran Informations du panneau lateral gagne une
  section Memoire, un panneau vivant rafraichi toutes les cinq
  secondes affiche la memoire libre de la machine sur sa memoire
  totale et le pourcentage en cours d usage, le delai courant des
  caches inactifs, et un bouton « Rendre les caches maintenant »
  qui vide sur le champ les caches des ecrans quittes ; le texte
  explique la politique entiere ( dix minutes sous un gigaoctet
  libre, vingt minutes sous quatre, trente minutes sinon, fenetre
  reduite trimme tout de suite ). ( 2 ) LE SEUIL : la machine qui
  tombe sous un gigaoctet libre perd ses caches inactifs sur le
  champ, la surveillance lit la memoire toutes les cinq secondes et
  ne retrimme pas plus d une fois par minute, le temps que la
  memoire liberee paraisse dans les compteurs. ( 3 ) LA FENETRE
  REDUITE : la surveillance continue derriere la fenetre reduite du
  bureau ( les minuteurs du bureau battent derriere une fenetre
  cachee ), seul le minuteur d inactivite s arrete et le trim part
  a la cachette ; sous Android le proces gele le processus, le
  minuteur ne se reveille jamais et le systeme reprend la memoire
  tout seul. Nouveaux dans memory.dart : memoryLowFloor,
  memoryLow ( ) et memoryTrimHook, la porte que la fenetre
  principale installe et que le panneau presse.
- **Lot 140, memoire : RAM libre lue, caches inactifs rendus, politique
  selon la machine** : la reponse au voeu d Olivier d une memoire bien
  tenue. ( 1 ) LA RAM RESTANTE : la memoire physique totale et
  disponible se lit dans la nouvelle librairie memory.dart par
  GlobalMemoryStatusEx de kernel32 sur Windows ( la meme route FFI que
  la memoire residente de la barre ) et par /proc/meminfo
  ( MemAvailable ) sur Linux, null sur les autres cibles ; la barre
  d etat affiche desormais RAM : 220 Mo · libre : 5.4 Go / 16.0 Go ·
  workers : 3, la cle stat-ram-libre entre dans les huit langues.
  ( 2 ) LE DELAI D INACTIVITE : un timer arme au demarrage et recharge
  a chaque navigation rend les caches des ecrans quittes apres
  10 minutes quand la machine garde moins d un gigaoctet libre,
  20 minutes sous quatre gigaoctets, 30 minutes sinon ; la fenetre
  cachee ( minimisation ) trimme tout de suite, le retour rearme le
  timer. ( 3 ) LE CONTENU DU TRIM : seul l ecran actif garde ses
  donnees decodees ; les couches et les points des autres cartes, les
  tables de conjugaison des autres langues, les 600 tuiles
  construites du monde, les etiquettes formees du peintre et les
  trois caches du chinois ( mots du programme, medians des traits,
  sens francais ) retournent a la machine ; les poignees des bases
  restent ouvertes, une carte revisitee redecode en une fraction de
  seconde. ( 4 ) LE COMPRESSEUR DE PDF : rien ne restait a liberer,
  le blob et les images vivent dans des variables locales de
  _compress, le ramasse-miettes les prend a la fin de la compression,
  aucun timer de 30 minutes necessaire. ( 5 ) Les ecrans sont deja
  detruits au changement de page et leurs caches partent avec eux,
  le lot ne touche que les caches globaux.
- **Lot 139, cartes et meteo : horloges recentrees, iles Anglo-
  Normandes, ascenseur du tableau et seconde chance de la source** :
  quatre corrections d Olivier. ( 1 ) HORLOGES DU MONDE : le Wrap se
  cale sur la largeur de son contenu, l alignement au centre ne
  comptait que dedans, la rangee entiere restait a gauche quand elle
  ne remplissait pas l ecran ; un Center autour du Wrap la recentre.
  ( 2 ) FRANCE, GUERNESEY ET JERSEY : les anneaux des iles vivent
  deja dans les unites de la carte de France ( longitude resserree
  par le cosinus du 46e parallele ), la multiplication du lot 133
  appliquait le cosinus une seconde fois et jetait les iles au
  milieu du Cotentin ; elles retrouvent la Manche. ( 3 ) UNION ET
  MONDE : la barre horizontale du tableau des pays choisis affiche
  une poignee visible ( Scrollbar + controleur dedie ), une colonne
  coupee au bord de la fenetre se retrouve. ( 4 ) METEO : quand
  l organisme national ( Meteo France via le modele meteofrance
  d Open-Meteo ) reste sans reponse au chargement, l orchestrateur
  retombait tout de suite sur la prevision generale et l etiquette
  veridique du bloc disait Open-Meteo pour toute la seance ; la
  source demandee garde une seconde chance de 800 ms avant le
  repli, l etiquette redevient Meteo France des que le modele
  repond. Tests : 43 attendus, inchanges.
- **Lot 138, cartes : ouverture securisee, tuiles chaudes, pilules et
  points en double** : six corrections d Olivier. ( 1 ) FRANCE ET
  OUVERTURE : openAssetDb serialise ses ouvertures concurrentes, les
  ecrans chargeaient une dizaine de couches en parallele et autant de
  recopies de geo.db se marchaient dessus, la copie installee se
  corrompait et la carte restait sur sa roue a chaque lancement ( une
  copie cassee se repare au premier demarrage du lot ). ( 2 ) MONDE :
  le cache des tuiles devient un vrai LRU, l age d une tuile se
  rafraichit a chaque dessin, une longue navigation au zoom profond
  n evoquait plus les tuiles visibles et les rebatissait en boucle ;
  une seule notification par vague de tuiles construites. ( 3 ) FENETRE
  : WindowOptions porte le titre de l application, la fenetre native
  affichait encore le nom du projet genere lestang_outils. ( 4 ) FRANCE
  : la bulle d une station de transport affiche le nom en gras et une
  pilule par ligne, la couleur et le numero de la ligne comme les
  pastilles du site ( badge explicite du label sinon derive du code,
  m3b -> 3b, ra -> A, tj -> J ). ( 5 ) FRANCE : un point doublonne dans
  une couche de rang superieur ne se dessine plus deux fois, Paris
  apparaissait cote a cote a fort zoom ( chefs-lieux contre
  grandes-villes, villes contre les deux, meme nom et moins de cinq
  centiemes de degre ). ( 6 ) SURVOL : le rayon de captage des villes
  suit le zoom ( quatorze pixels a l ecran, le seuil nu comptait
  quatorze pixels en unites de carte, la bulle nommait un arret de
  tramway a trois cents pixels du curseur a x27 ). Tests :
  transportBadgeOf et transportColorOf ( 43 attendus ).
- **Lot 137, cartes : lignes de transport, stations au survol, tableau
  des pays et horloges centrees** : quatre travaux d Olivier. ( 1 )
  FRANCE : transportColorOf coupe la couleur au deuxieme pipe (
  widfT3a|#FF5A00|T3a ), les lignes villes-transports a trois champs
  peignaient en couleur de repli, chaque ligne retrouve sa teinte.
  ( 2 ) STATIONS : les etiquettes de lgv-stations et paris-stations
  quittent labelsMinZoom ( france et union ), les noms ne se peignent
  plus, la bulle flottante du survol reste le seul nom ( module
  commun aux trois cartes ). ( 3 ) UNION ET MONDE : un clic sur un
  pays ouvre sous le plan le tableau de toutes les informations de la
  base ( nom, population, langues, monnaies, superficie, indicatifs
  ), un pays par colonne dans l ordre des clics, un second clic le
  retire ; la carte monde lit la nouvelle couche pays 1:110M (
  tools/world_countries_110m.py, world-countries-110m.b64, 286
  anneaux ISO, jamais peinte, lue par le clic ), la carte union lit
  membres et autres ; un clic pres d une ville garde sa bulle, six
  cles pays-* rejoignent les huit ARB. ( 4 ) MONDE : la rangee des
  horloges se centre ( WrapAlignment.center ). Runbook : python
  tools\build_db.py puis commiter assets\db\geo.db et
  assets\db\versions.json ( tiles.db inchangee ).
- **Lot 136, gabarits : chiffres, polices, barres de recherche et
  blocs ( code seul )** : sept travaux d Olivier. ( 1 ) METEO :
  les barres de temperature gravissent la gamme un degre a la fois (
  5 a 10 trace 5-6, 6-7... 9-10, chaque segment porte la couleur de
  son degre ), les temperatures alignent sur le format 000° sans
  imprimer les zeros inutiles, une espace de part et d autre de
  chaque barre, le signe du degre soude au chiffre ( plus d espace
  avant ° ), et chaque icone du ciel porte son badge a bord gris
  clair : la lune ne se perdait plus sur le fond de nuit. ( 2 )
  LE GABARIT DU GRAND BLOC triple l espace interieur sur ses quatre
  bords ( le padding du GlassCard passe de 16 a 48 ), tous les
  ecrans qui l utilisent respirent. ( 3 ) LE GABARIT DE LA BARRE DE
  RECHERCHE vit dans lib/search_bar.dart : un champ, un argument
  booleen glow pour la bordure qui s illumine au clic, une liste
  d actions pour les boutons ( le de du verbe au hasard ), et le
  bouton Rechercher du port de la recherche web disparait ( le
  Entree porte la soumission ) ; le gabarit remplace les barres des
  conjugaisons, du HSK et du filtre des villes du monde. ( 4 ) LES
  CHIFFRES ET LES POLICES dans lib/numerals.dart : le theme porte la
  police du site ( Segoe UI, le fallback marches YaHei, PingFang et
  Noto pour les hanzi des deux ecritures, SF Pro repond tout seul
  sur Apple ), formatInt formate les nombres dans la convention de
  la langue d affichage ( le separateur disparait pour les annees,
  formatInt(1878, grouped: false) ), formatTemp soude le degre,
  formatClock ecrit HH:MM partout ; les huit langues de l interface
  lisent toutes les chiffres arabes, une neuvieme langue a ecriture
  propre n aurait que ce module a toucher. ( 5 ) L APPLICATION
  RENOMMEE Lestang - Boite a outils ( le titre de la fenetre, les
  huit glossaires et leurs ARB ; le nom du paquet Dart reste
  lestang_outils : le changer deplacerait le cache de l application
  chez l utilisateur ). Tests numerals_test +4 ( 41 au total ).
- **Lot 135, Kott tcheque : attestations, badge et tirage ( code
  + donnees )** : les 3 594 verbes attestes dans le dictionnaire
  tcheque de Kott ( Cesko-nemecky slovnik, 1878-1893, domaine
  public, OCR de la Bibliotheque nationale de Tchequie ) arrivent
  dans l app. La chaine d extraction arrive avec ses outils :
  tools/kott_dl.py ( telechargeur reproductible, six uuids
  Kramerius stables de la Bibliotheque nationale, six scans
  Google de secours d archive.org, corpus OCR de ~40 Mo jamais
  committe, tools/kott_ocr/ entre au .gitignore ) et
  tools/kott_extract.py ( modernisation de l orthographe
  pre-1953, revue humaine des 11 rejets et 5 overrides, tour a
  blanc CONFORME : 3 594 / 4 134 verbes attestes ).
  tools/kott_apply.py grave assets/db/kott.db, une
  base a part comme geo.db ( le workbench verify exige un schema
  identique sur les neuf bases de conjugaison ), depuis
  tools/kott_verbes.json, avec l empreinte db_versions et le
  garde-fou : chaque verbe atteste existe dans conjugation_cs.db.
  L ecran de conjugaison tcheque porte un badge Kott 1878-1893 a
  cote de la ligne de source, l infobulle donne la vedette
  attestee ; le tirage au hasard du tcheque elargit son pool
  historique des verbes attestes ( UNION dans lib/database.dart ),
  le tableau Informations gagne la ligne Kott, la cle
  kott-atteste rejoint les huit langues de l interface. Au
  passage, les sept cles meteo ( meteo-auj, parametres, defaut,
  indispo, public, prive, ville ) qui vivaient dans l10n.dart
  mais plus dans les ARB reviennent dans les huit ARB ( le piege
  du lot 118 ), arb_to_l10n regenere sans perte. Test
  db_versions_test : le pool tcheque du tirage lit les
  attestations de kott.db. Runbook : python tools/kott_apply.py
  ( tour a blanc ) puis --ecrire, committer assets/db/kott.db,
  assets/db/versions.json et le code, le badge et le tirage
  s activent au prochain demarrage.
- **Lot 134, cartes, le globe de Equal Earth disparait au premier zoom
  ( code seul )** : correction du lot 133. La fenetre visible de la
  carte ( le rectangle du canvas vu a travers la transformation )
  depasse l ovale de la projection des le premier zoom, ses coins
  tombent hors du domaine de l inversion : la latitude revenait NaN,
  les comparaisons NaN gardaient les sentinelles de la boite
  lon/lat et la plage des tuiles se fermait sur une selection vide,
  le globe entier disparait ; la carte plate n a pas de domaine
  limite, elle ne buguait pas. Deux corrections : ( 1 )
  planeLonLatBounds borne les coins au bord du plan normalise avant
  l inversion, la boite reste finie et conservatrice ; ( 2 ) la
  fenetre est coupee aux bornes du plan avant la selection, sans
  cette intersection un zoom profond demandait toutes les tuiles du
  niveau ( le rectangle transforme grandit avec le zoom ). Test
  tiles_test +1 ( 36 au total ).
- **Lot 133, cartes, tuiles du monde et communes de France ( code
  seul )** : quatre travaux d Olivier. ( 1 ) Refonte tuilee de la
  couche frontieres de la carte du monde : le peintre batissait
  aujourd hui un chemin unique de pres de 4 000 anneaux a chaque
  changement de cadrage, la RAM et le CPU suivent la planete
  entiere ; le nouveau tools/build_tiles.py decoupe la couche en
  tuiles geographiques ( grille de 2^z sur 2^z, neuf niveaux,
  simplification Douglas-Peucker par niveau, remplissage coupe par
  Sutherland-Hodgman, aretes originales pour le trait, jamais les
  bords de coupe ), lib/maps/tile_store.dart ouvre tiles.db,
  choisit le niveau, garde en cache les tuiles construites et le
  peintre ne trace que les tuiles visibles ; sans tiles.db le
  dessin retombe a l identique d avant, la tuile est une
  acceleration, jamais une dependance. ( 2 ) Les etiquettes de
  villes de la carte de France se pixelisaient au zoom : le texte
  etait faconne a 10/zoom puis grandi, il se facade a sa taille
  pleine et se peint mis a l echelle localement. ( 3 ) La case
  Villes trace maintenant les limites administratives des communes
  de plus de 10 000 habitants ( couche communes, le meme jeu de
  donnees que le site web, integre par tools/build_db.py ) au-dela
  du seuil de zoom du site. ( 4 ) Guernesey et Jersey apparaissent
  sur la carte de France des l echelle de 200 km. Tests tiles_test
  +10 ( 35 au total ). Runbook : python tools/build_db.py puis
  python tools/build_tiles.py, committer assets/db/geo.db,
  assets/db/tiles.db et assets/db/versions.json, le tuilage et les
  communes s activent au prochain demarrage.
- **Lot 132, cartes, regles muettes et echelle des trois cartes ( code
  seul )** : deux corrections d Olivier. ( 1 ) Le commutateur
  Afficher les regles du monde laissait les bandeaux de longitude et
  de latitude peints au bord de la fenetre : seul le cadrage
  ( mapFit ) ecoutait le commutateur, le dessin ( _drawRulers )
  tournait toujours et trait les bandeaux sur le plan elargi, visibles
  d un cote selon la largeur ; le peintre garde le dessin derriere le
  meme test que le cadrage. ( 2 ) Les trois cartes gagnent l echelle
  et le niveau de zoom en bas a droite : un petit panneau discret
  ( les couleurs des bulles, sombre sur theme clair, clair sur theme
  sombre ) montre le zoom ( x0,8 a x200 ), une barre de deux pixels
  et sa distance ; le degre de latitude donne les kilometres des
  cartes de France et de l Union, l equateur ( 360 degres sur la
  largeur du plan ) ceux du monde, la barre garde un pas rond (
  100 m a 5 000 km, scaleDistance et scaleLabel tirees en fonctions
  de premier niveau ) sous quatre-vingt-dix pixels, le panneau
  ecoute le seul controleur de transformation et ne reveille jamais
  le peintre de la carte ( IgnorePointer, il ne prend pas la souris ).
  Test scale_test +1 ( 25 au total ).
- **Lot 131, meteo, source reelle et repli retente ( code seul )** : un
  bloc pouvait annoncer Open-Meteo en ne montrant que trois jours : la
  chaine de repli ( source demandee, open-meteo, wttr.in ) tombe en
  silence sur wttr.in quand Open-Meteo repond mal une fois, et le
  libelle du bloc restait la source demandee. Deux corrections :
  ( 1 ) loadWeather retourne un WeatherAnswer ( la lecture et le nom
  de la source qui a reellement repondu ), le libelle du bas du bloc
  suit cette source la, le repli ne se deguise plus ; ( 2 ) l echec
  d Open-Meteo retente une fois apres 800 ms avant de descendre vers
  wttr.in, qui ne connait que trois jours, le repli court devient
  rare. Le tableau Informations de la boite des sources se met au
  niveau du code : seules les previsions de Meteo-France voyagent
  via Open-Meteo ( horizon du modele de quatre jours, verifie sur
  l API ), met.no, IPMA, JMA, NWS, BOM et HKO se lisent sur leurs
  API directes ( la mention via Open-Meteo etait fausse ), les
  horizons de chaque source entrent dans la colonne utilite (
  Open-Meteo sept jours, IPMA cinq a sept, JMA un a deux, wttr.in
  trois en repli ) et wttr.in, absent du tableau, y entre.
- **Lot 128, meteo, deplacement, sources et pire du jour ( code seul )** :
  un appui long de 1,5 s prend un bloc et le deplace sur un autre
  ( la copie portee grandit, penche et porte une ombre, la place
  laissee palit, la cible trace son contour jaune, la liste
  persiste ). La roue dentee de chaque bloc ouvre ses parametres :
  la ville se remplace par la recherche, la source se choisit dans
  une liste groupee organismes publics puis prives, la case
  organisme par defaut gèle la liste sur la source nationale. La
  meme liste siege dans la boite d ajout des villes. Le bloc gagne
  l horloge locale a gauche du lever du soleil. Les barres
  revetent l echelle de couleurs des services meteo ( violet a
  rouge selon la temperature ). Le zoom du survol des dates
  disparait. Le jour sans prevision ne montre plus le thermometre
  et porte une infobulle qui suit la souris. L icone du jour est
  le pire temps prevu pour le reste de la journee ( codes horaires
  d Open-Meteo ). Les probabilites de pluie s arrondissent par
  pas de 10 % et le 0 % reste muet. Correction de la nuit : la
  comparaison lit l horloge utc reelle, la lune d Auckland et le
  soleil de New York rentraient dans l ordre.
- **Lot 127, meteo sur sept jours ( code seul )** : le bloc de chaque
  ville gagne la prevision du jour puis des six jours suivants,
  chaque ligne avec sa probabilite de pluie et sa barre d extremes
  bornee sur les minimum-maximum de la semaine ; l heure de lever et
  de coucher du soleil monte sous le ciel actuel, la source reste en
  bas du bloc. Le survol d une date grandit sa ligne de 20 % dans les
  blocs de toutes les villes a la fois. Les neuf sources livrent les
  jours qu elles ont : Open-Meteo en donne sept avec la pluie,
  wttr.in trois, les autres entre un et sept selon leur API. Deux
  corrections au passage : les codes de zones JMA ecrivaient sept
  chiffres ( l echec basculait en silence sur Open-Meteo pour la
  moitie du Japon ) et le lecteur JSON accepte les tableaux ( la
  source JMA repond par un tableau ).
- **Lot 126, coeur natif 0.6.3 ( lock seul )** : les trois paquets
  transitifs du coeur natif poses par le Lot 124 ( cnativeapi,
  nativeapi, nativeapi_flutter ) passent de 0.6.2 a 0.6.3, une simple
  revision de maintenance. Le pubspec ne bouge pas, seul le lock
  avance ; le coeur C se recompile au prochain build.
- **Lot 125, tuile de raccourci et hauteur non bornee ( code seul )** :
  la montee du Lot 124 ( coeur natif de window_manager ) revele des
  premieres trames ou la fenetre Windows n offre pas encore de hauteur
  bornee : le Stack de la tuile en mode expand transmettait alors une
  hauteur infinie a la colonne et la mise en page plantait. Le Stack
  passe en mode loose, la tuile garde le meme dessin, et un test
  nouvelle replique la contrainte non bornee ( la grille dans un
  ListView ) : il echoue avec l ancien code, passe avec le nouveau.
- **Lot 124, window_manager et screen_retriever sur le coeur natif
  ( code seul )** : montee de window_manager 0.4.3 vers 0.7.1 et de
  screen_retriever 0.2.2 vers 0.4.1, les deux derniers paquets restes
  en arriere. Ces versions utilisent le nouveau coeur natif cnativeapi
  qui compile du C a chaque build ( MSVC en local sous Windows, deja
  requis par Flutter ). Les imports passent sur les ponts legacy.dart
  qui gardent l API actuelle, donc aucune consequence pour l app :
  fenetre de demarrage identique.
- **Lot 123, mise a jour des dependances ( code seul )** : 60 paquets
  montes. Directs : sqlite3 2.9.4 -> 3.9.2 ( sqlite3_flutter_libs
  supprime, marque fin de vie : la bibliotheque native arrive
  desormais par le hook du paquet, precompilee, plus de plugin ),
  share_plus 10.1.4 -> 13.3.1, timezone 0.10.1 -> 0.11.2 ( base IANA
  2026e, Location.offset en Duration, Etc/UTC par defaut ),
  flutter_lints 4 -> 6 ( regles prefer_const retirees,
  strict_top_level_inference et unnecessary_underscores ajoutees,
  22 -> 18 signalements, 0 erreur ). Transitifs majeurs : image
  4.13.1, pdf 3.13.1, printing 5.15.1, xml 7.1.0, petitparser 7.1.0,
  win32 6.4.0, plateforme des plugins Android/iOS/macOS rafraichie.
  GARDES EXPRES : window_manager 0.4.3 et screen_retriever 0.2.2
  ( les 0.7/0.4 exigent le nouveau coeur natif cnativeapi, compile en
  C a chaque build, et ne portent aucune amelioration pour la fenetre
  de demarrage de l app ; la montee serait un lot dedie ), qr 3.0.3
  ( plafonne par pdf ), cross_file et material_color_utilities (
  plafonnes par le SDK ). sdk minimal 3.13.0 ( le lock exige Dart
  3.13 / Flutter 3.47, valides en local sur Flutter 3.50.1 ).
  Correction accompagnee : errorBuilder (_, _, _) de shortcuts.dart (
  regle unnecessary_underscores de flutter_lints 6 ). 18 tests
  All tests passed, analyze par fichier 0 erreur.
- **Lot 121, recherche, carte de France et signets ( code seul )** :
  ( 1 ) Icône de l Union revenue dans le panneau lateral : la cle du
  registre est union, la table iconOf ne connaissait que europe ;
  chaque carte retrouve aussi son libelle court et son infobulle (
  europe, signets, compresseur, QR, parametres ). ( 2 ) Écran
  Recherche refait a l image du site : barre de verre de 56 px au
  rayon de 22, loupe a gauche, verre renforce + ombre bleue au
  focus, bouton Rechercher en degrade revele au focus, rangee
  centree de boutons Rechercher sur { moteur } ( degrade bleu,
  moteur en gras, rayon 13, padding 11 x 22 ) un par emplacement,
  roue des reglages ; Entree = moteur 1, une URL saisie s ouvre
  telle quelle ( normalizeUrl partagee avec les signets ) ; modale
  de reglages portee du site : rangees Moteur { N } avec listes
  groupees ( groupes en gras, moteurs tries alphabetiquement ),
  croix de suppression, Ajouter un moteur, moteurs personnalises
  ( nom + URL contenant {q}, messages d erreur du site ), Annuler
  qui abandonne / Enregistrer ; preferences recherche-moteurs (
  liste des emplacements, defaut google, gmaps, mistral ) et
  recherche-perso ( nom|url ). ( 3 ) Signets : bouton d options
  visible seulement au survol de la souris ( appui long tactile
  garde le menu ), icone et nom centres, la touche Entree
  enregistre la saisie ( champ nom vers champ URL vers boite ).
  ( 4 ) Carte de France : frontieres des pays voisins remises (
  nouvelle couche voisins gravee par tools/build_db.py depuis
  FR_NAT_STR, teinte #c3ccd9 clair / #3d4668 sombre, trait fin ;
  RUNBOOK : rm assets/db/geo.db puis python tools\build_db.py,
  committer le geo.db reconstruit ), et transports scindes en 4
  boutons Transilien / Metro / Tramway / Autres ( transportGroupOf
  du code de ligne, groupes grp-transilien, grp-metro, grp-tramway,
  grp-autres ), chaque ligne garde la couleur de son etiquette de
  la base ( m1|#FFBE00 ), les stations suivent les familles de
  leurs lignes. Tests +2 : familles de transport et normalizeUrl (
  test/transport_test.dart, 18 tests au total ).
- **Lot 120, QR, categories et signets ( code seul )** : ( 1 ) Nouveau
  generateur de QR codes dans la categorie Outils, entre Compresseur et
  Mot de passe : portage complet de la maquette HTML du site — moteur
  ISO 18004 en pur Dart ( lib/qr_engine.dart, versions 1 a 10, niveaux
  L/M/Q/H, Reed-Solomon, 8 masques + penalites ), 7 types de contenu (
  lien, texte, telephone, email, SMS, WhatsApp, adresse ), indicatifs
  pays, carres ou module arrondi, couleurs avec controle de contraste
  WCAG 3:1, logo central ( jamais conserve, niveau H automatique ),
  filigrane https://lestang.paris, compteur d octets, exports JPEG / PNG
  512 / SVG ( WebP abandonne : aucun encodeur Dart pur ). Valide par
  aller-retour avec le lecteur porte dans test/qr_test.dart ( 4 tests ).
  ( 2 ) Hauteur des blocs translucides : la carte s ajuste a son
  contenu ( mainAxisSize.min ), elle ne remplit plus la fenetre.
  ( 3 ) Themes : Bleu ciel ( clair actuel ), Bleu foncé ( nouveau nom
  du sombre ), Systeme ( alternance ). ( 4 ) Reglages : Ordre des
  categories ( remplace Ordre des cartes ) — six categories (
  Conjugaison, HSK, Cartes, Internet, Outils, Reglages ) reordonnables,
  bouton poussoir afficher/masquer sur toutes sauf Reglages ; le panneau
  lateraux se reconstruit depuis l ordre et les categories cachees.
  ( 5 ) Signets : le bloc translucide du gabarit, les tuiles du site (
  rayon 18, pastille 46 px a degrade deterministe du domaine, favicon
  par-dessus, bouton Options ⋮ ), tuile Ajouter en pointilles, menu
  ouvrir / modifier / deplacer / dupliquer / supprimer ; les adresses
  se reparent a l entree ( https:// puis www. sur les hotes a deux
  labels ). TESTS OK: 158 ( + 4 tests QR, 16 au total ).
- **Lot 119, le bloc translucide des mini-applications du site ( code seul
  )** : le verre du web arrive dans l application. ( 1 ) lib/glass_card.dart
  ( nouveau gabarit ) : GlassCard porte le bloc .card/.glass de styles.css
  — verre rgba(15,21,42,.5) en theme sombre, verre clair #f3f4f9, bordure
  blanche a 14 % d alpha, flou blur(18px) + saturate(150%) via BackdropFilter
  et ImageFilter.compose, ombre 0 8 32 rgba(2,6,20,.5), rayon 1 rem, padding
  de deux espaces, barre d accent de 3 px du degrade bleu en tete de carte
  ; le bloc se centre dans la fenetre ( Center + ConstrainedBox, 560 px au
  plus ). OptionCheckbox : le gabarit des cases a cocher ( case + libelle,
  la ligne entiere repond au clic comme le label du web ). ( 2 ) Mot de
  passe : l ecran vit dans un GlassCard centre, les quatre options du site
  remplacent les FilterChip — Majuscules (A-Z), Minuscules (a-z), Chiffres
  (0-9), Symboles (!@#…) en cases du gabarit, puis la rangee large
  d exclusion des caracteres ambigus. ( 3 ) Compresseur de PDF : l ecran
  vit dans un GlassCard centre ; deux lignes d information sous l aide — le
  moteur ( pdfium via package printing + JPEG via package image + assemblage
  via package pdf ) et le nombre de coeurs de la machine (
  Platform.numberOfProcessors ) ; le taux de progression s affiche en
  LinearProgressIndicator avec le pourcentage : la rasterisation occupe la
  premiere moitie de la barre ( page connue par l analyse des octets
  /Type /Page, repli sur le rail indetermine si les objets vivent dans un
  flux compresse ), l encodage JPEG occupe la seconde moitie ; l encodage
  des pages tourne desormais en multicoeurs : un pool d un worker par coeur
  prend les pages dans un curseur partage, chaque page encodee dans son
  propre isolate via compute ; le nom propose a l enregistrement est
  celui du fichier original + suffixe -compressé traduit dans la langue
  de l interface ( nouvelle cle l10n pdf-compressé x 8 langues, ARB
  puis tools/arb_to_l10n.py ) + .pdf. flutter analyze : 107 infos,
  0 erreur ; flutter test : 12 tests, All tests passed.
- **Lot 118, le bouton Informations et le tableau des sources ( code seul
  )** : le gabarit de la barre d application, gradientAppBar, porte
  desormais un bouton Informations qui ouvre la boite flottante SourcesBox
  sur chaque ecran : le tableau de cinq colonnes ( nom, licence, site
  web, publication, utilite ) liste toutes les sources de l application
  — les 21 sources de conjugaison de sources.json, les donnees des
  cartes ( IGN Admin Express, Eurostat GISCO, Natural Earth,
  HydroRIVERS, UNECE, MarineRegions, GeoNames, OpenStreetMap ), Wikidata
  et flag-icons, les sources du HSK ( norme GF 0025-2021,
  complete-hsk-vocabulary, CC-CEDICT, CFDICT, Make Me a Hanzi, polices
  Arphic ) et les fournisseurs meteo ( Open-Meteo, Meteo-France, MET
  Norvege, IPMA, JMA, NWS, BOM, HKO ) ; le site web de chaque source
  ouvre le navigateur, le contenu du tableau reste en francais comme
  l ecran Informations, le titre et les tetes de colonnes suivent la
  langue de l interface ( cinq nouvelles cles l10n x 8 langues,
  regenerees depuis les ARB par tools/arb_to_l10n.py ). Les sept cles
  des lots 114-115 ( favoris, PDF des verbes, meteo ), ajoutees a la
  main dans l10n.dart, manquaient des fichiers ARB : elles vivent
  desormais dans les huit ARB, la source de verite. flutter analyze
  : 107 infos, 0 erreur ; flutter test : TESTS OK: 158 + meteo + PDF,
  All tests passed.
- **Lot 117, les favicons dans le dossier support ( code seul
  )** : le png des domaines quittait le dossier temporaire, mange
  du nettoyeur de disque de Windows, de la purge de /tmp au
  demarrage de Linux, des balayages de macOS ; il vit desormais
  dans le dossier support de l application ( %APPDATA% sous
  Windows, ~/Library/Application Support sous macOS,
  ~/.local/share sous Linux, les fichiers internes sous Android
  ), le seul durable sur les quatre plateformes, detruit seulement
  par la desinstallation ; le decodeur ico garde ses quatre
  profondeurs ( 32, 24, 8 et 4 bits ) au vu d une enquete sur
  environ deux cents favicons de sites reels : aucune entree 16
  bits rencontree, le 2 bits n existe pas dans le format, debian
  porte les seules entrees 1 bit croisees et le tri de l app en
  choisit une plus profonde. TESTS OK: 158.
- **Lot 116, les favicons des raccourcis ( code seul )** : chaque
  tuile porte la favicon de son site a gauche du nom ( 28 px ),
  l initiale du nom dans la pastille de l app tant que l icone
  voyage et quand rien n arrive ( hors ligne, site sans icone ) ;
  l icone vient du html du site lui-meme, sans service tiers :
  les balises link rel icon sont relevees et classees ( le svg
  vectoriel d abord, l apple-touch-icon et les tailles ensuite,
  mask-icon ecarte ), les adresses relatives resolues contre la
  page, l adresse historique /favicon.ico en dernier recours, le
  premier candidat qui se convertit gagne ; le png, le jpeg, le
  gif et le webp passent tels quels, le .ico se decode sur place
  ( la charge png telle quelle, le dib 32, 24, 8 ou 4 bits avec sa
  palette et son masque and, la largeur lue dans l entete du dib
  quand l octet de l entree ment ), le svg se rasterise sur place
  : le rendu de l icone de l application ( make_icon.py ) est
  porte en Dart dans raster.dart et elargi pour les documents du
  web — toutes les commandes de chemin ( les arcs compris ),
  rects, cercles, ellipses et polygones, les transforms des
  groupes, les fills herites, les deux fill-rules, le
  sur-echantillonnage 4x, un ecriture png a la bibliothque
  standard seule ( le deflate de dart:io, le crc32 ecrit ici ),
  ce que le rendu ne connait pas ( texte, css, filtres ) est
  ignore et la tuile garde son initiale ; le resultat se cache
  sur disque, un png par domaine dans le dossier de cache de
  l application, un echec par session evite de revenir vers le
  reseau. TESTS OK: 158 ( plus le rasteriseur, le decodeur ico
  et les liens des pages ).
- **Lot 115, la meteo en blocs par ville ( code seul )** : l ecran
  laisse la carte unique et les puces horizontales pour un Wrap de
  blocs a la maniere du site web, un bloc par ville ( 300 px de
  large ) porte le nom, l icone et la temperature du moment, le
  label du temps, la journee en cours ( maximum et minimum ), le
  lendemain, et le lever et le coucher du soleil a l heure de la
  ville ( le decalage horaire de chaque ville arrive d Open-Meteo
  avec timezone=auto, mis en cache par ville, sans lui l heure
  reste celle de l utilisateur ), une ligne fine cite la source ; le
  bouton de reglage ( engrenage ) ouvre la boite flottante des
  villes : chaque ville garde son bouton supprimer, un champ
  cherche la ville sur le geocoding d Open-Meteo et propose des
  suggestions en puces, la lecture des villes restees reprend a l
  identique ; quand la source nationale est Meteo France le bloc
  ecrit « Meteo France (via Open-Meteo) », les autres sources gardent
  leur nom traduit ; les intitules de l ecran ( Meteo, Villes,
  infobulle du reglage ) sont traduits dans les huit langues de l
  interface. TESTS OK: 158 ( plus la meteo : l etiquette de la
  source nomme son fournisseur ).
- **Lot 114, HSK sans majuscules ni accents, favoris de la conjugaison
  ( code seul )** : le pinyin s affiche en minuscules partout ( le
  nom propre garde sa capitale dans la base, l app la plie au
  chargement, liste, dialogue des traits et ecriture comprise ) ; la
  recherche du HSK devient insensible a la casse et aux tons : la
  requete se plie par le meme pinyinPlain que les mots ( precalcule
  par mot au chargement, plus de pliage a chaque frappe ), hanzi ecrit
  tel quel, et une requete cherche dans les sept niveaux a la fois :
  les onglets cedent la place a une liste plate des resultats du
  standard entier, chaque ligne porte la pastille de son niveau (
  HSK 1 a HSK 7-9 ), la barre de lettres garde son a..z ( la fusion
  hskAllWords se trie sur le pinyin pli, le niveau departage ), le
  radical filtre la liste plate comme les onglets ; les verbes
  favoris de la conjugaison : une etoile dans l en-tete de la carte (
  infobulle traduite dans les huit langues de l interface ), des
  puces de rappel au-dessus des suggestions rappellent le verbe en
  un appui, la liste vit dans les reglages de l application ( une
  StringList par langue, cle favoris-<lang> : la base de chaque
  langue reste la source de verite ). TESTS OK: 158 ( plus le HSK :
  pinyin minuscule, forme pliee, niveau et fusion triee ; plus le PDF
  des neuf langues ).
- **Lot 113, la conjugaison en verre et le verbe en PDF ( code seul
  )** : une forme conjugee ne tombe jamais a la ligne ( softWrap
  coupe sur les formes, les personnes et les titres des cartes, et
  la mesure de la largeur des cartes fusionne le style de la page
  et prend sa marge : la carte compte la ligne entiere, l etrangle
  eventuel peint au bord plutot que de couper ) ; les cartes d une
  meme rangee s alignent en haut ( le Row passe en start, plus de
  centrage vertical ) ; le bloc devient un panneau de verre
  translucide : un voile blanc fonce du haut vers la teinte, une
  bordure fine claire, et une ombre plus large et plus basse,
  detachee de la bordure ou elle se fondait ( flou 9, decale de 2
  ), la marge gauche de la table ( 8 px, celle de l ascenseur etant
  deja a droite ) rend l ombre des blocs de gauche que le bord de
  la fenetre coupait ; le verbe s enregistre en PDF : un bouton pres
  du titre ( infobulle traduite dans les huit langues de l
  interface ), le document A4 porte le titre, l auxiliaire et le
  groupe, puis chaque mode en tete coloree et ses cartes deux par
  ligne, teintes solidifiees sur le blanc du papier, terminaison en
  gras bordeaux, parentheses en gris ; le dialogue d enregistrement
  de la plateforme nomme le fichier ( dialogue natif au bureau,
  feuille de partage sur Android ), et la police du systeme porte
  les diacritiques que les fontes incluses du format ne connaissent
  pas ( le caron du tcheque, la barre du l polonais, la virgule du s
  roumain : Segoe UI sous Windows, Roboto sous Android, DejaVu sous
  Linux ). TESTS OK: 158 ( plus le document PDF des neuf langues :
  en-tete %PDF et pages a l appui ).
- **Lot 122, la modernisation du roumain des sens du Dictionarul
  Academiei ( script )** : tools/da_modern.py passe les sens DA
  de l orthographe de 1904 a celle d aujourd hui, la ou la
  langue a change depuis ; le français des gloses reste tel
  quel ( il est historique ), et l accord â/î du DA est deja
  celui de la reforme de 1993 ( rien a corriger de ce cote ).
  Les guillemets du DA recouvrent autant les gloses françaises
  que les citations roumaines ( renvois « „A nimici/a anulă... »,
  « (pe lăngă cineva) » ) : les regles aux motifs impossibles
  en français ( a-breve, i-circonflexe, s/t a virgule )
  s appliquent donc aussi dedans, seuls « aci », « pre » et
  « po » restent hors gloses, et « Prans » garde sa correction
  meme dans une glose française ( marque de region, pas
  d orthographe française ). ( 1 ) Pronoms et adverbes
  archaiques : toute la famille en -va de 1904 perd son
  a-breve final, parfois lu a-circonflexe par l OCR ( cineva,
  cuiva, undeva, ceva, altceva, altcineva ; « sant » devient
  « sunt », « santeti » devient « sunteti », « oaricine »
  devient « oricine », « aci » devient « aici », « cind »
  devient « cand » ). ( 2 ) La preposition « pre » ( l ancien
  accusatif ) et son OCR « po » deviennent « pe » ; garde :
  « pret » et ses derives ne bougent pas, le « pre- » des
  troncations est refuse, les gloses françaises sont
  epargnees. ( 3 ) Les elisions de 1904 prennent le trait
  d union moderne : « intr'o » et « intr'un » ( avec ou sans
  accent circonflexe ), « printr' », « dintr' » deviennent
  « intr-o », « intr-un », « printr-o », « dintr-o ». ( 4 )
  Les infinitifs de 1904 apres « a » et ses clitiques
  ( se, nu, o, le, i, si ) finissaient par l a-breve, le
  « ea » long s ecrivait « e-a » ( « a lua », « a avea »,
  « a sta », « a se aseza », « a marita », « a insura » ),
  guillemets compris : la correction ne s applique que si le
  verbe moderne existe dans les lexiques du depot
  ( tools/native_ro.json et tools/da_ocr/da_verbes.json,
  script a lancer de la racine ) ; « a umplea » reste en
  place ( pas un infinitif de dictionnaire ) et passe au
  rapport. ( 5 ) OCR : « ete » devient « etc » devant le point
  ou la virgule, « Prans » devient « Trans » ( le P lu pour
  le T ), « s'au » devient « s-au ». Sur la base passee au
  premier passage, le second ( guillemets compris, famille
  -va, po ) touche encore 240 sens. Tour a blanc sans
  --ecrire, idempotent, ne touche que la source DA ( la
  definition ro. Wiktionary reste en tete ), a lancer apres
  da_rename.py et da_ortho.py, puis committer la base ; les
  troncations douteuses ( « adeva », « inva », « la cova »,
  « a ma », les mots colles « peceva », « cinevas. » ) et
  les verbes trop abimes par l OCR restent en place et sont
  listes dans le rapport.
- **Lot 121, coherence orthographique des sens du Dictionarul Academiei
  ( script )** : tools/da_ortho.py harmonise les sens DA graves dans
  conjugation_ro.db avec le reste de la base. ( 1 ) Diacritiques a
  virgule : l extraction melait s/t a cedille et s/t a virgule
  ( 1 954 signes ), les definitions roumaines Wiktionary sont
  entierement a virgule, la base devient homogene. ( 2 ) Numerotation
  des sens restauree : 1 degre lu « 10. », « 19. », « 49. » ( garde :
  pas de chiffre avant, les references de pages « 11, 519. » restent
  intactes ; ~900 cas ) et « 1% », « 20%. » = 1 degre, 2 degres.
  ( 3 ) « II. » lus « IL. », « Il. », « LI. », « LU. », « LIL. »,
  « 1LI. » ( 74 ; garde : pas de lettre avant, ABOLI. reste intact ).
  ( 4 ) Guillemets : les fermants mal lus ( guillemet ouvrant
  anglais ) deviennent le fermant roumain, les rares ouvrants mal
  lus deviennent l ouvrant roumain ( 243 ). ( 5 ) « € » = e des
  gloses francaises ( 31 ; l exception « MARCOVICI, €. 15/ » est une
  reference de page, laissee intacte et signalee ). ( 6 ) Coquilles
  verifiees une a une : mettre et sa famille, etre, cote,
  venerienne, « cours deau » -> « cours d'eau », « & peine » ->
  « a peine », nevalabil, flatter, regarder, expulser, endormir,
  apostrophes parasites apres a ( « a'iesi » -> « a iesi » ). Tour
  a blanc sans --ecrire, idempotent, ne touche que la source DA
  ( ni les autres sources ni les autres langues, la definition
  ro. Wiktionary reste en tete ) ; liste a la fin les suspects
  laisses en place ( troncations « ... », guillemets non
  apparies, « Benierii », « la cova », pages trop brouillees ) a
  revoir a la main page CLRE a l appui. tools/da_ocr/da_verbes.json
  reste l extraction brute, non corrigee. A lancer apres le
  renommage da_rename.py, puis committer la base.
- **Lot 112, la conjugaison s habille pour la tablette ( code seul )**
  : la marge du panneau passe a 16 px du bord de la fenetre ( les
  rangees de boutons, les titres de categorie et les filets ; les
  cibles de 52 px ne bougent pas : sur un ecran tactile le doigt
  derive pres du bord, un appui rate tombe dans la marge ) ; l ecran
  de conjugaison, toutes langues, plafonne son contenu a 1220 px (
  Center + ConstrainedBox : la fenetre s etire, la barre de
  recherche et la table ne suivent pas ) ; l auxiliaire et le groupe
  s affichent comme le francais quand la langue en use : haben ou
  sein pour l allemand ( pas de groupe a signaler ), haber et 1a/2a/3a
  pour l espagnol, avere ou essere et la conjugaison pour l italien,
  ter et le numero pour le portugais ( les verbes en -por gardent
  leur 2a latine ), a avea et I/a II-a/a III-a/a IV-a pour le
  roumain ( a bea conjugue comme la premiere, la regle des -ea cede
  devant lui ) ; le polonais et le tcheque classent par aspect et ne
  changent pas ; les petites cartes de temps portent une ombre (
  BoxShadow 0x2b, flou 5, decale de 1,5 ) ; les cartes se rangent en
  rangees equilibrees, le text-wrap: balance du texte applique aux
  cartes : quatre par rangee pour le francais et le roumain, trois
  pour les autres, et jamais une de moins quand la fenetre
  retrecit — la rangee se divise par deux ( _perRow par langue,
  _rowCounts equilibre et refuse un compte interdit : huit temps
  francais font quatre et quatre, jamais trois, trois et deux ), la
  largeur des cartes se mesure une fois par verbe au TextPainter (
  le passage ne se rejoue pas a chaque frappe ) ; l ascenseur du
  bureau ne recouvre plus rien : la table de conjugaison, les
  reglages, les informations et la liste HSK gardent 12 px de marge
  a droite pour le pouce ( 6 px dessous pour la liste horizontale
  des villes de la meteo ), le panneau lateral est deja degage par
  sa nouvelle marge. TESTS OK: 158 ( les en-tetes des cinq langues
  passent au controle : haber 1a, freir 3a, venire essere 3a, ter
  1a, haben sans groupe, les quatre groupes roumains ).
- **Lot 111, europe lisible : les iles sous la Corse et les points
  interieurs sautent ( code seul )** : l icone Europe garde six
  dessins, le continent uni ( le Jutland coud a la marche cotiere ),
  la Grande-Bretagne, l Irlande, la Sicile, la Sardaigne et la Corse
  ( make_card_icons.py : l aire d un anneau se pese en degres carres
  plomber par le cosinus de la latitude moyenne, les anneaux plus
  petits que la Corse sortent de la boite du continent ; ce qui
  reste des frontieres terrestres jamais dessinees pareil des deux
  cotes — enclaves ( Bosnie, Andorre, Liechtenstein ) et lambeaux de
  couture — vit cache dans la masse terrestre, drop_nested le jette :
  une chaine dont tous les points s abritent dans une autre chaine
  gardee, ou a moins de 0,002 degre de son contour, n est pas une
  cote ; le seuil se pilote par EPS, la Corse reste par construction
  ) ; plus de points isoles dans les mers ni de griffures dans
  l interieur du continent, le panneau gagne en lisibilite sans
  perdre une seule terre exploitable a cette echelle.
- **Lot 110, europe aux seules cotes, compresseur PDF repris, icones
  en documents SVG** : l icone Europe perd ses frontieres interieures,
  seules les bordures terre/mer restent ( make_card_icons.py : les
  aretes des anneaux de geo.db sont arrondies et comptees, une arete
  partagee par deux pays est une frontiere et saute, une arete en
  simple exemplaire est une cote ou une coupe du cadre et reste ;
  les fragments sous-pixel disparaissent apres simplification,
  46 chaines ) ; le compresseur PDF passe par compute et une
  fonction de premier niveau _encodeJpeg ( l Isolate.run ecrit dans
  l etat de l ecran fermait sur l arbre des elements, un completer
  non envoyable soulevait « Illegal argument in isolate message :
  object is unsendable », le message record reste envoyable ) ;
  les trois icones de cartes existent desormais en documents de
  travail SVG dans assets/icon ( france.svg, europe.svg, monde.svg,
  meme geometrie que lib/cards_icons.dart, non embarquees dans
  l application ).
- **Lot 109, habillage du panneau et des icones, compresseur PDF
  diagnostique ( code seul )** : le panneau laterale passe au degrade
  bleu clair ( dbeafe vers bfdbfe, bordure 93c5fd, le theme sombre
  ne change pas ) ; l ombre des drapeaux du panneau entoure les
  quatre cotes ( Offset.zero au lieu du decalage vers le bas ) ;
  l icone Europe se recadre : l ouest du Portugal et de l Irlande,
  le nord des Shetland, le sud de l Espagne, et a l est une limite
  des etats baltes a la mer Egee choisie pour remplir l icone (
  Scandinavie, Islande, Crete, Bielorussie, Ukraine, Roumanie et
  Turquie restent hors cadre, 73 anneaux ) ; l icone France se
  centre sur la seule France metropolitaine, la Corse dessinee sous
  le cadre sans deplacer le centrage, l echelle recule juste assez
  pour la garder dans l icone ( make_card_icons.py, regenerate ) ;
  le compresseur PDF interroge les capacites du plugin avant de
  ratisser ( garde canRaster : un plugin absent laissait la roue
  tourner sans fin ni message, l erreur se lit desormais ) ; les
  messages d erreur du compresseur, de la meteo et des reglages
  deviennent selectionnables, celui de la meteo porte la cause (
  l exception ) a cote du texte traduit.
- **Lot 107, l atelier eclate en neuf bases et le workshop supprime (
  code et scripts )** : tools/workshop.db ( 81 Mo, toutes langues )
  et tools/workshop.py quittent le depot ( l historique git les
  garde ) ; les neuf bases conjugation_{xx}.db deviennent l atelier
  editable, la table definitions passe au format du payload (
  etiquette = nom de la source, texte integral ; les source_id de
  l atelier sont conserves par verbe et rang : 173 348 sens, 0 sans
  source ; 11 lignes vides hors payload disparaissent : transvect
  en, dix graphies pl ), les colonnes added ( dates d ajout par lot )
  disparaissent des tables verbs et definitions ; tools/workbench.py
  ( verify, export, import, stats ) gere chaque base : l export
  regenere payload, les cles de conjugaison de raw.json et
  assets/db/sources.json ( la liste des 21 sources, chargee par
  l app qui bloque si une base cite un id inconnu ) ; tools/
  reconcile_defs.py fait la migration unique ; tools/build_db.py ne
  construit plus que geo.db et recopie hsk.db ; tools/classes.py
  balaie les neuf bases ; verify bloque si les neuf bases ne
  portent pas le meme schema ou si les sources divergent ;
  TESTS OK : 152, comptes inchanges : en 17 147, fr 8 467, es 8 721,
  de 4 117, it 11 968, pt 5 809, pl 9 049, cs 4 134, ro 6 640 ;
  les bases binaires migrees se committent localement
  ( python3 tools/reconcile_defs.py ) avec sources.json.
- **Lot 106, gravure des blocus dans les donnees ( code et scripts )**
  : les filtres des lots 101 a 105 ( 3 420 verbes, _duplicates et
  _enDrops de lib/conj/engines.dart ) ne sont plus seulement des
  blocus au chargement, ils sont graves dans les donnees : raw.json
  perd les segments, les definitions et les vsrc des 3 420 graphies
  mortes ( sauvegarde integrale dans tools/drops_backup.json ),
  l atelier tools/workshop.db perd les memes lignes, grave en place
  par tools/engrave_drops.py atelier et jamais re-importe ( l import
  detruirait les 21 sources, environ 800 sens et 9 938 attributions
  que raw.json ne transporte pas ) ; la colonne verbs.comment apparait
  dans l atelier et dans les bases par langue, les 44 graphies
  rectifiees de 1990 ( « trainer », « bruler », « couter »,
  « entrelouer », « contrattaquer »... ) restent et portent le
  commentaire « Orthographe post-1990 » ; les definitions des verbes
  standards que le lot 103 gardait mal definis sont restaurees (
  anglais : « dose », « loose », « peak », « hurdle », « keel »,
  « rook », « clout », source « projet » ; « rain » et allemand
  « stutzen » portaient deja de vraies definitions ) ; 239 pronoms
  italiens perdus de raw.json ( « accalorarsi », « accasciarsi »... )
  sont recuperes de test/data.json, cote brut et cote atelier ; les
  10 coquilles polonaises vides ( « stawić », « zbić »... ) restent
  dehors, assertion pl : 10 defs manquantes ; le filtre du moteur
  reste en place comme filet de securite ; tools/
  regen_test_data.py regenere test/data.json depuis le raw grave ;
  TESTS OK : 152, comptes inchanges : en 17 147, fr 8 467, es 8 721,
  de 4 117, it 11 968, pt 5 809, pl 9 049, cs 4 134, ro 6 640,
  0 sens sans source ; les bases binaires se reconstruisent
  localement ( engrave_drops.py raw, puis atelier, puis
  regen_test_data.py, puis build_db.py ) et se committent avec
  raw.json, data.json et workshop.db.
- **Lot 105, chasse aux marqueurs oublies du premier audit ( code seul )**
  : la passe du lot 103 ne lisait que les etiquettes obsolete/archaic
  /dated/nonstandard/misspelling en tete de definition ; ce lot balaie
  les marqueurs restants : 166 entrees ignorees au chargement,
  portugais 131 ( les graphies pre-reforme signalees « pre-reform
  spelling ( used until 1911/1943/1990 ) » : « crear », « collar »,
  « accusar », « efectuar », « activar », « metter »... et la graphie
  prescrite jamais appliquee « precindir » ), espagnol 12 ( « creyer
  », « subjectar », les formes rares corpus-mortes « embabucar »,
  « fedatear »... ), italien 7 ( l ancien « occidere », les variantes
  corpus-mortes « soprastampare », « onrare »... ), roumain 6 ( les
  « alternative form of » gloses oublies du lot 104 : « horcăni »,
  « hărăci »... ), allemand 3 ( « plazieren », « numerieren »,
  « schneuzen », graphies non standard avant la reforme ), polonais 3
  ( « adjustować », « adjutantować », « foljować », pre-1936 ),
  francais 3 ( « havoir », « sacagner », « épatter » ) et anglais 1
  ( « clowd », Early Modern ) ; la methode garde le seuil strict du
  lot 104 : une variante marquee rare/uncommon/regional ne disparait
  que si aucune forme flechie n apparait dans le corpus OpenSubtitles
  ( le portugais verifie sur les listes europeenne et bresilienne ),
  les vivantes restent : « transplantar » ( es ), « contentarsi » (
  it ), « dialog », « exam », « burglarise » ( en ), « substanciar
  »... ; les graphies rectifiees francaises « post-1990 » ( « trainer
  », « bruler », « couter »... ) et les standards regionaux vivants
  ( US/GB, suisse, bresilien/europeen ) restent aussi, la def les
  marque variantes d un jumeau present mais elles sont en usage ;
  1 assertion ciblee s ajoute ( total 152 ) ; comptes : en 17 147,
  fr 8 467, es 8 721, de 4 117, it 11 968, pt 5 809, pl 9 049, cs 4
  134, ro 6 640, les bases binaires restent inchangees.
- **Lot 104, tri corpus des variantes « alternative form of » ( code seul )**
  : le lot 103 laissait les variantes que leurs definitions marquent
  comme « alternative form of » d un autre mot present ; elles sont
  triees par la frequence des sous-titres ( corpus OpenSubtitles 2018,
  listes hermitdave/FrequencyWords, le portugais verifie sur les
  listes europeenne et bresilienne ) : la variante est ignoree au
  chargement quand aucune de ses formes flechies n apparait dans le
  corpus ; 772 entrees disparaissent : anglais 7 ( « stymy »,
  « rarify », « zombiefy »... ), francais 26 ( « abandouner »,
  « subtendre », « alcoholiser », « écarbouiller »... ), espagnol 79
  ( « anihilar », « manutener », « lambear », « dezmar »... ),
  italien 444 ( « abondare », « iudicare », « hospitare », les
  prefixes sopr-/sovr- et trans-/tras-... ), portugais 46 ( « startar
  », « atenazar », « apoupar »... ), allemand 21 ( « hupfen »,
  « rören », « kebbeln », les -ieren avant 1902... ), roumain 133
  ( « micșura », « îmbla », « coprinde »... ), polonais 7 et tcheque
  9 ( nouvelle cle « cs » ) ; les variantes vivantes restent :
  « appeller » ( fr ), « resbalar » ( pt, bresilien ), « schmooz »,
  « advertize » ( en ), « laudare » ( it )... ; 1 assertion ciblee
  s ajoute ( total 151 ) ; comptes : en 17 148, fr 8 470, es 8 733,
  de 4 120, it 11 975, pt 5 940, pl 9 052, cs 4 134, ro 6 646, les
  bases binaires restent inchangees.
- **Lot 103, chasse aux anciennes orthographes ( code seul )** : les
  neuf bases contenaient des graphies passees que leurs definitions
  marquent comme forme obsolete, archaique, datee, non standard ou
  fautive d un autre mot present ; elles sont ignorees au
  chargement : anglais 688 entrees ( _enDrops passe a 1 915 :
  « beholde », « chuse », « shew », « supercede », « teeth », « judg
  », « imagin », « examin »... ), francais 28 ( « doubter » (=
  douter ), « déjeûner » d avant 1990, « oevrer » (= oeuvrer),
  « sursoir », « failler »... ), espagnol 143 ( « bolver »,
  « comprehender », « captivar »... ), portugais 88 ( « durmir »,
  « analizar », « soffrer », les -isar pre-reforme... ), allemand 77
  ( les -iren et -ieren pre-1902, « beurtheilen », « vertheidigen
  »... ), roumain 191 ( surtout les graphies pre-1993, « sii »,
  « frângi », « preferi »... ), italien 10 et polonais 5 (
  « lubieć » sans l accent ) ; les verbes standards dont la
  definition ne garde qu un sens de variante restent ( anglais
  « rain », « dose », « loose », « peak », « hurdle », « keel »,
  « rook », « clout », allemand « stutzen » ) : leurs definitions
  sont a retablir a l atelier ; les variantes modernes «
  alternative form of » ( US/GB, regionales ) et les mots anciens
  qui ne sont pas des graphies variantes ( « thou », « keck »,
  « swike » ) restent aussi ; bug moteur : le filtre des doublons ne
  s appliquait pas au polonais, tcheque et roumain, dont les
  entrees portent des champs « : » et contournent le filtre de
  ConjSet.from, la branche de chargement dediee filtre desormais ;
  la coquille « abrem » de abrir signalee au lot 98 etait deja
  couverte par la regle de l imperatif du lot 99 ; 8 assertions
  ciblees s ajoutent ( total 150 ) ; comptes : en 17 155, fr 8 496,
  es 8 812, de 4 141, it 12 419, pt 5 986, pl 9 059, ro 6 779,
  les bases binaires restent inchangees.
- **Lot 102, icone et lexique anglais ( code seul )** : le dessin
  vectoriel de l icone de l application est remplace par la nouvelle
  version ( le SVG du depot reste la seule source,
  tools/make_icon.py rasterise vers les plateformes sur la machine de
  l auteur ) ; l audit du lexique anglais ignore desormais 1 227
  entrees au chargement : les mots frequents du corpus OpenSubtitles
  ( seuil 100 ) qu aucune forme conjuguee n accompagne ( « lifeboat
  », « they », « about »... ) et les graphies obsolete ou
  alternatives dont l entree moderne existe ( « acknowledg »,
  « joyn », « preferr », « liek »... ) ; les verbes rares mais
  reels trouves parmi les candidats restent ( « resum », « defin »,
  « adulter », « entwin » ) ainsi que les archaiques et dialectaux
  ( « thou », « keck », « mardle », « swike » ) ; la grille de « lie
  » montre desormais les deux sens cote a cote ( « lay/lied », «
  lain/lied » ) ; deux scories allemandes ( « crèmen », «
  apérölen » ) sont ignorees elles aussi ; le scan permanent couvre
  desormais la grille anglaise ( preterit et participe remplis,
  sans stem double ) et 5 assertions ciblees s ajoutent ( total 142
  ) ; l anglais passe de 19 070 a 17 843 entrees, les bases binaires
  restent inchangees, l atelier pourra graver les filtres.
- **Lot 101 de la deuxieme chasse aux conjugaisons ( code seul )** : le
  fichier test-binaire.tmp pousse par erreur au lot precedent est
  supprime du depot ; le verificateur exhaustif balaie 4 445 536
  cellules : l imperatif italien de cogliere et togliere et l imparfait
  portugais de trazer avaient perdu les marqueurs de formes entieres
  de leurs modeles ( « coglicogli », « traztrazia » ), le moteur marque
  desormais un champ entier quand aucune piece ne porte le marqueur ;
  le subjonctif et l imperatif archaiques de dar ecrivaient « des » et
  « den » avec l accent du vieil espagnol, seul « dé » le garde (
  « estés » et « estén » de estar restent intacts ) ; le modele de
  descollar portait un trema illegal apres le c ( « descuello » ),
  degollar garde le sien ( « degüello » ) et les verbes en -guar
  gardent le trema devant e et i seulement ( « aguo, agua, agüe,
  agüé » ) ; les doublons de graphies des bases binaires sont
  ignorees au chargement : 11 francais en ligature latine
  ( « prætendre » ), 10 portugais d avant la reforme de 1990
  ( « agüentar », « agùentar » ) et 2 espagnols en cedille archaique
  ( « almorçar », « çabullir » ), les graphies modernes restent ; la
  paire tcheque « těžknout / ztěžknout » ecrivait le caron avec un
  breve dans les donnees de conjugaison, le moteur le corrige au
  chargement ; 11 assertions ciblees s ajoutent ( total 137 ) et le
  scan permanent refuse desormais le trema illegal et le breve tcheque ;
  l analyse du lexique anglais ( environ 1 322 entrees parasites
  probables, troncations comme « resum » ou « defin », « lie » sans
  lay/lain ) et deux entrees allemandes absurdes ( « crèmen »,
  « apérölen » ) restent pour l atelier, elles vivent dans les bases
  binaires.
- **Lot 100 de la deuxieme chasse aux conjugaisons ( code seul )** : les
  corrections se deduisent du moteur quand les donnees restent
  muettes ; l italien affichait la citation litteraire des composes
  pronominaux sur toutes les personnes ( « sono lavatosi » ), les
  2 498 verbes clitiques retrouvent le pronom devant l auxiliaire
  et l accord du participe ( « mi sono lavato », « ci siamo lavati »,
  « me la sono cavata », « gliel ho fatta » avec l elision ), le
  passe infinitif portait la premiere personne de l auxiliaire au
  lieu de son infinitif ( « ho parlato » devenait « avere parlato »,
  « essersi lavato », « avergliela fatta » ) ; le meme defaut
  touchait l espagnol et le portugais ( « ha amado » devient
  « haber amado », « habersela freido » avec le clitique et son
  accent, « tenho falado » devient « ter falado » ) ; l imperatif
  espagnol des quatre verbes pronominaux que la base laissait vide
  se derive de la base simple avec l accent ecrit qui suit le
  decallage de la syllabe tonique ( « aleg-rate » ecrit avec l
  accent, « aleg-remonos », « aleg-raos » sans accent, « dig-nate »,
  « ilumi-nate », « ilumi-nese » ), les composes des combinaisons
  idiomatiques espagnoles remettent le clitique devant l auxiliaire
  ( « me la he freido », « le he chingado » ) ; les 17 participes
  italiens que le generateur laissait vides sont restitues
  ( famille « volto », « striso », « permasto », « sospinto »,
  verifications Treccani, Crusca et Wikizionario, « suggere » reste
  vide : son participe ne s emploie pas ) ; l allemand abandonne
  les deuxiemes personnes archaiques « lasest » et « assest »
  ( « last », « asst » ecrit avec son s z ) ; le participe francais
  « ete » remplit les quatre cases de sa ligne ( invariable ) ; le
  balayage des 60 402 verbes passe au test permanent avec le refus
  des accents toniques italiens, 18 assertions ciblees de plus
  ( 126 au total ) ;
- **Lot 99 de la grande verification des conjugaisons ( code seul )** : les
  60 402 verbes conjugues des huit langues a modele passent au balayage
  complet ( plus les 19 070 verbes irreguliers anglais ), le constat :
  l italien de la base ecrivait l accent de dictionnaire sur la syllabe
  tonique dans presque tous ses modeles ( « vizio » s affichait avec un
  accent grave sur sa premiere syllabe, « scompa- » tonique dans le
  participe, tous les temps composes touches ), le moteur depouille ces
  accents parasites et ne garde que les accents finaux legitimes
  ( la troisieme personne de essere, les futurs, « puo » ), l accord du
  pluriel avec essere revient dans les temps composes ( « siamo
  scomparsi » ), l imperatif portugais de voce et voces suit le present
  du conjuntivo ( tocar : « toque », « toquem », ir : « va », « vao » ),
  le gerondio espagnol pronominal porte son accent ecrit et son
  clitique attache ( « alegrandose » avec l accent ecrit sur le
  a du suffixe ),
  les cellules tiret des donnees ne s affichent plus et un participe
  vide ne laisse plus d espace trainant apres l auxiliaire ( francais
  deffectif « chaloir » ) ; le test ajoute un balayage des 60 402
  verbes qui refuse toute cellule tiret ou mal coupee, plus 9
  assertions ciblees ( italien « vizio » et « siamo scomparsi »,
  portugais « toquem », espagnol « alegrandose » et « tinendo »,
  francais « chaloir » et « eclore » ) ;
- **Lot 98 des pieges de conjugaison ( code seul )** : audit des 9 langues
  sur les verges piege connus, cinq corrections moteurs : les champs de
  formes entieres marques « ! » sur la premiere personne ne collent plus
  le radical devant les autres ( italien « avhai », portugais
  « dormdormes », « estar »... restaures sur toutes les personnes ), le
  gerondio espagnol garde son radical ( « llegando », « durmiendo » ),
  le participe passe compose francais reste invariable avec avoir
  ( « avons aime », « avons eu », « avons ete » ; l accord reste avec
  etre ), le Konjunktiv II allemand sans modele propre devient la
  periphrase « wurde » ( et non une copie du futur I ), et le feminin
  tcheque du passe et du conditionnel perd son espace parasite
  ( « psala jsem » ) ; 13 assertions de non-regression ajoutees au test ;
- **Lot 97 de l ombre des drapeaux ( code seul )** : l encadre bleu autour des drapeaux du panneau laisse place a une ombre porte discrete ( noir a 25 %, flou 3 px, descente de 1.5 px ), le champ du drapeau garde sa taille 30x20 et la hauteur reste la meme pour tous les pays ;
- **Lot 96 de l icone sous Linux ( code seul )** : tools/make_icon.py installe aussi l icone sous Linux, le systeme qui n a pas de dossier runner pour l icone : les lanceurs de 16 a 512 px entrent dans le theme hicolor de l utilisateur ( ~/.local/share/icons/hicolor/<taille>x<taille>/apps/lestang_outils.png ), le fichier linux/runner/my_application.cc du runner recoit la ligne gtk_window_set_icon_name( window, "lestang_outils" ) inseree devant gtk_window_set_title ( le patch ne s applique qu une fois, la fenetre prend l icone du theme a l ouverture ), et une entree .desktop ecrite dans ~/.local/share/applications/ nomme la meme icone pour les menus des environnements de bureau ( l Exec pointe vers le paquet de build/linux/x64/release/bundle quand il existe, sinon vers le nom lestang_outils attendu dans le PATH ) ; les cinq plateformes s installent d un seul lancement du script ;
- **Lot 95 de l installation de l icone sur les quatre plateformes ( code seul )** : tools/make_icon.py n imprime plus de conseils a suivre a la main, il installe lui-meme l icone dans chaque dossier de plateforme qu il trouve a cote du depot ( les runners windows/, android/, ios/ et macos/ sont generes par flutter create et vivent hors depot, l icone elle-meme est binaire et ne passe pas la passerelle GitHub du bac a sable ) : windows/runner/resources/app_icon.ico remplace le fichier du runner, android/app/src/main/res/mipmap-mdpi a xxxhdpi recoit ic_launcher.png et ic_launcher_round.png, macos/Runner/Resources/app_icon.icns recoit un conteneur icns ecrit a la main ( entrees PNG embarquees 16 a 1024 ), ios/Runner/Assets.xcassets/AppIcon.appiconset/ recoit toutes les tailles que son Contents.json nomme ( la taille en pixels d un fichier est la taille de son entree fois son echelle, 20 a 3x = 60, 83.5 a 2x = 167 ), le jeu classique du modele Xcode est ecrit si le dossier arrive sans lui ; le redimensionnement du rendu maitre passe a la moyenne d aire ponderee a n importe quel rapport ( l ancienne division entiere echouait sur 48 et 167 et echantillonnait le coin haut gauche ) ; apres git pull : python3 tools/make_icon.py installe tout, build/icon garde le rendu 1024 pour les boutiques ;
- **Lot 94 des trois icones du panneau et des drapeaux officiels ( code seul )** : le compresseur de PDF, les parametres et les informations quittent les icones Material pour les trois dessins de la maquette ( lib/panel_icons.dart : la feuille au coin plie avec les lettres PDF, l engrenage et son moyeu vide, le cercle d information et sa tige, memes traits et memes epaisseurs que le SVG, la couleur suit l IconTheme du bouton ) ; les drapeaux du panneau passent au drapeau officiel : l Espagne prend ses quartiers rouge quart jaune moitie rouge quart et ses armoiries simplifiees a l echelle du drapeau ( chateau de Castille sur lion de Leon ), le Portugal sa sphere armillaire et son ecusson aux cinq besants bleus, tous les drapeaux ont la meme hauteur ( champ 30x20 dans un cadre 33x23 ) et l encadre bleu du site remplace les coins arrondis ;
