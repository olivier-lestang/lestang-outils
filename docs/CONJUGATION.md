# Conjugation: content, process and licences

The per-language detail: the engines, the Wiktionary enrichments,
the public-domain dictionaries (Academie, Littré, Webster, RAE,
Sanders, Petrocchi, Figueiredo, Slownik warszawski, Dictionarul
Academiei), the translation batches of the English glosses and the
licence of every source. The commands that rebuild the databases
live in [`DATA.md`](DATA.md); the general journal of the lots in
[`LOTS-CHANGELOG.md`](LOTS-CHANGELOG.md).

- Conjugation: en 19,070, it 12,429, pl 9,064, ro 6,970, fr 8,535,
  es 8,957, pt 6,084, de 4,220, cs 4,143; no duplicate; every verb
  of the Wiktionary is kept; every verb has a definition (379 verbs
  left without a definition were filled from the monolingual
  Wiktionaries and 60 words the Wiktionary does not define as verbs
  were removed). Definitions: French: Academie 8th ed. + Littre;
  English: Webster 1913 where it defines, else the English glossary
  of the Wiktionary; Spanish: Real Academia 1913; German: Sanders,
  Woerterbuch der deutschen Sprache (1876, 205 verbs, public
  domain, house OCR Tesseract model frk 400 dpi, text kept as is)
  else the English glossaries of the Wiktionary (CC BY-SA);
  Italian: Petrocchi 1887 (2,397 verbs) and Portuguese: Figueiredo
  1913 (3,423 verbs), public domain, archive.org OCR kept as is,
  else the English glossary of the Wiktionary; since version 1.5,
  every sheet first shows the native definition of the Wiktionary
  of the language (fr/es/it/pt/de: 8,389 / 5,374 / 5,775 / 3,703 /
  3,788 verbs, Wikimedia dumps, CC BY-SA 4.0), then the
  public-domain dictionary (academies and Littre, RAE, Petrocchi,
  Figueiredo, Sanders); the English glossary of the Wiktionary only
  remains as a fallback, for the verbs without a native article
  (it 6,653, pt 2,376, de 431; its translation, label
  "angl. Wiktionary, trad.", remains to be done); pl/cs/ro: native
  definitions of the Wiktionary of the language (4,378 / 1,931 /
  5,437 verbs, pl/cs/ro.wiktionary dumps, CC BY-SA), else the
  English glossary of the Wiktionary; the definitions translated
  from English carry the label "angl. Wiktionary, trad.". No
  public-domain dictionary digitisation (late 19th, early 20th
  century) has been integrated yet for it/pt (the translation of the
  English glosses was preferred); the Slownik warszawski, whose
  archive.org OCR is usable, is integrated since version 1.5.7, the
  official dump of dexonline (for Romanian) was truncated at the
  time of the collection and its site forbids scraping; the "old
  dictionary" filling remains to be done if a free digitisation
  becomes available.
- The English lexicon is curated: no hyphenated compound verb
  (air-condition, birdy-sit) nor very specialised term
  (`tools/clean_en.py`); the verbs defined by the Webster's Revised
  Unabridged Dictionary (1913, public-domain text; lunixbochs/
  webster digitisation, MIT code) receive its definition
  (`tools/filter_webster.py`).

### Conjugation: process and licences, language by language

