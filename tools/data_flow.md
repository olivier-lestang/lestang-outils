# Le trajet des données

Ce document décrit quelle source engendre quel fichier, quelle table ou
quelle constante, du monde extérieur jusqu'à l'écran. Il complète la
section « Regénérer la base » de [docs/DONNEES.md](../docs/DONNEES.md), qui liste les commandes dans
l'ordre ; ici, on lit le trajet par famille de données.

## Vue d'ensemble

```mermaid
flowchart LR
  subgraph EXT["Sources externes"]
    WEB["projet web Vibetab"]
    NE["Natural Earth, HydroRIVERS, UNECE,<br>GISCO, IGN, GeoNames, OSM"]
    WD["Wikidata CC0 + flag-icons"]
    HS["drkameleon, CFDICT, Make Me a Hanzi"]
  end
  subgraph TR["Fichiers de transport du dépôt<br>( tools/, tools/maps/ )"]
    RAW["raw.json<br>conjugaisons et cartes compactes"]
    CJ["countries.json gelé"]
    WB["world-borders-10m.b64.part*"]
  end
  subgraph CJDB["assets/db/conjugation_{xx}.db : une par langue,<br>l'atelier SQL de cette langue<br>( 9 bases, de conjugation_fr.db<br>à conjugation_ro.db )"]
    direction LR
    P[("payload : lu par l'app")]
    N[("verbs, verb_rows, models,<br>definitions, verb_sources,<br>sources : atelier")]
  end
  SRC["assets/db/sources.json :<br>les 21 sources d'attribution,<br>lues par l'app"]
  subgraph GDB["assets/db/geo.db"]
    direction LR
    F[("features : lu par l'app")]
    L[("places : lu par l'app")]
    C[("countries : lu par l'app")]
  end
  subgraph HDB["assets/db/hsk.db"]
    direction LR
    W[("hsk_words : lu par l'app")]
    FR[("hsk_french : lu par l'app")]
    ST[("hsk_strokes : lu par l'app")]
  end
  APP["lib/core/database.dart puis les écrans"]
  WEB -->|"extract.js"| RAW
  RAW -->|"nettoyages, enrichissements"| RAW
  RAW -->|"workbench.py import<br>( secours uniquement )"| N
  N -->|"workbench.py export"| RAW
  N -->|"workbench.py export"| SRC
  RAW -->|"migrate_dbs.py, à l'origine<br>des bases par langue"| P
  NE -->|"scripts de préparation, build_db.py"| F
  NE -->|"scripts de préparation, build_db.py"| L
  WD -->|"fetch_wikidata.py, merge_countries.py"| CJ
  CJ -->|"build_countries.py"| C
  NE -->|"world_borders_10m.py"| F
  WB -->|"world_borders_10m.py"| F
  HS -->|"générations du lot 81"| MIG["migrate_dbs.py<br>( migration unique )"]
  MIG --> W
  MIG --> FR
  MIG --> ST
  P --> APP
  SRC -->|"garde : chaque id cité<br>par definitions doit y figurer"| APP
  F --> APP
  L --> APP
  C --> APP
  W --> APP
  FR --> APP
  ST --> APP
  APP["lib/core/database.dart puis les écrans"]
  WEB -->|"extract.js"| RAW
  RAW -->|"nettoyages, enrichissements"| RAW
  RAW -->|"workshop.py import"| ATL
  ATL -->|"workshop.py export"| RAW
  RAW -->|"build_db.py"| P
  ATL -->|"build_db.py, migrate_dbs.py<br>( langue seule )"| N
  NE -->|"scripts de préparation, build_db.py"| F
  NE -->|"scripts de préparation, build_db.py"| L
  WD -->|"fetch_wikidata.py, merge_countries.py"| CJ
  CJ -->|"build_countries.py"| C
  NE -->|"world_borders_10m.py"| F
  WB -->|"world_borders_10m.py"| F
  HS -->|"générations du lot 81"| MIG["migrate_dbs.py<br>( migration unique )"]
  MIG --> W
  MIG --> FR
  MIG --> ST
  P --> APP
  F --> APP
  L --> APP
  C --> APP
  W --> APP
  FR --> APP
  ST --> APP
```

