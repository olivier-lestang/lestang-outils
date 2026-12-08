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
- **Lot 176, les pays de l Union passent a Natural Earth a trois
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
  fine ; build_db.py enchaine aussi les gravures monde fleuves et
  LGV pour qu une base reconstruite reste entiere.
- **Lot 289 : exports v2 ( PDF compresse, PDF/A, serie JPEG )** : nouveau lib/pdf_editor_v2/export/export_tasks.dart ( qualityTask, compressTask via le package pdf, pdfaTask via buildPdfaArchive ; taches compute pures ) ; l ecran cable optimize/exportCompressed/exportPdfa/exportJpeg/setDpi/setQuality : rendu JPEG de chaque page via le worker au DPI choisi ( copie annotee quand il y a des marques ), assemblage dans un isolate, saveBytes ; exportJpeg ecrit la serie dans le dossier choisi ( jpegName/firstFreeNumber de pdf_pages_model ) ; nouvelle cle l10n pdf-pages-compressé dans les 9 ARB + le glossaire ; test/pdf_v2_export_test.dart. pubspec 1.7.26+289.
- **Lot 288 : operations de pages v2 ( selection des miniatures, rotation, suppression, duplication, insertion page blanche ou PDF, extraction )** : nouveau lib/pdf_editor_v2/pages/ ( pages_store.dart, les plans purs testes sans moteur ; pages_assemble.dart, l assemblage pdfrx dans un isolate via compute ) ; l interface gagne togglePageSelect, l ecran applique un plan en reconstruisant le document dans un fichier temporaire rouvert par le worker, les marques suivent leurs pages ( remapPages de MarksStore ) ; b_rotateL/b_rotateR/b_deletePage/b_duplicatePage/b_extractPage branches dans runCommand ; test/pdf_v2_pages_test.dart. pubspec 1.7.26+288.
- **Lot 287 : annotations v2 natives ISO 32000-1, selectionnables et datees** : modules partages lib/pdf_editor/pdf_annot_meta.dart ( auteur /T, dates /CreationDate et /M au format PDF D:AAAAMMJJHHmmSS+HH'mm' avec offset UTC, /NM en uuid v4 ) et pdf_mark_annots.dart ( PdfMarkModel -> /Annots : FreeText, Square, Circle, Line avec /LE, Highlight /QuadPoints, Ink, Polygon, Stamp, Redact ), ecrites par le stamper avec leur flux d apparence /AP : tous les lecteurs les listent, selectionnent, deplacent et modifient, auteur et dates compris. Cote v2 : lib/pdf_editor_v2/marks/ ( MarksStore pur, overlay de dessin, undo/redo, gomme, edition du texte par double tap ), le ruban choisit l outil, le badge Modifie compte les marques, save et exportAnnotated ecrivent la copie annotee. Auteur : preference pdf-annot-author, sinon le compte machine. pubspec 1.7.26+287.
- **Lot 285 : l editeur v2 devient un logiciel a part entier, toute la maquette d un coup** : nouvel ecran autonome lib/pdf_editor_v2/pdf_editor_v2_screen.dart ( la tuile "Editeur PDF" et la fenetre editeur l ouvrent ) qui assemble le shell complet de la maquette dans lib/pdf_editor_v2/shell/pdf_editor_shell.dart : titlebar + ruban + bandeau d onglets de documents ( doctabs/ ) + espace de travail ( rail lateral 4 panneaux Miniatures/Signets/Commentaires/Caviardage dans rail/ + visionneuse de pages dans viewer/ : page simple, deux pages, defilement continu, zoom 25-400 % pilote par la statusbar ) + statusbar + backstage en surimpression. L ancien ecran ( pdf_pages.dart, pdf_editor.dart, pdf_selection_overlay.dart ) est archive dans temp/lot-285-old-editor/ ( plus compile ) ; l infra reste dans lib/pdf_editor/ ( render_worker, pdf_pages_model, l10n ). L ecran possede le worker PdfRenderClient, les onglets de documents, le cache des pages rendues, et implemente PdfEditorActions ( ouverture via file_selector, navigation, zoom, layout, rail, fenetre, theme/langue ; les actions metier pas encore branchees passent par la porte runCommand et le log debug ). 12 cles pdf-v2-* ajoutees dans les 9 langues ( badge Modifie, onglets, rail, panneaux, etat vide ). test : pdf_v2_shell_test ( shell pur : etat vide, document ouvert, rail masque, backstage ). pubspec 1.7.26+285.
- **Lot 286 : premier cablage metier de l editeur v2 ( menu Fichier )** : save, saveAs et share copient les octets originaux du document actif vers la destination toujours demandee ( helper saveBytes de core/backup.dart, lot 215 ; sur Android la feuille de partage du systeme repond ), une sauvegarde reussie efface le point Modifie de l onglet ; printDocument envoie le PDF a l impression via Printing.layoutPdf ; exportOriginal reutilise la meme jambe avec le suffixe organise ; makeDefault demande confirmation puis appelle registerPdfReader ( core/pdf_default.dart, Windows seulement ) et annonce le resultat. Les exports compresse/PDF-A/JPEG/annote et les outils de marks restent sur la porte du log debug ( lot 287 ). Le logo de la titlebar v2 passe au rouge de la maquette ( assets/icon/app-icon-editor.svg #D21339, l ancienne icone bleue de la home restait ). Le paquet lib/pdf_editor_view/ demenage entier dans lib/pdf_editor_v2/ : state, actions, logs et entry_button a la racine du paquet v2, les entrees du backstage ( new, open, save, save_as, print, share, optimize, settings ) fusionnees dans backstage/ a cote de button_file.dart, barrel renomme pdf_editor_v2.dart, 27 fichiers d imports re-ecrits, plus aucune reference au vieux chemin. pubspec 1.7.26+286.
- **Lot 284 : toute la fenetre de l editeur suit la maquette ( titlebar, statusbar, backstage )** : la fenetre de l editeur recoit la barre de titre de la maquette ( logo, acces rapide ouvrir/annuler/retablir/sauvegarder/imprimer, nom du document avec badge Modifie, recherche, segment de langue FR/EN/中文, bascule de theme, boutons fenetre sur desktop ou la fenetre est desormais sans cadre et se deplace au doigt ), la barre d etat ( outil actif, taille et badge de protection, navigation de page, modes de mise en page, zoom 25-400 %, ajuster largeur/page ) et le backstage rebatit en rail rouge avec les sections Generer/Informations/Licence/Compte. Nouveaux dossiers lib/pdf_editor_v2/titlebar/ et lib/pdf_editor_v2/statusbar/ ( un fichier par cluster ), le backstage garde un dossier par entree. Les boutons encore sans fonction metier passent par la porte unique runCommand et sont logues dans design-debug.log ( runs debug seuls ) ; les commandes branchees : hand, supprimer la page, panneau des signets, guides, regles, mode focus, fit largeur/page, themes. 61 cles de glossaire ajoutees dans les 9 langues. tests : pdf_chrome_test ( titlebar + statusbar ), backstage et ruban mis a jour. pubspec 1.7.26+284.
- **Lot 283 : la maquette HTML de l editeur de PDF devient le ruban de l app** : la vue de l editeur est remplacee par la conversion de la maquette ( onglets soulignes, groupes etiquetes, compaction selon la largeur, boutons split ), structuree en lib/pdf_editor_v2/ribbon/ : un dossier par onglet, un assembleur par onglet, UN FICHIER PAR BOUTON ( 76 boutons ). Le modele est pur ( ribbon_model.dart, testable sans binding ), le dispatch passe par une seule porte runCommand pour les commandes pas encore branchees ( loguees dans design-debug.log, runs debug seuls ), 86 cles de glossaire ajoutees dans les 9 langues avec parite testee. tests : pdf_ribbon_model_test ( modele pur ) et pdf_ribbon_test ( widget ) réécrits. pubspec 1.7.26+283.
- **Lot 282 : le dessin plat remplace les degrades, les deux roles reprennent leurs couleurs** : Olivier joint deux SVG ( le carre arrondi rx 230 et le swoosh blanc du lot 212, couleurs plates : #D21339 pour l editeur, #4FB3F5 pour la boite a outils, la ancienne moitie du degrade bleu ), le pipeline maison du lot 212 repond de nouveau ( stdlib seul : scanline nonzero, maitres 2048 et 1536 sur-echantillonnes 2x2, sondes pixel et allers-retours ) et regenere TOUT ce qui descend des sources : app_icon.ico de l exe ( 7 entrees, dib 16-48 + png 64-256 ), les octets embarques de editor_icon_data.cpp ( l ico rouge, 25 477 octets, app_identity reecrit le fichier ambulant quand sa taille differe, aucun code natif ne change ), les deux .icns.b64 ( memes six entrees ic11..ic10, les tests du lanceur courent les tags ), les 7 png du appiconset macOS, les 2 svg hicolor de Linux et les 2 assets svg nettoyes du C2PA des sources. Les couleurs de l app suivent toutes seules : le panneau lateral lit l asset, la fenetre et la barre des taches lisent l exe et l ico rouge du lot 281 garde sa ligne editeur. tests : ceux du lot 262 ( icns ) passent sans changement, aucune cle de glossaire ne bouge. pubspec 1.7.26+282.
- **Lot 281 : le clic droit de la barre des taches arme enfin son menu, la porte COM du lot 262 repond** : le lot 262 avait pose le modele pur et le canal, le shell restait muet ( la capture d Olivier ne montrait que le menu par defaut, la porte native n existait pas ). Le runner repond maintenant : windows/runner/taskbar_jump.cpp ( + son header, lot 281 ) enregistre le canal lestang/taskbar sur le moteur de la fenetre, la methode install lit les sections du modele ( label + entrees ), CoCreateInstance pose ICustomDestinationList, l AppUserModel ID du processus ( celui de son role, pose par app_identity au lot 214 ) nomme le groupe, chaque section devient une categorie nommee dans l ordre du payload ( les recents en tete, le pin reste libre sur chaque ligne ) : l entree FICHIER passe par SHCreateItemFromParsingName ( l association de fichiers ouvre le PDF, le hand over mono-instance du lot 178 le porte a la fenetre vivante ), l entree COMMANDE est un IShellLinkW sur l exe avec sa ligne d arguments, PKEY_Title habille le nom affiche, une section vide reste dehors, la ligne editeur porte l icone rouge ( editor_icon.ico des donnees itinerantes ) quand elle existe, CommitList signe. Cote DART : le parsing de --card <id> que le lot 262 attendait : kCardArg demenage dans launch_modes.dart ( une seule source, le menu l importe ), toolboxCardOf lit la carte des args, la boite a outils ouverte d un clic du menu y marche ( cardRequest, un ValueNotifier que le shell ecoute ), la deuxieme instance passe la carte par le canal mono-instance de la boite a outils ( cardHandOverPayload / cardOfHandOverPayload, le protocole fichier du lot 178 porte la ligne --card <id> ), l editeur ignore les demandes de carte ( ses entrees le lancent seul ). Les recents se rafraichissent a la volee : _persistRecents rappele le menu des que la preference ecrit ( ouverture d un PDF ou croix de la liste ), sans attendre un redemarrage. Le CMake compile la source, flutter_window.cpp l enregistre, les workers sans fenetre ne l installent jamais. Le lot ne touche ni les ARB ni le glossaire : les cles tache-recent, tache-outil et tache-pdf du lot 262 habillent les sections. tests : launch_modes_test marche toolboxCardOf et le protocole de hand over. pubspec 1.7.26+281.
- **Lot 265 : la ligne de rafales anime sa taille, la meteo rend de nouveau ses villes** : le lot 260 gardait la chambre de la ligne sous le seuil avec Visibility( maintainSize ) mais le contrat du sdk veut l animation avec la taille ( l assert de la classe Visibility du fichier indexed_stack.dart, Cannot maintain size if animations are not maintained ), l ecran meteo plantait des le premier rendu depuis le merge du 260 en build debug ( l ecran montrait l IndexedStack casse au lieu des villes ), le drapeau maintainAnimation: true honore le contrat, le texte de la ligne n anime jamais rien et le drapeau ne coute rien, la chambre de la ligne et la hauteur constante des blocs du 260 restent. pubspec 1.7.26+265.
- **Lot 266 : la marche des prefs se repare, les raccourcis des deux identites fusionnent** : le fichier ancien porte ses cles avec le prefixe du plugin ( flutter.raccourcis ) mais le store de l identite courante parle sans lui ( le cache du plugin retire le prefixe au chargement, getKeys() repond des noms nus ), la premiere marche comparait un monde prefexe a un monde nu : elle croyait tout manquer et posait les cles legacy via le plugin sous leur nom prefexe, le plugin rajoutait son prefixe ( flutter.flutter.raccourcis dans le fichier ), la cle doublee revenait au cache comme un fantome invisible, la grille ne lisait que la cle nue et les listes ne fusionnaient jamais. La reparation marche trois fois : la comparaison retire le prefixe ( legacyKeysToMove repond des cles nues ), une liste que le store possede deja MERGE avec sa soeur legacy ( mergedStringList, l ordre du possesseur d abord, les jumeaux exacts ne marchent qu une fois, les raccourcis anciens et les nouveaux deviennent UNE liste ), et le balayage emporte les fantomes ( une cle du cache qui porte encore le prefixe nomme une cle doublee du fichier, remove la fait sortir ). stripPrefsPrefix, phantomPrefixedKeys et mergedStringList sont purs, test/prefs_migration_test.dart les marche ( 5 tests, les 2 du 264 habilles en cles nues ). pubspec 1.7.26+266.
- **Lot 267 : l union du fichier des prefs, la boite a outils et l editeur cessent de s effacer l un l autre** : depuis le lot 213 les deux fenetres de l app sont deux process et le store windows de shared_preferences garde un snapshot par process, chaque ecriture reecrit TOUT le fichier depuis ce snapshot : une cle posee par un process mourait au flush suivant de l autre ( un raccourci pose par la boite a outils a la mort du flush de l editeur ), lib/core/prefs_union.dart pose UnionDiskStore, le store de fichier qui RELIT le fichier du disque avant CHAQUE ecriture et porte les cles que l autre process a posees ( le fichier devient la seule verite, les snapshots ne se rencontrent plus ), clear garde le contrat de l interface ( seules les cles flutter. partent ), les marches parametrees ( getAllWithParameters, clearWithParameters ) tombent sur la meme union, applyUnionChange et applyUnionClear sont purs et marches par test/prefs_union_test.dart ( 4 tests ), installUnionPrefsStore se pose dans main() apres ensureInitialized et AVANT la premiere lecture des prefs ( la migration du 264 marche alors sur le fichier vrai ), Windows seulement, les autres plateformes gardent leur store natif. pubspec 1.7.26+267.
- **Lot 268 : le cap memoire du job s habille pour le debug, le worker reseau cesse de mourir en silence** : le lot 259 a arme le job object que le lot 191 laissait nu ( SetInformationJobObject echouait code 87 depuis l origine, le job ne portait ni le tuer a la fermeture ni le cap ), KILL_ON_JOB_CLOSE et le cap du lot 206bis s appliquent depuis pour la premiere fois, mais le cap ( un huitieme de la ram, plancher 256 Mo, plafond 1024 Mo ) habillait un worker de RELEASE : le worker debug EST l exe complet ( la vm jit et le moteur dedans ), son commit traverse le plafond quelques secondes apres son boot, le job le tue en silence, la passerelle le rappelle, il meurt encore ( net worker: worker died, les favicons et la meteo lisaient la mort entre les vagues, le journal design-debug du 6/12 montre trois sessions de ce cycle ), MakeJob habille maintenant le debug ( plancher 1024, plafond 2048, sous #ifndef NDEBUG ) et garde les murs maigres du release ( 256-1024 ), le cap compte le COMMIT du job et pas son working set, la mort se voyait au Gestionnaire des taches : le commit du worker montait vers le plafond puis le process disparaissait. pubspec 1.7.26+268.
- **Lot 261 : la porte des raccourcis dit son message au lieu de la reparation muette** : la saisie d'une adresse laissait normalizeUrl coller son https:// DEVANT un scheme refuse ( un ftp:// du web vivait en https://ftp://..., un lien mort et inert ), l'entree refuse desormais l'enregistrement quand l'adresse porte un scheme que le web ne lit pas : le helper pur nonWebSchemeOf de lib/core/url_policy.dart nomme le scheme ( ftp://, file://, smb:// par leurs //, mailto:, tel:, javascript:, data: sans eux, un lecteur C:\ le meme sort, la casse ne sauve rien ), la boite d'ajout et d'edition de lib/features/tools/shortcuts.dart affiche la cle liens-web sous le champ ( les neuf langues, ARB et miroir du generateur arb_to_l10n.py ), le bouton Enregistrer se grise et l'Enter d'ecriture attend, un vieux raccourci plie par l'ancienne reparation raconte son histoire des l'ouverture de sa boite d'edition. Les adresses de tous les jours gardent leur reparation silencieuse ( un hote avec son port et son chemin n'est pas un scheme, localhost:8080 passe ), un lien de TELECHARGEMENT https reste un raccourci legitime ( le navigateur du systeme gere le fichier, l'app n'y touche jamais ), le garde schemeAllowed du lot 189 reste en place au moment de l'ouverture ( ce lot parle a la SAISIE, pas a l'execution ), tests net_policy_test etendus au helper ( le scheme nomme, la reparation gardee ). pubspec 1.7.26+261.
- **Lot 273 : le worker reseau confine gagne sa voix, ses jalons voyagent par son dossier de travail** : l enfant confine ne peut pas ecrire design-debug.log ( le dossier de l exe reste interdit a son jeton ), ses derniers mots ne remontaient jamais ; le runner headless ecrivait deja ses jalons dans worker-cpp.log ( cpp up, engine run ok, plugins registered ) et le Dart du worker ecrit maintenant boot ( pid ) et unhandled ( e ) dans worker-dart.log, le client les RELAIE dans design-debug.log avant de supprimer le dossier de travail ( une mort sans jalon nomme un enfant mort avant sa branche C++ ), et la sonde CheckChild porte commitMb ( PrivateUsage en MB, PROCESS_MEMORY_COUNTERS_EX ) : la courbe du commit dira si le plafond du job tue. pubspec 1.7.26+273.
- **Lot 274 : le temoin de la mort silencieuse, la requete en vol et le code de sortie** : la session instrumentee du 7/10 a montre des enfants qui atteignent leur Dart ( jalons relays ), qui REPONDENT des requetes, puis qui meurent SANS unhandled ( un kill natif, pas un crash Dart ) avec un commit stable autour de 255 MB ( le plafond de 2048 MB est disculpe ), les morts tombaient toujours sur des appels en vol vers les grands sites ; le worker loggue maintenant chaque requete prise et chaque reponse ecrite ( horodatees ) dans worker-dart.log ( un req sans sa res nomme l appel en vol au moment de la mort ) et CheckChild releve le code de sortie du mort ( GetExitCodeProcess avant la fermeture du handle ), la ligne de mort du client le porte : un crash natif porte 3221225477 ( 0xC0000005 ), le garde de la boucle 70. pubspec 1.7.26+274.
- **Lot 275 : la mort d un transport ne decline plus l hote, la memo garde sa chance** : le refus net worker: worker died completait ses appels SANS le drapeau infra ( le _send du client mort et le _die des appels pendants ), la chaine des favicons lisait donc la mort du transport comme le verdict du site : sa marche drainait toute son echelle de candidats en refus instantanes puis memoisait l hote FAILLI pour toute la session, meme apres la renaissance du worker ou la bascule en transport direct les tuiles restaient vides pour rien ; les deux chemins portent maintenant infra: true ( la marche avorte sans verdict, l hote garde sa chance pour l ecran suivant ), et un svg tronque ( le corps de cinq octets des candidates de sncf.fr ) ne plante plus la conversion ( le rasterizer garde son silence, l echelle continue ), test pur du svg tronque. pubspec 1.7.26+275.
- **Lot 276 : les mains strictes du conteneur s ouvrent, le temoin dit l etat a chaque naissance** : le temoin du lot 274 a parle, l exit code de la mort silencieuse est 3221225480 ( 0xC0000008, STATUS_INVALID_HANDLE, ni le crash natif 0xC0000005, ni le garde Dart 70, ni le kill externe 0 ) ; un processus ne dans un AppContainer porte par defaut les strict handle checks de Windows, chaque handle sale des couches natives ( les sockets overlapped de la vm, les waits du moteur ) y leve une exception fatale ou le meme code hors du conteneur repond un appel echoue en silence ( le bug dart-lang/sdk#65125 lit le meme code, la vm de dart meurt la meme mort dans le conteneur d execution de Microsoft ) ; le spawn pose maintenant PROC_THREAD_ATTRIBUTE_MITIGATION_POLICY avec STRICT_HANDLE_CHECKS_ALWAYS_OFF ( la politique n a jamais ete un mur de ce bac a sable : le conteneur, l integrite basse et le job restent, best effort, un refus se dit dans le log ), le parent lit la politique de l enfant juste apres sa naissance ( une ligne sandbox: the child wears strict handles: on/off dans render-debug.log a chaque spawn ) et l enfant dit son propre etat au boot dans worker-cpp.log ; une mort apres un off casse la theorie du lot, une mort apres un on dit que le spawn n a jamais relaxe les mains. pubspec 1.7.26+276.
- **Lot 277 : le worker rend l adresse ou la reponse a vraiment atterri, l echelle des icones suit la marche** : le navigateur suit www.sncf.fr jusqu a www.groupe-sncf.com/fr et y lit son logo, l application lisait bien la page du dernier saut mais rendait l adresse du premier appel : le HttpClient de dart:io suit les redirections tout seul ( followRedirects reste vrai par defaut ), la boucle manuelle du worker qui met a jour l adresse courante ne se declenchait jamais, finalUrl restait l url d origine et la base de l echelle des candidates de favicon.dart resolvait les liens d icone contre un hote qui n avait jamais servi la page ( la candidate apple-icon de sncf resolue contre www.sncf.fr, les trois candidates sur le stub de cinq octets du mur, tuile vide ) ; le worker coupe maintenant le suivi automatique ( followRedirects = false sur chaque requete ) et marche les sauts dans sa boucle manuelle, chaque saut re-verifie par la politique ( le design du lot 195, le transport direct marchait deja ainsi ), l adresse rendue est l adresse du dernier saut et le trop de sauts se refuse comme en transport direct ; test pur : les liens d icone d une page d atterrissage resolvent contre la base d atterrissage. pubspec 1.7.26+277.
- **Lot 278 : la meteo garde son organisme, plus de substitution de source** : l orchestrateur des lectures tombait en echelle ( la source demandee, puis Open-Meteo deux fois, puis wttr.in en dernier recours ) des qu une source nationale restait silencieuse, le bloc affichait alors les donnees d un autre organisme que celui de sa ville ; la lecture demande maintenant la source de la ville ( nationale par pays ou celle du selecteur, Meteo France voyageant toujours par l API d Open-Meteo, son canal et non une substitution ) et si l organisme ne repond pas, apres sa seconde chance de 800 ms contre les silences transitoires du reseau, le bloc dit son indisponibilite ( meteo indisponible, verifiez la connexion ) ; une source inconnue des prefs refuse honnetement au lieu de tomber sur Open-Meteo ; le geocodage de la recherche de villes reste celui d Open-Meteo ( outil de recherche, pas de prevision ). pubspec 1.7.26+278.
- **Lot 279 : la recherche de ville lit la liste embarquee avant le reseau, la prevision de Meteo France s arrete a son horizon** : le geocodage d Open-Meteo ne tournait qu a la recherche manuelle ( jamais au demarrage ) mais chaque recherche partait chez lui ; la liste embarquee des villes du monde ( celle de la carte monde, 496 villes nom;pays;code;latitude;longitude ) repond maintenant en premier ( pliage des accents, le prefixe passe devant le nom qui porte la requete a l interieur, huit reponses ), le geocodage d Open-Meteo ne complete plus que les petites villes que la liste n a jamais eues ; et la note des jours annoncait 7 pour Meteo France parce qu elle comptait les rangees de la reponse ( l app demandait forecast_days=7 et l endpoint remplit ce qu on lui demande ) alors que l organisme ne communique que 4 jours : la lecture de meteofrance demande maintenant ses 4 jours ( kMeteofranceHorizon, les rangees au-dela de l horizon sont de la sortie de modele, pas la prevision publiee ) et la note dit 4 ; tests purs : la recherche embarquee ( prefixe, pliage des accents, requete vide ), l horizon a 4 jours et la semaine a 7. pubspec 1.7.26+279.
- **Lot 280 : IPMA envoyait ses nombres en texte, Lisbonne finissait en meteo-erreur** : le lecteur des districts IPMA jetait latitude et longitude ( des chaines ) sur des casts de nombres, chaque ville du Portugal plantait le bloc depuis que le lot 278 a supprime la chute de secours ; le lecteur tolerant numOrText accepte nombre ou texte, filtre la probabilite muette ( -9.0 ) et lit idWeatherType en entier ou en texte.
- **Lot 272 : les marches des favicons font la queue, un echec de transport garde sa chance** : la vague des tuiles ( l ouverture de l ecran des signets demande toutes les icones d un coup, ~25 tuiles importees ) a TUE le worker confine ( tempete net worker: worker died dans design-debug.log, la session bascule en transport direct apres trois morts, chaque hote en vol echoue et se memoise pour rien, le lot 268 tenait au boot, c est la vague qui enterre ) ; les marches des hotes deroulent maintenant derriere une petite porte ( six au plus, la grille respire comme les vagues de la fumee ), l echec d un transport ( worker mort, timeout, socket ) ne se memoise PLUS comme un verdict de site ( NetException gagne son drapeau infra, le worker marque ses erreurs de transport, la recolte remonte l echec sans verdict ), et un refresh ( fetchAnyway ) retente les hotes deja fails ; l enquete sur la mort du worker s arme : le worker dit son boot et ses erreurs non attrapees dans design-debug.log ( runZonedGuarded ), le client dit la mort de l enfant et le plafond memoire demande au job ( le miroir de la regle MakeJob, huitieme de la ram, 1024-2048 en debug ), la prochaine session dira si l enfant meurt du plafond ( mort sans ligne = le job ) ou d un crash ( ligne unhandled ). tests favicon_walk_test purs : la limite de marche petite, le drapeau infra sur le worker mort et le timeout, pas de drapeau sur un verdict, le message garde sa forme. pubspec 1.7.26+272.
- **Lot 271 : la porte laisse lire le corps des pages d erreur, la recolte des favicons revient** : les sites murs saluent l agent inconnu par leur page d erreur qui PORTE l icone ( le 403 de darty declare son logo en data:, le 404 de boulanger porte son package statique ), or la porte reseau jetait toute reponse non-2xx, fenetree comprise, la recolte promise par les commentaires de favicon.dart ne s executait jamais depuis le lot 195 ( code mort, la trace du lot 270 l a montre noir sur blanc : the gate REFUSES the page ) ; la porte gagne un appel explicite ( anyStatus : le cap, la fenetre et le verdict de l url restent armes, le statut reste honnete dans la reponse ), la recolte des favicons l exige ( la page du site et chaque candidat ), la trace marche comme la chaine, le protocole du worker porte le drapeau ( defense en profondeur : le worker et le transport direct le respectent, la porte decide ). tests net_gate_any_status_test purs : le 403 jete par defaut, le corps du mur lu quand demande, le cap arme sur le corps d un mur, le cap par appel resserre meme pour un mur, le verdict de l url ne plie jamais, un mur fenetre repond sa tete. pubspec 1.7.26+271.
- **Lot 270 : la trace des favicons marche les sites murs pas a pas, design-debug.log dit ou la chaine meurt** : la fumee du lot 269 dit quelle icone echoue, la trace dit ou la marche meurt, l exe debug relance avec --favicon-trace traverse une poignee de sites ( les sites murs dont l icone vit dans la page d erreur de leur mur, darty boulanger chrono24, et les temoins qui repondent, leboncoin et wikipedia ), chaque site passe par la vraie chaine ( la porte reseau et son worker confine ) et design-debug.log ecrit une ligne par etape : le transport derriere la porte, la page et son statut ou le refus de la porte, les candidats d icone de l html, chaque candidat et son statut, le verdict de la chaine reelle ( le png du dossier de support ) ; les sites murs saluent l agent inconnu par leur page d erreur qui porte l icone, or la porte jette toute reponse non-2xx, la recolte des pages d erreur de favicon.dart ne s execute jamais, la trace le dit noir sur blanc ; l argument ne vit que dans le debug ( la release l ignore ), le test pur favicon_trace_test verifie la liste ( une poignee de sites, des hotes distincts, tout dans la liste de la fumee, la politique de la porte les accepte, l argument n appartient a aucun autre mode de lancement ). pubspec 1.7.26+270.
- **Lot 269 : la fumee des favicons marche cent sites, design-debug.log dit leur etat** : le diagnostic des raccourcis attendait une mesure, l exe debug relance avec --favicon-smoke traverse les cent sites les plus visites ( les geants du web et les sites de tous les jours de la France, un hote par site, tout en https ), chaque site passe par la vraie chaine ( la porte reseau et son worker confine, la recolte des liens d icone, la conversion des octets, le png du dossier de support ) et design-debug.log ecrit une ligne par site ( ok avec sa taille et son temps, ou le fail de la chaine du jour, la tuile garde son png d un jour meilleur ), la marche force le reseau ( fetchAnyway dans pathOf rafraichit le png meme quand le disque le detient deja ), les vagues de huit sites gardent le worker vivant, la ligne de resume dit le compte et le code de sortie porte les echecs ; l argument ne vit que dans le debug ( la release l ignore et demarre normalement ), le test pur favicon_smoke_test verifie la liste ( cent sites, cent hotes uniques, la politique de la porte les accepte tous, l argument n appartient a aucun autre mode de lancement ). pubspec 1.7.26+269.
- **Lot 264 : l ancienne identite rend ses cles, les raccourcis et les favicons reviennent** : le lot 214 a habille l exe de son propre nom et le dossier des preferences a demenage avec l identite, les donnees de l ancien dossier ( com.example/lestang_outils ) sont restees derriere, la grille des raccourcis se lisait vide et le cache des favicons attendait au meme endroit ; au demarrage de l editeur et de la boite a outils, prefs_migration lit l ancien fichier une fois, remet au plugin les cles que le nouveau dossier n a pas et transporte le dossier favicons ; la marche est idempotente ( le processus qui suit un autre ne deplace que ce qui manque, un fichier ancien casse ne bloque jamais le demarrage, une machine qui n a jamais connu l ancien nom ne voit rien ), elle ne concerne que Windows. pubspec 1.7.26+264.
- **Lot 262 : le clic droit sur la barre des taches arme son modele, le menu de l icone attend son runner** : la demande produit ( le jump list d Acrobat et des jeux du Store ) veut trois sections sur le menu de l icone de l app : RECENT ( les dix derniers fichiers PDF ouverts ou convertis, le label garde le nom de base du fichier ), OUTIL ( mot de passe, meteo, raccourcis ) et PDF ( compresseur, editeur ). Le lot ecrit le MODELE SEUL, pur dart sans moteur : lib/features/taskbar/taskbar_menu.dart construit les sections depuis le glossaire et les recents du lecteur ( recentLabel, cap 10 ), chaque entree porte soit un FICHIER ( l association de fichiers de l OS l ouvre, le hand over mono-instance porte deja le fichier a la fenetre vivante ) soit une LIGNE DE COMMANDE ( --toolbox --card <id> pour une carte, ligne vide pour l editeur par defaut ), lib/features/taskbar/taskbar_install.dart pose la porte : le canal lestang/taskbar emporte les sections vers le runner ( le lot 263 ecrira le cote COM ICustomDestinationList sous l AppUserModel ID des deux roles, deja pose par app_identity ), le premier lancement des DEUX fenetres ( l editeur ET la boite a outils ) installe le menu sans jamais bloquer le demarrage, une plateforme sans porte native ( MissingPluginException ) se logue en debug et perd seulement la decoration, test/taskbar_menu_test.dart marche les trois sections, leurs entrees, le cap des recents et la liste vide. Les cles tache-recent, tache-outil et tache-pdf vivent dans les neuf langues de l interface ( ARB et bloc du glossaire, meme ordre que le generator ). pubspec 1.7.26+262.
- **Lot 260 : le generateur de mot de passe et le QR reprennent la mise en page du site, la meteo garde la hauteur de ses blocs** : le fond par defaut des fenetres devient celui que le site peint derriere ses cartes ( body::after de styles.css : #0b1026, #1a1442, #07222b en sombre ; le clair garde le rendu du verre clair du site, blanc a 62 % sur un fond neutre donne le #ecf2f8 releve sur le generateur du site ), les teintes du verre du gabarit restaient exactement celles de styles.css, le bloc du site ne porte pas de couleur propre mais seulement le taux d opacite de --glass. LE MOT DE PASSE : le tirage s affiche dans le gabarit de barre de recherche ( monospace du .pw-out du site, un tap n importe ou sur la barre copie ), la rangee Type pose son libelle a gauche de la boite de selection habillee comme la liste deroulante du site ( bord du theme, blanc translucide, rayon 11 ), la rangee Longueur suit ( libelle, curseur, valeur ), les quatre options passent dans les deux colonnes du .pw-opts du site avec la rangee des caracteres ambigus sur toute la largeur, les boutons restent centres. LE QR : l ordonnancement vient de la maquette HTML ( la grille qr-grid : reglages sur deux tiers a gauche, apercu sur un tiers a droite, format et telechargement sous le canevas, pli Couleurs du bouton pleine largeur au chevron ), les couleurs viennent du site du Drive ( champs et listes en verre du theme, libelles attenus au-dessus, rayon 12, gris #9ca3af des exemples, palette de six paires passee a la famille bleue de PATCH213, avertissements en ambre ). LA METEO : sous le seuil choisi la ligne Rafales se cache mais son espace reste ( Visibility maintainSize ), meme quand une source ne donne aucune rafale ( ligne vide de meme style ), tous les blocs de villes gardent la meme hauteur. LA METEO EXPLIQUE SES SOURCES : le nom d une source connue pour ne jamais repondre de rafales ( Meteo France, IPMA, JMA, BOM, HKO ; une source qui repond des rafales garde sa ligne meme a zero, la valeur ne compte plus ) porte une infobulle qui suit la souris ( le gabarit de la bulle des cartes ), Cette source ne communique pas les rafales., et le nom de Meteo France ajoute sa seconde ligne La source ne communique que sur {x} jours. ou {x} est le nombre de jours de sa reponse. LE GABARIT VOLE AUSSI EN LARGEUR : les blocs s animaient quand leur contenu changeait de hauteur mais jamais quand la fenetre changeait de largeur ( la contrainte du parent est la loi, aucun render object ne lui resiste ), la carte lit sa zone ( LayoutBuilder ), s en affranchit le temps du vol ( OverflowBox sous ClipRect, le debordement transitoire reste dans la zone ) et le plafond de largeur vole ( _ZoneWidth, 250 ms, un saut discret de la fenetre vole, un drag continu suit la souris comme le SDK suit un enfant qui change a chaque frame, le mouvement reduit casse le vol ). LE JAPONAIS rejoint les huit langues de l interface ( les cles meteo-rafales-source et meteo-rafales-jours marchent en neuf langues, ARB core et editeur complets, bloc du glossaire ecrit comme le generator l ecrirait, 日本語 dans les reglages ; les noms de pays de la carte mondiale retombent sur l anglais en attendant leur table ). pubspec 1.7.26+260.
- **Lot 259 : le job arme enfin ses limites, les workers meurent avec la fenetre fermee** : l enquete de la fuite de memoire a remonte deux trous du lot 191. LE PREMIER, LA POSE MUETTE : le retour du SetInformationJobObject n etait jamais lu, un job arme en echec silencieux restait NU ( pas de tuer a la fermeture, pas de plafond memoire ) pendant que la banniere du watchdog gardait son vert ( inJob lit l appartenance seule, le container et l integrite vivent dans le token de l enfant ) ; la fermeture de la fenetre tue le processus SANS prevenir son Dart ( le dispose du pool ne tourne jamais ), la destruction du job laissait donc les workers vivants, chacun avec son pdfium et ses documents ouverts ( trois survivants a 450 Mo apres UNE seule session, dix-sept processus et 1,4 Go dans le Task Manager sur la journee ). LA CAUSE, NOMMEE PAR L ECHEC FERME DU MATIN SUIVANT : code 87, ERROR_INVALID_PARAMETER, le lot 191 melangeait les constantes JOB_OBJECT_UILIMIT_* dans les LimitFlags de la struct etendue OU elles designent D AUTRES limites ( 0x20 la classe de priorite, 0x40 la classe d ordonnancement, 0x8 le compte de processus actifs, 0x2 le temps CPU ), le systeme lisait des limites sans leurs membres et refusait TOUTE la pose depuis le lot 191, sur toute machine. Les UI limits partent pour la bonne raison : leur vraie classe est JobObjectBasicUIRestrictions et les regles d imbrication des jobs ( le worker d un run de dev vit dans le job de sa chaine de terminal, la sonde du soir l a prouve, l imbrication exige que NI l un NI l autre ne pose d UI limits ) les interdisent sur la route imbriquee : les remettre refuserait chaque spawn sous VS Code, le worker et sa reparation des fichiers etrangers ( lot 255 ) ne reviendraient jamais ( la page blanche vecue au matin : sans worker, la voie in-process n a ni la reparation du 255 ni le repli du 254 ). Les murs qui restent : l AppContainer du lot 204 et son integrite basse, la DACL du dossier de travail, le plafond memoire et le TUE-A-LA-FERMETURE enfin poses, LUS et en echec ferme ( un job que le systeme refuse d armer refuse le spawn, le Dart retombe sur son rendu in-process du lot 218, le code du refus se lit dans le journal du run ). LE SECOND TROU, LA RAMPE DE SORTIE native : KillSpawnedChildren balaye la table des enfants du runner a la sortie de la boucle de messages ( TerminateProcess sur chaque enfant vivant, les tombes ferment leurs handles ), la fenetre fermee emmene ses workers quelle que soit l humeur du job, et le worker sans fenetre couvre sa sortie de la meme maniere. VALIDATION DU SOIR : croix fermee, ZERO processus restant. pubspec 1.7.26+259.
- **Lot 258 : la THSR reprend son nom, Taiwan passe avant la Chine dans les tuiles** : la sixieme tuile de Chine du lot 215 ( 20-28 N, 110-122,6 E ) couvre TOUTE la boite de Taiwan ( 21,8-26 N, 118-122,5 E ) et la deduplication par identifiant rendait alors la passe Taiwan vide : la grande vitesse taiwanaise se gravait au nom de la CHINE ( le run du soir la comptait dans les 93 022 troncons chinois, Taiwan repondait 0 troncon, 0 gare ), les gares suivaient par la meme dedup, seuls les 179 services restaient comptes par leur propre boite. L ordre du dict PAYS est l ordre de traitement : Taiwan en TETE reclame ses troncons et ses gares, la tuile chinoise les saute ensuite par identifiant ( la mecanique de Shanghai du maglev, appliquee aux pays ), et le collage des gares reste juste ( une gare taiwanaise re-vue par la tuile 6 tombe au test de proximite : la THSR ne vit pas dans le panier chinois ). NE PAS retailler la tuile : la cote du Fujian ( Fuzhou-Xiamen, 250 km/h ) vit vers 119,3-119,6 E, un bord est a 119,8 la couperait. Le gel se regenere par --telecharger ( le cache rejoue tout, les 2 requetes vides gelees de l Inde gagnees a la meme seconde par un miroir muet meritent une purge avant la relance ), monde/lgv suit par --ecrire. pubspec 1.7.26+258.
- **Lot 257 : les favicons lisent la tete des pages et refusent les reponses demesurees** : le plafond de 4 Mo du lot 195 refusait les pages volumineuses entieres, NetGate.get accepte desormais des plafonds PAR APPEL qui ne resserrent que ( maxBytes et truncated, champ truncated de NetResponse, transport direct et worker, protocole du worker : champs maxBytes et truncated ), la page d'un raccourci lit a travers une fenetre de 256 Ko ( kFaviconPageWindow, les liens d'icone et le titre vivent dans le head du document, l'echelle de dernier recours /favicon.ico de l'hote puis du domaine nu reste intacte ), un candidat d'icone marche sous son propre plafond de 2 Mo ( kFaviconMaxBytes, une vraie icone ne pese pas des Mo ), nouveau lib/core/image_edge.dart lit la taille declaree par les en-tetes png, jpeg, gif et webp AVANT tout decodeur, convertIcon refuse le canvas cache ou demesure ( kIconMaxEdge a 1024 px, la bombe de decompression meurt au reniflage ), icoToPng saute les entrees surdimensionnees ( maxEdge ), rasterizeSvgToPng refuse les svg trop denses a peindre ( maxShapes a 4096, le parse paie, jamais le rendu ), la tuile decode sous cacheWidth 138 ( un png geant meurt la, pas dans un tampon ), designDebugLog raconte les refus en debug seulement, tests ( nouveau test/image_edge_test.dart, net_policy_test etendu aux fenetres et aux plafonds resserres, favicon_test mis a jour au reniflage ). pubspec 1.7.26+257.
- **Lot 256 : le ruban et le menu Fichier ( le backstage )** : l editeur PDF gagne un RUBAN : les onglets File, Home, Insert, Comment, Protect, Organize et Convert traduits dans les huit langues vivent au dessus, Format n apparait que pendant l annotation d une page agrandie ( un outil actif ou une marque selectionnee ), le strip de chaque onglet reprend les boutons de l ancien stage ( Home : ouvrir, definir par defaut, fermer, recherche, sommaire, mode d affichage, rail, imprimer, historique ; Insert : page blanche, inserer un PDF ; Comment : le PDF annote et l aide courte ; Protect : le panneau de confiance et les diagnostics ; Organize : tout selectionner ; Convert : origine, compression, PDF/A, JPEG et les reglages DPI et qualite deplaces du stage ). Le menu File s appelle le BACKSTAGE ( le mot d Office et de Foxit ) : il couvre tout l ecran sous l onglet, la barre d etat RAM du shell reste visible, la premiere colonne porte New, Open, Save, Save as, Print, Share, Optimize PDF et Settings, la deuxieme les documents recents, la troisieme les details du fichier choisi ( taille, date, dossier, bouton ouvrir, le document courant quand rien n est choisi ). Save, Save as et Share portent une semantique honnete v1 : la copie annotee quand des marques existent, les octets originaux sinon, la destination TOUJOURS demandee ( l app n ecrase jamais le fichier qu elle lit ), la feuille de partage d Android vit au bout de la meme route. Settings ouvre la boite a outils ( deuxieme fenetre sur le bureau, page d accueil de l app sur Android ) et garde l entree visionneuse par defaut de Windows. Le paquet lib/pdf_editor_view reste pur plateforme : un snapshot immuable, une interface PdfEditorActions, la logique de chaque bouton dans son dossier ( backstage/new, /open, /save, /share... ), un PDF vierge A4 construit octet par octet ( le xref calcule ses offsets, le test le relit ), des logs de conception gates derriere kDebugMode ( le tree-shake les efface en release ) et aucun chemin complet dans les traces. pubspec 1.7.26+256.
- **Lot 255 : les types de page ecrits en chaines par un producteur etranger se lisent repares** : l enquete du 254 a nomme le coupable du fichier SV25-FR annote par PDF-XChange 11 : le /Type de la page annotee voyage en CHAINE LITTERALE, (Page) au lieu du nom /Page, et pdfium rejette alors le dictionnaire ENTIER ( la page repond sa taille par defaut 612x792 et aucun rendu, Foxit affiche tout, les pages voisines du meme fichier passaient, la bisection a disculpe les annotations une a une ). Le worker repare la COPIE SANDBOX AVANT l ouverture du document : les /Type (Page) des objets laches deviennent /Page a longueur egale ( aucun offset ne bouge ), ceux caches dans les object streams gonflent et l objet casse ressort LOOSE dans une maj incrementale en fin de fichier ( le controle y8 de la bisection a prouve la page reparee loose rend AVEC ses 23 annotations ; remplacer l object stream ENTIER cassait la lecture, le document rouvrait avec ZERO page, l objet casse ressort seul et le stream ne bouge pas d un octet ), un marqueur sans fermeture de dictionnaire ne se touche jamais ( un contenu qui dessine les douze octets garde son dessin ), un fichier sain ne decode meme pas ses octets ( la recherche par octets repond avant la lecture ), et l original de l utilisateur n est JAMAIS touche. Le chemin in-process hors sandbox garde la limite du 254. pubspec 1.7.26+255.
- **Lot 254 : la page annotee d un producteur etranger s affiche quand meme** : un fichier annote avec PDF-XChange 11.1.2 ( reecriture complete : xref stream, catalogue a l objet 2, taille qui descend de 39,8 a 38,8 Mo ) refusait son rendu DANS pdfium sur la page annotee seule ( le journal du canal : 38 rendus repondus ok=false en une minute, les pages voisines passaient, Foxit affichait tout ), la page restait blanche avec ses reprises en backoff. Le worker retente maintenant la page SANS ses annotations ( PdfAnnotationRenderingMode.none de pdfrx 3.2.0 ) avant de repondre l echec : la page s affiche, seules ses annotations restent non dessinees, le panneau de confiance garde sa liste et l export pdf du contenu ne touche pas aux octets du fichier. Le veritable bug vit dans pdfium embarque ( pdfrx_engine 0.10.0, la derniere version publiee ) : a reexaminer quand une mise a jour de pdfrx parait. pubspec 1.7.26+254.
- **Lot 253 : les 219 issues de l analyzeur apres la fusion des PR empilees** : le code pousse par la conversation parallele n avait jamais ete compile, ce lot reapare les pieces cassees. ( 1 ) LA SYNTAXE : le bloc de commentaire du lot 235 avait perdu son ouvrant dans le client du rendu ET dans le main du worker ( le texte du commentaire etait devenu du code, une cinquantaine d erreurs chacune ), et l accolade fermante de prefetchNeighbours manquait, idleSleepDue vivait a l interieur de sa voisine ( morte, jamais reference ). ( 2 ) LES IMPORTS : le codec hex vient de package:convert et PAS de package:crypto ( verify, x509, stamper, test des signatures, et convert rejoint les dependances ), le Clipboard de la copie manquait au show de services de pdf_pages, PdfAnnotSubtype manquait au test du surlignage, et le TextSelection du domaine se cachait derriere celui de material dans l overlay ( hide ). ( 3 ) LES NOMS : le local num de readSignaturesRaw masquait le type num de Dart ( renomme objNum ), latin1.decode n accepte pas de allowMalformed, le header inutilise du DER part. ( 4 ) LES DETAILS : le set des signataires du CMS passe a l element null-aware, le test disque n await plus un setLastModifiedSync void, le fromMap du texte porte son !, les 14 const des tests annots et sandbox, la chaine brute r'...' garde les echappements \( du contenu, la brace du for du test des signatures, et le crypto des dev-dependencies fait place au direct du lot 241. ( 5 ) LES QUATORZE TESTS ROUGES du premier run : les huit ARB de l editeur perdaient une virgule apres pdf-pdfa et en gagnaient une finale surnumeraire ( JSON invalide, les trois tests l10n refusaient de les lire ) ; la plausibilite UTF-16 des scripts exige desormais TOUTES les unites dans une plage connue et, pour la plage des ideogrammes qui collide avec les paires de l ASCII imprimable ( Erin, Dora, cafe fin et ab avec son NUL se lisaient en chinois ), au moins un octet haut dans le flux ( le japonais, le bengali et le myanmar non marques passent toujours ) ; le /BBox de l apparence gagne les espaces de /Rect ; et quatre fixtures hallucinees se corrigent : le rect du f manquait au texte de deux lignes ( la selection n y voyait qu un mot, le surlignage qu une ligne ), le fichier du test de la fenetre de scan passait de 100 a 10 octets ( il doit tenir dans head plus tail selon son nom ), le hex du titre chinois avec BOM redevenait le vrai ( les unites de ni hao shi jie ), et le litteral du test UTF-8 transportait des unites de code et pas des octets ( les six octets utf-8 d un titre de deux caracteres voyagent desormais un par unite ). ( 6 ) LE COMPILATEUR DU RUN : le spread `...(x ?? const [])` sans contexte de type devient List<dynamic> pour le compilateur du build natif ( l analyzeur, lui, le voit List<String> : analyze a 0 ne garantit pas que le run compile, et aucun test n importe pdf_pages ) -> `const <String>[]` explicite dans le stock des certificats approuves du lot 241, le seul site du depot qui nourrissait une API typee sans contexte. pubspec 1.7.26+253.
- **Lot 252 : les 36 infos restantes de l analyzeur, la suite du lot 251** : les accolades inutiles des interpolations partent ( les formes polonaises du moteur et un presentatif balkanique ou le caractere qui suit n est pas un identifiant, la cle de registre $exe du lecteur par defaut, la derniere branche du profil seatbelt du sandbox qui passe du + a l interpolation ), les declarations constifiables passent a const ( les profils des tests du sandbox, les 18 PdfMarkModel des tests des marques, per1 et per2 du presentatif francais, les longueurs du test du stamper : la longueur d un const String est une expression constante ), et les accolades NECESSAIRES restent ( $wa ne vaut pas $w suivi de a : le moteur garde ses braces la ou le caractere suivant continue l identifiant ). AUCUN changement de comportement. pubspec 1.7.26+252.
- **Lot 251 : la detechnicisation, les 212 infos de l analyzeur l us a une** : les recommandations du linter appliquees d un bout du depot a l autre, sans AUCUN changement de comportement. ( 1 ) LES CONSTS : les SingleActivator du clavier de l editeur ( 19 ), les PdfMarkModel des tests pdf_marks ( 29 ) et pdf_reading ( 5 ), les SandboxProfile des tests du sandbox ( 7 ), les Rect/Offset du peintre des cartes ( 4 ), MapEntry des fontes, IntegrityPorts, NetException, JsonEncoder des outils perf ; les prefer_const_declarations passent leurs final a const ( la policy du worker, les stops de la meteo, impPer de la conjugaison, tickY des regles, le budget du bench, les pieces des tests stamper et fonts ). ( 2 ) LES INTERPOLATIONS : les + de compose disparaissent au profit de $... ( les 50 sites du moteur de conjugaison, les 2 requetes open-meteo reecrites en litteraux adjacents, les cles de registre de pdf_default, la commande seatbelt du sandbox, les URL de pdf_default_test ). ( 3 ) LES NOMS : les constantes du moteur de conjugaison marchent en lowerCamelCase ( _ETRE_B -> _etreB, _PERS_FR -> _persFr, P4 -> p4, Rraw -> rraw, les locaux IMP -> imp et PQ -> pq restent dans leurs fonctions ), le local _fontRefs du stamper perd son soulignement ( fontRefs, l underscore est reserve au prive d une classe en Dart ). ( 4 ) LES DETAILS : le dart:ui inutile de pdf_pages part ( Offset et Rect arrivent par material ), la ligne 4873 passe sa RegExp en chaine brute r'[-\[]', les cascades simples deviennent des points ( tab.docs.clear() ), les if a une ligne gagnent leurs blocs ( core.dart, weather, render_client ), les null-aware elements de Dart 3.8 ( 'headers': ?headers, ?_draft ), ??= du make_manifest, les imports relatifs de bench deviennent package:, les chevrons des doc comments passent en backticks, et crypto rejoint les dev_dependencies du pubspec ( les outils perf l importaient en transitive ). AUCUN des changements ne touche une chaine produite, une cle l10n ou un natif ; l etat de pdf_worker_main ( ses locaux renommes ) etait deja repare dans l arbre par la conversation parallele. pubspec 1.7.26+251.
- **Lot 237, les rafales de vent du jour dans chaque bloc de ville** : les sources qui les portent ( Open-Meteo, MET Norway, NWS, wttr.in ) donnent la rafale maximale du jour en km/h, la ligne vit sous l'horloge du bloc ; met.no convertit ses mètres par seconde, Open-Meteo rend null quand son modèle n'en porte pas, les sources muettes ( IPMA, JMA, BOM, HKO ) ne montrent rien ; la ligne passe à l'ambre au-delà d'un seuil réglé dans les paramètres ( 60 km/h par défaut, 0 la garde toujours ambrée ), la saisie lit en km/h ou mph selon la rangée °C/°F et le seuil se stocke en km/h quoi qu'il arrive.
- **Lot 185 : visionneuse PDF par défaut surveillée** : mini-module au démarrage de Windows ( clé Run HKCU, argument `--pdf-default-check` traité avant le démarrage du moteur Flutter, délai d'une minute sur SSD et de deux minutes sur disque classique selon Get-PhysicalDisk, toast PowerShell si l'association est perdue ), section « visionneuse par défaut » dans les réglages ( définir comme visionneuse, vérifier maintenant, interrupteur de vérification au boot ), module en couches `lib/features/pdf_default/` ( domaine pur testé, ports et cas d'utilisation, infrastructure Windows ) et tests.
- **Lot 215 : la Chine du Sud-Est sort du trou des tuiles, Shanghai et Canton raccordées** : le découpage initial du lot 159 couvrait la Chine en cinq tuiles disjointes et le grand réseau de l'est tombait dans les trous. Shanghai ( 31,2°N, 121,5°E ) glissait entre la tuile 25-39°N / 95-118°E ( la longitude dépasse 118°E ) et la tuile 32-45°N / 105-127°E ( la ville commence sous 32°N ) : la Pékin-Shanghai s'arrêtait vers Nankin et seuls les 13 tronçons du maglev, boîte dédiée, paraissaient autour de la ville. Canton ( 23,1°N, 113,3°E ) glissait entre la tuile 17-33°N / 73-112°E ( la longitude dépasse 112°E ) et la tuile 25-39°N ( la latitude descend sous 25°N ) : la Wuhan-Canton s'arrêtait au sud de Changsha, le delta de la Perle restait vide. Deux tuiles de plus ferment le trou : ( 20-28°N, 110-122,6°E ) prend Canton, Shenzhen, Xiamen, Fuzhou et la côte jusqu'à Wenzhou, ( 27-33°N, 117,5-122,6°E ) prend Shanghai, Hangzhou, Ningbo, Wenzhou et le bout sud du Jinghu ; les tronçons recoupés se dédupliquent par identifiant comme toujours, les gares sans bâtiment de la zone profitent du verdict « desservie » du lot 170. Le gel se régénère par `--telecharger` : les tuiles anciennes sortent du cache quand il les connaît, les deux nouvelles interrogent le réseau, les coordonnées des points d'arrêt chinois suivent ( les listes d'identifiants changent ). pubspec 1.7.26+215.
- **Lot 214 : l'exécutable s'appelle LestangPdfEditor et la Toolbox devient les « Tools »** : l'application principale ( l'éditeur PDF, icône rouge ) a pour nom de fichier **LestangPdfEditor.exe** sur Windows ( BINARY_NAME du CMake ), **LestangPdfEditor** sur Linux et **LestangPdfEditor.app** ( exécutable LestangPdfEditor ) sur macOS ( PRODUCT_NAME de AppInfo.xcconfig, refs du pbxproj mises à jour ) ; le nom affiché est « Lestang - Éditeur de PDF » ( FR ) / « Lestang - PDF Editor » ( EN ) dans les titres de fenêtre ( launch_modes.dart ), « Lestang - Éditeur de PDF » en CFBundleDisplayName du bundle macOS et FileDescription « Lestang - PDF Editor » dans le Runner.rc. L'application secondaire « Boîte à outils » devient **« Lestang - Outils » / « Lestang - Tools »**, icône bleue : Windows gagne un AUMID explicite com.example.lestangOutils.Tools pour le processus `--toolbox` ( app_identity.cpp : IsToolsLaunch, ApplyToolsProcessIdentity, DressToolsWindow avec RelaunchCommand exe + --toolbox, RelaunchDisplayName « Lestang - Outils », RelaunchIcon = ressource bleue de l'exe ; la classe fenêtre porte déjà l'icône bleue compilée ), Linux cale l'application id des outils sur com.example.lestangOutils.Tools ( my_application.cc ) avec sa propre entrée .desktop, macOS provisionne un second bundle lanceur ~/Applications/Lestang - Outils.app ( editor_launcher.dart : deux bundles, le spawn des outils y passe, l'ancien bundle « Lestang - Éditeur PDF.app » est supprimé une fois quand sa plist le prouve nôtre ) avec l'icône bleue décodée du NOUVEL asset base64 assets/icon/app-icon.icns.b64 ( rastérisé depuis app-icon.svg par un pipeline maison, 6 entrées icns ic11..ic10 comme le rouge ). Les entrées .desktop Linux sont renommées d'après les ids ( com.example.lestangOutils.PdfEditor.desktop / .Tools.desktop, Exec=LestangPdfEditor [--toolbox], StartupWMClass assorti, icônes SVG hicolor renommées idem, anciens fichiers supprimés ). Windows : les deux raccourcis du bureau sont « Lestang - Éditeur de PDF » ( sans argument, icône rouge du roaming ) et « Lestang - Outils » ( --toolbox, icône bleue de l'exe ), le marqueur passe à shortcuts-214 et le refresh unique supprime les anciens .lnk ( Lestang Outils, Lestang - Éditeur PDF, Lestang - Boîte à outils ). Android : label « Lestang - Éditeur de PDF ». L'écran Informations suit le rôle ( info.dart, toolboxTitle ). Tests : launch_modes_test.dart et editor_launcher_test.dart mis à jour ( noms, marqueur 214, chemins des deux lanceurs, plists, les deux icns b64 décodés ). pubspec 1.7.25+214. REBUILD NATIF requis sur Windows, Linux ET macOS ( pbxproj/xcconfig ) ; `flutter test` pour le Dart. iOS et le bundle macOS principal : les icônes PNG ( AppIcon, Assets.xcassets ) restent à échanger localement en rouge, les binaires ne passent pas par le dépôt ( le Dock montrera le bleu du bundle principal tant que le PNG n'est pas remplacé ; les fenêtres de l'éditeur lancées depuis l'app passent déjà par le shim rouge ).
- **Lot 213 : l'éditeur PDF devient l'application principale partout, la cible Linux arrive** : sur Windows, macOS, Linux et Android, lancer l'exécutable SANS argument ouvre l'ÉDITEUR PDF ( fenêtre « Lestang - Éditeur PDF », icône rouge ), la « Boîte à outils » devient l'application secondaire lancée avec `--toolbox` ( icône bleue ) ; sur iOS il n'y a plus que l'éditeur ; le web garde sa règle ( sans argument = boîte à outils ). Dans l'éditeur, un raccourci ( bouton de la barre, caché sur iOS et le web ) ouvre la Toolbox : fenêtre détachée `--toolbox` sur le bureau, bascule dans la même fenêtre sur Android. Windows : le lancement par défaut porte l'AUMID explicite com.example.lestangOutils.PdfEditor et l'icône rouge ( app_identity.cpp : tout lancement est éditeur sauf `--toolbox` et les workers ), le canal par défaut du hand-over appartient à l'éditeur, le toolbox revendique le canal `-toolbox`, et les deux raccourcis du bureau sont rafraîchis une fois ( marqueur shortcuts-213 dans le dossier roaming ) : « Lestang - Éditeur PDF » sans argument avec l'icône rouge, « Lestang - Boîte à outils » avec `--toolbox`. macOS : le bundle lanceur de ~/Applications est provisionné dès le premier démarrage de l'éditeur ( plus seulement au premier spawn ). Linux : la cible arrive ( arbre linux/ depuis le gabarit Flutter 3.50.1 ) : le runner lit `--toolbox` avant GTK et cale le prgname et l'application id sur le mode ( éditeur = com.example.lestangOutils.PdfEditor par défaut, toolbox = com.example.lestangOutils ), deux entrées .desktop avec StartupWMClass assorti ( lestang-editeur-pdf.desktop sans argument, lestang-outils.desktop avec `--toolbox` ) et les deux icônes SVG installées en hicolor/scalable : deux entrées dans le lanceur, rouge et bleue. Android : l'icône du lanceur devient le swoosh blanc sur fond rouge #8C1F3B ( vector aplati, label « Lestang - Éditeur PDF » ), l'éditeur s'ouvre par défaut et le raccourci bascule dans la fenêtre vers la Toolbox. iOS : l'éditeur seul ( main.dart ), l'icône AppIcon reste à échanger localement ( les binaires ne passent pas par le dépôt ). Test : test/launch_modes_test.dart ( matrice editorModeOf par plateforme, args toolbox, raccourcis, icône roaming, script PowerShell avec icône ). REBUILD NATIF requis sur Windows et Linux ( runner C++ ), `flutter test` pour le Dart.
- **Lot 212 : l'éditeur PDF affiche sa propre identité dans la barre des tâches et le Dock** : l'éditeur ouvert sans l'app ( les lots 197 et 198, un seul exécutable ) s'affichait GROUPÉ avec l'app principale partout où le système regroupe les fenêtres d'un même logiciel. Windows : le processus éditeur porte un AppUserModel ID explicite ( com.example.lestangOutils.PdfEditor, lot 212, app_identity.cpp ), l'app principale garde l'ID par défaut ( son épingle et son bouton ne bougent pas ) : deux boutons dans la barre des tâches, deux groupes dans l'onglet Processus du Gestionnaire des tâches ( l'onglet Détails liste toujours deux lestang_outils.exe, il montre les processus, pas les fenêtres ). L'icône ROUGE d'Olivier : le pipeline maison du dépôt la rastérise depuis assets/icon/app-icon-editor.svg ( scanline + LUT de dégradé, masters 2048/1536, .ico à 7 entrées BMP 16-48 + PNG 64-256, .icns à 6 entrées ) et ses octets vivent DANS LE CODE ( editor_icon_data.cpp, le dépôt transporte du texte, aucune ressource binaire ) : ils atterrissent une fois dans %APPDATA%\Lestang Outils\editor_icon.ico, la fenêtre ( WM_SETICON petit et grand ), l'épingle et la jump list ( RelaunchCommand "exe" --pdf-editor, RelaunchDisplayName, RelaunchIcon sur le même fichier ) lisent le même fichier, refus de dossier jamais fatal ( l'icône par défaut reste ). macOS : le Dock groupe par bundle, un lanceur qui relance le binaire n'y suffit pas : le Dart provisionne ~/Applications/Lestang - Éditeur PDF.app au premier spawn de l'éditeur ( editor_launcher.dart, idempotent, une fois par processus ) : plist à lui ( le même com.example.lestangOutils.PdfEditor que l'AUMID Windows ), exécutable = SYMLINK vers le binaire principal ( argv 0 désigne le lanceur, AppKit lit le bundle autour ), Frameworks et flutter_assets = symlinks vers le bundle principal, icône AppIconEditor.icns décodée de l'asset base64 assets/icon/app-icon-editor.icns.b64 ; une provision qui refuse retombe sur le binaire nu ( debugPrint, la fenêtre s'ouvre groupée comme avant ). Linux : pas de dossier linux/ dans le dépôt aujourd'hui, le pattern est prêt pour le jour où le runner existe ( AUMID côté Windows, bundle côté macOS, le lancement reste --pdf-editor ). Android et le web ne changent pas. Test : test/editor_launcher_test.dart ( racine du bundle, chemins du lanceur, identité de la plist, l'icns décodée bien formée ). REBUILD NATIF requis ( main.cpp et le CMake du runner changent ), Dart seul côté lib.
- **Lot 211 : les gabarits de la vue, le bloc et les signets alignes sur le site** : la vue demenage dans lib/views/ ( glass_card, scroll_area, floating_box, search_bar, fit_text, side_panel, panel_icons, cards_icons, pill, tous les imports recables ; pill reste du code mort, jamais importe, sa suppression est une decision d Olivier ). Le bloc de verre perd la barre bleue de 3 px ( la demande l exclut de l app, le site garde la sienne ) et sa teinte suit EXACTEMENT le style sheet : dark rgba(15,21,42,.5), light rgba(255,255,255,.62), bordures rgba(255,255,255,.14) / rgba(28,34,51,.16), verre fort rgba(15,21,42,.72) / rgba(255,255,255,.88). L ascenseur glisse a la molette : ScrollArea anime chaque cran ( 150 ms easeOut, un nouveau cran retarget l animation en vol, clamp aux bornes ), le Listener vit DANS le SingleChildScrollView autour du contenu ( le pointerSignalResolver garde le PREMIER registrar, le listener profond gagne sur le handling natif ), le reduced motion du systeme garde le saut direct et le drag natif du pouce ne bouge pas. Les signets gagnent leur gabarit dedie lib/views/shortcut_tile.dart ( ShortcutTile, ShortcutListRow, AddTile, AddListRow, + les modeles prives _TileIcon et _DeleteMark deplaces de shortcuts.dart ) : le survol du site atterrit ( fond verre, elevation de 2 px, ombre 0 8px 32px, 220 ms ease, le bouton Parametres suit le soulvement, Positioned top 4 right 6 comme le web ), les tuiles reposent TRANSPARENTES ( le grisatre part ), la porte Ajouter porte sa bordure POINTILLEE ( DashedBorder de lib/views/dashed_border.dart, dash 3 / gap 3, 1.5 px, 35 % au repos et 70 % au survol, la meme porte hover verre/elevation/ombre ), le mode deplacement dessine ses pointilles jaunes ( 0xccffd25e ) dans le foreground de la tuile pour qu ils suivent le soulvement. Le blur par tuile du site ( backdrop blur 14 ) n est PAS porte : le bloc floute deja derriere, un backdrop imbrique coute trop sur les machines faibles. Tests nouveaux test/shortcut_tile_test.dart ( 4 cas : verre du survol, transparence du repos, pointilles de l ajout, eclaircie au survol ) et test/scroll_area_test.dart ( 3 cas : glisse du cran, clamp au bout, retour au natif sur demande ). pubspec 1.7.23+211. AUCUNE cle l10n, Dart seul, aucun natif.
- **Lot 210 : la météo redevenue vive, le net worker garde ses connexions et répond par vagues** : le run lisait ~7 s pour lire 9 villes ( l'écran de météo lance bien ses lectures EN PARALLÈLE, mais le net worker confiné du lot 195 traitait les requêtes de sa passe UNE PAR UNE ( await dans la boucle ) ET _httpGet ouvrait un HttpClient neuf par appel, refermé dans le finally : chaque ville payait son DNS + TCP + handshake TLS entiers, l'ancien transport direct gardait son http.Client en keep-alive et paraissait instantané ). FIX : UN HttpClient pour la vie du worker ( connectionTimeout de la politique, autoUncompress, keep-alive natif : le DNS et le TLS d'un hôte se paient une fois par rafraîchissement ), la passe lit ses requêtes puis les répond PAR VAGUES DE 8 ( kNetPassWidth, netPassWaves pur et testé, Future.wait par vague, chaque réponse garde son id et l'ordre ne compte pas, les requêtes qui atterrissent pendant une vague attendent la passe suivante de 20 ms ). Le client, la politique, le watchdog et le protocole ne bougent pas. Test : netPassWaves coupe 0/8/9/20 fichiers en [8]/[8,1]/[8,8,4]. AUCUNE clé l10n, AUCUN natif, rebuild Dart seul.
- **Lot 209, largeur unique des icones meteo ( etalon du 51 )** : la rangee melait les largeurs d encre vraie ( 13.50 pour le soleil du 0, 14.28 au 1, 15.60 au 2, 17.93 au 3, 18.39 au 80, 20.03 au 75 ) ; les 28 WMO passent au calibre du nuage du 51 ( 19.42, trait rendu compris, l echelle des transforms internes payee : le contour 0.90 du nuage rend a 0.70 sous son scale(0.78) ), mesure par echantillonnage des chemins ( Bezier et arcs, transforms imbriques, extension des traits par le facteur d echelle ) : chaque icone prend la largeur du 51 et son centre d encre pose en ( 12, 12 ), le groupe racine porte le calage ( translate seul quand la largeur y est deja, translate+scale sinon : 1.4387 pour le soleil, 1.0833 au 3, 0.9696 au 75 et au 86 ), RIEN d autre ne bouge dans les fichiers ; le halo blanc suit et tient dans le viewBox sur les 28 ( le recentrage rentre le halo des orages 95-99 dans le cadre, il debordait en haut ), les centres verticaux qui trainaient de 11.84 a 12.30 se posent tous a 12.00 ; LES 9 LUNES NE CHANGENT PAS : les 8 phases et le croissant du moon.svg portent DEJA l empreinte exacte de la pleine lune ( encre 2.60..21.40, soit 18.80 de diametre avec le lisere, centre ( 12,12 ), l arc externe du croissant est le meme cercle r=9 que la pleine lune, verifie par la meme mesure ), l etalon du 51 ne s y applique pas ; weather.dart ne change pas, Dart seul, AUCUNE cle l10n, pubspec inchangé.
- **Lot 208, contour gris fonce des icones meteo ( contraste )** : sa capture lisait les nuages blancs et les flocons bleu clair fondus dans le fond clair de la carte ; l encre des 37 SVG de assets/icon/meteo/ gagne son poids : le contour du nuage clair passe du gris moyen #868e96 a 0.70 au gris fonce #495057 a 0.90 ( le nuage sombre garde son #343a40, meme epaisseur 0.90 ), les traits de neige #4dabf7 0.50 deviennent #1971c2 0.70, les etoiles et stalactites de verglas #22b8cf passent au teal profond #0b7285, les lignes de brouillard #9ca3af deviennent #495057, le degrade de bruine descend de #a5d8ff-#4dabf7 a #74c0fc-#1971c2 et le lisere orange du soleil et de la lune s epaissit de 0.50 a 0.80 ; le halo blanc ( 2.65 a 3.80 ) qui porte les fonds sombres ne bouge PAS et les degrades 3D restent ( le contraste des objets graphiques vise 3:1 sur fond clair, WCAG 1.4.11 ), weather.dart ne change pas ( les SvgPicture.asset servent les memes chemins ), Dart seul, AUCUNE cle l10n, pubspec inchangé.
- **Lot 207, un net worker mort ne tue plus la meteo** : le run du build sandbox ( Lestangouils.sandbox4AC ) lisait la panne sous chaque ville : "Météo indisponible : vérifiez la connexion. ( PathNotFoundException ... req_cc18bac0e4e4b97879aff303716-87.json, errno = 3 )" ; le lot 206 faisait mourir le client quand son enfant mourait ( _die efface le workDir ) mais le DesktopTransport n écoutait que la violation : le client mort restait câblé dans _inner et chaque appel écrivait sa requête dans le dossier disparu, pour toute la séance ( l id 87 dit un worker qui a servi 86 appels avant de tomber ). FIX : la porte écoute la mort ( onDied décroche le client, _died compte, le prochain appel démarre un worker neuf, trois morts dans la séance replient sur le transport direct pour de bon ), _send garde son client mort ( réponse "worker died" sans toucher au dossier supprimé ), _die dit la vraie cause ( "worker died" ou "sandbox violation" ) et get() ne câble jamais un worker déjà mort ; le bloc lunaire garde la main pendant la panne ( la phase se calcule ici, sans réseau ). Dart seul, pas de rebuild natif, AUCUNE cle l10n, pubspec inchangé.
- **Lot 206vingthuitier : deux pages vivantes partageaient un GlobalKey, la file du worker gagne sa priorite** : le run du lot 27 tuait la page au premier setState du zoom : l ecran rouge lisait l assertion _InactiveElements.remove ( framework.dart 2175 ), chaque page du PageView de zoom posait RepaintBoundary(key: _lensBoundary), UN SEUL GlobalKey de la loupe du lot 177, et l allowImplicitScrolling du lot 27 garde la voisine vivante : deux pages gonflent la meme cle, l arbre meurt ( le log du run le prouve : le crash tombe juste apres sharp computed uid=1, aucun send raw ne suit ). FIX : _lensBoundaries, une borne par page ( Map keyed par uid, putIfAbsent dans l item, la loupe lit la borne de LA page qui dessine via son uid, les bornes partent avec les maps du zoom ). ET LA FILE DU WORKER GAGNE SA PRIORITE : le worker reste unique et sequentiel ( un seul processus confine, une requete a la fois, garde _scanning du lot 26 ), mais sa passe lisait les requetes dans l ordre ALPHABETIQUE des fichiers ( req-...-10 avant req-...-2 ) et les vignettes du rail y siegeaient a egalite avec la page en scene ; la passe lit d abord toutes les requetes, puis les marche PAR PRIORITE : pri 0 la page en scene et tout ce qui tape ( open, recherche, plan, docinfo, pipette ), pri 1 la voisine du scroll implicite, pri 2 les vignettes du rail, l id garde l ordre dans une priorite. La cle pri traverse renderCmd ( protocole ), renderJpeg/renderRaw ( client, le log send... gagne pri= ), _SandboxPage pri: ( base et couche nette ), le rail passe pri: 2, l item du zoom passe pri: 0 en scene et 1 en voisine ; test du protocole couvert. AUCUNE cle l10n.
- **Lot 206vingtseptier : les vignettes montraient un COIN de page, le rail du zoom gagne son bloc opaque, la page entiere tue l a-coup du drag** : DEUX racines lues dans le run. ( 1 ) Les vignettes, la vue continue et la base du zoom rendaient un coin de page : dans pdfrx 3.x la paire width/height de PdfPage.render nomme la SOUS-ZONE en pixels ( le coin a l origine, 72 dpi ), pas une echelle, la route des tuiles de base du worker passait la paire et pdfium rendait le carre du haut gauche ; le fix passe fullWidth/fullHeight ( la taille virtuelle ou la page entiere se met a l echelle, la meme route que le crop du lot 205 lit depuis le debut ). ( 2 ) L a-coup du zoom a 400 % : la couche nette ne couvrait que la zone VISIBLE ( crop + marge 20 % ), chaque pan demandait sa nouvelle tuile et la viande etiree ( BoxFit.fill ) sautait dans le cadre neuf le temps du rendu ; la couche nette du zoom devient la PAGE ENTIERE a l echelle de la matrice, une seule texture via la route raw ( renderRaw sans crop, pdfium rend nativement, ~15 Mo en ~240 ms dans le log ), budget kMaxTilePixels ( 8 Mpx ), la classe _ZoomCrop part, et le PageView gagne allowImplicitScrolling: true : les pages voisines ( -1, +1 ) se construisent et se chargent nettes, le swipe atterrit sur une page deja pretee. Le rail des vignettes siege dans un bloc OPAQUE du gabarit des mini-blocs ( Material arrondi 12, glassBorder, fill opaque 0xff152a3a / 0xffe2e6f0 : les vignettes ne se lisent plus a travers le fond ), une croix en tete ferme le bloc ( le toggle du ruban reste, 1 cle l10n pdf-rail-fermer dans les 8 ARB de l editeur, tools/arb_to_l10n.py regenere le glossaire runtime, 8 lignes de plus ) et la liste garde sa voie a droite : l ascenseur se pose sur le padding ( EdgeInsets.only(right: 10) ), jamais sur les vignettes. Le bouton Infos empilait sa carte : la garde _docInfoOpen ne laisse qu UN dialog a la fois ( wrapper try/finally ). Et le faux positif du risque : un /OpenAction nu ( la plupart des guides de marque en portent un, il ouvre la vue de depart ) faisait HIGH, il lit desormais LOW ( le panneau Informations garde sa note orange, la barre de statut ne parle que pour le HIGH : chiffre et JavaScript ), test pdf-doc-avert-action couvert. Les icones de la meteo : le dossier assets/icon/ du pubspec ne couvre JAMAIS ses sous-dossiers, les 37 SVG de assets/icon/meteo/ restaient hors du bundle depuis le premier lot, l entree assets/icon/meteo/ les y met ( le lot 206vingtsixier avait blame les degrades d Impeller, le switch Skia de main.cpp reste pour la stabilite ) ; rebuild natif requis ( main.cpp et pubspec ont bouge ).
- **Lot 206vingtsixier : la tempete de l open tuait la premiere page, le rail revit dans le zoom, Impeller rend les icones muettes** : le render-debug.log du run trace LA tempete, le Timer.periodic de 20 ms du worker relancait le MEME open ~75 fois ( le scan est async, le handler open suspend des secondes, le fichier de requete attend sa suppression, chaque tick le relit et le relance ) : reponses en double, PathNotFoundException sur la suppression, timeout de 60 s du cote du parent, premiere page figee, et le crash du taux tape tombait dans la meme tempete. FIX : la garde _scanning ne laisse qu UN scan a la fois ( scan() garde et delegue a _scanPass, le fichier de requete meurt dans sa propre passe avant que la prochaine ne le relise ). Le rail des vignettes revit dans la vue de zoom : la condition _zoomed != null qui le masquait par design part de _area, le toggle du ruban refonctionne en zoom et un clic de vignette y change la page ( _zoomTo dispose et recree le PageController sur l index ). Le dialog du taux durcit son pop : Navigator.of(dialog) remplace le context de la page dans apply ( le dialog meurt seul, la page reste ). Et le Flutter 3.50 du run faisait d Impeller le moteur par defaut de Windows : les 37 SVG du ciel de la meteo ( tous en degrades ) ne dessinaient plus, le runner coupe le moteur sur la route fenetre ( project.set_impeller_switch(ImpellerSwitch::Disabled) dans main.cpp, retour a Skia, rebuild natif requis ). AUCUNE cle l10n ce lot. Les fichiers de l app principale ( main.dart, weather.dart : bouton editeur retire, Tooltip standard sur la ligne sans prevision ) restent LOCAUX : le repo ne porte pas leurs versions divergees.
- **Lot 206vingtcinqier : la premiere page ouvre seule, les vignettes du zoom derivent du device pixel ratio, le taux du zoom se tape** : le run lisait une ouverture qui demandait ses N tuiles a la grille avant que la premiere page ne se montre, l ouverture force desormais PdfViewMode.continuous + le bandeau vertical des vignettes ouvert ( le rail du lot 186, ReorderableListView.builder paresseux : la premiere page s affiche tout de suite, les vignettes du bandeau marchent seules, le worker repond d abord aux visibles, la grille du milieu attend le bouton multi-pages ) ; le zoom lisait une page molle a 400 % : le tuile du crop dessinait ses pixels a la taille LOGIQUE ( scale = s * scaleBase ), l ecran les etirait du device pixel ratio ( 1.25 a 1.5 sur Windows ), le crop rend maintenant un pixel par point du panneau ( cropPx = largeur visible * s * dpr ) et le budget pixel du crop monte avec le dpr au carre pour ne pas plafonner l echelle nette ; et le taux en pourcent de la barre flottante devient un bouton : un clic ouvre la carte de l editeur, la valeur se tape au clavier ( le champ prend son pourcent, Entree applique, la virgule decimale passe ) et les taux predefinis des lecteurs siegent a cote ( 50, 75, 100, 125, 150, 200, 300, 400, 600, 800, un tap applique ), l ecriture chevauche le slider du lot 24 ( ancre au centre, clamp 100 a 800 ) ; 1 cle l10n pdf-nav-zoom-valeur dans les 8 ARB de l editeur, tools/arb_to_l10n.py regenere le glossaire runtime ( 8 lignes de plus, rien d autre ne bouge ).
- **Lot 206vingtquartier : le zoom ancre au CENTRE et la barre flottante de navigation en bas a droite** : le run lisait une page qui glissait vers le bas a droite a chaque cran de molette ( l ancre suivait le curseur, la page fuyait le pointeur ), tout le zoom du lot passe desormais par _zoomWriteScale : l ancre est le CENTRE de la vue ( o' = c - ( c - o ) * r ), la page grossit symetrique autour du milieu de l ecran et rien ne glisse, le clamp et la plage [1.0, 8.0] ne bougent pas ; et la vue de zoom gagne la barre flottante du run, en bas a droite, meme verre que les pastilles ( glassFillStrong + glassBorder, IconButtons 40x40 ) : premiere page, precedente, la page en scene sur toutes ( n / total ), suivante, derniere, l affichage une seule page ( PdfViewMode.continuous, quitte le zoom ), l affichage multi-pages ( PdfViewMode.grid ), le zoom - / slider / + et le taux en pourcent ; 9 cles l10n pdf-nav-* ( premiere, precedente, suivante, derniere, une-page, multi-pages, zoom-moins, zoom-plus, zoom-taux ) dans les 8 ARB de l editeur, tools/arb_to_l10n.py regenere le glossaire runtime ( 72 lignes de plus, rien d autre ne bouge ).
- **Lot 206vingttroisier : le harden posait un DACL NULL depuis le lot 191, l ACL vivait dans le slot du owner** : le run du 206vingtdeuxier tranche TOUT : `client start: acl=D:PAINO_ACCESS_CONTROL` = le workDir n a AUCUNE ACE ( un DACL null ), le pipe livre les jalons du runner ( cpp up, engine run ok, plugins registered, chaque echo [file refused code 5] ), le VM service parle, puis le Dart de l enfant meurt sur createSync(in/) errno 5 ( exception non geree : l engine pompe un zombie, le timeout de l open perd sa minute ) et le watchdog lit enfin la vraie confession : `worker confined: inJob=true integrity=4096 appContainer=true containerSid=S-1-15-2-...` ( l enfant est BASSE integrite, tolerated par le contrat du lot 205 mais jamais lue avant ). LA RACINE : SetNamedSecurityInfoW recevait l ACL en QUATRIEME parametre depuis le lot 191 ( ppsidOwner ), le slot du DACL ( sixieme ) restait null : l appel reussit, le systeme pose un DACL NULL, et un DACL null accorde tout au monde dans la theorie classique mais l AppContainer IGNORE ce raccourci, sans une ACE qui nomme son SID l acces refuse ( code 5 ). Six lots de harden reussi, zero ACE posee, et GrantContainerAccess portait le meme defaut. FIX : l ACL passe dans SON slot ( sixieme, owner et group intacts ) dans HardenDir ET GrantContainerAccess, avec UNPROTECTED_DACL pour que les ACE heritees du profil du conteneur continuent de couler ; et le harden pose aussi le LABEL MANDATORY LOW ( AddMandatoryAce, SACL S:(ML;OICI;NW;;;LW) heritable ) : un enfant basse integrite ne peut PAS ecrire un dossier sans label ( il repond medium par defaut, le mur d integrite refuse l ecriture avant meme le DACL ), le label LOW couvre le workDir et tout ce que le parent y ecrit apres ( in/, out/, les copies des PDF ), un process bas d une AUTRE appli reste devant le DACL ( les 4 ACE seules nomment les invites ). ReadDirSddl lit desormais DACL ET label : le prochain `client start: acl=` doit montrer `D:P(A;OICI;GA;;;...)` ET `S:(ML;OICI;NW;;;LW)`. Le worker Dart qui rate ses dossiers meurt FORT et VITE : print sur stderr ( le pipe le porte ) + exit(1), le watchdog lit la mort en 3 s, plus de zombie d une minute.
- **Lot 206vingtdeuxier : l assertion du CRT figeait l enfant par dialog, le workDir doit montrer son vrai DACL** : le run du 206vingtetunier livre LA preuve : `pipe| cpp cpp up: worker mode, 3 args [file refused code 5]` arrive 190 ms apres le spawn ( le pipe herite MARCHE, l enfant ATTEINT sa branche worker ), puis un dialog Debug Assertion Failed de l UCRT ( lowio write.cpp ) fige l enfant 21 s jusqu au clic et le watchdog lit sa mort. DEUX causes s enchainent : ( 1 ) l ecriture de worker-cpp.log dans son PROPRE workDir refuse avec le CODE 5, acces refuse, alors que le hardenDir repond reussi ( hardened=true ) : le bug produit du jour ; ( 2 ) le _wfreopen_s du stderr vers worker-stderr.log rate ( code 5 encore ) et la doc du CRT dit qu un freopen qui rate FERME son stream : le fprintf du jalon suivant ecrit sur un stderr ferme, l assertion lowio s affiche en dialog et gele l enfant ( le mutisme des runs precedents tenait au meme piege a l envers : avant le pipe, le stderr sans handle etait ignore en silence, aucun dialog, enfant vivant et muet ). FIX : l echo des jalons refuses passe par un WriteFile BRUT sur le handle du stderr de l OS ( aucune couche CRT, aucun assert possible, le code du refus lu AVANT tout autre appel ), la redirection _wfreopen_s vers worker-stderr.log disparait ( le pipe herite porte tout : engine, VM et jalons ; personne ne ferme jamais un stream du petit ). INSTRUMENTS DU DACL ( le code 5 reste a trancher ) : nouveau canal dirAcl ( GetNamedSecurityInfoW + ConvertSecurityDescriptorToStringSecurityDescriptorW ), le client logue le SDDL par `client start: acl=...` ; checkChild lit le TokenAppContainerSid DU TOKEN de l enfant, le watchdog le logue UNE fois ( `worker confined: ... containerSid=S-1-15-2-...` ) : la vraie ACE et le vrai principal nomment la jambe cassee au prochain run ( ACE absente du DACL reel, SID qui ne colle pas, ou plus profond ).
- **Lot 206vingtetunier : l enfant parle par un pipe, ses mots ne meurent plus dans le dossier muet** : le run du 206vingtier tranche le spawn ( la cle aplatie passe, pid=39924, l enfant vit 60 s ) mais l enfant reste SILENCIEUX : `worker log: dart absent, cpp absent, err absent`, pas meme le premier jalon C++ qui precede tout le reste. Un enfant confine ne possede ni console ni garantie d ecriture dans son workDir : TOUT ce qu il pouvait dire mourait sur place. Le spawn branche desormais le stderr de l enfant sur un PIPE HERITE ( STARTF_USESTDHANDLES, bInheritHandles vrai, le parent garde la main en lecture ) : le pipe traverse le conteneur quel que soit l etat des ACL, un thread detache du parent lit jusqu a l EOF ( la mort de l enfant ferme son bout ) et verse chaque ligne dans render-debug.log ( prefixe pipe|, la meme ligne de temps que le Dart ). Le runner de l enfant eche ses jalons sur ce pipe quand l ecriture de worker-cpp.log refuse ( avec le code systeme du refus ), et le parent logue le verdict du hardenDir de son workDir ( client start: hardened=true|false ). Les scenarios du prochain log : `pipe| cpp cpp up: worker mode... [file refused code N]` = l enfant ATTEINT sa branche worker et l ACL refuse son ecriture ( le code N nomme le refus ), `pipe|` muet avec hardened=true = l enfant ne passe meme pas wWinMain ( loader ), `pipe|` avec des mots du VM ( kernel, isolate ) = l engine parle enfin.
- **Lot 206vingtier : la cle du bundle coupait le dossier en deux, le spawn muet parle jambe par jambe** : le run du 206dixneufier trace un NOUVEAU refus, plus profond d un cran : `client spawn failed: Bad state: no native sandbox on this machine` ( les vignettes instantanees venaient du repli parent ). La cause se lit dans la cle elle-meme : le stamp kernel du 206dixneufier portait le chemin REEL de l image, `flutter_assets/kernel_blob.bin`, et son SLASH vit dans la cle du dossier du bundle : la copie atterrissait dans un dossier IMBRIQUE ( ...\bundle-...-flutter_assets\kernel_blob.bin-... ), les stat et existsSync du Dart acceptent les slashs avant mais le chemin arrive tel quel dans CreateProcessW qui refuse ( le spawn de la veille passait avec la constante no-image, sans slash ). Le label du stamp vit desormais APLATI dans la cle ( flutter_assets_kernel_blob.bin ). En meme temps, le refus natif MUET recoit sa voix : chaque jambe du Spawn ( MakeJob, conteneur, capacite net, liste d attributs, security capabilities, CreateProcessW, le job qui refuse le process ) nomme son appel et son code systeme dans g_spawnFailure, le message spawn_failed du canal le porte, spawnInJob le garde dans spawnFailure public au lieu de l avaler, le StateError du spawn le crie, et le spawn tente une SECONDE fois apres 400 ms ( un exe fraichement copie attend parfois le scan d un antivirus, une image verrouillee repond une fois et jamais deux ) : plus jamais un zero sans mot.
- **Lot 206dixneufier : le runner confine rend le worker headless et son stderr atterrit enfin** : le run du 206dixhuitier tranche le scenario (b) : spawn ok, enfant vivant et confine, 60 s de mutisme total, `worker log: absent` alors que la copie du bundle portait bien le kernel instrumente ( la cle avait change par son seul suffixe, la copie etait fraiche ) : le Dart de l enfant n a JAMAIS tourne. Le runner stock fabrique au worker une fenetre fantome avec son view controller complet, une surface D3D nee dans l AppContainer ( suspect numero un du blocage, le Create peut pendre indefiniment dans le conteneur ), et l enfant ne possede aucune console : les erreurs de l engine allaient nulle part. Le runner desormais aiguille sur --pdf-worker AVANT toute fenetre : un moteur flutter::FlutterEngine HEADLESS ( aucune fenetre, aucune vue, aucun device D3D ), les plugins et le canal du sandbox enregistres comme sur la route fenetre, une pompe sur ProcessMessages ( un worker oisif reve au plus deux fois par seconde ), ses jalons dans worker-cpp.log ( cpp up, stderr captured, engine run ok/failed, plugins registered, pumping ) et le stderr/stdout du processus entier branches dans worker-stderr.log a la racine du workDir. Le parent relaye les trois journaux ( prefixes worker|, cpp|, err| ) a chaque passage de son poll et le timeout de l open nomme l etat des trois fichiers. Correctif en vol : le stamp kernel de la cle du bundle cherchait data/kernel_blob.bin, le vrai chemin du debug est data/flutter_assets/kernel_blob.bin, le stamp repondait la constante no-image et le prochain changement Dart seul aurait rejoue le kernel perime ( le run du dixhuitier n a trace une copie fraiche que parce que la chaine de la cle elle-meme avait change ).
- **Lot 206dixhuitier : le bundle du conteneur embarquait l empreinte du kernel, le worker jouait le Dart perime** : le run du 206dixseptier laisse le diagnostic a moitie : le worker repond muet et AUCUNE ligne worker| n apparait, mais le spawn arrive 10 ms apres le workDir ( pas de copie ) : la cle du bundle ne portait que la taille et la date de l EXE, or le 206dixseptier ne changeait que du Dart, l exe n a pas bouge, la cle non plus, et l enfant a rejoue le kernel_blob.bin de la copie precedente SANS son instrumentation ( bug produit reel : toute modification Dart seule laissait le worker sur le code du build precedent tant que l exe ne changeait pas ). La cle du bundle porte desormais le stamp de l image Dart ( taille et date du kernel_blob.bin du debug, de l app.so du release ), une copie fraiche suit chaque changement de code, et le timeout de l open logue l etat du journal du worker ( absent = le Dart de l enfant n a jamais ecrit sa premiere ligne, des octets = l enfant tourne et le log dit ou il s arrete ).
- **Lot 206dixseptier : l enfant muet raconte sa vie depuis son workDir** : le run du 206seizier ouvre la route : le workDir vit enfin dans le profil du conteneur ( Packages\lestangoutils.sandbox\AC ), le bundle se copie, le worker se spawn ( pid dans le log ), le watchdog le voit vivant et confine... et l open timeout apres 60 s sans jamais de reponse : l enfant tourne mais son Dart ne parle pas ( son main n a jamais atteint la boucle, l init de pdfium pend, ou le scan de son dossier in/ echoue en silence a chaque passage, le catch avalait tout ). Le worker confine ne peut pas ecrire hors de son dossier de travail mais il peut y ecrire : chaque etape de son demarrage ( worker up, pdfium ready, folders ready ), chaque requete vue, chaque reponse ecrite et chaque erreur de scan ou de handler ( plafonnees a dix lignes ) desormais atterrissent dans worker-debug.log a la racine du workDir, et le parent relaye chaque nouvelle ligne dans render-debug.log a chaque passage de son poll ( prefixe worker|, debug seul ). Le prochain run dit exactement ou l enfant s arrete : un worker-debug.log absent = le Dart de l enfant n a jamais tourne ( le runner stock creee sa fenetre et son engine avant le main Dart, suspect numero un ), un log arrete sur worker up = l init de pdfium pend dans le conteneur, un scan failed repetition = le dossier in/ refuse ses droits a l enfant.
- **Lot 206seizier : le dossier du conteneur revenait de son SID, pas de son nom** : le run du 206quinzecier livre le coupable exact : `(stage 3, code 2147943737)`, soit 0x80070539, ERROR_INVALID_SID, etage 3 = GetAppContainerFolderPath. Les etages 1 et 2 passaient ( le profil AppContainer existe bel et bien ), seul l appel du chemin refusait : la doc de userenv nomme son premier parametre pszAppContainerSid, la CHAINE SID ( S-1-15-2-... ) du conteneur, et le code du lot 204 lui passait le moniker `LestangOutils.Sandbox` ( le commentaire du lot 204 croyait corriger l inverse, c etait la regression qui fermait toute la route sandbox : aucun worker n a jamais tourne sur la machine de dev, les tuiles et le net worker rendaient en direct dans le parent ). ContainerDir convertit desormais le SID du profil en sa forme textuelle ( ConvertSidToStringSidW, sddl ) avant l appel, l etage 3 compte la conversion, l etage 4 l appel du chemin, l etage 5 la recreation du dossier manquant. La route sandbox peut enfin s ouvrir : le prochain run lit la copie du bundle, le spawn, l open et les tuiles dans render-debug.log.
- **Lot 206quinzecier : le refus du conteneur dit son etage et son code** : le run du 206quatorzecier tranche : le log lit `client start: no container folder` puis `client spawn failed: Bad state: no container bundle for the sandboxed child` et `tile road off: client=true doc=true` sur toute la session. La jambe cassee est le dossier du profil AppContainer : le canal natif repond mais containerTemp rend no_container ( ContainerDir echoue, soit la creation du profil, soit le chemin du dossier ), le spawn echoue ferme et l app entiere rend en direct dans le parent ( pages nettes en base, pixelisees au zoom ). Le natif porte desormais l etage et le code exact du refus ( 1 creation du profil, 2 derivation du SID, 3 chemin du dossier, 4 dossier absent a recreer, chaque HRESULT dans le message de containerTemp ), un dossier de profil nettoie a la main se recree, et la chaine du bundle dit ses propres refus ( dossier absent, stat de l exe, copie refusee, copie jamais posee ) dans l erreur du spawn : le prochain run nomme l appel exact qui casse.
- **Lot 206quatorzecier : le log dit les jambes muettes de la route sandbox** : le run du 206trezecier tranche : deux crops calcules dans le log et la pastille crop 2/0/0, mais aucun send, aucun answer, aucune tuile posee, aucun echec. La demande de rendu ne partait jamais : la vue zoom passait par l aiguillage de repli de _pageView ( client null ou document absent du worker ) et rendait la page en pdfrx direct dans le parent, sans tuile du tout. Toute la route sandbox etait muette, pas seulement le crop : chaque branche silencieuse est desormais journalisee dans render-debug.log ( le dossier du conteneur absent, le spawn ok, le spawn rate avec son erreur exacte, le backoff, l abandon apres cinq essais, la copie du document, l open demande avec son compte de pages, l open refuse ou en timeout, la mort du worker, la violation du sandbox, la route des tuiles eteinte avec sa jambe manquante ), et chaque requete du client porte sa commande dans le log, pas seulement render. Le prochain run lit la cause exacte de la pixelisation dans le fichier.
- **Lot 206trezecier : le fichier de log du canal de rendu** : le run du 206douzecier reste pixelise apres vingt secondes et la pastille seule ne suffit plus a dire quel maillon meurt ( le worker a-t-il recu la demande ? a-t-il repondu ? la reponse s est-elle perdue ? ). Le canal de rendu ecrit desormais un journal de debug : le parent ( jamais le worker confine, qui n ecrit pas hors de son dossier ) ajoute une ligne horodatee a cote de l executable du run debug ( render-debug.log dans le dossier build du projet ), chaque requete render part avec son id, son echelle et son crop, chaque reponse arrive avec son id et sa charge ( jpeg ou raw et sa taille ), les timeouts et les refus du worker s y inscrivent, la chaine du crop ajoute le crop calcule, la tuile posee et l echec avec son numero d essai. Le release n ecrit rien ( kDebugMode ), un dossier build en lecture seule ne casse rien. Le prochain run produit le fichier et le log dit exactement ou la chaine s arrete.
- **Lot 206douzecier : le crop repond en pixels bruts, l encodeur ne monte plus dans la tuile** : le run du 206undecier a tranche : pastille crop 5/0/0 apres vingt secondes d attente, cinq crops calcules, aucune tuile posee, aucun echec. La demande partait bien ( le debounce calcule son crop, l overlay existe ), mais la reponse ne revenait jamais dans la fenetre : la tuile crop fait environ 1,7 megapixels et l encodage JPEG pur Dart demande une demi-minute a des minutes de la VM debug ( la lecon du 206septier a l echelle du crop ), le timeout de 60 s du client repondait null et les retries s empilaient derriere la file du worker. Le crop prend desormais la route RAW : le worker repond le buffer BGRA rendu nativement par pdfium ( aucun encodage, environ une seconde ), le client le decode en texture GPU ( decodeImageFromPixels bgra8888, RawImage fit fill dans la boite de l overlay ), l ancienne texture part au swap, les tuiles de base gardent la route JPEG du lot 181 ( petites pages, secondes ). La gestion d echec se factorise ( _tileFailed : la pastille compte l echec, les huit retries espaces couvrent le retour du worker ), le protocole gagne raw: bool et la classe pure PdfRawTile.
- **Lot 206undecier : la pastille lit le crop, la CI publie l analyzeur** : le run du 206denier garde une page pixelisee malgre le crop corrige du centrage, et sans visibilite sur la chaine ( le debounce calcule-t-il son crop ? le worker rend-il la sous-region ? la tuile arrive-t-elle ? ), chaque hypothese coute un run sur la machine. La pastille du zoom affiche desormais ses compteurs : crop A/B/C tailleK, le nombre de crops calcules par le debounce, le nombre de tuiles posees ( un succes de rendu comme un retour de cache ), le nombre de reponses vides et la taille en K de la derniere tuile. Un crop a zero pointe la geometrie ou la matrice, des echecs qui montent pointent le worker, des tuiles qui n arrivent jamais sans echec pointent l encodage de la VM de debug ( la tuile arrive derriere une attente de quelques secondes ), des tuiles posees sur une page floue pointent l overlay lui-meme. Deuxieme front : la CI echoue sur flutter analyze depuis des lots anterieurs au lot du jour, la sortie exacte etait enfermee dans les logs ; l etape Analyze publie desormais sa sortie complete dans le resume du run ( $GITHUB_STEP_SUMMARY ), chaque fichier et chaque ligne de l echec se lisent dans l onglet Actions sans telecharger de logs, la CI reste fatale sur les warnings.
- **Lot 206denier : le crop ne tombait jamais dans la page, le repere du Center manquait** : le run du 206nonier compilait mais la page restait pixelisee partout ( pastille x7.4, molette 6, aucune zone nette ) : le rect visible etait calcule dans le repere de l ENFANT du viewer ( s * p + t ), mais la page ne remplit pas cet enfant, le Center > AspectRatio de l item la centre, et la capture montrait ses marges : sans soustraire le decalage du centrage ( ox = ( viewport - boite ) / 2, oy idem ), le rect tombait hors de la page, le clamp le vidait, _zoomCropOf repondait null et AUCUNE tuile ne se rendait jamais ( la vue restait sur la tuile de base etiree x7.4 ). Le rect lit desormais dans le repere de la PAGE avant le clamp ; la simulation numerique du run exact ( x7.4 au centre, marges reelles ) donne une largeur nulle avec l ancien code et la bande visible exacte avec le nouveau. Les offsets portent des noms propres ( ox/oy ), les mx/my de la marge de 20 % ne bougent pas.
- **Lot 206nonier : le fix de compile du 206octier, la CI suit la branche de travail** : le premier run du 206octier cassait sur deux erreurs Dart, exactement ce qu'un analyseur attrape avant la machine de l utilisateur. ( 1 ) le worker nommait PdfPageImage, un type qui n existe pas dans pdfrx 3.2.0 : la classe s appelle PdfImage ( signature lue sur la doc pub.dev du 3.2.0 : render renvoie Future<PdfImage?> et porte bien x, y, width, height, fullWidth, fullHeight, l exemple officiel decoupe la meme sous-region que le lot ) ; le contrat de PdfImage demande un dispose apres usage, le worker le paie maintenant apres l encodage, la memoire native de chaque tuile part avec la reponse. ( 2 ) le debounce du zoom ecrivait un crop nullable dans la map : un zoom revenu sous 1.05 retire la cle au lieu d y poser un null. La CI du lot 147 ( analyzer + suite de tests sur ubuntu, Flutter 3.50.1 ) ne tournait que sur main : elle declenche desormais aussi sur chaque push de pdf-162, chaque lot rencontre l analyseur et les tests de Linux avant le run de Windows, l app restant compatible Windows, Linux, macOS et Android.
- **Lot 206octier : le rendu de la seule zone visible, le bouton bordeaux de l editeur** : le vrai chantier annonce par le 206ter et le 206septier arrive, l architecture des lecteurs matures ( Acrobat, Sumatra, Chrome ) : ne jamais rendre plus que la zone visible. Le zoom ne demande plus la page entiere a l echelle de la matrice ( 8 megapixels sur la machine du run, l encodage JPEG pur Dart manquait sa fenetre de 60 s en debug, le viewer gardait la tuile de base etiree = la pixelisation ) : le debounce de 350 ms de la matrice calcule le cadre visible inverse ( translation et echelle de la transformation ), le clampe a la page, y ajoute une marge de 20 % pour les petits deplacements de la main, et la demande part en POINTS d affichage vers le worker ; pdfrx rend la sous-region native ( x, y, width, height, fullWidth, fullHeight ), la tuile reste la taille du viewport ( 1 a 2 megapixels utiles ) quel que soit le zoom, le budget de 8 megapixels ne sert plus que de plafond ; la tuile de recadrage se pose en overlay au-dessus de la tuile de base ( la page reste affichee pendant le rendu, plus d ecran blanc ni d icone cassee ), la cle de cache quantifie le cadre au dixieme de point pour reutiliser la meme tuile pendant les deplacements. Le protocole du worker passe le rect ( renderCmd/renderJpeg gagnent crop ), le worker valide les quatre nombres et clampe les bords. Deuxieme demande du run : le PDF gagne sa propre porte, un bouton bordeaux ( 0xff800020, icone picture_as_pdf blanche ) en tete du panneau lateral, au-dessus de toutes les categories : un clic leve la fenetre detachee de l editeur, un deuxieme clic ramene la fenetre existante au premier plan ( la semantique de remise en main du 198 ), la carte Organiseur garde son propre raccourci ; les libelles et tooltips arrivent dans les huit langues ( cles pdf-editeur-bouton et pdf-editeur-bouton-aide, ARB et l10n.dart regenere par tools/arb_to_l10n.py ).
- **Lot 206septier : la page pixelisee et le bloc de verre inutile** : le run du 206sextier confirmait la molette ( pastille x4.5, molette 3 ) mais la page restait floue : la tuile boostee de 8 megapixels passait par une boucle Dart qui ecrivait chaque pixel un par un ( setPixelRgba ) puis un encodage JPEG pur Dart, en mode debug la VM est dix a trente fois plus lente et la tuile manquait sa fenetre de 60 s, le viewer gardait la tuile de base etiree = la page pixelisee ; bgraToJpeg confie maintenant les lignes a Image.fromBytes du package image ( copie des lignes par setRange, echange des canaux bleu et rouge par les vues de pixel du package, les pages de pdfium sont opaques et l alpha part avec le format ), la qualite des tuiles du worker passe de 90 a 80 ; le vrai chantier ( rendre la seule zone visible, le bitmap proportionnel a la fenetre et non au zoom ) reste le lot suivant ; le bloc de verre du GlassCard qui couvrait presque toute la fenetre derriere le document part aussi : le build de l outil PDF peint son contenu directement sur la zone outil, la marge de 20 px de l ancienne carte reste, les autres outils gardent leur GlassCard.
- **Lot 206sextier ( re-livraison ) : le push precedent avait avale cinq lignes** : l outil de livraison lisait le fichier par tranches de lignes et sautait une ligne a chaque frontiere de tranche, cinq lignes perdues ( le Padding de la barre de progression, le titre des fichiers recents, l accolade fermante d une methode, la bordure du pave de signature, la ligne engine de l export ) rendaient le fichier non compilable ; le fix remet les cinq lignes, le fichier reprend ses 4711 lignes et le depot est verifie identique octet par octet ( diff et md5 ), la pastille de diagnostic du zoom ( compteur de molette + echelle ) reste en place.
- **Lot 206sextier : la molette du zoom entendue par toute la scene** : le Listener de la molette quitte l item de la vue zoom ( il ne marchait que quand le hit test de l item reussissait, meme sur la page rendue ), il enveloppe maintenant toute la PageView avec un comportement de hit opaque : la molette repond partout sur la scene, y compris sur le vide autour de la page ; la pastille de la vue zoom compte les evenements de molette de la session et affiche l echelle courante ( molette 0 = les evenements n arrivent jamais au handler, compteur qui monte mais echelle bloquee a 1.0 = la matrice ne bouge pas ), le diagnostic tranche la chaine au prochain run.
- **Lot 206quinquier : le conteneur qui n a jamais existe, la ligne technique qui l a prouve** : le bandeau du run du 206quater portait enfin sa ligne technique et elle a tranche : inJob=true, appContainer=false, integrity a neuf chiffres, trois pids differents sur trois captures. Deux bugs natifs, un seul tableau. ( 1 ) La liste d attributs etait construite et remplie depuis le lot 204 mais jamais ATTACHEE a la STARTUPINFOEX : si.lpAttributeList restait null, le drapeau EXTENDED_STARTUPINFO_PRESENT annoncait une liste absente et CreateProcessW demarrait l enfant comme un process ordinaire d integrite moyenne. L AppContainer du lot 204 n a donc jamais atteint le moindre worker : le job etait le seul mur reel, le profil du conteneur et ses capacites etaient des promesses sans process pour les porter. ( 2 ) Le tampon de TokenIntegrityLevel est un TOKEN_MANDATORY_LABEL dont le champ Label POINTe vers le SID DANS le meme tampon : l ancien code lisait les octets du pointeur comme le SID, la marche des sous-autorites atterrissait dans le tas, les reponses etaient du garbage ( des neuf chiffres la ou 0x1000 et 0x2000 etaient attendus ) et le garbage au-dessus de 0x1000 sonnait l alarme d une violation qui n etait pas : le watchdog tuait un worker sain toutes les trois secondes et la boucle de respawn re-ouvrait les documents et re-rendait les tuiles sans fin, les vignettes lentes et le zoom fige du run. Reparations : si.lpAttributeList attache, le SID lu via le champ Label avec un IsValidSid de garde. Le conteneur devenu reel demande son contenu : l arbre du build ne porte aucune ACE pour le conteneur et le walk du 204quater reste desactive, le lanceur resout donc l equation que les autres resolvent a l installation ( une app installee sous Program Files herite des ACE qui donnent a tout conteneur lecture et execution, l experience d Electron le confirme : leurs installs par utilisateur sans ces ACE tuent leur sandbox ) : copie par build du bundle complet ( exe, dll, assets du moteur ) dans le dossier du profil du conteneur ( nouveau sandbox_bundle.dart, clee sur la taille et la date d ecriture de l exe, copie partielle puis rename du dossier, balayage au mieux des dossiers perimes, la fenetre detachee et la principale partagent la meme copie ). L enfant confine lit son propre exe depuis la copie, l arbre du build ne touche plus jamais a ses descripteurs, la premiere ouverture d un build paye la copie une fois.
- **Lot 206quater : le ruban fantome, le toast qui tirait sur les innocents** : deux symptomes du run du lot 206ter avaient des racines distinctes. ( 1 ) Le ruban de l organisateur n affichait que deux boutons alors que le document etait ouvert : depuis le lot 182 les pages d un worker vivant n ouvrent aucun document dans le parent, et le ruban complet, la barre de recherche et la rangee des exports testaient `_docs.isNotEmpty` ( les documents du parent ) : la rangee complete n apparaissait que quand le worker etait mort et que le repli in-process ouvrait le PDF dans le parent. Les conditions marchent desormais avec l onglet ( `_cur != null` ), le ruban reste complet que les pages vivent dans le worker ou dans le parent. ( 2 ) Le toast bac a sable viole revenait malgre le contrat du lot 206 : un pid n est pas une identite, Windows redistribue les numeros, et un worker mort ( le cap memoire de son job ) pouvait porter le pid d un process innocent trois secondes plus tard : le watchdog lisait l innocent ( vivant, hors du job ) comme une evasion, le toast sonnait et le kill par pid abattait l innocent. Le runner garde desormais le vrai handle de chaque enfant qu il spawn ( table pid vers handle du process et du job prive ) : le check et le kill nomment le process lui-meme, un pid inconnu de la table se lit comme une mort ( respawn discret, jamais une violation ), et le snackbar de violation porte la ligne technique ( inJob, integrity, appContainer ) pour trancher au prochain run. Le Job Object devient prive par worker au passage : plus de limite d un seul process actif, le cap memoire ne se partage plus entre le rendu et le reseau, la fenetre detachee du lot 204quater peut faire tourner son propre worker.
- **Lot 206ter : l energie d un portable, le poll des reponses marche avec le travail** : la question des performances sur un ordinateur portable a la reponse des grands lecteurs ( Acrobat, Sumatra, Chrome ) : ne jamais rendre plus que la zone visible, ne jamais reveiller la machine pour rien. Ce lot traite la seconde moitie : les deux workers ( rendu PDF et reseau ) scannaient leur dossier de reponses 50 fois par seconde, vide ou non, pour rien. Le poll devient adaptatif : 20 ms quand des appels attendent, une demi-seconde apres la derniere reponse ( le scan d un dossier vide reveille le processeur 25 fois moins souvent ), _send revele le mode rapide a la premiere requete, un client mort ne reveille plus jamais ( flag _dead ). Le rendu de la seule zone visible ( la vraie architecture des lecteurs matures, le bitmap reste proportionnel a la fenetre et non au zoom ) reste le chantier du prochain lot.
- **Lot 206bis : le budget memoire marche avec la machine, pas avec un chiffre fixe** : le plafond memoire du Job Object suit la ram reelle ( un huitieme de la memoire physique, plancher 256 Mo, plafond 1024 Mo, GlobalMemoryStatusEx ) : un plafond est une limite de credit, pas une reservation, le worker n alloue que ce que ses tuiles demandent. Le budget des tuiles suit aussi la machine : nouveau canal machineRam, 4 Mpx sous 12 Go de ram, 8 Mpx au-dessus, plancher du cache JPEG 24 tuiles sur une petite machine, 48 sur une grosse ( le defaut est le petit, la machine d un ami a 8 Go garde son air ). Sur une machine a 8 Go la pointe d une tuile boostee tombe a ~16 Mo de bitmap contre 32 au lot 206, le zoom reste plus net que la largeur de l ecran et le cap ( 1024 Mo sur 8 Go de ram ) ne s approche jamais de sa limite. Les documents ne vident pas la ram : pdfium lit ses pages dans le fichier a la demande, ce qui coutait etait le bitmap de rendu, pas le document. Fix de compile du premier run : l import du barrel os_sandbox etait restrictif ( show logSecurityEvent ), machineRamMb rejoint la show list.
- **Lot 206 : le zoom qui derive, le worker qui meurt, le toast qui ment** : trois symptomes du run du lot 205 avaient une seule racine. La tuile boostee du zoom rend a 8 megapixels : un bitmap de 32 Mo, sa copie Uint8List et le JPEG montent sur le tas du worker a cote du moteur et des documents ouverts, le plafond memoire du Job Object ( 512 Mo ) cassait la premiere tuile boostee, l enfant mourait, et le watchdog lisait un pid mort comme une violation ( OpenProcess refuse, la map par defaut repond inJob = false ) -> toast bac a sable viole en boucle, tuiles figees sur le bitmap de l echelle 1, page qui ne s aiguise jamais. Reparations : le plafond du job monte a 1536 Mo, le worker n oublie plus la copie des pixels quand rien ne les inverse ( la pointe d une tuile divisee par deux ), CheckChild repond une cle alive et les deux clients ( rendu et reseau ) lisent la mort comme une mort : respawn silencieux sans toast ( onDied ), le toast reste pour les vraies violations ; le watchdog passe a 3 secondes et la tuile cassee essaie huit fois espaces ( 500 ms puis un pas de 500 par essai ) pour couvrir le retour du worker. Le zoom a la molette quitte l InteractiveViewer : son ancrage interne promenait la page vers le bas droite au fil des crans, la vue ecrit la matrice elle-meme ( un Listener par page, echelle ancree au pointeur, translation bornee au cadre, scaleEnabled = false sur le viewer qui garde le glisser et son clamp ), la page reste sous le doigt et ne s echappe plus.
- **Lot 205 : les vrais bugs du premier run AppContainer** : le watchdog tuait un worker sain toutes les 5 secondes : un conteneur AppContainer ne baisse PAS le niveau d integrite du token, l enfant garde le medium de son parent, et le contrat du lot 191 exigeait `integrity <= 0x1000` -> toast bac a sable viole en boucle, kills en pleine course du rendu ( vignettes cassees, pages blanches au double-clic, worker mort pour de bon apres 5 respawns puis repli in-process ). Le contrat devient `inJob && (appContainer || integrity <= 0x1000)` : le conteneur EST le mur ( corrige dans les deux clients, rendu PDF et reseau ; la vieille regle d integrite ne garde que les builds sans conteneur ). Apres une vraie violation le worker qui renait rouvre les documents des onglets ( `_reopenWorkerDocs` : les copies vivaient dans le dossier de travail du worker mort ) et les tuiles reessaient un rendu echoue ( 4 essais espaces de 500 ms, recharge aussi au changement de client ) au lieu de rester figees sur l icone cassee. Le zoom s affiche net : la tuile re-rend a l echelle du zoom par paliers ( 1/2/3/4/6, un TransformationController par page cle par uid, debounce 350 ms, budget `kMaxTilePixels` de 8 Mpx cote parent, clamp 8192 px par cote dans le worker ), l image moins nette reste a l ecran pendant le rendu de la copie plus fine. L outil selection fait de la main le geste par defaut : curseur main ( `grab`/`grabbing` ), le glisser sur la page vide deplace la page ( les reconnaisseurs de pan de la couche des marques n entrent plus dans l arene sans marque selectionnee ; le glisser d une marque selectionnee la deplace toujours, curseur `move` ), les fleches gauche/droite changent de page dans le zoom. Le mode nuit ( lot 186 ) quitte l editeur : il inversait les pixels des pages et des vignettes du PDF, Olivier veut que le PDF affiche toujours ses vraies couleurs, le bouton soleil/lune, la preference persistee et le flag invert du cote tuile partent ( le protocole du worker garde son parametre, toujours faux ). Deux prerequis de la ligne Flutter 3.50 : InteractiveViewer attend transformationController ( pas controller ) et PageController n a plus animateScrollToPage, les fleches sautent par jumpToPage.
- **Lot 204 : le reseau du sandbox Windows coupe pour de vrai ( AppContainer )** : les workers confines tournent desormais dans un AppContainer Windows natif ( `CreateAppContainerProfile` + `PROC_THREAD_ATTRIBUTE_SECURITY_CAPABILITIES`, le spawn de la doc Microsoft ). Sans capability = aucun reseau ( le rendu PDF ), `internetClient` = sorties seules vers internet ( le worker reseau : pas de socket entrant, pas de reseau prive, aligne sur la politique SSRF du lot 195 ), integrite basse par nature du conteneur ( le token low integrity du lot 191 devient inutile, la fonction retiree ). Le dossier de travail demenage dans le dossier du conteneur ( nouveau `containerTemp`, `GetAppContainerFolderPath`, la seule place du profil utilisateur qu un AppContainer atteint ), le DACL `hardenDir` y ajoute le SID du conteneur, l arbre de l executable recoit un ACE lecture+execution pour le conteneur ( marche recursive une fois par session, `userenv.lib` + `onecoreuap.lib` au CMake ). Les PDF ne sont plus lus a leur emplacement d origine : le parent les copie dans `workDir/files/`, le worker ne lit aucun chemin hors de son dossier ( plus de grantRead par fichier, et acces par fichier sans ACL couteux ; au passage le worker macOS peut enfin ouvrir un PDF hors du dossier courant ). Le watchdog verifie en plus le flag `appContainer` du token ( absent des builds precedents, jamais lu comme violation ), fail-closed partout : sans conteneur le spawn echoue et l appelant retombe sur son chemin in-process.
- **Lot 203 : le C++ de la sandbox compile enfin** : le premier build Windows de la branche échouait sur trois erreurs du lot 191/192, jamais compilées ( l analyze ne voit pas le natif ). `JobMemoryLimit` vit sur `JOBOBJECT_EXTENDED_LIMIT_INFORMATION` lui-même, pas sur son membre `BasicLimitInformation` ; l API Win32 s appelle `GetLengthSid` ( pas GetSidLengthSid ) ; le GUID `WINTRUST_ACTION_GENERIC_VERIFY_V2` du contrôle Authenticode est déclaré dans `softpub.h`, `wintrust.h` ne porte que les appels -> include ajouté. Les libs ( wintrust, bcrypt, advapi32, crypt32 ) étaient déjà liées du CMakeLists.
- **Lot 202 : les 6 tests rouges du premier flutter test** : le premier `flutter test` reel de la branche ( 240 verts, 6 rouges ) revele des specs de test jamais executees. Quatre tests etaient faux : les hotes IPv6 du test reseau voyagent desormais entre crochets ( RFC 3986, un double point sans crochet n'est pas une autorite, le verdict lisait badUrl au lieu de blockedHost ) ; le hexa du test docinfo codait Oliver sans le second i ( `<4F6C6976696572>` = Olivier en latin1 ) ; le pli de recherche garde le l de DE l Elu et son espace final ( la spec ecrite attendait un texte que l implementation ne produisait pas, l implementation est coherente avec sa map code unit par code unit ) ; baseToDisplay recevait des cotes non permutees aux quarts impairs ( une page 100x200 s affiche 200x100 tournee d un quart : [180, 10] et [20, 90] aux cotes permutees, l implementation etait geometriquement juste, verifiee contre _displayToBase ). Le snap des extremites colle desormais au coin de la frame quand les deux axes tombent dans le gap ( ( 15.5, 25 ) -> ( 10, 20 ), les deux distances valent 5 ). Un vrai bug d implementation : l ellipse ecrivait `c S ` avec un espace parasite avant le saut de ligne, le trait pointille ecrit `c S [] 0 d` et le trait plein `c S` propre.
- **Lot 201 : le reseau du sandbox dit honnetement, les 4 erreurs de l analyze reparees** : l analyze du mainteneur tombe de 253 a 204 issues, les 4 reelles sont corrigees. `AppExitResponse` ( lot 184 ) vit dans **dart:ui** ( `platform_dispatcher.dart` ), ni `flutter/services` ni `material` ne l exportent : `main.dart` importe desormais `dart:ui show AppExitResponse` et services ne montre plus que `rootBundle`. `markToMap` exige `text`/`color`/`fontSize` depuis le lot 186 : le second appel de `test/pdf_reading_test.dart` les passe. Le README de `os_sandbox` dit la verite sur Windows : le Job Object + token low integrity confinent droits, memoire et UI, **pas le reseau** ( un Job Object n a pas de limite reseau ) ; le render worker reste spawn sans `netAccess` et le worker reseau seul avec, mais sur Windows les deux gardent internet aujourd hui, le fix est l AppContainer ( sans capability = reseau coupe, avec `internetClient` = autorise ), prochain chantier. Les 200 infos restantes sont du style preexistant ( nommage de la conjugaison, `prefer_const`, interpolations ), laissees volontairement.
- **Lot 200 : la branche compile de nouveau** : premier `flutter analyze` complet depuis le lot 186, il révélait des erreurs introduites au fil des lots jamais compilés, toutes réparées. Imports d'anciens chemins : `worker_doc_info.dart` (panneau de confiance, lot 187) importait toujours `features/tools/pdf_sandbox/`, `test/pdf_reading_test.dart` les anciens `features/tools/pdf_marks.dart`/`pdf_pages_model.dart` → `pdf_editor/`. `SettingsScreen` attend 10 arguments (lot 194) : `main.dart` n'en passait que 9 (le `Set` `_catInstalled` manquait avant le callback `onInstalledCategories`), `frame_time_test` que 8 → complétés. `AppExitResponse` (lot 184) invisible car `flutter/services` importé avec `show rootBundle` → `show AppExitResponse, rootBundle`. Les workers (net + rendu) déclaraient `List<FileSystemEntity>` puis `whereType<File>()` : `readAsStringSync` n'existe pas sur `FileSystemEntity` → `List<File>`. `ZLibDecoder` est une classe de **dart:io** (méthode `convert`), pas de dart:convert → `.convert()`, et le rendu pdfrx peut répondre `null` → check. Dans `pdf_pages.dart` : `PathEffect` n'existe pas dans Flutter, le trait pointillé du lot 186 (le même `[4 3]` que l'export) est désormais **dessiné par coupe de chemin** (`_dashed()`/`_stroke()` sur `Path.computeMetrics`, appliqué à toutes les formes) ; `kIsWeb` et `RenderRepaintBoundary` ajoutés aux `show` ; un `final size = _pageSizeOf(m)` **masquait** le paramètre `Size size` de `_marksLayer` (renommé `psize`) ; la promotion de `jpeg` dans la closure de `build:` passait par un `final bytes` ; l'`OverlayEntry` du fantôme de détachement (lot 197) se référençait avant sa déclaration → `late final` ; `pw.Positioned` du paquet `pdf` n'a pas de `width`/`height` → `right`/`bottom` calculés ; `path!` de `_SandboxPage`. Petites propretés : doublon `0xF8` dans la map const de `text_search.dart`, constructeurs `const` des stubs de `pdf_default_providers.dart`, `_timeout` mort de `favicon.dart`, cast inutile de `url_policy.dart`, imports `dart:convert` (pdf_fonts) et `flutter/services` (windows_integrity) inutilisés retirés.
- **Lot 199 : traductions et partage éditorial** : les traductions de l'éditeur PDF déménagent dans son répertoire, **`lib/pdf_editor/l10n/`** (8 ARB, clés `pdf-pages-*` ; la clé `pdf-editeur-ouverture-echec`, utilisée par l'app au clic sur l'icône, reste dans `lib/core/l10n/`), les traductions de l'app restent dans `lib/core/l10n/` ; le générateur `tools/arb_to_l10n.py` lit désormais les **deux** dossiers (clés app puis clés éditeur, doublon interdit, `@@locale` optionnel dans l'app, requis côté éditeur) et régénère le même glossaire unique `lib/core/l10n.dart` (artefact, le runtime ne change pas) ; `test/l10n_keys_test.dart` unionne les deux `fr.arb`. Le format de fenêtre partagé éditeur/app (taille selon la hauteur d'écran, taille minimale, options, affichage) est extrait de `main.dart` dans **`lib/core/window_setup/`** (`domain/window_geometry.dart` pur et testé, `application/app_window.dart` avec `prepareAppWindow()`, barrel), test `window_geometry_test` (4 tests). Le worker de rendu PDF est renommé **`lib/pdf_editor/sandbox/` → `lib/pdf_editor/render_worker/`** : le nom « sandbox » prêtait à confusion car le confinement est le module partagé `core/os_sandbox` (qui sert aussi le network worker des outils internet), le README d'`os_sandbox` liste les deux workers ; imports mis à jour (`main.dart`, `pdf_pages.dart`, `test/pdf_worker_protocol_test.dart`), zéro référence restante à l'ancien chemin.
- **Lot 198 : l'éditeur PDF devient une application indépendante** : dans l'app principale, cliquer sur l'icône de l'éditeur (carte « pdf-pages » du panneau) ouvre l'éditeur dans une **nouvelle fenêtre** (spawn détaché `--pdf-editor`, l'outil en cours reste affiché, ex. la météo reste la météo) au lieu de changer la page de l'app ; un fichier PDF remis par le système (double-clic dans l'explorateur) ouvre aussi dans la fenêtre éditeur. Un second clic sur l'icône fokus la fenêtre éditeur déjà ouverte (hand-over `-editor` du lot 197, pas de nouvelle fenêtre). La fenêtre éditeur n'affiche **ni panneau latéral ni barre de titre** (appBar nulle en mode éditeur). Le code de l'éditeur déménage dans son propre répertoire **`lib/pdf_editor/`** (un package Dart n'expose que `lib/`, la racine du projet ne peut pas héberger les sources) : `pdf_pages.dart`, `pdf_pages_model.dart`, `pdf_fonts.dart`, `pdf_marks.dart`, `pdf_stamper.dart`, le code de la sandbox dans `lib/pdf_editor/sandbox/`, plus un barrel `pdf_editor.dart` ; `main.dart` n'importe plus que le barrel. `launch_modes.dart` gagne `editorLaunchArgs(path?)` (`--pdf-editor` seul au clic, `--pdf-editor <fichier>` au hand-over), `window_spawn` gagne `canSpawnDetachedProcess()` / `spawnDetachedProcess()` / `spawnEditorWindow()` (le spawn du lot 197 est factorisé dessus). Sur le web et le mobile (pas de process enfant) l'organiseur s'ouvre encore dans l'app. Nouvelle clé l10n `pdf-editeur-ouverture-echec` × 8 langues (snackbar si le spawn échoue), test `editorLaunchArgs`.
- **Lot 197 : plusieurs fenêtres d'éditeur PDF par glisser-déposer d'onglet** : par défaut une seule fenêtre d'éditeur ( les lancements `--pdf-editor` suivants remettent leur fichier à la première fenêtre via un hand-over dédié `-editor`, puis quittent ), mais un onglet de la barre peut être détaché en le relâchant hors de la ligne horizontale des onglets ( marge de 6 px, le relâchement peut rester dans la fenêtre initiale, comme un navigateur ) : la fenêtre détachée est un processus indépendant (`--pdf-editor --new-window <fichier>`, spawn détaché, sans hand-over ni restauration de session), une animation accompagne le geste (chip fantôme qui vole du slot de l'onglet vers le point de relâchement en rétrécissant, fondu, puis fondu d'entrée de la nouvelle fenêtre 260 ms), un onglet modifié demande d'abord la confirmation habituelle ( sauvegarder / ignorer / annuler ), message d'erreur localisé si le spawn échoue ( clé `pdf-pages-detachement-echec` × 8 langues ) ; domaine pur `lib/core/window_spawn/` ( politique de détachement testée ), spawn dans `infrastructure/`, widgets d'animation dans `widgets/`, `launch_modes.dart` gagne `--new-window`, `PdfHandOver` gagne un canal, tests `launch_modes_test` + `window_spawn_test`.
- **Lots 193-196 : fenêtre autonome, catégories installables, internet en sandbox, dossier temporaire** : lot 193, un second raccourci bureau « Lestang - Éditeur PDF » ouvre l'éditeur PDF dans sa propre fenêtre sans panneau latéral ( argument `--pdf-editor`, processus indépendant qui ne rejoint pas le hand-over, titre de fenêtre dédié ), les deux raccourcis sont écrits par l'app elle-même au premier lancement Windows ( PowerShell WScript.Shell, idempotent ), domaine pur `lib/core/launch_modes.dart` testé ; lot 194, les catégories lourdes ou réseau ( conjugaison, HSK, internet ) deviennent installables : manifeste `CategorySpec` dans `card_registry.dart`, préférence `categories-installees`, section « Catégories installables » dans les réglages, le panneau et les pages filtrent les catégories non installées ( 2 clés l10n × 8 langues ) ; lot 195, la catégorie internet passe par une porte réseau unique `lib/core/net_gate/` ( politique pure testée : http/https seuls, pas d'identifiants, hôtes locaux/private/metadata refusés, réponse 2xx et plafond 4 Mo, redirections re-vérifiées ; transport direct `package:http` en repli, worker réseau confiné `--net-worker` sur le desktop avec le même canal à token du lot 191, profils sandbox « net » sur macOS/Linux, `hardenDir` + watchdog ), la météo et les favicons passent par la porte, `url_policy.dart` remonte dans `lib/core/` et s'applique aussi au navigateur des raccourcis et à la recherche ; lot 196, les fichiers de développement inutiles pour l'utilisateur rejoignent `temp/` ( l'OCR du dictionnaire roumain : 7 JSON déplacés, `pages/`, `pages4/` et `index.json` à déplacer en `git mv` chez le mainteneur, voir `temp/LISEZMOI.txt` ), les scripts `tools/conjugation/` lisent `temp/da_ocr/` ; tests des domaines purs ( launch modes, catégories, politique réseau, protocole à token ).
- **Lots 187-192 : confiance et integrite** : lot 187, panneau « Informations du document » lu dans le worker sandbox ( métadonnées Info, détection du chiffrement /Encrypt, du JavaScript embarqué /JS /JavaScript jamais exécuté, des actions d'ouverture /OpenAction /AA, de la signature /ByteRange, avertissement à l'ouverture d'un fichier à risque ), module en couches `lib/features/pdf_docinfo/` ; lot 189, confirmation avant l'ouverture d'un lien externe avec le domaine affiché et la case « toujours autoriser ce domaine » persistée ( http/https seuls, domaine pur `url_policy.dart` ) ; lot 190, impression avec les annotations ( le document annoté est cuit une fois puis rasterisé ) et recherche étendue à tous les onglets ; lot 191, canal du worker sécurisé ( token de session 128 bits dans les noms de fichiers et les réponses, répertoire de travail verrouillé par DACL, spawn fail-closed, watchdog périodique qui tue un enfant hors du Job Object ou au-dessus du niveau basse intégrité, respawn avec backoff 1/2/4/8/30 s, événement consigné dans le journal Windows ) ; lot 192, vérification d'intégrité au démarrage ( signature Authenticode WinVerifyTrust + SHA-256 BCrypt comparés au hash épinglé `--dart-define=APP_BUILD_SHA256`, dialogue bloquant et journal d'événements ), module en couches `lib/features/app_integrity/` ; tests des trois domaines purs.
- **Lot 186 : lecture et navigation dans l organisateur PDF** : recherche texte Ctrl+F dans le worker sandbox ( pliure casse/accents, surlignage des occurrences, precedent/suivant ), sommaire clicable, liens du document ( URL et destinations internes ), modes d affichage grille/continu/double page, mode nuit par inversion des pixels rendus, rail de miniatures avec drag pour reordonner, impression Ctrl+P via le worker a 150 dpi, historique detaille des annotations avec retour arriere, liste des fichiers recemment ouverts, nouvelles formes ( polygone, nuage, tampon texte/date, double fleche, trait pointille, pipette de couleur ) ; module en couches `lib/features/pdf_reading/` ( domaine pur teste, ports via le client sandbox existant ) et tests.
- **Lot 184 : pastille de modification sur les onglets, confirmation avant fermeture ( onglet, ecran, fenetre ), autosave de session restauree apres un crash.
- **Lot 182 : le rendu des pages passe par le worker sandbox ( un seul worker confine pour tous les fichiers ouverts, JPEG par fichiers in/out ), les exports ouvrent encore le moteur dans le parent mais seulement au moment de l export.
- **Lot 181 : sandbox OS reutilisable ( lib/core/os_sandbox, Windows Job Object + low integrity, macOS seatbelt, Linux bwrap ) et worker PDF confine qui parse/rend les pages dans un processus enfant ; onglets : un onglet par fichier PDF meme quand un seul est ouvert ( lot 180 ).
- **Lot 180, visionneuse sur macOS et Android** : un onglet par fichier ouvert dans l organisateur ( barre d onglets style navigateur, un seul fichier affiche quand meme son onglet, croix pour fermer, le fichier remis par le systeme reveille son onglet ou en ouvre un nouveau ).
- **Lot 179, visionneuse sur macOS et Android** : plateformes macOS et Android, ouverture des PDF remis par le système (événements Apple du Finder, intent ACTION_VIEW Android, instance unique, canal natif `lestang/pdf`), arborescences `android/` et `macos/` ajoutées au dépôt.
- **Lot 178, visionneuse de PDF par défaut** : l'app ouvre le PDF reçu du système ( double-clic de l'explorateur, chemin lu sur la ligne de commande ), une seule instance tourne ( la deuxième passe son fichier à la première puis quitte, la fenêtre revient au premier plan ), bouton « Lecteur PDF par défaut » dans l'organiseur : inscription dans le registre HKCU sans droit administrateur ( ProgId, icône, RegisteredApplications/Capabilities ) et ouverture des paramètres Windows pour le choix final de l'utilisateur.
- **Lot 177, signature, magnétisme et loupe** : éditeur PDF : le bouton signature dessine la signature manuscrite une fois ( tracé gardé en préférence ), la repose d'un clic sur la page courante en trois tailles et la laisse déplacer ou supprimer comme toute annotation ; magnétisme des lignes et flèches ( l'extrémité s'aligne sur les angles nets 0/45/90° et sur les bords des annotations voisines ) ; loupe de précision ( bulle en haut à gauche pendant le tracé ou le déplacement, la page lue sous le doigt au triple ).
- **Lot 176, caviardage et Ctrl + Y** : l'outil caviardage couvre le texte d'un noir opaque et l'export annoté ré-encode ses pages en image, le texte sous les boîtes noires est détruit pour de bon dans tout lecteur ( avertissement clair au premier choix de l'outil ; le rectangle décoratif laisse le texte sélectionnable dessous ) ; Ctrl + Y rétablit la dernière annotation retirée par Ctrl + Z, la pile s'efface au premier changement de la scène.
- **Lot 175** : éditeur PDF : outil flèche, raccourcis clavier (touches 1 à 8 pour les outils, Ctrl+Z annuler, Suppr supprimer, Ctrl+C/Ctrl+V copier-coller une annotation entre pages), insertion de pages (page blanche ou pages d un autre PDF) ;
- **Lot 173, éditeur de PDF, les langues du site** : les textes
  de l'éditeur écrivent dans toutes les écritures du site (
  latin étendu, grec, cyrillique, hébreu, arabe avec ses
  ligatures et sa calligraphie, devanagari, bengali, thaï,
  birman, chinois, japonais, coréen ) : les polices TrueType du
  dossier assets/fonts ( LISEZMOI.txt liste les dix fichiers à
  télécharger de Google Fonts, environ 24 Mo ) se greffent dans
  l'export en sous-ensembles CIDFontType2 de quelques dizaines de
  Ko, visibles dans tout lecteur ; les annotations purement
  latines gardent leur Helvetica d'origine à l'octet près, les
  accents ne changent jamais de police en plein mot, aucune
  écriture ne se tait : les caractères sans police s'annoncent à
  l'écran.
- **Lot 172, éditeur de PDF** : la grande page de l'organiseur
  devient un éditeur : une barre d'outils ( sélection, texte,
  rectangle, ellipse, ligne, surlignage, main levée ) dessine des
  annotations par-dessus la page, chaque marque se déplace à la
  main, se retire d'un geste, et porte la couleur et la taille
  choisies ; le texte est écrit en Helvetica vectoriel ( accents
  compris ), le surlignage est une fusion translucide, et «
  Enregistrer avec annotations » grave chaque marque dans le PDF
  par mise à jour incrémentale ( octets d'origine intacts, lisible
  par tout lecteur ), sans toucher aux pages non annotées. Le
  tamponneur ( pdf_stamper ) parle le format PDF lui-même : xref
  classic et flux, il refuse seulement les fichiers chiffrés (
  le compresseur les ré-encode d'abord ). Deux tests nouveaux :
  pdf_marks_test ( unrotate sur pages pivotées, générateur de
  flux, échappements CP1252 ) et pdf_stamper_test ( préfixe
  intact, /Contents en tableau, ressources héritées, page hors
  bornes ).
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