| Language | Verbs | of which Wiktionary | Process | Definitions |
| --- | ---: | ---: | --- | --- |
| fr | 8,535 | 1,574 | House engine; verbs enriched from the Wiktionnaire (kaikki), every form verified, source stored per verb | fr. Wiktionnaire first (8,389 verbs, Wikimedia dump, CC BY-SA); Academie 8th ed. + Littre, public domain |
| en | 19,070 | 17,427 | House engine; Wiktionary enrichment verified form by form (double -ed/-t forms kept) | Webster 1913 where it defines (public domain, lunixbochs/webster digitisation, MIT), else the English glossaries of the Wiktionary, CC BY-SA 4.0 |
| es | 8,957 | 3,746 | House engine; Wiktionary enrichment verified form by form | es. Wiktionary first (5,374 verbs, Wikimedia dump, CC BY-SA); Real Academia 1913, public domain |
| de | 4,220 | 3,940 | House engine; Wiktionary enrichment verified form by form | Sanders 1876 for 205 verbs (public domain, house OCR Tesseract frk 400 dpi on the archive.org image PDFs; survey reviewed by hand, OCR defects kept); de. Wiktionary first (3,788 verbs, Wikimedia dump, CC BY-SA); engl. Wiktionary as fallback (431 verbs without a native article) |
| it | 12,429 | 11,950 | House engine; Wiktionary enrichment verified form by form, every verb of the Wiktionary kept | it. Wiktionary first (5,775 verbs, Wikimedia dump, CC BY-SA); Petrocchi 1887 for 2,397 verbs (public domain, archive.org OCR); engl. Wiktionary as fallback (6,653 verbs without a native article) |
| pt | 6,084 | 5,600 | House engine; Wiktionary enrichment verified form by form, every verb of the Wiktionary kept | pt. Wiktionary first (3,703 verbs, Wikimedia dump, CC BY-SA); Figueiredo 1913 for 3,423 verbs (public domain, archive.org OCR); engl. Wiktionary as fallback (2,376 verbs without a native article) |
| pl | 9,064 | 9,064 | `Pl` engine; extraction of the Polish Wiktionary through kaikki, a verb only enters if every predicted form matches; 125 frequent verbs reinstated verbatim | Native definitions of pl.wiktionary for 4,378 verbs (Wikimedia dumps, CC BY-SA 4.0), else the English glossaries of the Wiktionary (kaikki.org), CC BY-SA 4.0 |
| cs | 4,143 | 4,143 | `Cs` engine; same process; 21 frequent verbs reinstated verbatim | Native definitions of cs.wiktionary for 1,931 verbs (Wikimedia dumps, CC BY-SA 4.0), else the English glossaries of the Wiktionary (kaikki.org), CC BY-SA 4.0 |
| ro | 6,970 | 6,970 | `Ro` engine; extraction of the Wiktionary through all the wiktionaries (kaikki), complete ro-conj conjugation table required, every form copied verbatim; future, conditional and compound perfect assembled on the device from the regular auxiliaries (a vrea, a avea) | Native definitions of ro.wiktionary for 5,437 verbs (Wikimedia dumps, CC BY-SA 4.0), else the English glossaries of the Wiktionary (kaikki.org), CC BY-SA 4.0 |

Detail of the process:

- **fr/en/es/de/it/pt**: the forms are computed on the device by the
  house engine from compact strings (radical + endings of the
  Vibetab web project). The database was enriched with verbs
  extracted from the Wiktionary through the kaikki.org/wiktextract
  extraction: every extracted form was compared with the one
  predicted by the engine; the non-conforming forms or verbs are
  rejected. The source of every verb ("generator" or "Wiktionary")
  is stored in the database (`vsrc`) and shown on its sheet.
- **pl/cs**: engines written for the app. Extraction of the Polish
  and Czech Wiktionaries through kaikki.org (wiktextract); a verb
  only enters the database if 100% of the forms predicted by the
  rules (present, past, conditional, imperative) match the
  Wiktionary. The rejected verbs were crossed with the OpenSubtitles
  frequency lists (hermitdave/FrequencyWords, rank <= 5000): the
  146 most common (125 pl, 21 cs, among them zobaczyc, wziac, pujsc,
  muset...) are reinstated as "exceptions" with indicative, past
  and imperative copied verbatim from the Wiktionary, the
  conditional derived from the participle (matching the forms of
  the Wiktionary) and, for the rare incomplete pasts (wziac), the
  1st/2nd persons derived from the 3rd by the regular suffixes.
