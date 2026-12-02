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
