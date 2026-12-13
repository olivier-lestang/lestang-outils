# Journal of the lots (261 to 296)

The history of the lots of the PDF editor v2, of the toolbox and of
the finishing passes, as it lived at the end of the README. The
bullet practice stopped at lot 296 (the later releases are no
longer recorded here one by one); the current state of the editor
is described in [`PDF-EDITOR.md`](PDF-EDITOR.md).

- **Lot 296: the shared stretches of the transport lines part into parallel lanes, the doubled stations merge**: the lane split of the lot 293 grouped whole identical polylines, but the base stores every line as ONE polyline, so two lines that share a stretch between two stations ( the m8 and the m9 between Opera and Bonne Nouvelle, the RER A and the line L between Cergy and Houilles, the trunk of every co-exploited tram ) never owned the same whole geometry and kept painting on top of each other; transport_lanes.dart now groups EDGE BY EDGE ( a pair of consecutive vertices, rounded, in canonical order so both directions sign the same ), the edges shared by at least two distinct labels take a rank by label, and laneEdgePath shifts every vertex by the average of its two adjacent edges ( a lane flares smoothly out of a shared stretch at its ends ); a group that carries one label only stays plain, the '&' segments of one line never part from themselves. The stations of the transports also arrived one record per line in the source of the base ( Cenon Gare traveled twice, a few ten-thousandths of a degree apart ): the painter stacked the transfer ring of one record on the plain dot of the other, and the bubble answered one record or the other at random; mergeStationPoints ( lib/core/database.dart ) unions the codes of the records closer than half a thousandth of a degree at load time, the icon and the pills of the bubble read the same codes, like the merged stations of the web site. test/map_traits_test.dart walks the edges and the lanes, test/station_icons_test.dart walks the merge. pubspec 1.7.26+296.
- **Lot 295: the three cards answer the remarks of the review**: the transfer ring of the station icons answers two distinct lines as well as two families (Republique, Chatelet, Hotel de Ville own it now, stationIconKey counts the codes of the info field, the test follows); the lgv layer of the France card borrows the precise OSM gel of the world card (the embedded line sat eight kilometres away from Lorraine TGV), the gates stay the ones of the France table; the Union painter reads the English members-* / others-* keys again (the LOD switch of the lot 293 still tested the French ones, the states stayed empty), the pre-176 base answers too through legacyDbLayerKeysAlt (members-10m/50m/110m -> membres, others-* -> autres) until tools/rebuild_geo_db.ps1 writes the three scales; the outline of the states stays on the card when their buttons sleep (a plain stroke of 2.2 screen pixels, the tint alone answers the switch); the buttons of the Union line up as asked (row one: member states, other states; row two: regions, departments, cities, capitals, eez, rivers, detailed lakes; row three: motorways, national roads, departmental roads; row four: high-speed lines, metro), the two cities buttons melt into one, the road signs button leaves the card with its points; a resize of the window re-anchors the matrix of the InteractiveViewer on the new fit (the zoomed view no longer drifts to a corner when the window goes full screen or shrinks).
- **Lot 294: English code keys everywhere, and the station icons become vector assets**: every code identifier is renamed in English (map ids world / european-union / france, database layer keys such as lgv-stations or city-transports, grp-* buttons, prefs), with legacy aliases at the db border (legacyDbMapKeys / legacyDbLayerKeys in lib/core/database.dart, fallbacks in layer(), points() and tile_store.dart) until the embedded base is rebuilt with the English keys by tools/build_db.py; the raw data fields (FR_*, 'pays', raw.json) stay as they are, they are data. The "exact gate (code)" column F of map-traits.csv is the authority over the zoom text of column E (lgv-stations = 165, E and the note aligned); an inconsistency is fixed in the sheet, column F wins. The station icons of the transport layers are now the 18 vector SVGs of tools/maps/station-icons/ (English file names), listed as assets in pubspec.yaml and rendered as vectors by lib/features/maps/station_icons.dart (own reader: circle / rect / path with M L H V C Z, one translate+scale group), so the antialiasing is native at every zoom (every paint carries isAntiAlias, and a vector picture stays crisp at any scale); they appear at the same gates as their lines (stations / paris-stations / city-transports at barKm <= 15, lgv-stations at barKm <= 165) and cable + funicular walk under the "others" button (a code starting with 'f' is a funicular, the rest cable). tools/maps/extract_station_icons.py keeps --import (web gallery to SVGs); its --check now validates the SVG set and runs in CI; the old PNG raster path stays behind --png-out. test/station_icons_test.dart covers the key logic, the reader and the asset loading. pubspec 1.7.26+294. This bullet replaces the "code identifiers stay as they are" sentence of lot 293.

