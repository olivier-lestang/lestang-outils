> [!WARNING]
> **Deprecated repository.** This project has moved to [lestang-outils-v2](https://github.com/olivier-lestang/lestang-outils-v2). This repository is no longer maintained.

# Lestang PDF Editor

Cross-platform PDF editor and conversion tools (Windows, macOS, Linux).
Born from the Vibetab web project.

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

**Conversion tools**: image conversion, web search, settings,
machine information, licences.

## Build and run

```bash
flutter pub get
flutter run -d windows    # or -d macos / -d linux
flutter build windows --release      # Windows, etc.
```

On Windows, the secure password module (flutter_secure_storage)
needs the ATL component of Visual Studio: Visual Studio
Installer, Modify, Individual components, check C++ ATL for latest
v143 build tools (x86 & x64), then flutter clean and the build
starts again. Without this component the compilation stops on
atlstr.h not found.

The embedded OCR needs `onnxruntime.dll`: it lives at the root of
the repository for the tests, next to the exe for app runs; the
OCR_ORT_LIB environment variable forces its full path.

The tests:

```bash
flutter test
```

On desktop, the native dialog box is used (`file_selector`).

## Architecture

- `lib/main.dart`: the entry point of the two windows (tools and
  editor, two processes on the desktop); `main_app.dart`,
  `main_side_panel.dart` and `main_status_bar.dart` are its shared-library
  parts for the root widget, the tools panel and the status bar.
- `lib/core/`: the foundations, SQLite databases copied from the
  assets on first use (database.dart), union of the preferences
  between the two windows (prefs_union.dart: the file on disk
  stays the only truth), glossary and l10n (l10n.dart +
  l10n_gen/), memory and workers, atomic writes (backup.dart),
  window and single instance.
- `lib/features/tools/`: image conversion, web search, settings,
  machine information, licences.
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

## Documentation

- [`docs/PDF-EDITOR.md`](docs/PDF-EDITOR.md): the PDF editor, its
  architecture and its guarantees.
- [`docs/LOTS-CHANGELOG.md`](docs/LOTS-CHANGELOG.md): the journal
  of lots.
- [`docs/PERFORMANCE.md`](docs/PERFORMANCE.md): how the app keeps
  its memory and its frames light.
- [`CHARTE-GRAPHIQUE.md`](CHARTE-GRAPHIQUE.md): the typographic
  scale and the interface colours (in French).

## Licences

Les versions jusqu’au tag mit-final inclus sont sous leur licence d’origine. Les versions suivantes sont sous la licence « Lestang Outils License ».

Application code is covered by `LICENSE` for versions distributed under
the Lestang Outils License.
