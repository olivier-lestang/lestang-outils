# Lestang Outils

Application multiplateformes (Windows, macOS, Linux, iOS, Android) issue du
projet web Vibetab : conjugaisons (9 langues), vocabulaire du chinois HSK
du standard 2021 (10 969 mots, pinyin, radicaux, traductions française et
anglaise, voix de l'appareil, ordre
des traits), cartes géographiques (France,
Union européenne, Monde, avec jour/nuit et cadrages outre-mer), météo
multi-sources (open-meteo, Météo-France, wttr, met.no, IPMA, JMA, NWS, BOM,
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
node tools/extract.js <chemin-du-projet-web>/web/ tools/raw.json
python3 tools/clean_en.py        # lexique anglais : filtre + doubles formes
python3 tools/dedupe.py            # aucun doublon, toutes langues
# comblement des verbes sans définition depuis les Wiktionary
# monolingues ( la collecte a déjà été faite, voir le bullet
# « Comblement des définitions manquantes » ) :
python3 tools/fill_defs.py tools/raw.json tools/wikt_defs.json tools/withdrawn_wikt.json tools/raw.json
python3 tools/build_pl_cs.py
python3 tools/build_ro.py
python3 tools/complete_natives.py tools/raw.json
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
#   python3 tools/reconcile_defs.py     # une seule fois : format de
#                                      # workbench.py + sources.json
# Flux d edition, les tables sont la source de verite :
#   ... editions SQL dans conjugation_xx.db ...
#   python3 tools/workbench.py export   # tables -> payload + cles de
#                                      # conjugaison de raw.json +
#                                      # assets/db/sources.json (
#                                      # n ecrit que ce qui a change )
#   python3 tools/regen_test_data.py    # test/data.json depuis le brut
#   python3 tools/workbench.py verify   # controle bloquant : schema
#                                      # des neuf bases, sources.json,
#                                      # payload, raw.json
# En cas de base perdue ( secours ) :
#   python3 tools/workbench.py import fr  # raw.json + sources.json ->
#                                        # la base ; classes a
#                                        # recalculer, commentaires
#                                        # non transportes
#   python3 tools/classes.py            # groupe/particularite des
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
`tools/dictionaries_pd.py`. Les scripts
`tools/filter_webster.py`, `parse_figueiredo.py`, `filter_figueiredo.py`,
`parse_petrocchi.py`, `parse_crusca.py` et `filter_italian.py` restent dans
le dépôt pour référence, avec les URLs des OCR des dictionnaires listées
plus bas.

Les langues polonaise (pl) et tchèque (cs) n'existent pas dans le moteur
web : leurs chaînes sont construites par `python3 tools/build_pl_cs.py`
depuis les listes déjà vérifiées `tools/pl_ok.json` / `tools/cs_ok.json`
(extraction kaiki/Wiktionary vérifiée forme par forme). Le roumain (ro) est
construit de la même manière par `python3 tools/build_ro.py` depuis
`tools/ro_ok_*.json` (table ro-conj complète du Wiktionary, formes copiées
verbatim).

La source de chaque verbe est stockée dans la base (ligne `vsrc` par langue :
la liste des verbes venus du Wiktionary, les autres venant du générateur
maison) et affichée sur chaque fiche de conjugaison. Pour la reconstruire
après une nouvelle extraction : extraire les données du moteur web **tel
qu'avant enrichissement** dans `tools/raw_orig.json`, puis lancer
`python3 tools/add_vsrc.py` avant `build_db.py`.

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
- **Lot 93 des retouches du panneau laterale ( code seul )** : le panneau demarre en haut a gauche de la fenetre ( la rangee qui le porte passe en crossAxisAlignment.stretch, le Row la centrait verticalement quand la fenetre offrait plus de hauteur que le contenu ), les drapeaux de conjugaison perdent le code de deux lettres et son badge fonce ( plainFlag() dans conjugation_icons.dart, le drapeau seul agrandi 30x20 comme celui du HSK ), la Roumanie s aligne sous la Pologne ( tableau deux colonnes cinq lignes, la deuxieme cellule de la derniere ligne reste vide ) et la Chine sous la Roumanie ( deux colonnes une ligne, meme colonne vide ), les icones hors drapeaux portent le bleu du site accorde ( #2563eb en theme clair, #60a5fa en theme sombre, la teinte du conteneur quand le bouton est selectionne ), les icones de cartes France Europe et monde suivent la meme couleur par l IconTheme ;
- **Lot 92 des icones de l application et des cartes ( code seul )** : l icone de l application entre au depot en source vectorielle ( assets/icon/app-icon.svg, le carre bleu degrade et le sigle blanc de l auteur ), tools/make_icon.py la rasterise en local sans dependance ( bibliotheque standard seule : rendu supersample 2048 px, degrade diagonal, carre arrondi et trace blanc parses du SVG, moyennes d aire vers 1024 px ) en build/icon/icon-1024.png, icon.ico 16 a 256 px pour le runner Windows et les mipmap Android, les binaires ne se committent pas ( le runner windows/ reste hors depot, remplacer windows/runner/resources/app_icon.ico et copier les mipmap-*/ic_launcher.png dans android/app/src/main/res/ ) ; les trois boutons de cartes du panneau du lot 91 quittent les icones Material pour des traces dedies : lib/cards_icons.dart ( genere par tools/make_card_icons.py, idempotent ) dessine la France metropolitaine avec la Corse et l Europe depuis les frontieres 1:10M de la base geo.db ( carte du monde, meme source que l ecran, passage Douglas-Peucker et mise a l echelle cosine comme la carte de France ), le monde comme un globe gradue ( cercle, meridiens et paralleles ), la couleur suit l IconTheme du bouton comme les autres icones ;
- **Lot 91 du panneau laterale personnalise ( code seul )** : le NavigationRail laisse place a un panneau laterale dessine pour l application, pleine hauteur depuis le haut de la fenetre, la barre au degrade ne couvre plus que la zone de l outil et porte le nom complet de l outil selectionne ( Conjugaison francaise, HSK, Carte de France, Carte de l Europe, Carte du monde, Meteo, Recherche, Raccourcis, Compresseur de PDF, Mot de passe, Parametres, Informations ), les titres redondants disparaissent de l ecran de conjugaison et de la tete des cartes ( le bouton plein ecran reste en haut a droite ), le panneau groupe les outils en categories separees par des lignes horizontales ( Conjugaison neuf drapeaux deux par ligne, HSK et son drapeau chinois dessine en CustomPaint, Cartes trois par ligne, Internet meteo recherche signets trois par ligne, Outils compresseur PDF avec l icone PDF sur fichier et mot de passe, Reglages parametres et informations deux par ligne ), chaque bouton offre une cible tactile de 52 px, l icone centree, le nom court dessous et le nom complet en infobulle, le reglage de l ordre des cartes ne deplace plus la navigation ( le panneau garde l ordre du registre, le reglage reste dans l ecran ), les vingt-deux nouvelles cles du glossaire ( noms courts, titres d outils, categories ) entrent dans les huit ARB et lib/l10n.dart se regenere par tools/arb_to_l10n.py ;
- **Lot 90 des trois quarts de l ecran pour les ecrans genereux ( code seul )** : la fenetre fixe de 1280x720 logiques montrait moins de contenu qu un ecran en pleine hauteur de 1080 pixels logiques, le constat vient du 27 pouces en 1440p de l auteur ; la fenetre ouvre desormais aux trois quarts de la taille utile de l ecran quand il offre plus de 1080 pixels logiques de hauteur ( 1920x1080 logiques sur un 27 pouces en 1440p, une marge reste tout autour, la fenetre se centre ), la pleine hauteur utile jusqu a 1080 pixels logiques et le repli 1280x720 en cas d ecran muet ne changent pas, l ecran Informations suit : le texte et la colonne fenetre a l ouverture des diagonales de 20 a 32 pouces indiquent les trois quarts de l ecran ;

- **Lot 89 du correctif de l ouverture en pleine hauteur ( code seul )** : le lot 87 appelait le constructeur de ScreenRetriever alors que la version 0.2.2 du paquet le garde prive, la construction Windows echouait au lancement, l appel passe par ScreenRetriever.instance et deplie la taille utile nullable ( getPrimaryDisplay et visibleSize rendent null en cas d ecran muet, le repli reste 1280x720 ) ;

- **Lot 88 du tableau des diagonales et des mises a l echelle ( code seul )** : la section « Taille de la fenetre » de l ecran Informations porte le tableau complet, neuf lignes de 8 a 32 pouces avec la diagonale en centimetres a la ligne suivante, la colonne fenetre a l ouverture a droite des diagonales puis quatre colonnes de definitions ( 1366x768, 1920x1080, 2560x1440, 3840x2160 ) remplies des mises a l echelle que Windows recommande, le 1366x768 n existe pas au-dela des portables de 16 pouces et ses cellules restent vides, le texte de la section precise que la recommandation varie un peu selon le fabricant, que la fenetre ouvre en pleine hauteur utile jusqu a 1080 pixels logiques et sinon en 1280x720, et qu Android reste hors de ce reglage ;

- **Lot 87 de l ouverture en pleine hauteur et du tableau de la fenetre ( code seul )** : l ouverture suit la hauteur de l ecran ( screen_retriever, taille utile barre des taches exclue ), un ecran qui offre au plus 1080 pixels logiques de hauteur ( 27 pouces en 1080p, 4K a 200 %, portable de 13 pouces a 125 % ) ouvre la fenetre sur toute cette hauteur utile, la fenetre se centre, les ecrans plus genereux gardent 1280x720 logiques ; l ecran Informations porte une section « Taille de la fenetre » avec un tableau des diagonales, definitions, mises a l echelle, tailles logiques et ouvertures correspondantes ( 27 pouces en 1080p, 1440p et 2160p a 150 et 200 %, 13 pouces en 1080p ) et la regle en clair ; Android ne connait pas de fenetre, il reste hors de ce reglage ;

- **Lot 86 de la fenetre en pixels logiques ( code seul )** : la taille initiale du gabarit Windows ( 1280x720 physiques dans le runner, un 27 pouces en 2160p l affichait deux fois plus petit qu en 1080p ) passe au paquet window_manager, l application ouvre sa fenetre en pixels logiques ( 1280x720 logiques, minimum 720x560 ) que le DPI du moniteur d accueil met a l echelle, la taille relative est la meme sur des ecrans de meme diagonale et de definitions differentes, la fenetre n apparait qu a sa taille definitive, le runner windows/ non commite n a pas besoin de changement ;

- **Lot 85 du tirage par les sources et de l atelier en anglais ( code seul )** : reprise du lot 84, le bouton Hasard ne lit plus l annee des etiquettes mais les tables definitions et sources de la base de langue ( remplies par build_db.py depuis l atelier ), le pool pioche les verbes portant au moins un sens d une source dont le nom ne contient ni Wiktionary ni Wiktionnaire ( les sens du projet comptent, l heuristique de l annee les excluait ), le tcheque et le roumain sans dictionnaire hors Wiktionaries retombent sur les verbes definis, le reglage « Definitions du Wiktionnaire uniquement » ne touche plus que l affichage de la carte ; l atelier tools/workshop.db passe aux noms anglais de ses tables et colonnes en miroir des bases de langue ( defs -> definitions, verbes -> verbs, verbes_lignes -> verb_lines, modeles -> models, vsrc -> verb_sources, nom -> name, caract -> characters, langue -> language, ligne -> line, rang -> rank, verbe -> verb, etiquette -> tag, texte -> text, id_source -> source_id, date_ajout -> added, groupe -> verb_group, particularite -> pattern, contenu -> content ), tools/migrate_workshop.py fait la migration unique ( a lancer apres git pull puis la base se committe ), les dix-sept scripts de tools/ qui parlent a l atelier suivent, les onze bases de assets/db/ se reconstruisent a l identique, aucune ne change ;

- **Lot 84 du bouton Hasard et des definitions du Wiktionnaire ( code seul )** : le tirage du bouton Hasard suivait toujours le pool des dictionnaires historiques alors que le reglage « Definitions du Wiktionnaire uniquement » ( defs-wikt-seules, ecran Reglages ) filtrait les sens historiques de la carte, un verbe tire pouvait donc paraitre sans definition ; randomVerb prend desormais un argument wiktionaryOnly et pioche parmi les verbes portant au moins un sens du Wiktionnaire quand le reglage est coche ( en anglais dans le code : _inWiktionary, pool _wiktVerbs mis en cache ), l ecran de conjugaison relit le reglage a chaque clic du de via _drawSetting ( egalement le tirage d ouverture de l ecran ) et les replis de secours du tirage restent inchanges ( langues sans dictionnaire historique, pool vide ) ;
- **Lot 83 des bases par domaine et du glossaire ARB ( code seul )** : la base unique lestang_outils.db se separe en onze bases de assets/db/, conjugation_xx.db pour les neuf langues de conjugaison ( la table payload, ex conj_raw, les quatre chaines compactes que l application lit, plus les tables normalisees de l atelier workshop.db pour la langue seule ), geo.db pour les cartes et les pays ( features, places, countries ) et hsk.db pour le chinois ( hsk_words, hsk_french, hsk_strokes ), toutes en noms anglais, chacune ouverte et recopiee au premier usage, la version passe a 1.6.0 ; tools/migrate_dbs.py fait la migration unique depuis l ancienne base, tools/build_db.py reconstruit tout depuis raw.json, l atelier et la base hsk.db ( sa propre source de verite ), les fichiers transport tools/hsk_*.tsv et tools/hsk_to_db.py disparaissent ; les traductions de l interface quittent le code ecrit a la main pour les fichiers ARB de lib/l10n/ ( huit langues, un fichier chacune, les cles gardent leur forme historique ), tools/arb_to_l10n.py regenere les huit blocs de lib/l10n.dart depuis les ARB, le tour complet rend le fichier identique.


- **Lot 82 du HSK dans la base ( code seul )** : le vocabulaire chinois demenage des constantes Dart ( 1,7 Mo de source ) vers la base embarquee : trois tables, hsk_mots ( niveau, hanzi, pinyin, radical, sens anglais, 10 969 mots ), hsk_francais ( 10 633 traductions du CFDICT ) et hsk_traits ( les medians des 2 970 caracteres en base 36 ) ; tools/hsk_to_db.py les remplit depuis les fichiers transport tools/hsk_mots.tsv, tools/hsk_francais.tsv et tools/hsk_traits.tsv, build_db.py l appelle aussi a chaque reconstruction, la version de la base passe a 1.5.67 ( l application recopie l asset a la premiere execution ) ; l ecran charge les trois tables en une passe a sa premiere ouverture, un message traduit dans les huit langues dit de lancer le script quand la base est trop ancienne ; la liste, l ascenseur, les colonnes et la boite des traits ne changent pas.
- **Lot 81 de la lecture courante ( code seul )** : la premiere generation du lot montrait la forme patronymique que le CC-CEDICT donne en tete de ses entrees ( 378 mots lisaient la majuscule du nom de famille, Bai ou San, alors que le mot commun se lit bai ou san ) et le sens anglais etait reste vide : la table regeneree prend la forme courante du mot, la premiere lecture en minuscules du dictionnaire, seuls les vrais noms propres gardent leur majuscule ( Beijing, China, Sunday, la Great Wall... 64 mots ) ; le sens anglais du CC-CEDICT remplit de nouveau sa colonne et la boite des traits ( jusqu a trois sens par mot ), le repli des majuscules de l ascenseur garde les noms propres sous leur lettre.
- **Lot 81 des traductions et de l ecriture au pinceau ( code seul )** : les lignes de la liste HSK gagnent quatre colonnes, le mot en hanzi simplifie, sa lecture en pinyin, sa traduction dans la langue de l utilisateur et le bouton haut-parleur ; les traductions anglaises viennent du CC-CEDICT ( licence CC BY-SA 4.0 ), les francaises du CFDICT revu par Chine Informations ( 10 633 mots sur 10 969, licence CC BY-SA ), les autres langues de l interface retombent sur l anglais ; la liste se trie par pinyin sans accents ( les voyelles tonales se replient sur leur lettre ) et une barre de lettres a droite saute au premier mot de la lettre, la lettre tenue grossit en bulle ; l ecriture des traits corrige le retournement vertical ( l axe y des medians de Make Me a Hanzi pointe vers le haut, la lecture retourne chaque ordonnee en 900 - y ) et le trait devient un pinceau simule : le profil enfle a l attaque, s effile a la sortie et resserre les traits courts en points en feuille, sur les medians d Arphic et non sur les contours reels du Kaiti ; l onglet Informations documente les sources.
- **Lot 80 du passage au HSK 3.0 ( code seul )** : le vocabulaire de la carte HSK quitte le programme 2.0 de 2012 pour le standard de 2021 ( Guojia Hanyu Jiaoyu Zhongwen Shuiping Dengji Biaozhun, GF 0025-2021 ) : 10 969 mots en sept onglets, 506, 750, 953, 972, 1 059, 1 123 puis 5 606, le dernier onglet porte les trois niveaux avances 7, 8 et 9 que la liste officielle publie ensemble ; le nombre de caracteres uniques passe de 2 632 a 2 970, tous couverts par la table des medians, 28 080 traits en tout ; le pinyin et le radical de chaque mot suivent, la recherche, le filtre par radical, la voix de l appareil et l ordre des traits ne changent pas ; les donnees vivent toujours en constantes Dart ( lib/hsk/hsk_data.dart et lib/hsk/hanzi_strokes.dart ), l onglet Informations documente le standard de 2021.
- **Lot 79 de la voix et des traits du chinois HSK ( code seul )** : les niveaux HSK 5 et 6 rejoignent les quatre premiers, 1 298 puis 2 500 mots, 4 991 en tout, chaque mot ecrit en hanzi simplifie avec sa lecture en pinyin et le radical de son premier caractere ; un bouton haut-parleur lit le mot avec la synthese vocale de l appareil ( paquet flutter_tts, licence MIT, aucune piste audio embarquee, la lecture reste muette et un message le dit quand l appareil n a pas de voix chinoise ) ; un clic sur un mot ouvre la boite de l ordre des traits : chaque caractere s assoit dans une case de copie au quadrillage en riz, les medians de Make Me a Hanzi ( depot skishore/makemeahanzi, polices Arphic PL KaitiM GB et UKai publiees sous la Arphic Public License ) s ecrivent trait par trait comme une main qui tiendrait le pinceau, le bouton rejouer relance l ecriture, le bouton ecouter lit le mot ; les medians des 2 632 caracteres du programme, passes par un Douglas-Peucker d epsilon 4 et ranges en base 36, vivent en constante Dart ( lib/hsk/hanzi_strokes.dart, 577 Ko ) ; un bouton radicaux ouvre la boite des 227 radicaux du vocabulaire avec leur nombre de mots, le radical choisi filtre la liste avec la recherche ; les libelles voyagent dans les huit langues.
- **Lot 78 du chinois HSK ( code seul )** : une carte HSK suit les conjugaisons dans le rail de navigation, le vocabulaire officiel des niveaux 1 a 4 du test de chinois ( Hanyu Shuiping Kaoshi, programme 2.0 de 2012 ) : 150 mots au niveau 1, 147 au niveau 2, 298 au niveau 3 et 598 au niveau 4, 1 193 en tout, chaque mot ecrit en hanzi simplifie avec sa lecture en pinyin ; quatre onglets, un champ de recherche filtre par hanzi comme par pinyin, le compte des mots suit le filtre ; les donnees vivent en constante Dart ( lib/hsk/hsk_data.dart ), l onglet Informations documente la source ( listes officielles compilees par le depot complete-hsk-vocabulary de drkameleon, licence MIT ) ; l ordre des cartes place desormais une carte nouvelle a sa place du registre, apres la derniere carte connue qui la precede, au lieu de la rejeter en fin de rangee.
- **Lot 77 du tirage au hasard ( code seul )** : le tirage ne pioche plus dans les verbes simplement definis mais seulement dans ceux qu enregistre un dictionnaire historique ; les etiquettes de source des definitions portent l annee de leur edition ( Littre 1872-1877, Academie 1932-1935, Webster 1913, Real Academia 1913-1914, Sanders 1876, Petrocchi 1887, Figueiredo 1913, Slownik warszawski 1900 ), jamais les sources Wiktionary ni le glossaire du projet, et le pool retient les verbes dont au moins un sens vient d une de ces editions ; l anglais passe de 19 070 a 2 575 verbes ( Webster ), l italien de 12 429 a 2 801 ( Petrocchi ), l allemand de 4 220 a 334 ( Sanders ), le polonais de 9 064 a 2 245 ( Slownik warszawski ), l espagnol de 8 957 a 5 297 ( Real Academia ), le portugais de 6 084 a 3 427 ( Figueiredo ), le francais de 8 535 a 7 045 ( Academie et Littre ) ; le tcheque et le roumain, dont toutes les definitions viennent du Wiktionary, gardent le pool des verbes definis du lot precedent.
- **Lot 76 du tirage au hasard ( code seul )** : le bouton "Un verbe au hasard" et le verbe d ouverture de l ecran de conjugaison ne piochent plus dans la liste complete des verbes conjugues mais seulement parmi ceux qui ont une entree au dictionnaire, une definition ; le pool se construit une fois au premier tirage ; l italien perd ses 240 verbes sans definition ( reclutare, discrepare, esorcizzare... ) et le polonais ses 10, les sept autres langues avaient deja chacune tous leurs verbes definis.
- **Lot 75 de la table des pays ( code + base a reconstruire )** : la base embarquee gagne une table des 255 pays et territoires de la norme ISO 3166-1 : code a deux lettres, nom anglais, population ( dernier decompte date ), langues officielles, monnaies, superficie en km2, indices telephoniques et drapeau en SVG ; les faits viennent de Wikidata ( licence CC0, qui cite les instituts statistiques nationaux ), les drapeaux de la collection flag-icons de lipis ( licence MIT ) ; sept corrections manuelles documentees dans tools/merge_countries.py ( anglais de fait des Etats-Unis, euro pour la France, espagnol de l Uruguay, francais de la Guadeloupe et de la Martinique, indices de sept petits territoires ), trois territoires sans drapeau ( Ascension, Sark, Tristan da Cunha ) ; la table voyage en code seul : tools/countries.json gele les donnees, tools/build_countries.py ecrit la table et passe la version de la base a 1.5.66 ( lancer le script comme world_borders_10m.py ), la classe Country et countries() lisent la table dans lib/database.dart, l onglet Informations documente les sources.
- **Lot 74 des boutons et des bulles des cartes ( code seul, base inchangee )** : les puces de la legende du site reviennent au-dessus des trois cartes, France, Union et monde : une puce par groupe de couches, allumee ou eteinte d un clic, la meme cle de preference que la boite de reglages ; l infobulle des villes separe ses lignes comme le site, le nom en gras, le statut ( Capitale, Prefecture, Sous-prefecture ) quand la donnee le connait, la population arrondie au millier ( 57 795 devient 58 000 ) et groupee selon les conventions de la langue d affichage, virgule en anglais, point en allemand, espace insecable en francais ; les 211 sous-prefectures de France rejoignent la carte depuis les donnees du site ( FR_SUBPREFS_STR, constante Dart, la base embarquee ne voyage pas ), point discret aux zooms serres, nom aux grands zooms, et le survol d une prefecture ou d une sous-prefecture lit la population de la ville du meme nom.

- **Lot 73 de la carte de l Union ( code seul, base inchangee )** : les lacs d Europe arrivent en deux niveaux de precision, les grands lacs de la feuille 1:50M de Natural Earth ( domaine public, 82 lacs, allumes d office ) et les lacs detailles de la feuille 1:10M ( 259 lacs, eteints d office pour epargner les machines modestes ), les deux dans les reglages de la carte, les donnees vivent en constantes Dart ( lib/maps/union_lakes.dart ) ; Guernesey et Jersey rejoignent la carte avec leurs vrais rivages 1:10M, et le survol des iles Anglo-Normandes nomme enfin l ile sous le doigt ; les triangles qui bavaient la Manche, la Pologne, la Finlande, le sud de l Oural et l ouest de la Turquie disparaissent : le seuil de saut qui decoupait les longues lignes legitimes ( frontieres maritimes, cordes des lagunes ) ne vit plus que pour l antimeridien du monde ; le survol lit la boite englobante de la forme avant le rayon, les anneaux qui se croisent ne repondent plus hors de chez eux ; les boutons du site reviennent au-dessus de la carte de l Union : zoom avant, zoom arriere, reinitialisation de la vue et reglages ; l onglet Informations documente les sources des cartes et les niveaux de precision.

- **Lot 72 des economies sur les machines modestes ( code seul, base 1.5.65 inchangee )** : la compression PDF n epingle plus le fil principal, le decodage PNG et l encodage JPEG tournent page par page dans un isolat, l interface reste vivante pendant le travail ; les couches et les points decodes des cartes restent en memoire apres le premier chargement ( six megaoctets pour les trois cartes, la masse de la base est la conjugaison ), revenir sur une carte ne relit plus ni ne redecode rien ; la rangee des horloges du monde se plafonne a cinquante villes, une derniere cellule compte les absentes ( traduite dans les huit langues ), et la rangee vit derriere son propre RepaintBoundary, la carte garde son raster au tick de la minute ; les controleurs de texte de la meteo et de la recherche se disposent enfin avec leur ecran, plus d ecouteurs qui survivent a la navigation.
- **Lot 71 du soleil remis a l heure ( code seul, base 1.5.65 inchangee )** : les heures de lever et de coucher du soleil se trompaient partout, dans la bulle des villes marquees comme dans la meteo ; la formule nourrissait l anomalie moyenne du soleil avec le numero du jour dans l annee au lieu du nombre de jours depuis 2000, le soleil se tenait ou il se tient debut janvier et chaque heure se lisait a des heures de distance ; la nouvelle methode derive le midi solaire local de la longitude, le corrige deux fois par l equation du temps sur une position solaire de basse precision, en deduit la declinaison puis le demi-jour, et rend UTC le lever et le coucher veritables ( la validation en Python redonne Pekin 07:13 et 16:51 le 28 novembre, la minute pres de la table du site ).
- **Lot 70 de la bulle enrichie et des regles lisibles ( code seul, base 1.5.65 inchangee )** : la bulle de survol d une ville marquee du monde devient l infobulle du site : la ville et son pays en gras sur la premiere ligne ( le pays dans la langue de l interface ), l horloge locale avec son fuseau entre parentheses ( le vrai fuseau IANA, l estimation par longitude garde son tilde ), puis l heure de lever et l heure de coucher du soleil de la journee de la ville, une icone par ligne, tout dans un gabarit unique ( worldCityBubble de lib/maps/world_clocks.dart ) ; le survol d une regle la nomme ( Latitude ou Longitude, traduit ), les traits de la regle de gauche entrent enfin dans la bande au lieu de recouvrir le rectangle, et les nombres des deux regles se posent au-dessus des traits au lieu de s y superposer ; le CustomPaint de la carte s isole derriere un RepaintBoundary, la couche lourde ne re-rasterise plus le reste de la fenetre a chaque retouche.
- **Lot 69 des regles reglables, des villes groupees et de la boite adoucie ( code seul, base 1.5.65 inchangee )** : les deux regles du globe quittent le rectangle de la carte, elles habillent maintenant deux bandes a gauche et au-dessus du globe, la longitude le long du bord superieur, la latitude le long du bord gauche, et un reglage unique du dialogue ( Regles ) les montre ou les cache ensemble, la geometrie du cache comme le survol en tiennent compte ; l arrivee de la boite flottante gagne un tres leger grossissement ( 97 puis 100 pour cent ) partage avec le fondu et le releve sur une courbe easeOutCubic de 300 ms, le contenu reste en cache raster pendant l animation ; le dialogue des villes marquees du monde se reecrit : un champ filtre les villes et les pays, les villes se groupent par pays, les pays et les villes se trient dans la langue de l interface, les noms des pays se traduisent par leur code ( lib/countries.dart, 198 pays en huit langues, repli sur le nom anglais ), la liste ne construit que les lignes visibles, et le cochage marche enfin : la boite travaille sur sa propre copie du lot cache au lieu du lot fige a l ouverture, chaque case persiste aussitot.
- **Lot 68 des regles du globe et de la boite flottante centree ( code seul, base 1.5.65 inchangee )** : deux regles habillent la carte du monde, la longitude le long du bord superieur, la latitude le long du bord gauche, un trait tous les 15 degres et un chiffre tous les 30, chaque graduation a la position exacte que la projection donne a son meridien sur l equateur et a son parallele sur le meridien central, la taille des chiffres ignore le zoom comme les etiquettes ; le survol et le clic lisent enfin la vraie boite de la carte : l InteractiveViewer impose a son enfant les contraintes de la zone, la carte peinte se tient centree dans une boite plus haute, les conversions du pointeur utilisaient la hauteur theorique de la carte et lisaient la latitude d un autre ocean, un NaN apparaissait sous la carte et la bulle parlait dans les parties vides de la fenetre ; la bulle ne vit plus que sur le globe lui-meme, les coins de l ovale et les marges grises se taisent ; la boite flottante des reglages se tient au centre de la hauteur de la fenetre et ses marges, sa largeur, son rayon, son ombre, sa duree et ses courbes vivent dans un gabarit unique ( FloatingBoxTheme de lib/floating_box.dart ), un seul reglage adapte toutes les boites de l application.
- **Lot 67 des boites flottantes detachees ( code seul, base 1.5.65 inchangee )** : les reglages de carte, les frontieres contestees, les villes marquees et le menu contextuel des raccourcis s ouvrent desormais dans une boite flottante commune ( lib/floating_box.dart ) : la plaque arrondie, ombree et limitee en largeur garde ses distances avec les bords de l ecran, le bas n est plus colle puis coupe par le bord inferieur ; l arrivee combine un fondu et un tres court releve sur une meme courbe easeOutCubic de 280 ms, plus douce que la montee lineaire de la feuille modal, le depart reprend easeInCubic ; les quatre appels a showModalBottomSheet vivent dans le nouveau composant, un seul endroit a regler pour toutes les boites.
- **Lot 66 de la bulle des cartes qui suit la souris ( code seul, base 1.5.65 inchangee )** : la bulle d information flotte au-dessus du pointeur et se deplace avec la souris comme l infobulle du site web, le texte se recalcule sous le curseur, la sortie de la carte la ferme, un clic l epingle trois secondes ; le texte de la bulle vit dans un Material transparent, le style par defaut de l overlay dessinait un double soulignement jaune sous chaque bulle ; le clic et le survol lisent la position dans la box du GestureDetector lui-meme, le pointeur retombe sur le point exact de la carte quelle que soit la facon dont l InteractiveViewer livre les coordonnees, et la ville la plus proche dans le rayon gagne, la premiere de la liste repondait avant la vraie ville ( Paris montrait Cordoba ) ; les groupes caches ne repondent plus, l entree de l overlay ne part qu une fois et son minuteur passe par une seule fonction de fermeture, l ecran ferme pendant les trois secondes ne fait plus tomber l assertion de l overlay.
- **Lot 64 du reveil sur la minute de l utilisateur et de la pause quand la fenetre se reduit ( code seul, base 1.5.65 inchangee )** : le ticker de la carte du monde ne compte plus une minute depuis l ouverture de l ecran, un minuteur a usage unique mesure ce qui separe l instant present de la prochaine frontiere de l horloge murale ( 60000 - millisecondes % 60000 ), la zone de nuit et le soleil basculent exactement quand la minute de l utilisateur bascule ; l ecran de carte et la barre d etat observent le cycle de vie de l application, methode multi-plateformes ( Windows, macOS, Linux, Android ) : une fenetre visible mais sans le focus reste active, une fenetre reduite ( hidden, paused ) annule ses minuteurs, son retour raffraichit l heure et la memoire aussitot ; la barre d etat passe de 2 a 5 secondes et compte un travailleur de plus pendant le chargement des tables de conjugaison, dont l analyse des quatre chaines brutes ( modeles, verbes, definitions, sources ) quitte le fil d interface pour un isolate.
- **Lot 63 de la sobriete energetique des cartes, pour les machines modestes** : le ticker de la carte du monde ne reveille plus le CPU toutes les 30 secondes, il ne tourne plus que sur la carte du monde, a la minute, et seulement si la zone de nuit, le soleil ou les horloges visibles ont besoin de l heure courante ; le chargement d une carte lance le decodage de toutes les couches et de tous les groupes de points en parallele ( Future.wait sur les isolates ) au lieu de les attendre l un apres l autre, l ouverture d une carte lourde se raccourcit et le CPU retourne au repos plus tot ; le faconnage des textes des etiquettes et pastilles passe dans un cache ( _shaped ), chaque nom de ville ou de station n est plus remis en forme a chaque image ; le trace des contours s elague a fort zoom, seuls les anneaux touchant l ecran partent vers le raster ( _StrokePiece et _visibleStroke ), les remplissages gardent leur chemin complet pour respecter les enclaves non nulles.
- **Lot 62 de la vitesse de la navigation des cartes et des workers ( code seul, base 1.5.65 inchangee )** : la geometrie projetee d une carte ( remplissages, contours, teintes des membres ) se construit une seule fois puis se cache a travers les frames et les instances du painter : chaque image de deplacement ou de zoom reprojetait auparavant tous les sommets des couches ( 440 000 projections par image sur le monde en 1:10M ), le cache ne reconstruit qu au changement de carte, de cadrage outre-mer, de centrage, de projection ou de frontieres contestees ; la largeur des traits suit toujours le zoom au moment du dessin. Le decodage des couches de la base passe dans un isolate ( lib/workers.dart ) : le fil d interface ne gele plus au chargement d une carte lourde et la barre d etat affiche deux workers pendant le chargement. Le docstring du script world_borders_10m.py suit le dossier tools/.
- **Lot 61 du renommage anglais des outils et des identifiants ( code et atelier, base 1.5.65 inchangee )** : le dossier outils/ devient tools/ et ses fichiers francais changent de nom, les references croisees des scripts et du README suivent ( extraire.js -> extract.js, construire_bdd.py -> build_db.py, nettoie_ocr2.py -> clean_ocr2.py, natifs_*.json -> native_*.json, traduits_*.json -> translated_*.json, frontieres_10m.py -> world_borders_10m.py, monde-frontieres-10m.b64.part* -> world-borders-10m.b64.part*, atelier.py -> workshop.py, brut.json -> raw.json, atelier.db -> workshop.db ). Dans lib/, le traducteur global trad() devient translate(), la variable des ecrans devient translator et _glossaires devient _glossaries ; les cles de la base ( carte, couche, frontieres ) et du glossaire restent des donnees et ne changent pas. Quatre fichiers trop gros pour la liaison ( atelier.db, brut.json, brut_orig.json, pl_ok.json ) se deplacent localement par git mv apres le pull ; pl_ok.json se restaure de l historique ( git checkout ).
- **Lot 60 de la precision des frontieres de la carte du monde ( base 1.5.65 )** : la couche frontieres du monde quitte la generalisation 1:110M du site pour Natural Earth 1:10M simplifiee a 0,008 degre : 3 992 anneaux fermes et 218 243 sommets ( vingt fois les 10 562 d avant ), segment median de 0,054 degre contre 0,71, ecarts de simplification sous 0,008 degre ( moins d un kilometre ), les trous gardent leur orientation pour le remplissage. La base embarquee ne voyage pas en binaire par la liaison : tools/world_borders_10m.py regenere la couche dans assets/lestang_outils.db depuis les fragments tools/world-borders-10m.b64.part* ( python3 tools/world_borders_10m.py ), passe la meta et databaseVersion a 1.5.65 puis compacte la base ; executer le script une fois puis livrer la base regeneree.
- **Lot 59 des libelles hors glossaire, du chinois traditionnel, de la meteo et du fond bleu ( code seul, base 1.5.64 inchangee )** : tout libelle embarque passe par le glossaire : groupes et boites des reglages des cartes, styles et centrages du monde, frontieres contestees et leurs vues, villes marquees, infobulles des barres des cartes, barre d etat, codes meteo et noms des sources, traduits en anglais et en chinois, le francais reste le repli. Le chinois se decline en simplifie ( zh-Hans ) et traditionnel ( zh-Hant ), la langue systeme suit l ecriture de la plateforme. La meteo lit en celsius ( le service NWS servait du fahrenheit, qui faussait l affichage ), montre la lune quand la ville est dans la nuit et choisit son unite : le reglage degres Celsius ou Fahrenheit persiste a cote de la recherche. Le fond de la fenetre porte un degrade bleu clair du site, bleu-50 a bleu-200 en theme clair, bleu nuit en theme sombre, dans la fenetre comme en plein ecran.
- **Lot 58 du correctif de la barre d etat et de la traduction chinoise ( code seul, base 1.5.64 inchangee )** : le front-end Windows de Flutter n expose pas ProcessInfo de dart:developer : la memoire residente de la barre d etat est lue directement aupres du systeme, GetProcessMemoryInfo de psapi sur Windows via dart:ffi, /proc/self/statm sur Linux et Android, 0 sinon ( la barre affiche alors les workers seuls ). L interface est traduite en chinois : septieme langue du reglage Langue ( 中文 ), glossaire zh complet, repli francais pour les libelles embarques hors glossaire.
- **Lot 57 du theme bleu, de la barre d horloge du monde et de la barre d etat ( code seul, base 1.5.64 inchangee )** : la famille de couleurs de l application passe du violet par defaut de Material 3 au bleu clair du site web ( PATCH213 de styles.css ) : le scheme deriver de la graine #3b82f6 habille chips, curseurs, commutateurs et boutons des deux themes, la barre de titre des deux fenetres porte le degrade du web ( #2563eb, #3b82f6 puis #60a5fa en diagonale, texte blanc ). Le rectangle derriere le globe du monde est grise : en Equal Earth le degrade ocean ne peint plus que l interieur de l ovale ( les quatre coins restaient ocean ), le gris suit le theme clair ou sombre. La barre du haut du monde suit l ordre du web : curseur des demi-heures, heure, fleche du jour precedent, date seule sans icone, fleche du jour suivant, retour au present, reglages ; le calendrier borne a l annee disparait, les fleches traversent le passage de l annee. Une barre d etat s ajoute au pied des deux fenetres : la memoire residente du processus ( currentRss ) et le nombre de workers ( l isolat principal plus les isolats de fond que l application lancera ) rafraichis toutes les deux secondes. Code Dart uniquement, base embarquee inchangee.
- **Lot 56 ter de corrections visuelles de la carte du monde ( code seul, base 1.5.64 inchangee )** : les pieces coupees a la couture ( ringClip ), la grille et les fuseaux arrivent dans la fenetre du centrage ( center - 180 a center + 180 ) mais etaient re-enroules une seconde fois par la fonction de recentrage : les deux meridiens de bord se repliaient l un sur l autre, des bandes entieres inversaient leurs couleurs, des lignes horizontales traversaient la carte en mode plat et les fuseaux horaires s empilaient sur une diagonale. Le plan ne recadre plus que les longitudes brutes ( villes, infobulle ), les pieces de la fenetre sont projetees telles quelles. L equateur, les tropiques et les cercles polaires ne se tracaient pas : leurs deux extremites brutes ( -180 et 180 ) sont le meme meridien une fois recadre, le parallele est maintenant echantillonne d un bord a l autre de la fenetre. Les frontieres des fuseaux perdaient leur latitude a l analyse de la chaine ( seul le premier nombre etait garde ), les vraies limites Natural Earth s affichent. Le trait des frontieres peut etre eteint seul : les continents restent peints, seul le contour suit le commutateur. Le point du soleil et les pointilles contestes subsistent quel que soit le centrage. Code Dart uniquement, base embarquee inchangee.
- **Lot 56 des options du web pour la carte du monde ( code seul, base 1.5.64 inchangee )** : les options de la carte du monde du site web arrivent dans l application, reprises de js/monde/carte-monde.js. Le point subsolaire du soleil s affiche ( disque jaune a liseré sombre ), l equateur en trait plein et les tropiques et cercles polaires en pointilles suivent le style choisi, les fuseaux horaires de Natural Earth se tracent en tiretes avec la meme coupe a la couture que les frontieres ( ringClip ), la projection Equal Earth ou equirectangulaire plate se choisit par un commutateur, huit frontieres contestees s ouvrent dans leur propre boite ( Crimee, Cachemire et Aksai Chin, Taiwan, Sahara occidental, Kosovo, Chypre, Golan, Essequibo ) : chaque vue choisie efface le trait solide de la zone et le remplace par des pointilles, le centrage corrige Oceanie a 150 E ( PATCH125 du web ). La liste des villes marquees etait celle d Europe par erreur : elle est remplacee par WM_CITYLIST du web, 500 villes du monde. Les horloges des villes marquees s affichent sous le curseur des demi-heures : zones IANA reelles ( package timezone, heure d ete comprise ), repli sur la longitude marque d un tilde, tri ouest en est puis nord en sud, mise a jour toutes les trente secondes tant que l utilisateur n a pas choisi son instant. Code Dart uniquement, donnees et base embarquee inchangees.
- **Lot 55 de l anglicisation du code et de la couture antiméridien du web ( code seul, base 1.5.64 inchangee )** : les repertoires, fichiers, classes, fonctions et commentaires passent a l anglais dans toute l application ( lib/bdd.dart devient lib/database.dart, lib/registre.dart lib/card_registry.dart, lib/sauvegarde.dart lib/backup.dart, lib/cartes/ devient lib/maps/, lib/ecrans/ devient lib/screens/, lib/conj/moteurs.dart et socle.dart deviennent engines.dart et core.dart ), les libelles affiches et les cles du glossaire restent en francais. La couture antiméridien du site web arrive dans la carte du monde : wmRingClip et wmStrokeClipped de js/monde/carte-monde.js sont portes en Dart ( ringClip et strokeClipped ), le triangle aux couleurs inversees du nord-est de la Coree du Nord au nord-est de la Russie disparait et les centrages ne creent plus d inversion de couleurs, les anneaux sont deplies en longitudes continues autour du meridien choisi puis rognes par Sutherland-Hodgman en longitude seule, avec les copies a plus ou moins 360 degres qui chevauchent la couture. Code Dart uniquement, donnees et base embarquee inchangee.
- **Lot 54 du centrage, des villes marquees, du calendrier et du liseré du globe ( code seul, base 1.5.64 inchangee )** : le liseré du tour du monde devenait invisible sur le fond ocean ( trop proche du degrade ) : il passe a 2,5 px et prend une couleur tranchee par style ( parchemin sur ocean, clair sur nuit, sombre sur encre et croquis ). Le centrage du web revient dans la modale du monde : meridien de Greenwich, Ameriques ou Oceanie au milieu, la projection Equal Earth recadre la terre entiere, le polygone de nuit est refait dans le repere recentre et valide par simulation sur tous les centrages ( ecart maximum 1,8 degres d elevation solaire, quelques heures par an autour des equinoxes ; au passage la branche equinoxiale ancienne encerclait le jour, elle est remplacee par une declinaison bornee a un degre ). Les villes marquees s choisissent desormais une a une dans une boite a part, toutes affichees par defaut, la liste des cachees persiste. Un calendrier borne a l annee en cours s ajoute a cote du curseur des demi-heures, la date s affiche avec l heure. Code Dart uniquement, donnees et base embarquee inchangees.
- **Lot 53 des reglages par modale de chaque carte ( code seul, base 1.5.64 inchangee )** : les modales de reglages du web reviennent dans l application, une par carte, ouvertes par le bouton reglages en tete de carte ( france-modale.js, ueConf de carte-union.js et carte-monde-reglages.js du dossier Drive nouvel-onglet-sources ) : une case par groupe de couches et de points, tout persiste aussitot dans les preferences. France : departements et regions, autoroutes, nationales, departementales, LGV et leurs gares, fleuves, eaux territoriales, villes, transports en Ile-de-France. Union : etats membres, autres pays, eaux territoriales, fleuves, routes europeennes, routes voisines, LGV et gares, capitales, villes, panonceaux des routes. Monde : zone de nuit ( ensoleillement ), frontieres et terres, villes, et le choix du style parmi les quatre WM_STYLES du web ( ocean, nuit, encre, croquis ), le fond, les terres, les frontieres et le voile de nuit suivent le style choisi. Code Dart uniquement, donnees et base embarquee inchangees.
- **Lot 52 du correctif de la zone de nuit et du contour du globe ( code seul, base 1.5.64 inchangee )** : la limite jour / nuit etait inversee, le jour teintait le nord : le premier sommet de la terminatrice, a la longitude -180, sautait au bord est de la carte et le trace la traversait d un bout a l autre ; la longitude -180 reste desormais au bord ouest, et pres des equinoxes la terminatrice quasi verticale est subdivisee par dichotomie pour suivre la courbe. Le fond degrade ocean ne peint plus que le rectangle de la carte et un trait gris bleute arrondi trace le tour du globe, qui se distingue desormais du fond d ecran. Verifie par simulation astronomique : toute erreur residuelle reste a moins d un demi-degre de l horizon solaire. Code Dart uniquement, donnees et base embarquee inchangees.
- **Lot 51 des couleurs de la carte du monde ( code seul, base 1.5.64 inchangee )** : la carte reprend le style ocean du dernier HTML du web ( WM_STYLES.ocean de js/monde/carte-monde.js, source : dossier Drive nouvel-onglet-sources ) : fond en degrade vertical du bleu profond 0xff0b2f63 au bleu azur 0xff155399, terres couleur parchemin 0xffe9e4d3, frontieres gris bleute rgba( 90, 110, 135, 0.55 ), voile de nuit bleu nuit rgba( 3, 8, 22, 0.45 ) sur la seule nuit, villes en rouge 0xffe03131 ; le style ocean ne depend pas du theme clair ou sombre, comme sur le web. Code Dart uniquement, donnees et base embarquee inchangees.
- **Lot 50 de la carte du monde ( code seul, base 1.5.64 inchangee )** : la limite jour / nuit etait fausse pres des bords et des poles : la fermeture du polygone de nuit reliait la courbe terminatrice au pole par deux cordes droites, alors que la projection Equal Earth courbe les meridiens ; des regions entieres se retrouvaient du mauvais cote, et le voile teintait le jour autant que la nuit ; la fermeture suit maintenant les bords de la carte echantillonnes le long des arcs ( meridiens 180 et -180, ligne du pole en nuit ), la nuit seule est voilee, le jour reste clair ; le code du monde ( reglages, zone de nuit, infobulle, couches ) vit desormais dans carte_monde.dart, les styles communs dans styles_cartes.dart, distincts du fichier de l Union europeenne et des DROM-COM. Code Dart uniquement, donnees et base embarquee inchangees.
- **Lot 49 des cartes au zoom ( code seul, base 1.5.64 inchangee )** : les barres horizontales restantes de la carte du monde venaient du passage de l antiméridien : quatre tracés de frontieres sautent de la longitude 180 a -180, le segment dessinait une ligne droite a travers toute la projection ; le tracé se coupe maintenant au bond ( mesure dans le plan, pas en pixels, pour ne pas casser les segments au fort zoom ) ; les etiquettes de villes, elles, etaient nettes mais empilees au zoom ( l Europe surtout ) : chaque pose garde desormais sa place, une etiquette n est plus tracee par-dessus une autre, les couches prioraires ( capitales, grandes villes ) passent avant les petites. Code Dart uniquement, donnees et base embarquee inchangees.
- **Lot 48 de zoom des cartes geographiques ( code seul, base 1.5.64 inchangee )** : au zoom, epaisseurs des traits, rayons des points et tailles des etiquettes restent desormais constants a l ecran ( le peintre contre-calcul par le zoom : jadis l epaisseur croissait comme la racine du zoom en plus du zoom de l InteractiveViewer, les etiquettes gonflaient d autant ) ; les barres horizontales qui traversaient la carte du monde ont disparu : la fermeture des tracés ( close ) s appliquait a toutes les couches, elle dessinait une corde droite du dernier au premier point de chaque polyligne ouverte ( routes, fleuves ), visible en barre au zoom ; la fermeture ne se trace plus que pour les couches de polygones ( departements, contour, membres, autres, hors-ue, frontieres ). Code Dart uniquement, donnees et base embarquee inchangees.
- **Lot 47 de correctif des cartes geographiques ( code seul, base 1.5.64 inchangee )** : les cartes France, Union europeenne et Monde restaient vides, seuls les points et etiquettes des villes s affichaient, quel que soit le theme ; la cause etait le decodage des geometries de la table geo : la lecture des coordonnees float32 partait de l octet 0 du tampon entier ( l en-tete n compris ) au lieu de la sous-vue aligee, tous les polygones etaient donc traces a des coordonnees aberrantes, hors ecran ; la copie aligee des octets des points restaure departements, contours, fleuves, routes et frontieres dans les trois cartes, en themes clair et sombre. Code Dart uniquement, donnees et base embarquee inchangees.
- **Lot 45 de presentation, gabarit de styles, selection par temps et drapeaux rendus ( code seul, base 1.5.64 inchangee )** : la mise en forme des terminaisons et des parentheses remonte a une seule constante du gabarit commun, utilisee par les neuf langues, et s adapte au theme : bordeaux en clair, rose soutenu ( 0xfff2848f, lisible sur fond fonce ) en sombre ; les segments entre parentheses ( participes feminins, marqueurs US/GB ) passent en gris ; l infinitif passe porte enfin sa terminaison surlignee ( fr avoir mange, es haber comido, it avere mangiato, pt ter zicado, de gemacht haben, ro a fi lucrat ) ; la selection de texte se limite a un seul temps a la fois ( chaque carte de temps est sa propre zone de selection, les definitions aussi ), un glissement ne deborde plus sur les temps voisins ; les drapeaux de la barre de navigation se dessinent de nouveau ( les bandes Expanded/ColoredBox ne rendaient pas dans le slot d icone de la NavigationRail, seules les bandes DecoratedBox a taille fixe s affichent ). Code Dart uniquement, donnees et base embarquee inchangees.
- **Lot 44 de presentation, correctifs de surlignage, drapeaux corrects et texte selectionnable ( code seul, base 1.5.64 inchangee )** : les variantes a barre oblique ( es malpariera/malpariese, hubiera/hubiese ) s affichaient colles sans le separateur, la barre revient ; l espace devant la terminaison surlignee d un compose est preserve ( ro ai lucra, sa lucrez, plus les composes des autres langues ) ; les modeles portugais et italiens a formes pleines sans radical encode ( zicar, et les auxiliaires ) retrouvent leurs terminaisons par plus long debut commun ; le participe et le gerondif roumains, les participes it/pt sans radical, sont surlignes par coupe sur l infinitif ; la premiere personne tcheque porte sa terminaison quand elle partage la tige ; les drapeaux sont corriges : tricolores verticaux ( france, italie, roumanie ), portugal vert sur deux cinquiemes et rouge sur trois, union jack dessine pour l anglais ; le texte des planches de conjugaison ( formes et definitions ) est selectionnable a la souris ou a l appui long, sur plusieurs lignes, pour copier, dans toutes les langues. Code Dart uniquement, donnees et base embarquee inchangees.
- **Lot 43 de presentation, terminaisons surlignees et en-tete fixe ( version 1.5.64 )** : la terminaison de chaque personne est surlignee ( rouge fonce, gras ) dans toutes les langues et tous les temps, pas seulement en francais : es tous temps ( y compris compose sur haber et participio ), it et pt meme pour les modeles a forme pleine, de via les modeles et les auxiliaires haben/sein/werden, ro par plus long prefixe commun ( plus table par temps pour les composes ), pl et cs par suffixes calcules par branche ; les formes trop irregulieres ( fi/sunt, essere/sono... ) restent sans surlignage plutot que d afficher une terminaison fausse. L en-tete de l ecran de conjugaison ( nom de la langue, barre de recherche, suggestions ) devient fixe pour les neuf langues : seule la planche du verbe defile. Code Dart uniquement, donnees inchangees.
- **Lot 42bis, retouche des definitions allemandes ( version 1.5.63 )** : revue manuelle des 786 sens Sanders du lot 42 contre l'OCR brut : 307 sens de bruit sont supprimes ( sens venus des articles voisins comme erzen/fischen/haaren/zahlen/wellen, derivatifs nominaux comme Gaffer ou Zund-P., fragments de grammaire et de conjugaison ), 7 sens sont reecrits d'apres l'article reel ( diskutieren, lüpfen, erzen, reimen, ringeln, kropfen, löcken ) et un sens de kropfen est ajoute ; resultat : 480 sens Sanders conserves, aucun verbe ne reste sans definition. Base embarquee meta version 1.5.63.
- **Lot 42 de definitions allemandes ( version 1.5.62 )** : l'extraction du Sanders 1876 est rejouee en multi-sens ( tools/sanders_extract2.py, nouveau ) : 110 verbes passent d'un sens unique a leurs sens multiples ( ex. stammen : 4 sens ), 187 verbes gagnent leurs definitions Sanders, 786 sens ecrits ; les gloses des articles voisins et les references de citations sont filtrees, et un verbe dont l'extraction ne recoupe pas sa definition validee garde son ancien sens. Repare aussi raw.json : les cles RO_TPL_STR / RO_VERBS_STR / RO_VSRC_STR et les verbs / vsrc cs / en / es / pl perdus au lot 41 sont realignees sur la base embarquee. Base embarquee meta version 1.5.62.
- **Lot 41 de presentation, suggestions et typographie ( version 1.5.61 )** : la correspondance exacte passe en tete des suggestions ( Entrer apres avoir tape le mot choisit le mot tape, pas le suivant ) ; Tab remplit le champ avec la premiere suggestion puis les suivantes, Maj+Tab revient en arriere ; les noms des modes et des temps ainsi que les definitions commencent par une majuscule a l affichage ; les prefixes de numero restes de l import Sanders ( ex. « 3) seinen Stamm... » ) sont retires des 55 sens concernes. Base embarquee meta version 1.5.61.
- **Lot 40 de presentation, source la plus ancienne gardee et reglage Wiktionary seul ( version 1.5.60 )** : les doublons de sens entre sources restent dans les donnees et se tranchent a l affichage : quand deux sources donnent la meme definition, la plus ancienne est gardee ( Littré 1872, Sanders 1876, Petrocchi 1887, Słownik warszawski 1900, Webster et Figueiredo 1913, Real Academia 1913, Académie 8e 1932, glossaires du projet, puis Wiktionary ) ; un nouveau reglage « Definitions du Wiktionary uniquement » masque les definitions des dictionnaires et affiche alors celle du Wiktionary en cas de doublon. Base embarquee meta version 1.5.60.
- **Lot 39 de presentation, sources claires et doublons corriges ( version 1.5.59 )** : chaque sens porte desormais son etiquette de source ( fr. Wiktionnaire, Littré, Webster 1913, Petrocchi... ) affichee au-dessus de son groupe dans l encadre des definitions, comme pour le Wiktionary ; la ligne de source statique en dessous est retiree ; les marqueurs de domaine ( Fig., Terme de marine., v. tr. ) entrent dans le texte du sens au lieu de se confondre avec les sources ; les doublons d enregistrement sont fusionnes et les sens identiques dedupliques ( fr 3 267, es 198, pt 303 ) ; nettoyage des scories d import ( 434 sens sans definition, 360 textes avec liens wiki, sans definizione italien ) ; le sens rare de détonner est complete ( Variante de détoner ). Base embarquee meta version 1.5.59.
- **Lot 38 de correction, definition anglaise de rain completee ( version 1.5.58 )** : le verbe anglais rain n affichait que « Obsolete form of reign », le doublon d un enregistrement Wiktionary ecrasant le sens de la pluie ; les definitions sont fusionnees en un seul enregistrement : tomber en pluie ( Wiktionary ), tomber et verser en pluie ( Webster 1913 ), et la forme obsolete de reign en dernier. La base embarquee passe a meta version 1.5.58 ; la copie installee est reprise depuis l asset ( mecanisme du lot 35 ).
- **Lot 37 de presentation, gabarit commun des planches de conjugaison ( version 1.5.57 )** : les temps sont regroupes par mode ( indicatif, conditionnel, subjonctif... ) sous un titre par mode, et plusieurs temps s affichent horizontalement, cartes compactes a largeur naturelle ; les definitions sont regroupees par source : l etiquette ( ex. angl. Wiktionary ) n apparait plus a chaque ligne mais une fois par groupe ; chaque langue de conjugaison a une icone coloree ( drapeau en bandes + deux lettres ), y compris l anglais. Code Dart uniquement, donnees inchangees.
- **Lot 36 de correction, etat des ecrans recree par langue et par carte ( version 1.5.56 )** : Flutter reutilisait l etat d un ecran de conjugaison quand on changeait d onglet, puisque tous partagent le meme type de widget ; l ecran espagnol affichait donc le moteur francais charge au lancement ( verbes et planches en francais ). Chaque onglet porte desormais une cle ( ValueKey ) qui force la recreation de l etat : la bonne langue se charge a chaque changement d onglet, idem pour les cartes france/union/monde. La base embarquee passe a meta version 1.5.56 ( donnees inchangees ).
- **Lot 35 de correction, base installee passee a jour ( version 1.5.55 )** : l application ne recopiait jamais la base embarquee apres le premier lancement ; la copie installee ( dossier de support de l application ) est desormais reprise depuis l asset des que sa version ( table meta ) differe de versionBdd, ce qui repare aussi les installations anciennes. Le nom de la langue conjuguee est desormais affiche en titre dans chaque ecran de conjugaison. La base est reconstruite avec meta version 1.5.55 ( donnees inchangees ).
- **Lot 34 de localisation, noms des modes et des temps de conjugaison ( version 1.5.54 )** : les planches de conjugaison des langues etrangeres affichent desormais leurs propres noms de modes et de temps ( es : Indicativo, presente, preterito imperfecto, futuro simple ; it : Infinito, presente, passato prossimo ; pt : Infinitivo, presente, preterito perfeito composto ; de : Indikativ, Prasens, Prateritum, Perfekt, Futur II ; pl : Tryb oznajmujacy, czas terazniejszy, czas przeszly ; cs : Oznamovaci zpusob, pritomny, minuly, budouci ). Les pronoms etaient deja localises ; le roumain etait deja localise ; le francais reste en francais. La teinte des cartes ( lib/conj/socle.dart ) reconnait les nouveaux noms. Code Dart uniquement ( lib/conj/moteurs.dart, lib/conj/socle.dart, test/conj_test.dart ) ; donnees et base inchangees.
- **Comblement des définitions manquantes ( Wiktionary, CC BY-SA 4.0 )** :
  avec les filtres abandonnés, 439 verbes restaient sans définition
  ( fr 4, en 7, es 19, pl 356, cs 53 ). Ils ont été traités depuis
  les Wiktionary monolingues via l'API MediaWiki ( requêtes par
  lots `action=query` sur fr/en/es/pl/cs.wiktionary.org, extraction
  des sections « verbe » du wikitext ) : **379 comblés** ( fr 4,
  en 2, es 10, pl 318, cs 45 ) avec la définition native de la
  langue, ou à défaut le glossaire anglais de la section
  correspondante du Wiktionary anglophone ; **60 retirés** ( en 5 :
  hygiene, datagram, turbate, twilly, indigest ; es 9 ; pl 38 ;
  cs 8 ), mots qu'aucun Wiktionary ne définit comme verbe -
  artefacts d'extraction, selon la règle « sans définition =>
  retiré ». Scripts : collecte ad hoc ( lots `action=query`,
  nettoyage du wikitext : liens, modèles, références ), puis
  `tools/fill_defs.py` ( remplacement des définitions vides et
  retrait des mots non définis ) ; données :
  `tools/wikt_defs.json` et `tools/withdrawn_wikt.json`. Après
  comblement : 0 verbe sans définition dans les huit langues.