- **Lot 293: one spreadsheet rules every stroke of the three maps**: new
  tools/maps/map-traits.csv (edited in Excel, an .xlsx is accepted as
  input) plus tools/maps/gen_traits.py (stdlib only), which validates the
  table and regenerates the canonical CSV and lib/features/maps/map_traits.g.dart
  (const kTraitRules, one row per layer: gate in barKm, width, dash
  pattern, colours, stacking level z, object type). The spreadsheet and
  the generator are in ENGLISH: the CSV headers are the contract (map,
  layer (db key), subject, stroke kind, zoom level, exact gate (code),
  dash pattern, width (screen px), light/dark theme color, light/dark
  fill, stacking level, stacking (above what), legend button, notes,
  object type), while the code identifiers stay as they are (map ids,
  database layer keys, grp-… buttons, style.* fields, euPalette,
  barKm <= N); an old French-header file is rejected with "unexpected
  header". The Dart fields follow: TraitRule.subject / .objectType /
  .strokeKind, and the pseudo-layers are renamed (decor) grid, (decor)
  timezones, (decor) disputed, (decor) outline, (off-base)
  guernsey-jersey. franceSettings, unionSettings and worldSettings now
  build their layers from the table (layersFromRules, in stacking
  order), the painter reads its zoom gates from it too (traitRuleOf),
  the world decor (graticule, time zones, disputed borders, outline)
  takes its width and dash pattern from it, and the country fills are
  forced very light (veryLight, luminance >= 0.55) in every map and
  both themes. The public transport lines that share exactly the same
  segment no longer overlap, like the web site: they split into
  parallel lanes (new lib/features/maps/transport_lanes.dart,
  laneOffsets + lanePath, the shift is applied at draw time because
  the lane step follows the zoom). test/map_traits_test.dart covers the
  invariants and the lanes, the CI runs gen_traits.py --check.
  pubspec 1.7.26+293.
- **Lot 292: antialiasing of the glyph in every entry of the icon**:
  the pipeline of lot 282 only antialiased the rounded square, the
  L was a flat 0/255 (staircase edges visible at 24 px in the task
  bar at 100 %). New tools/icon_pipeline.py (stdlib only,
  English): per-pixel coverage of EVERY shape, source-over
  premultiplied compositing, integer box filter, parallel rendering
  by bands of lines (multiprocessing), pixel probes + --check,
  DEBUG logs behind --verbose or ICON_PIPELINE_DEBUG (WARNING by
  default, thus disabled in release). 14 files regenerated (ico,
  cpp/.h, 2 icns.b64, 7 macOS png, 2 Linux svg); at 24 px the L
  carries 52 white/blue transition colours against 0 before.
  pubspec 1.7.26+292.
- **Lot 291: v2 finishing (printing with page selection, password,
  runCommand drained)**: printDocument opens PdfPrintSelectionDialog
  (lot 227, thumbnails through client.renderJpeg) and assembles
  the chosen pages through assemblePagesTask (lot 288) before
  Printing.layoutPdf, the annotated copy prints if the document
  carries marks; openPath tries up to 3 passwords through
  client.open(path, password:) with the pdf-pass-* dialog (existing
  keys), _V2Doc.isProtected feeds the snapshot; runCommand drains
  b_bookmarkPanel (+ _loadOutline), b_commentList,
  b_layoutSingle/Two/Continuous, b_zoomIn/Out. pubspec 1.7.26+291.
