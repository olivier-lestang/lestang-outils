# Les données : reconstruire les bases

Les commandes qui reconstruisent les bases SQLite embarquées
( `assets/db/` ) et l'atelier SQL des conjugaisons, déménagées du
README racine pour l'y alléger. Le trajet de chaque source à chaque
table est décrit dans
[`tools/data_flow.md`](../tools/data_flow.md) ; les licences des
données de conjugaison vivent dans [`CONJUGAISON.md`](CONJUGAISON.md).

## Regénérer la base

Les bases par domaine ( `assets/db/` ) se reconstruisent à partir des
fichiers de données du projet web :

```bash
node tools/conjugation/extract.js <chemin-du-projet-web>/web/ tools/raw.json
python3 tools/conjugation/clean_en.py        # lexique anglais : filtre + doubles formes
python3 tools/conjugation/dedupe.py            # aucun doublon, toutes langues
# comblement des verbes sans définition depuis les Wiktionary
# monolingues ( la collecte a déjà été faite, voir le bullet
# « Comblement des définitions manquantes » de CONJUGAISON.md ) :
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
# glossaire de l interface suit sa propre voie : lib/core/l10n/*.arb
#   et lib/pdf_editor_v2/l10n/*.arb, puis tools/arb_to_l10n.py )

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
chaque constante, est décrit dans [`tools/data_flow.md`(../tools/data_flow.md).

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

- France : 160 départements, 2 461 autoroutes, 2 884 nationales,
  50 984 départementales, 54 fleuves, LGV, 178 villes des transports,
  103 tronçons parisiens.
- Union : 322 contours membres, ZEE, 17 routes européennes, LGV,
  capitales et villes.
- Monde : 3 992 frontières (précision 1:10M), grandes villes.

## Les couches géographiques au fil des lots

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