- **Définitions natives pl/cs/ro ( Wiktionary monolingues, CC BY-SA 4.0 )** :
  les verbes polonais, tchèques et roumains reçoivent en priorité la
  définition rédigée dans leur langue par le Wiktionary correspondant,
  extraite des dumps Wikimedia ( `tools/parse_wikt.py` ) vers
  `tools/native_{pl,cs,ro}.json` ; les verbes restants gardent le
  glossaire anglais ( étiquette « angl. Wiktionary » ), à remplacer par
  des traductions ( étiquette « angl. Wiktionary, trad. » ) via
  `tools/complete_natives.py` ( support natifs + traduits ).
  Un dépassement par un dictionnaire du domaine public ( fin 19e,
  début 20e ) a abouti : en it/pt via Petrocchi et Figueiredo ( cf.
  `tools/dictionaries_pd.py` ), en polonais via le Słownik warszawski
  dont l'OCR archive.org est exploitable après examen ( version 1.5.7,
  `tools/dictionaries_pd_pl.py` ) ; dexonline ( dump officiel tronqué
  au moment de la collecte, scraping interdit ), Săineanu ( pas d'OCR
  libre ),
  Ottův slovník ( encyclopédie ) ; revu si une numérisation libre
  apparaît.
- **Atelier SQL ( `tools/workbench.py`, une base par langue )** :
  depuis le lot 107, les neuf bases `assets/db/conjugation_{xx}.db`
  SONT l atelier, stockage normalise des donnees de conjugaison
  editables dans un GUI SQLite ; l ancien `tools/workshop.db`
  ( 81 Mo, toutes langues ) est supprime. Chaque base porte
  `payload` ( les quatre chaines compactes ), `verbs` ( ligne,
  colonne, verbe, segment brut avec les formes, verb_group, pattern,
  comment ), `verb_rows`, `models`, `definitions` ( position, rang,
  verbe, etiquette affichee = nom de la source, texte integral, cle
  etrangere source_id ), `verb_sources`, `sources` ( les 21 sources
  d attribution, transportees aussi dans `assets/db/sources.json`,
  charge par l app pour bloquer si une base cite un id inconnu ) et
  `meta`. Les dates d ajout par lot ( colonnes added ) ont
  disparu : rien ne les recalcule. `workbench.py export` regenere
  payload, les cles de conjugaison de raw.json et sources.json
  depuis les tables ( n ecrit que ce qui a change, l aller-retour
  sans edition est verifie octet pour octet ) ; `workbench.py
  verify` bloque si le schema des neuf bases diverge, si les sources
  divergent, ou si tables, payload et raw.json ne concordent plus ;
  `workbench.py import` reste un secours ( classes grammaticales a
  recalculer, commentaires non transportes ).
