# Lestang Outils

Cross-platform application (Windows, macOS, Linux, iOS, Android)
born from the Vibetab web project, in two identities.

**The tools**: conjugations in nine languages (fr, en, es, de, it,
pt, pl, cs, ro; the forms are computed on the device by engines
ported from the web or written for the app), vocabulary of Chinese
HSK from the 2021 standard (10,969 words, pinyin, radicals, French
and English translations, device voice, stroke order), geographical
maps (France, European Union, World, with day/night and overseas
framings), multi-source weather (open-meteo, Meteo-France, wttr,
met.no, IPMA, JMA, NWS, BOM, HKO), configurable web search
(47 engines), QR generator (link, text, phone, e-mail, SMS,
WhatsApp, address; JPEG, PNG, SVG export), PDF compressor, password
generator (100% local), web shortcuts, settings (language, theme,
card order, backup).

**The PDF editor**: a full piece of software of its own, with a
ribbon, document tabs and a side rail of panels. Opening several
documents with honest refusals and a password prompt where it
applies, a deny-write session lock held from the opening (other
software can read the file, never write to it), a read-only badge
and probe, ISO 32000-1 annotation (text, rectangles, ellipses,
lines, highlight, ink, polygons, stamps, redaction) with
undo/redo, page operations, exports (compressed PDF, PDF/A, JPEG
series), printing with page selection, search, bookmarks and
on-device OCR without key or network. The details:
[`docs/PDF-EDITOR.md`](docs/PDF-EDITOR.md).

The data lives in per-domain embedded SQLite databases, under
`assets/db/`: `conjugation_xx.db` (one per conjugation language),
`geo.db` (maps and countries) and `hsk.db` (Chinese), each copied
to the application folder on first use. The interface speaks
seventeen languages (fr, en, es, pt, it, de, el, zh-Hans, zh-Hant,
ja, pl, cs, nl, da, nb, sv, fi), generated from the ARB files of
`lib/core/l10n/` and `lib/pdf_editor/l10n/` into
`lib/core/l10n_gen/`.

## Build and run

```bash
flutter pub get
flutter run -d windows    # or -d macos / -d linux / -d ios / -d android
flutter build apk --release          # Android
flutter build windows --release      # Windows, etc.
```

On Windows, the secure password module (flutter_secure_storage,
lot 152) needs the ATL component of Visual Studio: Visual Studio
Installer, Modify, Individual components, check C++ ATL for latest
v143 build tools (x86 & x64), then flutter clean and the build
starts again. Without this component the compilation stops on
atlstr.h not found.

The embedded OCR needs `onnxruntime.dll`: it lives at the root of
the repository for the tests, next to the exe for app runs; the
OCR_ORT_LIB environment variable forces its full path.

The tests (111 files, 757 tests at the time of this README
reorganisation: conjugation engines, data, ribbon, marks, OCR,
locks, preferences, icons):

```bash
flutter test
```

On Android, "save as" dialog boxes do not exist: the compressed
PDF and the preferences export go through the system share sheet
(Save to Downloads, Drive, e-mail… via `share_plus`). On desktop,
the native dialog box is used (`file_selector`).

## Architecture

- `lib/main.dart`: the entry point of the two windows (tools and
  editor, two processes on the desktop).
- `lib/core/`: the foundations, SQLite databases copied from the
  assets on first use (database.dart), union of the preferences
  between the two windows (prefs_union.dart: the file on disk
  stays the only truth), glossary and l10n (l10n.dart +
  l10n_gen/), memory and workers, atomic writes (backup.dart),
  window and single instance.
- `lib/features/conjugation/`: the screen and the conjugation
  engines (faithful Dart ports of the web engines for
  fr/en/es/de/it/pt, `Pl`/`Cs`/`Ro` engines written for the app);
  the database only stores the raw strings, every form is
  computed on the device.
- `lib/features/chinese/`: the HSK (data, stroke drawing,
  pronunciation).