- **Lot 290: v2 search, outline, info and recents**: SearchPanel (
  search bar over the scene, query through client.search, tap ->
  goToPage) and OutlinePanel (bookmark panel of the rail,
  client.outline + flattenOutline); the screen wires
  toggleSearch/toggleOutline/showDocInfo (docInfoRaw + signatures
)/showDiagnostics/showHistory (Fichier backstage); snapshot
  gains searchOpen/outlineOpen/dpi/quality/recentPaths; openPath
  records the file in the recents (kRecentPrefKey,
  recentAdd/Decode/Encode); shell: viewer becomes a Widget (Stack
  with the search bar), outlineRows/onOutlineGo optional.
  test/pdf_v2_panels_test.dart. pubspec 1.7.26+290.
- **Lot 289: v2 exports (compressed PDF, PDF/A, JPEG series)**:
  new lib/pdf_editor_v2/export/export_tasks.dart (qualityTask,
  compressTask through the pdf package, pdfaTask through
  buildPdfaArchive; pure compute tasks); the screen wires
  optimize/exportCompressed/exportPdfa/exportJpeg/setDpi/setQuality:
  JPEG rendering of every page through the worker at the chosen DPI
  (annotated copy when there are marks), assembly in an isolate,
  saveBytes; exportJpeg writes the series in the chosen folder
  (jpegName/firstFreeNumber of pdf_pages_model); new l10n key
  pdf-pages-compressé in the 9 ARB + the glossary;
  test/pdf_v2_export_test.dart. pubspec 1.7.26+289.
- **Lot 288: v2 page operations (thumbnail selection, rotation,
  deletion, duplication, blank page or PDF insertion, extraction)**:
  new lib/pdf_editor_v2/pages/ (pages_store.dart, the pure plans
  tested without an engine; pages_assemble.dart, the pdfrx assembly
  in an isolate through compute); the interface gains
  togglePageSelect, the screen applies a plan by rebuilding the
  document in a temporary file reopened by the worker, the marks
  follow their pages (remapPages of MarksStore);
  b_rotateL/b_rotateR/b_deletePage/b_duplicatePage/b_extractPage
  wired in runCommand; test/pdf_v2_pages_test.dart.
  pubspec 1.7.26+288.
- **Lot 287: v2 annotations native ISO 32000-1, selectable and
  dated**: shared modules lib/pdf_editor/pdf_annot_meta.dart (
  author /T, dates /CreationDate and /M in the PDF format
  D:AAAAMMJJHHmmSS+HH'mm' with UTC offset, /NM in uuid v4) and
  pdf_mark_annots.dart (PdfMarkModel -> /Annots: FreeText, Square,
  Circle, Line with /LE, Highlight /QuadPoints, Ink, Polygon, Stamp,
  Redact), written by the stamper with their appearance streams
  /AP: every reader lists, selects, moves and edits them, author
  and dates included. On the v2 side: lib/pdf_editor_v2/marks/ (
  pure MarksStore, drawing overlay, undo/redo, eraser, text editing
  by double tap), the ribbon picks the tool, the Modified badge
  counts the marks, save and exportAnnotated write the annotated
  copy. Author: pdf-annot-author preference, else the machine
  account. pubspec 1.7.26+287.
- **Lot 285: the v2 editor becomes a whole piece of software of its
  own, the whole mockup in one go**: new standalone screen
  lib/pdf_editor_v2/pdf_editor_v2_screen.dart (the "PDF editor"
  tile and the editor window open it) which assembles the complete
  shell of the mockup in
  lib/pdf_editor_v2/shell/pdf_editor_shell.dart: titlebar + ribbon
  + strip of document tabs (doctabs/) + work space (side rail
  with 4 panels Thumbnails/Bookmarks/Comments/Redaction in rail/ +
  page viewer in viewer/: single page, two pages, continuous
  scroll, zoom 25-400 % driven by the statusbar) + statusbar +
  backstage in overlay. The old screen (pdf_pages.dart,
  pdf_editor.dart, pdf_selection_overlay.dart) is archived in
  temp/lot-285-old-editor/ (no longer compiled); the
  infrastructure stays in lib/pdf_editor/ (render_worker,
  pdf_pages_model, l10n). The screen owns the PdfRenderClient
  worker, the document tabs, the cache of rendered pages, and
  implements PdfEditorActions (opening through file_selector,
  navigation, zoom, layout, rail, window, theme/language; the
  business actions not yet wired go through the runCommand door and
  the debug log). 12 pdf-v2-* keys added in the 9 languages (
  Modified badge, tabs, rail, empty state). test:
  pdf_v2_shell_test (pure shell: empty state, open document, hidden
  rail, backstage). pubspec 1.7.26+285.
