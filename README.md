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
- **Lot 292 : antialiasing du glyphe dans toutes les entrees de l icone** : le pipeline du lot 282 n anticrenelait que le carre arrondi, le L etait un aplat 0/255 ( bords en escalier visibles a 24 px dans la barre des taches a 100 % ). Nouveau tools/icon_pipeline.py ( stdlib seul, anglais ) : couverture par pixel de CHAQUE forme, compositing source-over premultipplie, box filter entier, rendu parallele par bandes de lignes ( multiprocessing ), sondes pixel + --check, logs DEBUG derriere --verbose ou ICON_PIPELINE_DEBUG ( WARNING par defaut, donc desactives en release ). 14 fichiers regeneres ( ico, cpp/.h, 2 icns.b64, 7 png macOS, 2 svg linux ) ; a 24 px le L porte 52 couleurs de transition blanc/bleu contre 0 avant. pubspec 1.7.26+292.
- **Lot 291 : finition v2 ( impression avec choix des pages, mot de passe, runCommand draine )** : printDocument ouvre PdfPrintSelectionDialog ( lot 227, vignettes via client.renderJpeg ) et assemble les pages choisies via assemblePagesTask ( lot 288 ) avant Printing.layoutPdf, la copie annotee imprime si le document porte des marques ; openPath tente jusqu a 3 mots de passe via client.open(path, password:) avec le dialogue pdf-pass-* ( cles existantes ), _V2Doc.isProtected alimente le snapshot ; runCommand draine b_bookmarkPanel ( + _loadOutline ), b_commentList, b_layoutSingle/Two/Continuous, b_zoomIn/Out. pubspec 1.7.26+291.
- **Lot 290 : recherche, sommaire, infos et recents v2** : SearchPanel ( barre de recherche sur la scene, requete via client.search, tap -> goToPage ) et OutlinePanel ( panneau signets du rail, client.outline + flattenOutline ) ; l ecran cable toggleSearch/toggleOutline/showDocInfo ( docInfoRaw + signatures )/showDiagnostics/showHistory ( backstage Fichier ) ; snapshot branche searchOpen/outlineOpen/dpi/quality/recentPaths ; openPath enregistre le fichier dans les recents ( kRecentPrefKey, recentAdd/Decode/Encode ) ; shell : viewer devient Widget ( Stack avec la barre de recherche ), outlineRows/onOutlineGo optionnels. test/pdf_v2_panels_test.dart. pubspec 1.7.26+290.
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