- `lib/features/maps/`: geographical maps in `CustomPaint` (zoom
  and pan), two light/dark palettes faithful to the web.
- `lib/features/tools/`: weather (Open-Meteo, no key), password,
  QR, shortcuts, web search, PDF compressor, settings, machine
  information, licences.
- `lib/features/pdf_default/`, `pdf_docinfo/`, `pdf_reading/`,
  `pdf_signature/`, `taskbar/`, `app_integrity/`, `diagnostics/`:
  default PDF reader on Windows, document information, reading
  (links, history), signature verification (X509, CMS), taskbar
  menu, app integrity, diagnostics.
- `lib/pdf_editor/`: the full editor (see
  [`docs/PDF-EDITOR.md`](docs/PDF-EDITOR.md)): the screen and its
  two parts, `ui/` (shell, titlebar, ribbon, tabs, rail, viewer,
  status bar), `model/`, `io/`, `ocr/`, `l10n/`.
- `lib/pdf_format/`: ISO 32000-1 annotation writing, embedded
  fonts and their licences, the stamping of marks.
- `lib/render_worker/`: pdfium in a sandboxed process: protocol,
  pool of shards, respawn policy, budgeted LRU tile cache.
- `lib/shared/`: the shared widgets (cards, panels, bars).

## Database content

The data lives in eleven per-domain databases under `assets/db/`:
`conjugation_xx.db` (one per language, `payload` table read by the
application + normalised workshop tables for that language),
`geo.db` (tables `features`, `places`, `countries`) and `hsk.db`
(`hsk_words`, `hsk_french`, `hsk_strokes`).

- Conjugation: en 19,070, it 12,429, pl 9,064, ro 6,970, fr 8,535,
  es 8,957, pt 6,084, de 4,220, cs 4,143 verbs; no duplicate; every
  verb has a definition (the per-language detail, the sources and
  the licences: [`docs/CONJUGATION.md`](docs/CONJUGATION.md)).
- France: 160 departments, 2,461 motorways, 2,884 national roads,
  50,984 departmental roads, 54 rivers, high-speed lines, 178
  transit cities, 103 Parisian sections.
- European Union: 322 member outlines, EEZ, 17 European routes,
  high-speed lines, capitals and cities.
- World: 3,992 borders (1:10M precision), major cities.

## Documentation

- [`docs/DATA.md`](docs/DATA.md): rebuilding the databases, the
  conjugation SQL workshop; the journey of every source to every
  table: [`tools/data_flow.md`](tools/data_flow.md).
- [`docs/CONJUGATION.md`](docs/CONJUGATION.md): the per-language
  process, the public-domain dictionaries, the translation batches
  of the glosses, the data licences.
- [`docs/PDF-EDITOR.md`](docs/PDF-EDITOR.md): the PDF editor, its
  architecture and its guarantees.
- [`docs/LOTS-CHANGELOG.md`](docs/LOTS-CHANGELOG.md): the journal
  of lots 261 to 292.
- [`docs/PERFORMANCE.md`](docs/PERFORMANCE.md): how the app keeps
  its memory and its frames light.
- [`CHARTE-GRAPHIQUE.md`](CHARTE-GRAPHIQUE.md): the typographic
  scale and the interface colours (in French).

## Licences

Les versions jusqu’au tag mit-final inclus sont sous leur licence d’origine. Les versions suivantes sont sous la licence « Lestang Outils License ».

Application code and conjugation engines (Dart ports of the web
project engines for fr/en/es/de/it/pt, `Pl`/`Cs` engines written
for the app) are covered by `LICENSE` for versions distributed under
the Lestang Outils License. The conjugation data mixes the
Wiktionary (CC BY-SA), public-domain dictionaries (Academie,
Littre, Webster, RAE, Sanders, Petrocchi, Figueiredo, Slownik
warszawski, Dictionarul Academiei) and house work: the
per-language detail lives in
[`docs/CONJUGATION.md`](docs/CONJUGATION.md).

The French translation of this README lives in
[`README_fr.md`](README_fr.md).
