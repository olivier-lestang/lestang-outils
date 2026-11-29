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
    RAW["raw.json<br>conjugaisons compactes"]
    CJ["countries.json gelé"]
    TSV["hsk_mots.tsv, hsk_francais.tsv,<br>hsk_traits.tsv"]
  end
  subgraph ATL["tools/workshop.db : l'atelier SQL, jamais lu par l'app"]
    direction LR
    V[("verbes, verbes_lignes, modeles")]
    D[("defs, vsrc, sources")]
  end
  subgraph LIV["assets/lestang_outils.db : la base livrée à l'app"]
    C[("conj_raw")]
    G[("geo, points")]
    P[("pays")]
    H[("hsk_mots, hsk_francais, hsk_traits")]
    M[("meta : la version")]
  end
  APP["lib/database.dart puis les écrans"]
  WEB -->|"extract.js"| RAW
  RAW -->|"nettoyages, enrichissements"| RAW
  RAW -->|"workshop.py import"| ATL
  ATL -->|"workshop.py export"| RAW
  RAW -->|"build_db.py"| C
  NE -->|"scripts de préparation, build_db.py"| G
  WD -->|"fetch_wikidata.py, merge_countries.py"| CJ
  CJ -->|"build_countries.py"| P
  HS -->|"générations du lot 81"| TSV
  TSV -->|"hsk_to_db.py"| H
  C --> APP
  G --> APP
  P --> APP
  H --> APP
```

La table `meta` de la base livrée n'est reliée à aucune source : les
scripts de construction y écrivent la version, et l'application la lit
pour décider si elle recopie l'asset au premier lancement.

## Les deux bases

| | `tools/workshop.db` | `assets/lestang_outils.db` |
|---|---|---|
| Rôle | atelier SQL des conjugaisons, source de vérité, tables normalisées éditables dans un GUI SQLite | base embarquée que l'application lit |
| Contenu | conjugaisons seules, forme normalisée | conj_raw compact + cartes + pays + HSK |
| Taille | 45,8 Mo | 36 Mo (avant pays et HSK) |
| Lue par | les scripts `tools/` uniquement | `lib/database.dart` (lecture seule, copiée dans le dossier de l'application au premier lancement, recopiée quand `meta.version` diffère de `databaseVersion`) |

Les deux bases ne fusionnent pas : l'une est un atelier d'édition,
l'autre un artefact de livraison. Le pont entre les deux est
`tools/raw.json` : `workshop.py import` le lit, `workshop.py export`
le régénère, `build_db.py` le compresse dans `conj_raw`.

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
5. `python3 tools/build_db.py` écrit la table `conj_raw` de la base
   livrée : 36 lignes, 9 langues × 4 chaînes. Côté application,
   `lib/database.dart` charge les quatre chaînes d'une langue et les
   décode en une passe dans un isolate (`ConjugTables.from`,
   `lib/conj/engines.dart`).

`tools/raw_orig.json` est la copie de sauvegarde de l'extraction
d'origine, avant tout enrichissement.

## Cartes (tables `geo` et `points`)

Les sources externes (contours et routes IGN/geo.api.gouv.fr,
Eurostat GISCO, Natural Earth, HydroRIVERS, UNECE, MarineRegions,
GeoNames, extraits OpenStreetMap de Geofabrik) passent par les scripts
de préparation (`lakes_prepare.py`, `make_union_lakes.py`,
`make_france_points.py`, `world_borders_10m.py` qui décode
`world-borders-10m.b64.part*`) puis par `build_db.py`, qui écrit les
géométries en BLOB float32 dans `geo` et les repères dans `points`.
Les projections propres à chaque carte (cosinus de longitude pour la
France et l'Union) sont appliquées au moment de la construction.

## Pays (table `pays`)

1. `tools/fetch_wikidata.py` collecte les faits des 255 pays et
   territoires ISO 3166-1 depuis Wikidata (CC0) ;
2. `tools/merge_countries.py` y fusionne les drapeaux SVG de la
   collection flag-icons (MIT) et écrit le `tools/countries.json` gelé ;
3. `python3 tools/build_countries.py` crée la table `pays` de la base
   livrée (nom, population, langues, monnaies, superficie, indicatifs,
   drapeau).

`lib/countries.dart` n'est pas engendré par un script du dépôt :
c'est la constante des noms traduits des 255 pays dans les huit
langues de l'interface (générée une fois, conservée comme source),
utilisée par le dialogue des villes marquées de la carte du monde.

## Chinois HSK (tables `hsk_mots`, `hsk_francais`, `hsk_traits`)

1. Les sources externes : listes HSK 3.0, pinyin, radicaux et sens
   anglais du dépôt drkameleon (compilateur des listes officielles,
   sens du CC-CEDICT), traductions françaises du CFDICT revu par
   Chine Informations, médianes de Make Me a Hanzi (dérivées des
   polices Arphic PL KaitiM GB et UKai) ;
2. les fichiers de transport : `tools/hsk_mots.tsv` (10 969 mots :
   niveau, hanzi, pinyin, radical, sens anglais), `tools/hsk_francais.tsv`
   (10 633 traductions), `tools/hsk_traits.tsv` (les médianes des
   2 970 caractères en base 36, canvas 1024) ;
3. `python3 tools/hsk_to_db.py` crée les trois tables dans la base
   livrée et met à jour `meta.version` ; `build_db.py` l'appelle aussi,
   une reconstruction complète inclut donc le HSK ;
4. l'écran HSK charge les trois tables en une passe à sa première
   ouverture (`lib/hsk/hsk_data.dart` charge et trie les mots,
   `hsk_french.dart` les sens français, `hanzi_strokes.dart` décode
   les médianes et retourne l'axe y).

## Glossaire de l'interface

`lib/l10n.dart` n'est engendré par rien : les huit blocs de traduction
(fr, en, es, pt, it, de, zh-Hans, zh-Hant) sont écrits à la main dans
le code, la classe `Translator` et la variable `appLanguage`
choisissent le bloc. C'est le seul élément multilingue qui ne vit ni
dans la base ni dans un fichier de transport.

## La base du dépôt peut être en retard sur le code

La base `assets/lestang_outils.db` du dépôt n'est pas réécrite à
chaque lot : les scripts qui la complètent (`build_countries.py`,
`hsk_to_db.py`) se lancent sur la machine de construction. Après un
`git pull`, une base fraîchement clonée ne sert que de point de
départ : les tables `pays` et `hsk_*` demandent les deux scripts.