- **ro**: engine written for the app. Extraction of the Wiktionary
  through the English kaikki.org extraction (wiktextract); a verb
  only enters the database if its ro-conj conjugation table is
  complete (present, imperfect, simple perfect, pluperfect,
  subjunctive, 2nd person imperative, past participle, gerund);
  every form is copied verbatim (the negative imperative and the
  forms marked regional, colloquial or archaic are set aside). The
  future (voi/vei/va/vom/veti/vor), the conditional (as/ai/ar/am/
  ati/ar) and the compound perfect (am/ai/a/am/ati/au) are assembled
  on the device with the regular auxiliaries (a vrea, a avea), the
  infinitive carries the preposition "a" (a lucra) and the past
  infinitive "a fi" + participle. Every retained verb must have an
  English glossary; the words without a complete conjugation or
  without a definition are set aside (rule "without definition =>
  removed").
- **Public-domain dictionary filtering attempts (abandoned)**: so
  that every verb has an old and freely licensed definition,
  several filters were successively applied then removed:
  - *EN (abandoned)*: limits to the Webster 1913 the verbs it
    defines (`tools/filter_webster.py`) - the limitation was
    abandoned, the Webster only provides definitions where it
    defines;
  - *PT (abandoned)*: replacement of the glossaries by the Novo
    Diccionario da Lingua Portugueza (Candido de Figueiredo, 1913)
    through `tools/parse_figueiredo.py` and
    `tools/filter_figueiredo.py`, removal of the 1,292 absent verbs
    (controlar, vetar, detectar, financiar...);
  - *IT (abandoned)*: replacement of the glossaries by the Novo
    dizionario universale (Pietro Petrocchi, 1887) then, failing
    that, the Dizionario della Crusca (Costa-Cardinali ed., 1819)
    through `tools/parse_petrocchi.py`, `tools/parse_crusca.py`
    and `tools/filter_italian.py`, removal of the 5,611 absent
    verbs (filmare, idrogenare, cristianizzare...). The OCR of the
    tomaseobellini.it edition and the isolated, incomplete one of
    1912 had been set aside.
  Final decision: keep **every** verb of the Wiktionary; the
  definitions stay the English glossaries (CC BY-SA 4.0); the it/pt
  definitions have since been replaced by Petrocchi 1887 and
  Figueiredo 1913 through `tools/dictionaries_pd.py` (version
  1.3.0); in German, the Fraktur OCR of archive.org being unusable,
  a house OCR (Tesseract model frk, tessdata_best, 400 dpi, 1,908
  pages, modular outputs TXT / page CSV / word CSV / hOCR / TSV)
  was produced on the image PDFs, and `tools/sanders_extract.py`
  (version 1.4.0) replaces the definitions of 205 verbs with those
  of the Sanders 1876 (survey reviewed by hand: the entry heads
  lost to the OCR leave frequent verbs uncovered; the blacklist of
  the set-aside glosses is in the script);
  modernised spelling (version 1.4.1): the app being aimed at
  young users, `tools/spelling.py` moves the definitions of the
  three PD dictionaries to the current spelling (German: 1901
  reform; Italian: internal syllable accents, mejjo->meglio;
  Portuguese: European norm, pre-AO90 spellings + accents
  abolished in 1945/1971), 2,244 senses out of 6,937, without
  touching the other batches; corrections checked offline against
  LanguageTool (de: no error; it/pt: only rare but valid words);
  `tools/typos_ocr.py` (version 1.4.2) further corrects the certain
  OCR typos (fich->sich, dur<->durch, superfice->superficie,
  ob jeto->objeto, prospector restored), reviewed one by one in
  context;
- **Wiktionary + public domain double display (version 1.4.3)**:
  for it/pt/de, the verbs covered by Petrocchi/Figueiredo/Sanders
  get back their English Wiktionary glosses first (8,914 senses:
  5,743 verbs restored from the 1.2.2 raw, 1,238 central verbs
  collected through the MediaWiki API of the English Wiktionary by
  `tools/add_wikt.py`; 13 niche verbs without a Wiktionary gloss
  stay in PD alone), the native definition of the public-domain
  dictionary coming next; no definition is deleted; the six
  filtering scripts stay in `tools/` for reference.
- **"Wiktionary of the language first" display (version 1.5.0)**:
  for fr/es/it/pt/de, every verb having a VERB article in the
  Wiktionary of its language (Wikimedia dump, Verb section only)
  receives in the HEAD of its sheet its native senses, labelled
  "fr. Wiktionnaire" / "es." / "it." / "pt." / "de. Wiktionary"
  (`tools/dump_native.py` + `tools/native_wikt.py`; 64,035 senses:
  fr 18,898, es 11,603, it 9,769, pt 9,063, de 14,702). These verbs
  lose their English gloss; it only survives for the verbs without
  a native article (it 6,653, pt 2,376, de 431 verbs), ranked
  before the public-domain dictionary while waiting for their
  translation (label planned "angl. Wiktionary, trad."); the
  public-domain dictionaries follow next.
- **Batch 1 of translation of the fallback English glosses
  (version 1.5.1)**: `tools/translate_wikt.py` applies the manual
  batch `tools/translated_de.json` and also translates the
  cross-references ("alternative form of X", "obsolete spelling of
  X"...) through reviewed patterns; label and source "angl.
  Wiktionary, trad.". 1,517 senses translated: German COMPLETE
  (431 verbs: 316 glosses translated by hand, 115
  cross-references), it 827 and pt 259 cross-references; remain in
  English it 5,826 and pt 2,117 verbs with a true gloss (following
  batches).
- **Batch 2 of translation, Italian (version 1.5.2)**: new pattern
  "reflexive of X" automatically translated as "Forma riflessiva
  di X" (895 verbs) + reviewed manual batch
  `tools/translated_it.json` (750 short glosses translated one by
  one). 1,645 Italian senses translated in this batch; remain in
  Italian 4,181 verbs with a true English gloss and 2,117 in
  Portuguese (following batches). Label and source "angl.
  Wiktionary, trad."; total unchanged: 176,650 senses, 0 without a
  source.
- **Batch 3 of translation, Italian (version 1.5.3)**: reviewed
  manual batch `tools/translated_it.json`: 950 short glosses
  translated one by one and 14 "reflexive of X: gloss" rendered as
  "Forma riflessiva di X: ...". 964 Italian senses translated in
  this batch; remain in Italian 3,217 verbs with a true English
  gloss and 2,117 in Portuguese (following batches). Label and
  source "angl. Wiktionary, trad."; total unchanged: 176,650
  senses, 0 without a source.
- **Batch 4 of translation, Italian + Portuguese (version 1.5.4)**:
  first bilingual batch: 200 Italian and 200 Portuguese glosses,
  the shortest ones, translated one by one
  (`tools/translated_it.json` and new `tools/translated_pt.json`).
  400 senses translated in this batch; remain in Italian 3,017
  verbs with a true English gloss and 1,917 in Portuguese
  (following batches). Label and source "angl. Wiktionary, trad.";
  total unchanged: 176,650 senses, 0 without a source.
- **Batch 5 of translation, Italian + Portuguese (version 1.5.5)**:
  continuation of the bilingual batch: the next 200 Italian and
  200 Portuguese glosses, translated one by one
  (`tools/translated_it.json` and `tools/translated_pt.json`). 400
  senses translated in this batch; remain in Italian 2,817 verbs
  with a true English gloss and 1,717 in Portuguese (following
  batches). Label and source "angl. Wiktionary, trad."; total
  unchanged: 176,650 senses, 0 without a source.
- **Batch 6 of translation, Italian + Portuguese (version 1.5.6)**:
  continuation: the next 200 Italian and 200 Portuguese glosses,
  translated one by one (`tools/translated_it.json` and
  `tools/translated_pt.json`). 400 senses translated in this
  batch; remain in Italian 2,617 verbs with a true English gloss
  and 1,517 in Portuguese (following batches). Label and source
  "angl. Wiktionary, trad."; total unchanged: 176,650 senses, 0
  without a source.
- **Filling of the Polish definitions, Slownik warszawski
  (version 1.5.7)**: the archive.org OCR of the Slownik jezyka
  polskiego called "warszawski" (Karlowicz, Krynski, Niedzwiedzki,
  1900-1927, 8 vol., public domain) is in fact usable, contrary to
  the initial diagnosis. New public-domain native definitions
  replace the English gloss of 2,245 Polish verbs (2,536 senses,
  at most 3 per verb, cross-references "p. X" included;
  `tools/dictionaries_pd_pl.py`, label and source "Slownik
  warszawski 1900", OCR kept as is, typos included). Remain 2,441
  Polish verbs with an English gloss ("angl. Wiktionary"), 2,617
  Italian and 1,517 Portuguese to translate (following batches).
  Total: 176,941 senses (+291, one English sense replaced by one to
  three senses of the dictionary), 0 without a source.
- **Batch 7 of translation, Italian + Portuguese (version 1.5.8)**:
  continuation: the next 200 Italian and 200 Portuguese glosses,
  translated one by one (`tools/translated_it.json` and
  `tools/translated_pt.json`). 400 senses translated in this
  batch; remain in Italian 2,417 verbs with a true English gloss
  and 1,317 in Portuguese (following batches). Label and source
  "angl. Wiktionary, trad."; total unchanged: 176,941 senses, 0
  without a source.
- **Batch 8 of translation, Italian + Portuguese (version 1.5.9)**:
  continuation: the next 200 Italian and 200 Portuguese glosses,
  translated one by one (`tools/translated_it.json` and
  `tools/translated_pt.json`). 400 senses translated in this
  batch; remain in Italian 2,217 verbs with a true English gloss
  and 1,117 in Portuguese (following batches). Label and source
  "angl. Wiktionary, trad."; total unchanged: 176,941 senses, 0
  without a source.
- **Batch 9 of translation, Italian + Portuguese (version
  1.5.10)**: continuation: the next 200 Italian and 200 Portuguese
  glosses, translated one by one (`tools/translated_it.json` and
  `tools/translated_pt.json`). 400 senses translated in this
  batch; remain in Italian 2,017 verbs with a true English gloss
  and 917 in Portuguese (following batches). Label and source
  "angl. Wiktionary, trad."; total unchanged: 176,941 senses, 0
  without a source.
- **Batch 10 of translation, Italian + Portuguese (version
  1.5.11)**: continuation: the next 200 Italian and 200 Portuguese
  glosses, translated one by one (`tools/translated_it.json` and
  `tools/translated_pt.json`). 400 senses translated in this
  batch; remain in Italian 1,817 verbs with a true English gloss
  and 717 in Portuguese (following batches). Label and source
  "angl. Wiktionary, trad."; total unchanged: 176,941 senses, 0
  without a source.
- **Batch 11 of translation, Italian + Portuguese (version
  1.5.12)**: continuation: the next 200 Italian and 200 Portuguese
  glosses, translated one by one (`tools/translated_it.json` and
  `tools/translated_pt.json`). 400 senses translated in this
  batch; remain in Italian 1,617 verbs with a true English gloss
  and 517 in Portuguese (following batches). Label and source
  "angl. Wiktionary, trad."; total unchanged: 176,941 senses, 0
  without a source.
- **Batch 12 of translation, Italian + Portuguese (version
  1.5.13)**: continuation: the next 200 Italian and 200 Portuguese
  glosses, translated one by one (`tools/translated_it.json` and
  `tools/translated_pt.json`). 400 senses translated in this
  batch; remain in Italian 1,417 verbs with a true English gloss
  and 317 in Portuguese (following batches). Label and source
  "angl. Wiktionary, trad."; total unchanged: 176,941 senses, 0
  without a source.
- **Batch 13 of translation, Italian + Portuguese (version
  1.5.14)**: continuation: the next 200 Italian and 200 Portuguese
  glosses, translated one by one (`tools/translated_it.json` and
  `tools/translated_pt.json`). 400 senses translated in this
  batch; remain in Italian 1,217 verbs with a true English gloss
  and 117 in Portuguese (following batches). Label and source
  "angl. Wiktionary, trad."; total unchanged: 176,941 senses, 0
  without a source.
- **Batch 14 of translation, Italian + Portuguese (version
  1.5.15)**: continuation: 200 Italian glosses and the 27
  remaining Portuguese with a single short gloss, translated one by
  one (`tools/translated_it.json` and `tools/translated_pt.json`).
  227 senses translated in this batch; remain in Italian 1,017
  verbs with a true English gloss and 90 in Portuguese
  (multi-sense or long glosses, to be handled differently). Label
  and source "angl. Wiktionary, trad."; total unchanged: 176,941
  senses, 0 without a source.
- **Batch 15 of translation, Italian + Portuguese (version
  1.5.16)**: continuation: 200 Italian glosses and the 90 remaining
  Portuguese, translated sense by sense for the multi-sense ones
  (184 pt senses, single or multiple glosses, per-sense
  translations; `tools/translated_it.json` and
  `tools/translated_pt.json`). 384 senses translated in this
  batch; Portuguese is EXHAUSTED: 0 verb with an English gloss
  left; remain in Italian 817 verbs with a true English gloss.
  Label and source "angl. Wiktionary, trad."; total unchanged:
  176,941 senses, 0 without a source.
- **Batch 16 of translation, Italian (version 1.5.17)**:
  continuation: the next 200 Italian glosses, single and at most
  95 characters (`tools/translated_it.json`). 200 senses
  translated in this batch; Portuguese stays EXHAUSTED; remain in
  Italian 613 verbs (641 senses) with a true English gloss, then
  2,441 Polish verbs. Label and source "angl. Wiktionary, trad.";
  total unchanged: 176,941 senses, 0 without a source.
- **Batch 17 of translation, Italian (version 1.5.18)**:
  continuation: the next 200 Italian glosses, single and at most
  95 characters (`tools/translated_it.json`). 200 senses
  translated in this batch; Portuguese stays EXHAUSTED; remain in
  Italian 413 verbs (441 senses) with a true English gloss, then
  2,441 Polish verbs. Label and source "angl. Wiktionary, trad.";
  total unchanged: 176,941 senses, 0 without a source.
- **Batch 18 of translation, Italian (version 1.5.19)**:
  continuation: the next 200 Italian glosses, single and at most
  95 characters (`tools/translated_it.json`). 200 senses
  translated in this batch; Portuguese stays EXHAUSTED; remain in
  Italian 213 verbs (241 senses) with a true English gloss: the
  short single glosses run out, the multi-sense and long glosses
  remain; then 2,441 Polish verbs. Label and source "angl.
  Wiktionary, trad."; total unchanged: 176,941 senses, 0 without a
  source.
- **Batch 19 of translation, Italian: EXHAUSTION (version 1.5.20)**:
  Italian closing: the 213 remaining verbs (241 senses), translated
  sense by sense for the multi-sense ones (14 multi-sense verbs,
  single or multiple glosses; `tools/translated_it.json`). 241
  senses translated in this batch; ITALIAN IS EXHAUSTED: 0 verb
  with an English gloss left; Portuguese was already EXHAUSTED;
  remain 2,441 Polish verbs with an English gloss. Label and
  source "angl. Wiktionary, trad."; total unchanged: 176,941
  senses, 0 without a source.
- **Batch 1 of translation, Polish (version 1.5.21)**: follow-up
  of Italian and Portuguese (both EXHAUSTED): 200 Polish glosses,
  single and at most 95 characters, translated into Polish (new
  `tools/translated_pl.json`; the manual batch now covers Polish
  in `tools/translate_wikt.py`). As a catch-up, 4 Italian glosses
  residual from another source were translated in the same batch
  (translated_it.json). 204 senses translated in this batch;
  remain 2,241 Polish verbs with an English gloss. Label and
  source "angl. Wiktionary, trad."; total unchanged: 176,941
  senses, 0 without a source.
- **Batch 2 of translation, Polish (version 1.5.22)**:
  continuation: the next 200 Polish glosses, single and at most 95
  characters (`tools/translated_pl.json`). 200 senses translated
  in this batch; remain 2,041 Polish verbs with an English gloss.
  Label and source "angl. Wiktionary, trad."; total unchanged:
  176,941 senses, 0 without a source.
- **Batch 3 of translation, Polish (version 1.5.23)**:
  continuation: the next 200 Polish glosses, single and at most 95
  characters (`tools/translated_pl.json`). 200 senses translated
  in this batch; remain 1,841 Polish verbs with an English gloss.
  Label and source "angl. Wiktionary, trad."; total unchanged:
  176,941 senses, 0 without a source.
- **Batch 4 of translation, Polish (version 1.5.24)**:
  continuation: the next 200 Polish glosses, single and at most 95
  characters (`tools/translated_pl.json`). 200 senses translated
  in this batch; remain 1,641 Polish verbs with an English gloss.
  Label and source "angl. Wiktionary, trad."; total unchanged:
  176,941 senses, 0 without a source.
- **Batch 5 of translation, Polish (version 1.5.25)**:
  continuation: the next 200 Polish glosses, single and at most 95
  characters (`tools/translated_pl.json`). 200 senses translated
  in this batch; remain 1,441 Polish verbs with an English gloss.
  Label and source "angl. Wiktionary, trad."; total unchanged:
  176,941 senses, 0 without a source.
- **Batch 6 of translation, Polish (version 1.5.26)**:
  continuation: the next 200 Polish glosses, single and at most 95
  characters (`tools/translated_pl.json`). 200 senses translated
  in this batch; remain 1,241 Polish verbs with an English gloss.
  Label and source "angl. Wiktionary, trad."; total unchanged:
  176,941 senses, 0 without a source.
- **Batch 7 of translation, Polish (version 1.5.27)**:
  continuation: the next 200 Polish glosses, single and at most 95
  characters (`tools/translated_pl.json`). 200 senses translated
  in this batch; remain 1,041 Polish verbs with an English gloss.
  Label and source "angl. Wiktionary, trad."; total unchanged:
  176,941 senses, 0 without a source.
- **Batch 8 of translation, Polish (version 1.5.28)**:
  continuation: the next 200 Polish glosses, single and at most 95
  characters (`tools/translated_pl.json`). 200 senses translated
  in this batch; remain 841 Polish verbs with an English gloss.
  Label and source "angl. Wiktionary, trad."; total unchanged:
  176,941 senses, 0 without a source.
- **Batch 9 of translation, Polish (version 1.5.29)**:
  continuation: the next 200 Polish glosses, single and at most 95
  characters (`tools/translated_pl.json`). 200 senses translated
  in this batch; remain 641 Polish verbs with an English gloss.
  Label and source "angl. Wiktionary, trad."; total unchanged:
  176,941 senses, 0 without a source.
- **Batch 10 of translation, Polish (version 1.5.30)**:
  continuation: the next 200 Polish glosses, single and at most 95
  characters (`tools/translated_pl.json`). 200 senses translated
  in this batch; remain 441 Polish verbs with an English gloss.
  Label and source "angl. Wiktionary, trad."; total unchanged:
  176,941 senses, 0 without a source.
- **Batch 11 of translation, Polish (version 1.5.31)**:
  continuation: the next 300 Polish glosses, single and at most 95
  characters for most of them (`tools/translated_pl.json`). 300
  senses translated in this batch; remain 141 Polish verbs with
  an English gloss. Label and source "angl. Wiktionary, trad.";
  total unchanged: 176,941 senses, 0 without a source.
- **Batch 12 of translation, Polish (version 1.5.32)**:
  continuation and end: the last 141 Polish glosses (more than 95
  characters; `tools/translated_pl.json`). 141 senses translated
  in this batch; Polish EXHAUSTED. Label and source "angl.
  Wiktionary, trad."; total unchanged: 176,941 senses, 0 without a
  source.
- **Batch 13 of translation, French + extension of the translator
  (version 1.5.33)**: the translator `tools/translate_wikt.py` now
  also covers Czech and Romanian, and handles the English glosses
  left without a label (fr, es). 300 French glosses translated by
  hand (`tools/translated_fr.json`, new) plus 1,187 automatic
  cross-references (fr 81, es 438, cs 29, ro 639). 1,487 senses
  translated in this batch; remain 1,052 French glosses, 3,222
  Spanish, 2,183 Czech, 894 Romanian. Label and source "angl.
  Wiktionary, trad."; total unchanged: 176,941 senses, 0 without a
  source.
- **Batch 14 of translation, French (version 1.5.34)**:
  continuation: the next 300 French glosses (`tools/
  translated_fr.json`, 600 cumulative entries). 300 senses
  translated in this batch; remain 752 French glosses, 3,222
  Spanish, 2,183 Czech, 894 Romanian. Label and source "angl.
  Wiktionary, trad."; total unchanged: 176,941 senses, 0 without a
  source.
- **Batch 15 of translation, French (version 1.5.35)**:
  continuation: the next 300 French glosses (`tools/
  translated_fr.json`, 900 cumulative entries). 300 senses
  translated in this batch; remain 452 French glosses, 3,222
  Spanish, 2,183 Czech, 894 Romanian. Label and source "angl.
  Wiktionary, trad."; total unchanged: 176,941 senses, 0 without a
  source.
- **Batch 16 of translation, French (version 1.5.36)**:
  continuation and end: the 452 remaining French glosses
  (`tools/translated_fr.json`, 1,352 cumulative entries). 452
  senses translated in this batch; French EXHAUSTED; remain 3,222
  Spanish glosses, 2,183 Czech, 894 Romanian. Label and source
  "angl. Wiktionary, trad."; total unchanged: 176,941 senses, 0
  without a source.
- **Batch 17 of translation, Spanish (version 1.5.37)**: first
  Spanish tranche: 300 Spanish glosses (`tools/translated_es.json`,
  300 entries). 300 senses translated in this batch; remain 2,922
  Spanish glosses, 2,183 Czech, 894 Romanian. Label and source
  "angl. Wiktionary, trad."; total unchanged: 176,941 senses, 0
  without a source.
- **Batch 18 of translation, Spanish (version 1.5.38)**:
  continuation: the next 300 Spanish glosses
  (`tools/translated_es.json`, 600 cumulative entries). 300 senses
  translated in this batch; remain 2,622 Spanish glosses, 2,183
  Czech, 894 Romanian. Label and source "angl. Wiktionary, trad.";
  total unchanged: 176,941 senses, 0 without a source.
- **Batch 19 of translation, Spanish (version 1.5.39)**:
  continuation: the next 300 Spanish glosses
  (`tools/translated_es.json`, 900 cumulative entries). 300 senses
  translated in this batch; remain 2,322 Spanish glosses, 2,183
  Czech, 894 Romanian. Label and source "angl. Wiktionary, trad.";
  total unchanged: 176,941 senses, 0 without a source.
- **Batch 20 of translation, Spanish (version 1.5.40)**:
  continuation: the next 300 Spanish glosses
  (`tools/translated_es.json`, 1,200 cumulative entries). 300
  senses translated in this batch; remain 2,022 Spanish glosses,
  2,183 Czech, 894 Romanian. Label and source "angl. Wiktionary,
  trad."; total unchanged: 176,941 senses, 0 without a source.
- **Batch 21 of translation, Spanish (version 1.5.41)**:
  continuation: the next 300 Spanish glosses
  (`tools/translated_es.json`, 1,500 cumulative entries). 300
  senses translated in this batch; remain 1,722 Spanish glosses,
  2,183 Czech, 894 Romanian. Label and source "angl. Wiktionary,
  trad."; total unchanged: 176,941 senses, 0 without a source.
- **Batch 22 of translation, Spanish (version 1.5.42)**:
  continuation: the next 300 Spanish glosses
  (`tools/translated_es.json`, 1,800 cumulative entries). 300
  senses translated in this batch; remain 1,422 Spanish glosses,
  2,183 Czech, 894 Romanian. Label and source "angl. Wiktionary,
  trad."; total unchanged: 176,941 senses, 0 without a source.
- **Batch 23 of translation, Spanish (version 1.5.43)**:
  continuation: the next 500 Spanish glosses
  (`tools/translated_es.json`, 2,300 cumulative entries). 500
  senses translated in this batch; remain 922 Spanish glosses,
  2,183 Czech, 894 Romanian. Label and source "angl. Wiktionary,
  trad."; total unchanged: 176,941 senses, 0 without a source.
- **Batch 24 of translation, Spanish (version 1.5.44)**:
  continuation: the next 500 Spanish glosses
  (`tools/translated_es.json`, 2,800 cumulative entries). 500
  senses translated in this batch; remain 422 Spanish glosses,
  2,183 Czech, 894 Romanian. Label and source "angl. Wiktionary,
  trad."; total unchanged: 176,941 senses, 0 without a source.
- **Batch 25 of translation, Spanish (version 1.5.45)**:
  continuation: the next 422 Spanish glosses
  (`tools/translated_es.json`, 3,222 cumulative entries). 422
  senses translated in this batch; Spanish EXHAUSTED. Remain 2,183
  Czech glosses, 894 Romanian. Label and source "angl. Wiktionary,
  trad."; total unchanged: 176,941 senses, 0 without a source.
- **Batch 26 of translation, Czech (version 1.5.46)**:
  continuation: the next 500 Czech glosses
  (`tools/translated_cs.json`, 500 cumulative entries). 500 senses
  translated in this batch; remain 1,683 Czech glosses, 894
  Romanian. Spanish EXHAUSTED. Label and source "angl. Wiktionary,
  trad."; total unchanged: 176,941 senses, 0 without a source.
- **Batch 27 of translation, Czech (version 1.5.47)**:
  continuation: the next 500 Czech glosses
  (`tools/translated_cs.json`, 1,000 cumulative entries). 500
  senses translated in this batch; remain 1,183 Czech glosses, 894
  Romanian. Label and source "angl. Wiktionary, trad."; total
  unchanged: 176,941 senses, 0 without a source.
- **Batch 28 of translation, Czech (version 1.5.48)**:
  continuation: the next 500 Czech glosses
  (`tools/translated_cs.json`, 1,500 cumulative entries). 500
  senses translated in this batch; remain 683 Czech glosses, 894
  Romanian. Label and source "angl. Wiktionary, trad."; total
  unchanged: 176,941 senses, 0 without a source.
- **Batch 29 of translation, Czech (version 1.5.49)**:
  continuation: the next 500 Czech glosses
  (`tools/translated_cs.json`, 2,000 cumulative entries). 500
  senses translated in this batch; remain 183 Czech glosses, 894
  Romanian. Label and source "angl. Wiktionary, trad."; total
  unchanged: 176,941 senses, 0 without a source.
- **Batch 30 of translation, Czech (version 1.5.50)**: closing: the
  next 183 Czech glosses (`tools/translated_cs.json`, 2,183
  cumulative entries). 183 senses translated in this batch; CZECH
  EXHAUSTED. Remain 894 Romanian glosses (last language). Label
  and source "angl. Wiktionary, trad."; total unchanged: 176,941
  senses, 0 without a source.
- **Batch 31 of translation, Romanian (version 1.5.51)**: opening
  of Romanian: the next 500 Romanian glosses
  (`tools/translated_ro.json`, 500 cumulative entries). 500 senses
  translated in this batch; remain 394 Romanian glosses (last
  language). Label and source "angl. Wiktionary, trad."; total
  unchanged: 176,941 senses, 0 without a source.
- **Batch 32 of translation, Romanian (version 1.5.52)**: closing:
  the next 394 Romanian glosses (`tools/translated_ro.json`, 894
  cumulative entries). 394 senses translated in this batch;
  ROMANIAN EXHAUSTED. ALL THE LANGUAGES ARE EXHAUSTED. Label and
  source "angl. Wiktionary, trad."; total unchanged: 176,941
  senses, 0 without a source.
- **Batch 33 of cleaning, residual OCR and templates (version
  1.5.53)**: 68 glosses retouched (OCR residue: Sanders 1876,
  Petrocchi 1887, Slownik warszawski 1900, ligatures of the engl.
  Wiktionary glossary) and 593 Italian glosses normalised (broken
  wiki templates "{Term|...}}" converted to textual labels; cf.
  tools/clean_ocr2.py). No residue detected anymore; total
  unchanged: 176,941 senses, 0 without a source.
- **Lot 108, the OCR tool of the Dictionarul Academiei speaks to
  the per-language databases (tool alone)**: lot 107 having deleted
  workshop.db, tools/ocr_da.py reads the verbs in
  assets/db/conjugation_ro.db (every language has its database) and
  "apply" engraves in the same database: table definitions (pos,
  rank, verb, tag, text, source_id) AND the payload string defs
  read by the app (format verb/\x01 label/\x04 text, following
  senses in \x03, entries separated by \x02, cf.
  conjugation_fr.db), vsrc completed if needed; idempotent (a
  second --ecrire adds nothing), dry run without --ecrire. The
  other phases are unchanged: index (match 5,848 / 6,640 verbs,
  1,962 DA verbal entries, 1,723 unique pages), ocr in parallel
  (one thread per Tesseract through OMP_THREAD_LIMIT, ThreadPool
  THREADS_OCR default = cores capped at 12 for 16 GB, slices
  "ocr 0 k/n" for several simultaneous scripts), extract (1-3
  senses per verb, typos kept -> tools/da_verbes.json;
  localisation by score, fuzzy fallback for the heads disfigured
  by the OCR, cross-references "v. batatori" and numbered gloss
  series accepted, failure causes in da_echecs.json), retry (re-OCR
  of only the pages of the failures after replacing the ron model
  by tessdata_best, then extract). FINAL RESULT: 1,850 / 1,962
  verbs extracted (94%, of which 228 through the PSM 4 fallback;
  progress: 617 -> 1,593 -> 1,714 -> 1,835 -> 1,850), 112
  structural failures (articles absent from the CLRE index pages
  or unreadable OCR), engraved by "apply --ecrire" in
  conjugation_ro.db as historical source "Dictionarul Academiei
  (1913-1949)" (id 22, declared in assets/db/sources.json, row of
  the Information table of the app, historical pool of the random
  draw ro; the renaming of the first engravings is done by
  tools/da_rename.py). Sandbox validation: index on the true
  database, apply tested on a copy (aboli 1 sense, aborda 2 senses,
  source added after ro. Wiktionary in defs and in definitions),
  identical replay.