- **Lot 286: first business wiring of the v2 editor (File menu)**:
  save, saveAs and share copy the original bytes of the active
  document to the always-asked destination (saveBytes helper of
  core/backup.dart, lot 215; on Android the system share sheet
  answers), a successful save erases the Modified dot of the tab;
  printDocument sends the PDF to printing through
  Printing.layoutPdf; exportOriginal reuses the same leg with the
  tidy suffix; makeDefault asks for confirmation then calls
  registerPdfReader (core/pdf_default.dart, Windows only) and
  announces the result. The compressed/PDF-A/JPEG/annotated exports
  and the mark tools stay on the debug log door (lot 287). The
  logo of the v2 titlebar moves to the red of the mockup (
  assets/icon/app-icon-editor.svg #D21339, the old blue icon of the
  home was still there). The lib/pdf_editor_view/ package moves
  entirely into lib/pdf_editor_v2/: state, actions, logs and
  entry_button at the root of the v2 package, the backstage entries
  (new, open, save, save_as, print, share, optimize, settings)
  merged into backstage/ next to button_file.dart, barrel renamed
  pdf_editor_v2.dart, 27 files of imports rewritten, no reference
  to the old path left. pubspec 1.7.26+286.
- **Lot 284: the whole editor window follows the mockup (titlebar,
  statusbar, backstage)**: the editor window receives the title bar
  of the mockup (logo, quick access open/undo/redo/save/print, name
  of the document with Modified badge, search, FR/EN/中文 language
  segment, theme toggle, window buttons on desktop where the window
  is now frameless and moves by hand), the status bar (active
  tool, size and protection badge, page navigation, layout modes,
  zoom 25-400 %, fit width/page) and the backstage rebuilt in red
  rail with the Generate/Information/Licence/Account sections. New
  folders lib/pdf_editor_v2/titlebar/ and lib/pdf_editor_v2/
  statusbar/ (one file per cluster), the backstage keeps one
  folder per entry. The buttons still without a business function go
  through the single runCommand door and are logged in
  design-debug.log (debug runs only); the wired commands: hand,
  delete the page, bookmark panel, guides, rulers, focus mode, fit
  width/page, themes. 61 glossary keys added in the 9 languages.
  tests: pdf_chrome_test (titlebar + statusbar), backstage and
  ribbon updated. pubspec 1.7.26+284.
- **Lot 283: the HTML mockup of the PDF editor becomes the ribbon of
  the app**: the editor view is replaced by the conversion of the
  mockup (underlined tabs, labelled groups, compaction by width,
  split buttons), structured in lib/pdf_editor_v2/ribbon/: one
  folder per tab, one assembler per tab, ONE FILE PER BUTTON (76
  buttons). The model is pure (ribbon_model.dart, testable
  without binding), the dispatch goes through a single runCommand
  door for the commands not yet wired (logged in design-debug.log,
  debug runs only), 86 glossary keys added in the 9 languages with
  tested parity. tests: pdf_ribbon_model_test (pure model) and
  pdf_ribbon_test (widget) rewritten. pubspec 1.7.26+283.
