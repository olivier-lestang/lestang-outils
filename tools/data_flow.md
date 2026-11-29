# Le trajet des données

Ce document décrit quelle source engendre quel fichier, quelle table ou
quelle constante, du monde extérieur jusqu'à l'écran. Il complète la
section « Regénérer la base » du README, qui liste les commandes dans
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
  subgraph TR["Fichiers de transport du dépôt (tools/)"]
    RAW["raw.json<br>conjugaisons et cartes compactes"]
    CJ["countries.json gelé"]
    WB["world-borders-10m.b64.part*"]
  end
  subgraph ATL["tools/workshop.db : l'atelier SQL,<br>jamais lu par l'app"]
    direction LR
    V[("verbes, verbes_lignes, modeles")]
    D[("defs, vsrc, sources")]
  end
  subgraph CJDB["assets/db/conjugation_{xx}.db : une par langue<br>( 9 bases, de conjugation_fr.db<br>à conjugation_ro.db )"]
    direction LR
    P[("payload : lu par l'app")]
    N[("verbs, verb_rows, models,<br>definitions, verb_sources,<br>sources : atelier de la langue")]
  end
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
  APP["lib/database.dart puis les écrans"]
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

| | `tools/workshop.db` | `assets/db/conjugation_{xx}.db` | `assets/db/geo.db` | `assets/db/hsk.db` |
|---|---|---|---|---|
| Rôle | atelier SQL des conjugaisons, source de vérité, tables normalisées éditables dans un GUI SQLite | livraison par langue : la charge utile compacte lue par l'app + l'atelier de cette langue | livraison des cartes et des pays | livraison du chinois, sa propre source de vérité |
| Contenu | 9 langues, tables verbes, verbes_lignes, modeles, defs, vsrc, sources | payload ( tpl, verbs, defs, vsrc ) + verbs, verb_rows, models, definitions, verb_sources, sources | features, places, countries | hsk_words, hsk_french, hsk_strokes |
| Lue par | les scripts `tools/` uniquement | `lib/database.dart` ( payload ), l'atelier de la langue reste à l'édition | `lib/database.dart` ( features, places, countries ) | `lib/hsk/` ( hsk_words, hsk_french, hsk_strokes ) |

L'atelier `tools/workshop.db` garde ses noms de tables historiques en
français ; les bases de livraison de `assets/db/` portent toutes des
noms anglais. Les deux mondes se rencontrent dans
`tools/build_db.py` et `tools/migrate_dbs.py`, qui recopient les
tables normalisées d'une langue en renommant les colonnes au passage
( langue implicite dans la base par langue, date_ajout en added,
groupe en verb_group, particularite en pattern, etiquette en tag... ).

## Conjugaisons

1. `node tools/extract.js <projet-web>/web/ tools/raw.json` : les
   constantes du projet web deviennent un transport compact, quatre
   chaînes par langue (`tpl`, `verbs`, `defs`, `vsrc`).
2. Les scripts de nettoyage et d'enrichissement transforment
   `tools/raw.json` en place : `clean_en.py`, `dedupe.py`,
   `fill_defs.py` (comblement depuis les Wiktionary monolingues,
   journaux dans `tools/wikt_defs.json` et `withdrawn_wikt.json`),
   `build_pl_cs.py`, `build_ro.py`, `complete_natives.py`,
   `clean_texts.py`, `dictionaries_pd.py`, `sanders_extract.py`,
   `spelling.py`, `typos_ocr.py`, `add_wikt.py`, `dump_native.py`,
   `native_wikt.py`, `translate_wikt.py`, `add_vsrc.py`.
3. `python3 tools/workshop.py import` remplit `tools/workshop.db` ;
   `sources_defs.py` y rattache chaque sens à sa source (Académie,
   Littré, Webster 1913, RAE, Wiktionary...), `classes.py` y calcule
   le classement des verbes. Les éditions manuelles se font ici.
4. `python3 tools/workshop.py export` régénère `tools/raw.json` depuis
   l'atelier.
5. `python3 tools/build_db.py` écrit les neuf
   `assets/db/conjugation_{xx}.db` : la table `payload` ( les quatre
   chaînes compactes, l'ancienne conj_raw ) depuis raw.json, les
   tables normalisées de la langue depuis l'atelier. Côté
   application, `lib/database.dart` ouvre la base de la langue,
   charge les quatre chaînes et les décode en une passe dans un
   isolate (`ConjugTables.from`, `lib/conj/engines.dart`).

`tools/raw.json` reste le pont entre l'atelier et la livraison : c'est
le transport de l'extraction du web ( step 1 ), la cible des
enrichissements, et la source de la charge utile. `tools/raw_orig.json`
est la copie de sauvegarde de l'extraction d'origine, avant tout
enrichissement.

## Cartes ( tables `features` et `places` de geo.db )

Les sources externes (contours et routes IGN/geo.api.gouv.fr,
Eurostat GISCO, Natural Earth, HydroRIVERS, UNECE, MarineRegions,
GeoNames, extraits OpenStreetMap de Geofabrik) passent par les scripts
de préparation (`lakes_prepare.py`, `make_union_lakes.py`,
`make_france_points.py`, `world_borders_10m.py` qui décode
`world-borders-10m.b64.part*`) puis par `build_db.py`, qui écrit les
géométries en BLOB float32 dans `features` et les repères dans
`places`. Les projections propres à chaque carte (cosinus de
longitude pour la France et l'Union) sont appliquées au moment de la
construction.

## Pays ( table `countries` de geo.db )

1. `tools/fetch_wikidata.py` collecte les faits des 255 pays et
   territoires ISO 3166-1 depuis Wikidata (CC0) ;
2. `tools/merge_countries.py` y fusionne les drapeaux SVG de la
   collection flag-icons (MIT) et écrit le `tools/countries.json` gelé ;
3. `python3 tools/build_countries.py` crée la table `countries` de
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
   ouverture (`lib/hsk/hsk_data.dart` charge et trie les mots,
   `hsk_french.dart` les sens français, `hanzi_strokes.dart` décode
   les médianes et retourne l'axe y).

## Glossaire de l'interface ( fichiers ARB )

Les traductions de l'interface vivent dans les huit fichiers ARB de
`lib/l10n/` (fr, en, es, pt, it, de, zh-Hans, zh-Hant) : un ARB est
du JSON avec, en plus, `@@locale` pour la langue et des entrées `@clé`
documentant les substituts ; les quatre langues partielles (es, pt,
it, de) ne portent que leurs clés propres, les manquantes retombent
sur le français à l'exécution. `python3 tools/arb_to_l10n.py`
régénère les huit blocs du glossaire de `lib/l10n.dart` depuis les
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
