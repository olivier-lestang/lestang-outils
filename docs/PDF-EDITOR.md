# The PDF editor (v2)

The editor is a full piece of software inside the app: its frameless
window assembles a title bar, a ribbon, a strip of document tabs, a
side rail of panels, a page viewer and a status bar. It lives in
`lib/pdf_editor/` and leans on `lib/pdf_format/` (the writing of
the annotations) and `lib/render_worker/` (the pdfium rendering).

## Opening, locks and read-only

- The opening is honest: a locked, forbidden, vanished, unreachable
  or broken file tells its reason in a dialog; only a genuinely
  protected file asks for its password (3 tries). The recent files
  clean themselves up: a vanished file can be forgotten from the
  list.
- The session lock (`io/file_lock.dart`): from the opening, the
  editor holds a deny-write lock on the file (CreateFileW without
  write sharing on Windows, flock on POSIX). Other software can
  READ the file, never write to it nor delete it. The lock leaves at
  the closing of the tab, at a crash (the kernel closes the
  handles) and follows the file through the renamings of the
  atomic save.
- Read-only: if the lock fails (file already open elsewhere,
  read-only attribute, busy network share), the "Read-only" badge
  answers in the status bar and a periodic probe (10 s on a local
  disk, 60 s on a network path) hands it back through the
  "Editing available" badge, which reloads the fresh file from the
  disk.

## The rendering

pdfium lives in sandboxed processes (`lib/render_worker/`): the
protocol, the pool of shards (2 to 3 depending on the load), the
honest respawn policy (a trapped page kills a shard that is born
again, never the app) and the budgeted LRU tile cache (64 to
256 MB depending on the RAM of the machine). Only the visible tiles
ask for a render; the zoom follows the trackpad, pinching
continuously during the gesture.

## The marks and the pages

- ISO 32000-1 annotation (`model/pdf_mark_annots.dart`,
  `lib/pdf_format/pdf_annots.dart`): text (FreeText), rectangles,
  ellipses, lines, highlight (/QuadPoints), ink, polygons, stamps
  and redaction, written with their appearance stream /AP: every
  reader lists them, selects them, moves them and edits them,
  author and dates included. Unified undo/redo.
- The Format tab of the ribbon is contextual (nothing, object,
  selected text) and its buttons act: bold and italic of the text,
  alignment (/Q), line spacing (/DS), border and fill colour
  through a house palette of 12 swatches (no ColorPicker),
  rotation of the objects by 90 degrees, default settings of the
  marks. The opacity of the objects cycles in steps (100/75/50/25
  %).
- Page operations: rotation, deletion, duplication, insertion
  (blank page or a whole PDF) and extraction, through pure plans
  tested without an engine; the marks follow their pages in the
  remap. The mark sessions travel with the save (rotation and
  runs of the text included).

## The comment threads

- The threads live INSIDE the file, the way Acrobat, Foxit and
  PDF-XChange write them: the root message rides the annotation of
  its object ( /Contents, /T, /M, /CreationDate, /NM ), every reply
  is its own /Text annotation whose /IRT points at the object of
  the message it answers, with /RT /R ( ISO 32000-1, 12.5.6.2 ).
  The tree nests at every level and every reader of the trade shows
  it; /Popup stays out, no reader needs it.
- The review states are the standard pair /StateModel /Review and
  /State ( None, Accepted, Rejected, Cancelled, Completed, ISO
  32000-1, 12.5.6.5 ); the lock of a message rides bit 8 of /F
  ( Locked, table 165 ).
- The words of a text box keep their own /Contents ( a box IS its
  comment ), the comment of the box rides the private /LThread of
  the save: /Root carries its words, /Marked its marking. The other
  editors ignore the private key, the round trip of the app reads
  both.
- The opening reads the threads a file already carries: the
  markups that hold words ( or the private root ) are the roots,
  the annotations whose /IRT answers a seat of the page are the
  replies, a sticky note of a third party opens its own thread ( it
  owns no object of the page, its pin seats it ).
- A reply never becomes an object of the stage, and the comments
  count in the unsaved state of the tab the way the marks do.

## The save

- Always "save as": the app never writes over the file it reads;
  the write is atomic (a sibling temporary file then a rename, no
  sibling survives a failure).
- The save rewrites the document: stamping of the information, then
  compression; the second /ID is regenerated at every write, the
  first one is kept.
- A protected file answers an honest refusal rather than a silent
  failure; the session drafts are picked up again at the reopening.

## The embedded OCR

PP-OCRv6 small runs on the device (onnxruntime, no network, no
key): the base covers 50 languages, the installed packs extend the
list (21 codes, Cyrillic and Devanagari scripts), the dialog
presents every pack in the display language. Every session is
pinned to one inference thread; the number of workers answers the
machine (half the cores, cap 8, RAM rule at 384 MB per worker,
1 GB reserved) and a live-memory veto holds the spawns when the
machine is pressed. The rendering of the pages feeds the OCR as it
goes (streaming, never in one block).

The `onnxruntime.dll` library lives at the root of the repository
for the tests and next to the exe for the app runs; the
OCR_ORT_LIB environment variable forces its full path.

## Exports and printing

Compressed PDF, PDF/A, JPEG series at the chosen DPI, annotated
copy and printing with page selection; on Android, the destinations
go through the system share sheet.

## Layer attributes

The layers panel can rename a layer, hide it and lock it. The display
name travels in a private /LLayer dictionary, while visibility and
lock use the standard /F bits of the annotation. The store lands each
attribute change as one undo step, and a locked layer refuses the
other edits. The /Annots array keeps the drawing order; the tests pin
the name/flag round trip and that order.

## The structure

- `screen.dart`: the window and its states; two parts
  carry the load away (`screen_io.dart`: the file
  and save walks; `screen_ocr.dart`: the OCR dialog).
- `ui/`: shell, titlebar, ribbon (one file per button, a pure
  model testable without binding), doctabs, rail, viewer,
  statusbar, dialogs.
- `model/`: marks, store, page plans, undo, actions, state,
  defaults.
- `io/`: file lock, drafts, exports, PDF/A, log.
- `ocr/`: engine, pool, machine, languages, worker.
- `l10n/`: the seventeen ARB files of the editor, merged into
  `lib/core/l10n_gen/` with the glossary of the core.