- **Lot 282: flat drawing replaces the gradients, the two roles take
  back their colours**: Olivier joins two SVG (the rounded square
  rx 230 and the white swoosh of lot 212, flat colours: #D21339 for
  the editor, #4FB3F5 for the toolbox, the old half of the blue
  gradient), the house pipeline of lot 212 answers again (stdlib
  only: nonzero scanline, 2048 and 1536 masters oversampled 2x2,
  pixel probes and round trips) and regenerates EVERYTHING that
  descends from the sources: app_icon.ico of the exe (7 entries,
  dib 16-48 + png 64-256), the embedded bytes of
  editor_icon_data.cpp (the red ico, 25,477 bytes, app_identity
  rewrites the roaming file when its size differs, no native code
  changes), the two .icns.b64 (same six entries ic11..ic10, the
  launcher tests run the tags), the 7 png of the macOS appiconset,
  the 2 hicolor svg of Linux and the 2 svg assets cleaned of the C2PA
  of the sources. The colours of the app follow on their own: the
  side panel reads the asset, the window and the task bar read the
  exe and the red ico of lot 281 keeps its editor line. tests:
  those of lot 262 (icns) pass without change, no glossary key
  moves. pubspec 1.7.26+282.
- **Lot 281: the right-click of the task bar finally arms its menu,
  the COM door of lot 262 answers**: lot 262 had laid the pure model
  and the channel, the shell stayed mute (Olivier's capture only
  showed the default menu, the native door did not exist). The
  runner now answers: windows/runner/taskbar_jump.cpp (+ its
  header, lot 281) registers the lestang/taskbar channel on the
  engine of the window, the install method reads the sections of
  the model (label + entries), CoCreateInstance lays
  ICustomDestinationList, the AppUserModel ID of the process (that
  of its role, laid by app_identity at lot 214) names the group,
  every section becomes a named category in the order of the payload
  (the recents first, the pin stays free on every line): the FILE
  entry goes through SHCreateItemFromParsingName (the file
  association opens the PDF, the single-instance hand over of lot
  178 carries it to the living window), the COMMAND entry is an
  IShellLinkW on the exe with its argument line, PKEY_Title dresses
  the displayed name, an empty section stays out, the editor line
  carries the red icon (editor_icon.ico of the roaming data) when
  it exists, CommitList signs. On the DART side: the parsing of
  --card <id> that lot 262 was waiting for: kCardArg moved into
  launch_modes.dart (a single source, the menu imports it),
  toolboxCardOf reads the card from the args, the toolbox opened
  from a click of the menu walks it (cardRequest, a ValueNotifier
  that the shell listens to), the second instance passes the card
  through the single-instance channel of the toolbox (
  cardHandOverPayload / cardOfHandOverPayload, the file protocol of
  lot 178 carries the --card <id> line), the editor ignores the
  card requests (its entries launch it alone). The recents refresh
  on the fly: _persistRecents calls the menu again as soon as the
  preference writes (opening of a PDF or cross of the list),
  without waiting for a restart. The CMake compiles the source,
  flutter_window.cpp registers it, the windowless workers never
  install it. The lot touches neither the ARB nor the glossary: the
  tache-recent, tache-outil and tache-pdf keys of lot 262 dress the
  sections. tests: launch_modes_test walks toolboxCardOf and the
  hand-over protocol. pubspec 1.7.26+281.
- **Lot 265: the gust line animates its size, the weather renders
  its cities again**: lot 260 kept the chamber of the line under the
  threshold with Visibility(maintainSize) but the contract of the
  sdk wants the animation with the size (the assert of the
  Visibility class of indexed_stack.dart, Cannot maintain size if
  animations are not maintained), the weather screen crashed from
  the first render since the merge of 260 in debug build (the
  screen showed the broken IndexedStack instead of the cities), the
  maintainAnimation: true flag honours the contract, the text of
  the line never animates anything and the flag costs nothing, the
  chamber of the line and the constant height of the blocks of 260
  stay. pubspec 1.7.26+265.
- **Lot 266: the migration of the prefs repairs itself, the
  shortcuts of the two identities merge**: the old file carries its
  keys with the prefix of the plugin (flutter.raccourcis) but the
  store of the current identity speaks without it (the cache of the
  plugin removes the prefix at loading, getKeys() answers bare
  names), the first migration compared a prefixed world to a bare
  world: it believed everything missing and laid the legacy keys
  through the plugin under their prefixed name, the plugin added its
  prefix again (flutter.flutter.raccourcis in the file), the
  doubled key came back to the cache as an invisible ghost, the
  grid only read the bare key and the lists never merged. The
  repair walks three times: the comparison removes the prefix (
  legacyKeysToMove answers bare keys), a list that the store
  already owns MERGES with its legacy sister (mergedStringList,
  the order of the owner first, the exact twins walk only once, the
  old and the new shortcuts become ONE list), and the sweep
  carries the ghosts away (a key of the cache that still carries
  the prefix names a doubled key of the file, remove makes it leave
). stripPrefsPrefix, phantomPrefixedKeys and mergedStringList are
  pure, test/prefs_migration_test.dart walks them (5 tests, the 2
  of 264 dressed in bare keys). pubspec 1.7.26+266.