La table `meta` de chaque base n'est reliée à aucune source : les
scripts de construction y écrivent la version, et l'application la lit
pour décider si elle recopie l'asset au premier usage. Les tables du
HSK de hsk.db ne sont plus alimentées par un fichier de transport :
depuis la migration unique, hsk.db est sa propre source de vérité et
`build_db.py` la recopie telle quelle.

## Les bases du dépôt

| | `assets/db/conjugation_{xx}.db` | `assets/db/sources.json` | `assets/db/geo.db` | `assets/db/hsk.db` |
|---|---|---|---|---|
| Rôle | l'atelier SQL de la langue ET sa livraison : charge utile compacte lue par l'app, tables normalisées éditées dans un GUI SQLite | liste transportée des 21 sources d'attribution, garde côté app | livraison des cartes et des pays | livraison du chinois, sa propre source de vérité |
| Contenu | payload ( tpl, verbs, defs, vsrc ) + verbs, verb_rows, models, definitions, verb_sources, sources, meta | id, name, characters | features, places, countries, meta | hsk_words, hsk_french, hsk_strokes |
| Lue par | `lib/core/database.dart` ( payload, pools du tirage ), l'atelier s'édite dans un GUI SQLite | `lib/core/database.dart` ( contrôle des id cités ), `tools/conjugation/workbench.py` | `lib/core/database.dart` ( features, places, countries ) | `lib/features/chinese/` ( hsk_words, hsk_french, hsk_strokes ) |

## Conjugaisons

1. `node tools/conjugation/extract.js <projet-web>/web/ tools/raw.json` : les
   constantes du projet web deviennent un transport compact, quatre
   chaînes par langue (`tpl`, `verbs`, `defs`, `vsrc`).
2. Les scripts de nettoyage et d'enrichissement de
   `tools/conjugation/` ( et `tools/dictionaries/` pour
   `dictionaries_pd.py` ) transforment
   `tools/raw.json` en place : `clean_en.py`, `dedupe.py`,
   `fill_defs.py` (comblement depuis les Wiktionary monolingues,
   journaux dans `tools/conjugation/wikt_defs.json` et `withdrawn_wikt.json`),
   `build_pl_cs.py`, `build_ro.py`, `complete_natives.py`,
   `clean_texts.py`, `dictionaries_pd.py`, `sanders_extract.py`,
   `spelling.py`, `typos_ocr.py`, `add_wikt.py`, `dump_native.py`,
   `native_wikt.py`, `translate_wikt.py`, `add_vsrc.py`.
3. Depuis le lot 107, les éditions se font directement dans les
   tables de `assets/db/conjugation_{xx}.db` ( un GUI SQLite
   suffit ) : `definitions` porte l'étiquette affichée ( le nom de
   la source ) et le texte intégral, `verbs` porte verb_group,
   pattern et comment. `classes.py` recalcule les classes
   grammaticales dans les neuf bases.
4. `python3 tools/conjugation/workbench.py export` régénère depuis les tables
   le payload de chaque base, les clés de conjugaison de
   `tools/raw.json` et `assets/db/sources.json` ;
   `python3 tools/conjugation/workbench.py verify` bloque si le schéma des neuf
   bases diverge, si les sources divergent ou si tables, payload et
   raw.json ne concordent plus ; `workbench.py import <langue>`
   reste un secours ( reconstruit la base depuis raw.json et
   sources.json, classes à recalculer, commentaires non
   transportés ).
5. Côté application, `lib/core/database.dart` ouvre la base de la
   langue, vérifie que chaque id de source cité par `definitions`
   figure dans `sources.json`, charge les quatre chaînes et les
   décode en une passe dans un isolate (`ConjugTables.from`,
   `lib/features/conjugation/engines.dart`).

`tools/raw.json` reste le pont entre l'atelier et la livraison : c'est
le transport de l'extraction du web ( step 1 ), la cible des
enrichissements, la source de la charge utile et le secours de
l'import ; depuis le lot 107 l'export le régénère depuis les tables
des neuf bases. `tools/raw_orig.json`
est la copie de sauvegarde de l'extraction d'origine, avant tout
enrichissement.

