# The data: rebuilding the databases

The commands that rebuild the embedded SQLite databases
(`assets/db/`) and the conjugation SQL workshop, moved here from the
root README to keep it light. The journey of every source to every
table is described in
[`tools/data_flow.md`](../tools/data_flow.md); the licences of the
conjugation data live in [`CONJUGATION.md`](CONJUGATION.md).

## Regenerating the database

The per-domain databases (`assets/db/`) are rebuilt from the data
files of the web project:

```bash
node tools/conjugation/extract.js <path-of-the-web-project>/web/ tools/raw.json
python3 tools/conjugation/clean_en.py        # English lexicon: filter + double forms
python3 tools/conjugation/dedupe.py            # no duplicate, all languages
# filling the verbs without a definition from the monolingual
# Wiktionaries (the collection was already done, see the bullet
# "Filling the missing definitions" of CONJUGATION.md):
python3 tools/conjugation/fill_defs.py tools/raw.json tools/conjugation/wikt_defs.json tools/conjugation/withdrawn_wikt.json tools/raw.json
python3 tools/conjugation/build_pl_cs.py
python3 tools/conjugation/build_ro.py
python3 tools/conjugation/complete_natives.py tools/raw.json
python3 tools/build_db.py
# build_db.py writes assets/db/geo.db (features, places, countries,
# world borders 1:10M) and copies hsk.db as is (the Chinese
# database is its own source of truth). Since lot 107 the nine
# conjugation_xx.db are no longer built here: they are the
# workshop, see the block below.
# The one-time migration from the old single database:
#   python3 tools/migrate_dbs.py
# (reads assets/lestang_outils.db, writes geo.db and hsk.db; the
# interface glossary follows its own path: lib/core/l10n/*.arb
#   and lib/pdf_editor_v2/l10n/*.arb, then tools/arb_to_l10n.py)

# SQL workshop (lot 107): the nine conjugation_xx.db of
# assets/db/ ARE the workshop, normalised tables edited in a
# SQLite GUI; the old tools/workshop.db (81 MB, all languages)
# is deleted, recoverable in the git history. One-time migration
# to this format:
#   python3 tools/conjugation/reconcile_defs.py     # once: the format of
#                                      # workbench.py + sources.json
# Editing flow, the tables are the source of truth:
#   ... SQL edits in conjugation_xx.db ...
#   python3 tools/conjugation/workbench.py export   # tables -> payload +
#                                      # conjugation keys of raw.json +
#                                      # assets/db/sources.json (
#                                      # writes only what changed)
#   python3 tools/conjugation/regen_test_data.py    # test/data.json from the raw
#   python3 tools/conjugation/workbench.py verify   # blocking check: schema
#                                      # of the nine databases, sources.json,
#                                      # payload, raw.json
# If a database is lost (rescue):
#   python3 tools/conjugation/workbench.py import fr  # raw.json + sources.json ->
#                                        # the database; classes to
#                                        # recompute, comments
#                                        # not carried over
#   python3 tools/conjugation/classes.py            # group/particularity of
#                                      # the verbs, useful after an import
# The historical enrichment scripts (clean_texts, dictionaries_pd,
# sanders_extract, spelling, typos_ocr, add_wikt, dump_native,
# native_wikt, translate_wikt, sources_defs, migrate_workshop,
# engrave_drops, migrate_dbs) targeted raw.json or the old
# workshop: their work is engraved in the databases and in
# raw.json, they stay archived.
```

The complete journey of the data, from every source to every table
and every constant, is described in
[`tools/data_flow.md`](../tools/data_flow.md).

`extract.js` loads the data scripts of `index.html` and empties all
the constants; `build_db.py` decodes every format (roads, outlines,
points, conjugation strings) and writes
`assets/lestang_outils.db` (~36 MB before the country and HSK
tables).

The public-domain dictionary filters (Webster for English, Figueiredo
for Portuguese, Petrocchi and Crusca for Italian) were tried,
applied, then **abandoned as filters**: all the Wiktionary verbs are
now kept (see "Detail of the process"). Since version 1.3.0,
Petrocchi and Figueiredo are on the other hand reused as the
**source of the definitions** for it/pt (without filtering the
database) through `tools/dictionaries/dictionaries_pd.py`. The
scripts `tools/dictionaries/filter_webster.py`,
`parse_figueiredo.py`, `filter_figueiredo.py`, `parse_petrocchi.py`,
`parse_crusca.py` and `filter_italian.py` stay in the repository for
reference, with the URLs of the dictionary OCRs listed further
down.

The Polish (pl) and Czech (cs) languages do not exist in the web
engine: their strings are built by
`python3 tools/conjugation/build_pl_cs.py` from the already checked
lists `tools/dictionaries/pl_ok.json` /
`tools/dictionaries/cs_ok.json` (kaikki/Wiktionary extraction
verified form by form). Romanian (ro) is built the same way by
`python3 tools/conjugation/build_ro.py` from
`tools/dictionaries/ro_ok_*.json` (complete ro-conj table of the
Wiktionary, forms copied verbatim).

The source of every verb is stored in the database (`vsrc` row per
language: the list of the verbs that came from the Wiktionary, the
others coming from the house generator) and shown on every
conjugation sheet. To rebuild it after a new extraction: extract the
data of the web engine **as it was before enrichment** into
`tools/raw_orig.json`, then run
`python3 tools/conjugation/add_vsrc.py` before `build_db.py`.

- France: 160 departments, 2,461 motorways, 2,884 national roads,
  50,984 departmental roads, 54 rivers, high-speed lines, 178
  transit cities, 103 Parisian sections.
- European Union: 322 member outlines, EEZ, 17 European routes,
  high-speed lines, capitals and cities.
- World: 3,992 borders (1:10M precision), major cities.

## The geographical layers along the lots

- **Lot 176, the countries of the Union move to Natural Earth at
  three scales**: the five digitisations of raw.json (members,
  others, outside-eu 2 and 3) never lined up and their zigzag
  borders changed with the last layer painted; they give way to the
  admin_0_countries outlines of Natural Earth cut to the window of
  the map (lon -12..42, lat 33..68), engraved by
  tools/maps/union_countries_ne.py from the b64 built by
  tools/maps/union_borders_ne_prepare.py (the file does not live
  in the repository, the engraving downloads it a first time):
  six layers members-110m/50m/10m and others-110m/50m/10m whose
  painter follows the bar, more than 800 km the coarse, less than
  300 the fine, the click reads the fine layer; build_db.py also
  chains the world rivers and high-speed-line engravings so that a
  rebuilt database stays whole.