- **Lot 267: the union of the prefs file, the toolbox and the editor
  stop erasing each other**: since lot 213 the two windows of the
  app are two processes and the windows store of shared_preferences
  keeps one snapshot per process, every write rewrites the WHOLE
  file from this snapshot: a key laid by one process died at the
  next flush of the other (a shortcut laid by the toolbox at the
  death of the flush of the editor), lib/core/prefs_union.dart lays
  UnionDiskStore, the file store that RELOADS the file from the
  disk before EVERY write and carries the keys that the other
  process laid (the file becomes the only truth, the snapshots
  never meet), clear keeps the contract of the interface (only the
  flutter. keys leave), the parameterised walks (
  getAllWithParameters, clearWithParameters) fall on the same
  union, applyUnionChange and applyUnionClear are pure and walked
  by test/prefs_union_test.dart (4 tests), installUnionPrefsStore
  is laid in main() after ensureInitialized and BEFORE the first
  read of the prefs (the migration of 264 then walks on the true
  file), Windows only, the other platforms keep their native
  store. pubspec 1.7.26+267.
- **Lot 268: the memory cap of the job dresses for debug, the
  network worker stops dying in silence**: lot 259 armed the job
  object that lot 191 left bare (SetInformationJobObject failed
  with code 87 from the origin, the job carried neither the kill at
  closing nor the cap), KILL_ON_JOB_CLOSE and the cap of lot
  206bis apply for the first time since then, but the cap (an
  eighth of the RAM, floor 256 MB, ceiling 1024 MB) dressed a
  RELEASE worker: the debug worker IS the complete exe (the jit
  vm and the engine inside), its commit crosses the ceiling a few
  seconds after its boot, the job kills it in silence, the gateway
  calls it back, it dies again (net worker: worker died, the
  favicons and the weather read the death between the waves, the
  design-debug journal of 6/12 shows three sessions of this cycle
), MakeJob now dresses the debug (floor 1024, ceiling 2048,
  under #ifndef NDEBUG) and keeps the lean walls of release (
  256-1024), the cap counts the COMMIT of the job and not its
  working set, the death showed in the Task Manager: the commit of
  the worker climbed to the ceiling then the process vanished.
  pubspec 1.7.26+268.
- **Lot 261: the shortcuts door says its message instead of the mute
  repair**: typing an address let normalizeUrl stick its https:// IN
  FRONT of a refused scheme (an ftp:// of the web lived as
  https://ftp://..., a dead and inert link), the input now refuses
  the recording when the address carries a scheme the web does not
  read: the pure helper nonWebSchemeOf of lib/core/url_policy.dart
  names the scheme (ftp://, file://, smb:// by their //, mailto:,
  tel:, javascript:, data: without them, a C:\ reader the same fate,
  the case saves nothing), the add and edit box of
  lib/features/tools/shortcuts.dart shows the liens-web key under
  the field (the nine languages, ARB and mirror of the
  arb_to_l10n.py generator), the Save button greys out and the
  write Enter waits, an old shortcut bent by the former repair
  tells its story from the opening of its edit box. The everyday
  addresses keep their silent repair (a host with its port and its
  path is not a scheme, localhost:8080 passes), a DOWNLOAD https
  link stays a legitimate shortcut (the browser of the system
  handles the file, the app never touches it), the schemeAllowed
  guard of lot 189 stays in place at opening (this lot speaks to
  the TYPING, not to the execution), net_policy_test extended to
  the helper (the scheme named, the repair kept).
  pubspec 1.7.26+261.