## Cartes ( tables `features` et `places` de geo.db )

Les sources externes (contours et routes IGN/geo.api.gouv.fr,
Eurostat GISCO, Natural Earth, HydroRIVERS, UNECE, MarineRegions,
GeoNames, extraits OpenStreetMap de Geofabrik) passent par les scripts
de préparation de `tools/maps/` (`lakes_prepare.py`, `make_union_lakes.py`,
`make_france_points.py`, `world_borders_10m.py` qui décode
`world-borders-10m.b64.part*`) puis par `build_db.py`, qui écrit les
géométries en BLOB float32 dans `features` et les repères dans
`places`. Les projections propres à chaque carte (cosinus de
longitude pour la France et l'Union) sont appliquées au moment de la
construction.

## Pays ( table `countries` de geo.db )

1. `tools/maps/fetch_wikidata.py` collecte les faits des 255 pays et
   territoires ISO 3166-1 depuis Wikidata (CC0) ;
2. `tools/maps/merge_countries.py` y fusionne les drapeaux SVG de la
   collection flag-icons (MIT) et écrit le `tools/maps/countries.json` gelé ;
3. `python3 tools/maps/build_countries.py` crée la table `countries` de
   `assets/db/geo.db` (name, population, languages, currencies,
   area, calling_codes, flag) ; `build_db.py` l'appelle aussi, une
   reconstruction complète inclut donc les pays.

`lib/countries.dart` n'est pas engendré par un script du dépôt :
c'est la constante des noms traduits des 255 pays dans les huit
langues de l'interface (générée une fois, conservée comme source),
utilisée par le dialogue des villes marquées de la carte du monde.

## Chinois HSK ( tables `hsk_words`, `hsk_french`, `hsk_strokes` de hsk.db )

1. Les sources externes : listes HSK 3.0, pinyin, radicaux et sens
   anglais du dépôt drkameleon (compilateur des listes officielles,
   sens du CC-CEDICT), traductions françaises du CFDICT revu par
   Chine Informations, médianes de Make Me a Hanzi (dérivées des
   polices Arphic PL KaitiM GB et UKai) ;
2. `tools/migrate_dbs.py` a fait entrer une bonne fois les trois
   tables dans `assets/db/hsk.db` depuis l'ancienne base unique ( la
   migration a lu les tables que `tools/hsk_to_db.py` y avait
   remplies depuis les fichiers transport `hsk_*.tsv`, tous deux
   retirés du dépôt depuis ) ;
3. la base ne se régénère plus : `hsk.db` est sa propre source de
   vérité, `build_db.py` la recopie telle quelle ; une correction se
   fait directement dans la base ( un GUI SQLite suffit ) ;
4. l'écran HSK charge les trois tables en une passe à sa première
   ouverture (`lib/features/chinese/hsk_data.dart` charge et trie les mots,
   `hsk_french.dart` les sens français, `hanzi_strokes.dart` décode
   les médianes et retourne l'axe y).

## Glossaire de l'interface ( fichiers ARB )

Les traductions de l'interface vivent dans les huit fichiers ARB de
`lib/core/l10n/` (fr, en, es, pt, it, de, zh-Hans, zh-Hant) : un ARB est
du JSON avec, en plus, `@@locale` pour la langue et des entrées `@clé`
documentant les substituts ; les quatre langues partielles (es, pt,
it, de) ne portent que leurs clés propres, les manquantes retombent
sur le français à l'exécution. `python3 tools/arb_to_l10n.py`
régénère les huit blocs du glossaire de `lib/core/l10n.dart` depuis les
ARB : l'application lit toujours la constante, la source de vérité
des textes est le fichier ARB. `lib/countries.dart` reste la seule
constante multilingue écrite à la main.

## Les bases du dépôt peuvent être en retard sur le code

Les bases binaires de `assets/db/` ne se poussent pas par lots de
code : `tools/migrate_dbs.py` et `tools/build_db.py` se lancent sur
la machine de construction. Après un `git pull`, des bases
fraîchement clonées ne servent que de point de départ : la migration
unique puis, plus tard, les reconstructions complètes, se font
localement, et les bases régénérées se committent avec le dépôt.
