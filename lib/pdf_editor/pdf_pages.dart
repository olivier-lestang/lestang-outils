/* PDF page organiser: the document opens through pdfium ( package
   pdfrx ), the pages show as a grid of live thumbnails, the tiles
   reorder by drag and drop ( package reorderable_grid ), a tap
   selects, the small buttons of every tile pivot or delete the
   page. The block spans the whole tool zone ( the full layout of
   the glass card, lot 162 ), the thumbnails grow with Ctrl + wheel
   or a pinch of two fingers, a double click opens one page over
   the whole block, the Escape key or the button of the corner comes
   back to the grid. The PDF export answers twice: the original
   pages keep their vectors, the compressed run rasterises them (
   the DPI and the JPEG quality of the run ). The full page turns
   into an editor ( lot 172 ): the bar of tools writes texts and
   shapes over the page ( the rectangles, the ellipses, the lines,
   the highlights, the freehand ), the marks move and delete at the
   finger, the annotated export bakes them into a true PDF, visible
   in every reader. The lot 173 gives the texts their languages:
   the fonts of the assets of the app embed in the export ( the
   Chinese, the Arabic, the Hebrew, the Devanagari, the Bengali,
   the Thai, the Burmese, the Korean, the Japanese ), the pure
   Latin keeps its Helvetica of always. The lot 174 adds the
   arrows, the shortcuts of the keyboard ( the digits pick
   their tool, Ctrl + Z undoes, Delete removes, Ctrl + C and
   Ctrl + V carry the marks across the pages ) and the
   insertions of pages ( a blank page, the pages of another
   PDF ). The lot 176 answers the menu of the improvements:
   the redaction paints its opaque black box and the export
   rasterises its page ( the text under it dies for good ),
   Ctrl + Y restores what Ctrl + Z removed. The lot 177 reads
    the menu again: the hand keeps its signature in the
    preferences and drops it again on any page, the lines and
    the arrows snap to their 45 degrees and to the frames of
    their neighbours, the lens of glass aims the exact word
    under the finger. The lot 178 opens the door of the
    system: the double click of the explorer hands its file
    to the app, the second run leaves it to the first one,
    the association writes its keys of the registry of the
    user.
    All under an MIT or
   related Apache license.
   Lot 198: the editor lives in its own directory, lib/pdf_editor/
   ( a Dart package only exposes lib/, the sources cannot sit at
   the root of the project ). Lot 199: the render worker lives in
   its render_worker/ subfolder, the shared confinement module is
   core/os_sandbox ( it also serves the network worker ).
   SPDX-License-Identifier: MIT. */
import 'dart:async' show Completer, Timer, unawaited;
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui show Image, PixelFormat, decodeImageFromPixels;
import 'package:flutter/rendering.dart'
    show RenderBox, RenderRepaintBoundary;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:flutter/gestures.dart'
    show PointerScrollEvent, PointerSignalEvent;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, HardwareKeyboard, LogicalKeyboardKey,
        rootBundle;
import 'package:pdfrx/pdfrx.dart';
import 'package:pdf/pdf.dart' as pdfx;
import 'package:pdf/widgets.dart' as pw;
import 'package:reorderable_grid/reorderable_grid.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/legacy.dart' show windowManager;

import 'package:lestang_outils/core/backup.dart';
import 'package:lestang_outils/views/glass_card.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/pdf_default.dart';
import 'package:lestang_outils/core/pdf_names.dart' show pdfFileBaseName;
import 'package:lestang_outils/core/pdf_session.dart';
import 'package:lestang_outils/core/security_log.dart'
    show securityLog, securityLogPath;
import 'package:lestang_outils/core/window_spawn/window_spawn.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/pdf_fonts.dart';
import 'package:lestang_outils/pdf_editor/pdf_marks.dart';
import 'package:lestang_outils/pdf_editor/pdf_pages_model.dart';
import 'package:lestang_outils/pdf_editor/pdf_pdfa.dart';
import 'package:lestang_outils/pdf_editor/pdf_print.dart';
import 'package:lestang_outils/pdf_editor/render_worker/pdf_render_client.dart'
    show PdfRenderClient, renderDebugLog;
import 'package:lestang_outils/pdf_editor/render_worker/pdf_worker_protocol.dart'
    show PdfRawTile, WorkerDoc;
import 'package:lestang_outils/pdf_editor/render_worker/respawn_policy.dart';
import 'package:lestang_outils/pdf_editor/pdf_stamper.dart';
import 'package:lestang_outils/pdf_editor/pdf_selection_overlay.dart';
import 'package:lestang_outils/pdf_editor_view/pdf_editor_view.dart';
import 'package:lestang_outils/pdf_editor/pdf_annots.dart';
import 'package:lestang_outils/pdf_editor/pdf_annot_builder.dart';
import 'package:lestang_outils/features/pdf_signature/pdf_signature.dart';
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart';
import 'package:lestang_outils/features/taskbar/taskbar_install.dart';
import 'package:lestang_outils/core/os_sandbox/os_sandbox.dart'
    show logSecurityEvent, machineRamMb;
import 'package:lestang_outils/features/pdf_docinfo/pdf_docinfo.dart';
import 'package:lestang_outils/features/diagnostics/diagnostics.dart';
import 'package:image/image.dart' as img;
import 'package:printing/printing.dart' show Printing;
import 'package:url_launcher/url_launcher.dart' show launchUrl;

/* the floor and the ceiling of the thumbnail zoom: the wheel and
   the pinch clamp the tile extent inside, a page stays readable
   and the giant tiles never push the grid out of the window */
const double kThumbMin = 110.0, kThumbMax = 420.0;

/* the palette of the marks: the colours of the site, the yellow
   washes the highlights, the ink writes over everything */
const List<int> kMarkColors = [
  0xffdc2626,
  0xffea580c,
  0xff16a34a,
  0xff2563eb,
  0xff9333ea,
  0xfffacc15,
  0xff171717,
];

/* the lens of the precision ( lot 177 ): the bubble reads the
   page under the finger at the triple, the capture keeps the
   double of the layout pixels */
const double kLensMag = 3.0, kLensRatio = 2.0, kLensSize = 150.0;

/* One tab of the organiser ( lot 180 ): a file opened with the
   picker or handed over by the system, the documents of the run
   ( the opened file first, the insertions behind ), the pages,
   the marks and the editor settings live in the tab, the strip
   of the screen walks from one tab to the next without mixing
   them. */
class PdfTab {
  PdfTab(this.path, this.base);

  /// The path of the opened file, the key of the tab: a second
  /// hand over of the same file wakes its tab, no twin opens.
  final String path;

  /// The name without the extension, the label of the tab.
  String base;

  final List<PdfDocument> docs = [];

  /// The path of every document of the run, parallel to [docs]
  /// ( lot 182 ): the navigation never opens the engine in the
  /// parent, the sandbox worker renders the pages, the engine
  /// documents materialise only at the export.
  final List<String> docPaths = [];

  /// The dot of the tab ( lot 184 ): true from the first unsaved
  /// change until a successful annotated export.
  bool dirty = false;
  List<PdfPageModel> pages = [];
  final List<PdfMarkModel> marks = [];
  final List<PdfMarkModel> redoMarks = [];
  PdfMarkModel? draft;
  PdfMarkModel? selected;
  PdfMarkTool tool = PdfMarkTool.select;
  int markColor = kMarkColors.first;
  double markFont = 14;
  bool warnedRedact = false;
  int nextUid = 1000000;
}

class PdfPagesScreen extends StatefulWidget {
  final Translator translator;

  /* lot 256: the shell hands the backstage a road to the toolbox
     ( a second window on the desktop, the home page of the app on
     Android ), null keeps the settings dialog honest */
  final void Function()? onOpenToolbox;

  /* lot 284: the title bar steers the shell: the language segment
     and the theme button call back up, the root persists the
     choice and rebuilds the whole app in it */
  final void Function(String lang)? onLanguageChanged;
  final void Function(String mode)? onThemeModeChanged;
  const PdfPagesScreen(this.translator,
      {super.key,
      this.onOpenToolbox,
      this.onLanguageChanged,
      this.onThemeModeChanged});

  @override
  State<PdfPagesScreen> createState() => _PdfPagesScreenState();
}

class _PdfPagesScreenState extends State<PdfPagesScreen>
    implements PdfEditorActions {
  /* The tabs of the organiser ( lot 180 ): one tab per opened
     file, the strip shows even a single tab like the web
     browsers do, the editor state of a file lives in its tab,
     the bar of the tools answers the active one */
  final List<PdfTab> _tabs = [];
  int _tab = 0;
  /* lot 197: the drag out of a tab spawns its own editor window, the
     strip and the chips carry keys to measure them in global
     coordinates, the flag remembers the tab whose drag started */
  final _stripKey = GlobalKey();
  final Map<String, GlobalKey> _chipKeys = {};
  int? _draggingTab;
  PdfTab? get _cur =>
      _tabs.isEmpty ? null : _tabs[_tab.clamp(0, _tabs.length - 1)];

  /* the delegates of the editor state: every read and write
     walks to the active tab */
  static final List<PdfDocument> _noDocs = [];
  static final List<PdfPageModel> _noPages = [];
  static final List<PdfMarkModel> _noMarks = [];
  static final List<String> _noPaths = [];
  List<PdfDocument> get _docs => _cur?.docs ?? _noDocs;
  List<String> get _docPaths => _cur?.docPaths ?? _noPaths;
  List<PdfPageModel> get _pages => _cur?.pages ?? _noPages;
  String get _base => _cur?.base ?? '';
  List<PdfMarkModel> get _marks => _cur?.marks ?? _noMarks;
  List<PdfMarkModel> get _redoMarks => _cur?.redoMarks ?? _noMarks;
  PdfMarkTool get _tool => _cur?.tool ?? PdfMarkTool.select;
  set _tool(PdfMarkTool v) {
    final c = _cur;
    if (c != null) c.tool = v;
  }
  int get _markColor => _cur?.markColor ?? kMarkColors.first;
  set _markColor(int v) {
    final c = _cur;
    if (c != null) c.markColor = v;
  }
  double get _markFont => _cur?.markFont ?? 14;
  set _markFont(double v) {
    final c = _cur;
    if (c != null) c.markFont = v;
  }
  PdfMarkModel? get _draft => _cur?.draft;
  set _draft(PdfMarkModel? v) {
    final c = _cur;
    if (c != null) c.draft = v;
  }
  PdfMarkModel? get _selected => _cur?.selected;
  set _selected(PdfMarkModel? v) {
    final c = _cur;
    if (c != null) c.selected = v;
  }
  bool get _warnedRedact => _cur?.warnedRedact ?? false;
  set _warnedRedact(bool v) {
    final c = _cur;
    if (c != null) c.warnedRedact = v;
  }
  int get _nextUid => _cur?.nextUid ?? 1000000;
  set _nextUid(int v) {
    final c = _cur;
    if (c != null) c.nextUid = v;
  }

  int _dpi = 150;
  int _quality = 90;
  bool _busy = false;

  /* lot 256: the ribbon tab the user picked, the backstage flag
     that covers the stage while the File menu sits on top */
  PdfRibbonTab _ribbonTab = PdfRibbonTab.home;
  bool _fileOpen = false;
  String _result = '';

  /* the rate of progress of the export, 0 to 1: null keeps the bar on
     the indeterminate rail */
  double? _progress;

  /* the width the grid aims at for one tile: the wheel of the mouse
     with the Ctrl key and the pinch of two fingers move it */
  double _extent = 200;

  /* the index of the page shown over the whole block, null keeps
     the grid of the thumbnails on stage */
  int? _zoomed;

  /* the controller of the page view of the zoom: it lives once per
     zoom, a controller built again at every rebuild would cut the
     swipes of the user in the middle of their fling */
  PageController? _pageController;

  /* the editor ( lot 172 ): the draft grows under the finger of a
     draw, the selection waits for the next tap, both live in the
     active tab now */
  Offset? _drawStart;

  /* the clipboard of the lot 174: Ctrl + C keeps the selected
     mark, Ctrl + V drops its copy on the page on stage */
  PdfMarkModel? _markClip;

  /* the signature of the lot 177: the drawn hand lives in the
     preferences of the user, normalised in a box of two to one,
     the button drops it again on any page and the user redraws
     their hand whenever it changes */
  List<double>? _signature;
  bool _signatureLoaded = false;

  /* the lens of the lot 177: the boundary of the page on stage
     gives its shot while a run draws or a mark moves, the bubble
     aims the exact word under the finger. Lot 206vingthuitier:
     ONE boundary per page ( keyed by uid ): the implicit
     scrolling of the zoom keeps the neighbour alive, two live
     pages never share a GlobalKey again ( the run read the
     assertion of the _InactiveElements on the first sharp
     setState, the red screen killed the page ) */
  final Map<int, GlobalKey> _lensBoundaries = {};
  ui.Image? _lensShot;
  Offset? _lensAt;
  bool _lensBusy = false;

  /* the sandbox worker of the lot 182: the pages render as JPEG in
     the confined child process, the map keys the open documents of
     the worker by their path, the cache keeps the rendered tiles by
     their exact size key. One worker serves every open file: the
     documents live side by side in it, a crashed worker respawns on
     the next open */
  PdfRenderClient? _client;
  bool _clientFailed = false;
  final Map<String, WorkerDoc> _workerDocs = {};
  final Map<String, Uint8List> _jpegCache = {};

  /* lot 225: the passwords of the encrypted documents, keyed by
     their path. The map lives in memory alone: no log, no disk,
     no diagnostics panel ever reads it, the tab dies with the
     editor and the answer dies with it. The worker re-opens of a
     respawn walk it, the user never types the same password
     twice for one file. */
  final Map<String, String> _docPasswords = {};

  /* lot 238: the text selection of the zoom ( the selectable text,
     the copy ): the controller lives with the screen, the overlay
     of the page on stage reads it */
  final PdfSelectionController _sel = PdfSelectionController();

  /* lot 239: the native annotations of the session ( the highlight
     of the selection, the notes ): they join the export through
     stampAnnots and the panel lists them beside the ones the
     file already carries */
  final List<PdfAnnot> _annots = [];

  /* lot 206bis: the pixel budget of one tile and the floor of the
     cache walk with the ram of the machine: a small machine ( 8 GB
     and under ) renders its zoom at 4 Mpx and keeps 24 tiles, a
     big one earns 8 Mpx and 48, the defaults fit the small side */
  int _tilePixels = 4 * 1024 * 1024;
  int _cacheFloor = 24;

  /* the reading and navigation of the lot 186: the view mode of the
     page area, the rail of thumbnails, the search bar, the outline
     panel, the links, the recently opened files, the detailed
     history and the dashed stroke of the new shapes. The lot 205
     removes the night mode: the pages and the thumbnails of the PDF
     never invert their pixels */
  /* lot 206vingtcinqier: the open lands on the FIRST page of the
     run, the pages scroll one under the other and the vertical
     band of the thumbnails sits at the left of the block; the grid
     of the thumbnails in the middle of the window waits for the
     button of the multi pages ( the run read an open that asked
     its N thumbnails to the worker before the first page could
     show ) */
  PdfViewMode _viewMode = PdfViewMode.continuous;
  bool _railOpen = true;

  /* lot 284: the view toggles of the ribbon commands, the stage
     wears them ( guide lines, rulers, focus mode ) */
  bool _guideLines = false;
  bool _rulers = false;
  bool _focusMode = false;

  /// The brightness the last build drew, the theme toggle of the
  /// title bar reads it to pick the next mode.
  bool _dark = false;
  bool _searchOpen = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<SearchHit> _searchHits = const [];
  int _hitIndex = -1;
  List<OutlineNode> _outline = const [];
  bool _outlineLoaded = false;
  bool _outlineOpen = false;
  final Map<String, List<PageLink>> _linksCache = {};
  List<String> _recent = const [];
  final HistoryLog _history = HistoryLog();
  bool _dashed = false;

  /* the trust panel of the lot 187 ( the paths already warned ), the
     url policy of the lot 189 ( the allowed domains ), the watch of
     the sandbox worker of the lot 191 ( respawns with a backoff )
     and the search over every tab of the lot 190 ( the tab of a hit
     rides next to it ) */
  final Set<String> _warnedPaths = {};
  /* lot 206vingtseptier: the card of the informations answers one
     click at a time, the run stacked the same dialog over itself */
  bool _docInfoOpen = false;
  List<String> _urlAllow = const [];
  /* lot 218: the respawn policy owns the clock of the sandbox
     worker, every incident walks its sliding window ( the old
     counter watched the failed spawns alone and reset on the
     first success, a worker that flapped respawned at once
     forever ) */
  final RespawnPolicy _respawns = RespawnPolicy();
  bool _lastMissingFonts = false;
  List<int> _searchTab = const [];

  /* the zoom of the lot 205: one transformation controller per page
     of the zoom view ( keyed by the uid of the page, a deletion
     never shifts the keys ), the tile of the visible area keeps the
     pixels sharp, the hand of the select tool glides the page */
  final Map<int, TransformationController> _zoomCtrls = {};
  /* lot 206vingtseptier: the sharp layer of a page of the zoom is
     the WHOLE page ( the crop road of the lots 206octier to
     206vingtcinqier covered the visible area alone: every pan asked
     its new tile and the stale one stretched into its new frame,
     the page read its a-coup ). The map keeps the width in pixels
     of the sharp copy of every page, the debounce of its matrix
     writes it when the scale settles */
  final Map<int, double> _zoomSharps = {};
  /* the geometry of every page on stage ( the viewport of the zoom
     area, the frame of the page, the page in display points ): the
     debounce of the matrix reads it to compute the sharp width of
     the page */
  final Map<int, _ZoomGeom> _zoomGeom = {};

  /* lot 206quatorzecier: the tile road tells its fallback once per
     page, the build walks many times a second and the log stays
     readable */
  final Set<String> _tileRoadLogged = {};
  final Map<int, Timer> _zoomBoostTimers = {};
  bool _pageGrab = false;

  /* lot 206sextier: the diagnostics of the wheel of the zoom view:
     the pill counts the wheel events of the session, a count at
     zero with a dead wheel tells that the events never reach the
     handler ( the hit test or the delivery ), a count that climbs
     with a scale at one tells that the matrix never moves */
  int _wheelSeen = 0;

  /* lot 206undecier: the diagnostics of the crop of the zoom view,
     the same road as the wheel of the lot 206sextier: the pill of
     the zoom counts the crops the debounce computes, the sharp
     tiles that land and the answers that fail, with the size in K
     of the last tile. Crops at zero point at the geometry or the
     matrix, tiles that never land with no failure point at the
     encode of the debug VM ( the tile walks in behind a wait ),
     failures that climb point at the worker or the render */
  int _cropSeen = 0;
  int _cropGot = 0;
  int _cropErr = 0;
  int _cropKb = 0;

  /* the session file of the lot 184: a short delay after every
     change, a heartbeat every 15 seconds while a tab is dirty, the
     JSON survives a crash and comes back at the next start */
  Timer? _autosaveTimer;
  Timer? _sessionTimer;

  bool get _drawing =>
      _tool != PdfMarkTool.select &&
      _tool != PdfMarkTool.text &&
      _tool != PdfMarkTool.pipette &&
      _tool != PdfMarkTool.stamp;


  @override
  void initState() {
    super.initState();
    /* the system may hand its file before the card builds (
       lot 178 ): the double click of the explorer walks here,
       the path opens at once */
    pdfHandOver.addListener(_takeHandOver);
    pdfPagesSaveRequest.addListener(_onSaveRequest);
    _takeHandOver();
    _sessionTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (_tabs.any((t) => t.dirty)) _writeSession();
    });
    unawaited(_restoreSession());
    unawaited(_loadPrefs());
    /* lot 206bis: the ram of the machine walks the budget of the
       tiles, the call fails quiet on the platforms without the
       channel and the small default stays */
    unawaited(_readMachineBudget());
  }

  /* lot 206bis: the ram of the machine walks the tile budget: 8 Mpx
     above 12 GB, 4 under, the machine of a friend with 8 GB keeps
     its air and still renders sharper than the width of its
     screen */
  Future<void> _readMachineBudget() async {
    final mb = await machineRamMb();
    if (!mounted || mb == null) return;
    final big = mb >= 12 * 1024;
    setState(() {
      _tilePixels = big ? kMaxTilePixels : 4 * 1024 * 1024;
      _cacheFloor = big ? 48 : 24;
    });
  }

  /* a confirmation of the app asked the organiser to save ( lot
     184 ): the annotated export answers through the completer */
  void _onSaveRequest() {
    final c = pdfSaveCompleter;
    if (c == null || c.isCompleted) return;
    _exportAnnotated().then((ok) {
      if (!c.isCompleted) c.complete(ok);
    });
  }

  /* the door of the system files: the path lands in the
     notifier, the organiser takes it, an empty request never
     opens a ghost document */
  void _takeHandOver() {
    final path = pdfHandOver.value;
    if (path == null || path.isEmpty) return;
    pdfHandOver.value = null;
    _openPath(path);
  }


  @override
  void dispose() {
  pdfHandOver.removeListener(_takeHandOver);
    /* the engine document holds native memory, the screen never
       leaks it: an open document dies with its screen */
    _pageController?.dispose();
    _lensShot?.dispose();
    /* lot 205: the transformation controllers of the zoom die with
       the screen */
    for (final c in _zoomCtrls.values) {
      c.dispose();
    }
    _zoomCtrls.clear();
    for (final t in _zoomBoostTimers.values) {
      t.cancel();
    }
    _zoomBoostTimers.clear();
    for (final tab in _tabs) {
      for (final d in tab.docs) {
        d.dispose();
      }
    }
    /* the worker dies with the screen: the confined child never
       outlives its parent */
    final client = _client;
    _client = null;
    if (client != null) unawaited(client.dispose());
    pdfPagesSaveRequest.removeListener(_onSaveRequest);
    _searchController.dispose();
    _autosaveTimer?.cancel();
    _sessionTimer?.cancel();
    /* the last snapshot of the session leaves with the screen */
    unawaited(_writeSession());
    super.dispose();
  }

  bool get _anySelected => _pages.any((p) => p.selected);

  PdfPageRotation _rotationOf(PdfPageModel m) =>
      PdfPageRotation.values[(m.rotation ~/ 90) % 4];

  void _setExtent(double v) {
    final clamped = v.clamp(kThumbMin, kThumbMax).toDouble();
    if (clamped != _extent) setState(() => _extent = clamped);
  }

  void _zoomTo(int index) {
    if (index < 0 || index >= _pages.length) return;
    _pageController?.dispose();
    setState(() {
      _zoomed = index;
      _pageController = PageController(initialPage: index);
      _wheelSeen = 0;
      /* lot 206undecier: the counters of the crop walk back to
         zero with the wheel, every page of the zoom starts its own
         read */
      _cropSeen = 0;
      _cropGot = 0;
      _cropErr = 0;
      _cropKb = 0;
    });
  }

  void _closeZoom() {
    if (_zoomed == null) return;
    final old = _pageController;
    setState(() {
      _zoomed = null;
      _pageController = null;
    });
    /* the page view still reads its controller while the frame
       tears it down, the disposal waits for the end of the frame */
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    /* lot 205: the controllers of the pages leave with the view, the
       next zoom starts every page at the scale of one */
    for (final t in _zoomBoostTimers.values) {
      t.cancel();
    }
    _zoomBoostTimers.clear();
    _zoomSharps.clear();
    /* lot 206vingthuitier: the boundaries of the lens leave with
       the pages of the zoom view */
    _lensBoundaries.clear();
    _zoomGeom.clear();
    /* lot 206undecier: the counters of the crop leave with the
       zoom view, the next session starts its own read */
    _cropSeen = 0;
    _cropGot = 0;
    _cropErr = 0;
    _cropKb = 0;
    final ctrls = List.of(_zoomCtrls.values);
    _zoomCtrls.clear();
    if (ctrls.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final c in ctrls) {
          c.dispose();
        }
      });
    }
  }

  /* lot 205: the controller of one page of the zoom view, the
     listener walks the matrix and re-renders the tile. Lot
     206vingtseptier: the tile is the WHOLE page ( the crop of the
     visible area died with the a-coup of the pans ), its sharp
     width is computed when the matrix settles ( the debounce of
     350 ms of the lot 205 ), the pans of the hand ask nothing */
  TransformationController _newZoomCtrl(int uid) {
    final c = TransformationController();
    c.addListener(() {
      _zoomBoostTimers[uid]?.cancel();
      _zoomBoostTimers[uid] = Timer(const Duration(milliseconds: 350), () {
        _zoomBoostTimers.remove(uid);
        if (!mounted || _zoomed == null) return;
        /* lot 206nonier: the crop walks back to null when the zoom
           sits under 1.05 again, the map never keeps a null value:
           the key leaves instead, the item builder reads an absent
           key like an empty crop */
        setState(() {
          final sharp = _zoomSharpOf(uid);
          if (sharp == null) {
            _zoomSharps.remove(uid);
          } else {
            _zoomSharps[uid] = sharp;
            /* lot 206undecier: the debounce asks a sharp tile, the
               pill of the zoom counts the demand */
            _cropSeen++;
            /* lot 206trezecier: the sharp width lands in the debug
               log */
            renderDebugLog('sharp computed uid=$uid px=${sharp.toStringAsFixed(1)}');
          }
        });
      });
    });
    return c;
  }

  /* lot 206vingtseptier: the width in pixels of the sharp whole-page
     tile of the page [uid]: the frame of the page times the scale of
     its matrix times the device pixel ratio ( one texture pixel per
     dot of the panel ). A null answer keeps the base tile alone (
     the zoom under 1.05 sits on the tile of the width of its box ),
     and the pans of the hand never ask anything: the whole page sits
     already sharp */
  double? _zoomSharpOf(int uid) {
    final g = _zoomGeom[uid];
    final c = _zoomCtrls[uid];
    if (g == null || c == null) return null;
    if (g.boxW <= 0 || g.dispW <= 0) return null;
    final s = c.value.getMaxScaleOnAxis();
    if (s <= 1.05) return null;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return g.boxW * s * dpr;
  }

  /* the cursor of the zoom view ( lot 205 ): the select tool glides
     the page with a hand, a mark under the selection moves it */
  MouseCursor _zoomCursor() {
    if (_tool != PdfMarkTool.select) return MouseCursor.defer;
    if (_selected != null) return SystemMouseCursors.move;
    return _pageGrab
        ? SystemMouseCursors.grabbing
        : SystemMouseCursors.grab;
  }

  /* the arrow keys walk the pages of the zoom view ( lot 205 ):
     this Flutter line dropped PageController.animateScrollToPage,
     the arrows jump straight to their page */
  void _walkZoomPage(int delta) {
    final c = _pageController;
    final i = _zoomed;
    if (c == null || i == null) return;
    final to = i + delta;
    if (to < 0 || to >= _pages.length) return;
    c.jumpToPage(to);
  }

  /* lot 206sextier: the wheel of the mouse writes the matrix of
     the zoom itself. The Listener of the lot 206 sat inside every
     item of the page view and it only heard the wheel when the hit
     test of the item succeeded; it now wraps the whole page view
     with an opaque hit behaviour, the wheel answers anywhere over
     the zoom area, even over the void around the page. Lot
     206vingtquartier: the scale grows around the CENTER of the
     view ( the run read a page that slid toward the bottom right
     at every notch, the anchor at the cursor walked the page away
     from wherever the hand rested ), the page grows symmetric and
     nothing slides. The InteractiveViewer keeps the drag of the
     hand and the clamp of its pan, its own zoom stays off (
     scaleEnabled ). The pill counts the wheel events and shows the
     scale: a count at zero with a dead wheel points at the hit
     test or the delivery of the events, a count that climbs with
     a scale at one points at the matrix of the viewer */
  /* lot 206vingtquartier: the one road of every write of the zoom
     matrix, the wheel, the two steps of the bar and its slider.
     The anchor sits at the CENTER of the view, the page grows and
     shrinks symmetric around the middle of the screen and nothing
     slides ( the run read a page that walked toward the bottom
     right at every notch ). The translation stays clamped so the
     child never leaves its frame, the matrix stays a plain scale
     and translation ( this screen never rotates ) */
  void _zoomWriteScale(double s1, Size area) {
    if (area.width <= 0 || area.height <= 0) return;
    final i = _zoomed;
    if (i == null || i < 0 || i >= _pages.length) return;
    final page = _pages[i];
    final ctrl =
        _zoomCtrls.putIfAbsent(page.uid, () => _newZoomCtrl(page.uid));
    final s0 = ctrl.value.getMaxScaleOnAxis();
    s1 = s1.clamp(1.0, 8.0).toDouble();
    if ((s1 - s0).abs() < 0.001) return;
    final c = Offset(area.width / 2, area.height / 2);
    final o = Offset(ctrl.value[12], ctrl.value[13]);
    /* the anchor: the center keeps its word, the translation
       follows o' = c - ( c - o ) * r */
    final r = s1 / s0;
    var nx = c.dx - (c.dx - o.dx) * r;
    var ny = c.dy - (c.dy - o.dy) * r;
    /* the clamp: the child of the InteractiveViewer fills its
       frame, the page never shows the void behind it, the
       translation walks between ( 1 - scale ) * size and zero,
       the same bounds the pan of the viewer holds */
    nx = nx.clamp((1 - s1) * area.width, 0.0).toDouble();
    ny = ny.clamp((1 - s1) * area.height, 0.0).toDouble();
    /* the clone of the current matrix keeps its shape, the four
       entries walk, the controller hands it back to the viewer */
    final m = ctrl.value.clone();
    m.setEntry(0, 0, s1);
    m.setEntry(1, 1, s1);
    m.setEntry(0, 3, nx);
    m.setEntry(1, 3, ny);
    ctrl.value = m;
  }

  void _onZoomAreaSignal(PointerSignalEvent e, Size area) {
    if (e is! PointerScrollEvent || e.scrollDelta.dy == 0) return;
    final i = _zoomed;
    if (i == null || i < 0 || i >= _pages.length) return;
    final uid = _pages[i].uid;
    final ctrl = _zoomCtrls.putIfAbsent(uid, () => _newZoomCtrl(uid));
    /* one notch of the wheel ( delta 20 ) walks the scale by a
       factor of 1.11, a run of notches rides an exponential, the
       floor of one and the ceiling of eight live in the write */
    _zoomWriteScale(
        ctrl.value.getMaxScaleOnAxis() * math.exp(-e.scrollDelta.dy / 200),
        area);
    /* the diagnostics of the pill: one more wheel event heard */
    setState(() => _wheelSeen++);
  }

  /* lot 206vingtquartier: one step of the two zoom buttons of the
     bar, the scale walks by the factor, the write anchors at the
     center of the view like every zoom of the lot */
  void _zoomStep(double factor) {
    final i = _zoomed;
    if (i == null || i < 0 || i >= _pages.length) return;
    final g = _zoomGeom[_pages[i].uid];
    if (g == null || g.area.width <= 0) return;
    final ctrl = _zoomCtrls[_pages[i].uid];
    _zoomWriteScale(
        (ctrl?.value.getMaxScaleOnAxis() ?? 1.0) * factor, g.area);
    setState(() {});
  }

  /* lot 206vingtquartier: the slider of the bar walks the scale
     of the page on stage, the write anchors at the center of the
     view like every zoom of the lot */
  void _zoomSlider(double v) {
    final i = _zoomed;
    if (i == null || i < 0 || i >= _pages.length) return;
    final g = _zoomGeom[_pages[i].uid];
    if (g == null || g.area.width <= 0) return;
    _zoomWriteScale(v, g.area);
    setState(() {});
  }

  /* lot 206vingtquartier: the bar walks the pages of the zoom
     view, first, previous, next and last, the same straight jump
     the arrows of the lot 205 ride */
  void _goZoomPage(int target) {
    final c = _pageController;
    if (c == null || _zoomed == null || _pages.isEmpty) return;
    if (target < 0 || target >= _pages.length || target == _zoomed) return;
    c.jumpToPage(target);
  }

  /* lot 206vingtquartier: the bar leaves the zoom on the reading
     the run asks, one page under the other or the grid of all of
     them */
  void _zoomToMode(PdfViewMode mode) {
    if (_viewMode == mode) {
      _closeZoom();
      return;
    }
    setState(() => _viewMode = mode);
    _closeZoom();
  }

  /* lot 206sextier: the scale of the page on stage, shown in the
     pill of the zoom view next to the count of the wheel events */
  double _zoomScaleNow() {
    final i = _zoomed;
    if (i == null || i < 0 || i >= _pages.length) return 1.0;
    return _zoomCtrls[_pages[i].uid]?.value.getMaxScaleOnAxis() ?? 1.0;
  }

  /* lot 206vingtquartier: the floating bar of the zoom view, the
     nine asks of the run: first page, previous page, the page on
     stage over all of them, next page, last page, the reading of
     one page under the other or the grid of all of them, the two
     steps of the zoom, its slider and its rate in percent. The
     glass of the pills keeps the style, the two buttons of the
     reading hold their isSelected, the dead buttons ( the first
     page on the first, the last on the last ) go grey */
  Widget _zoomNavBar(Translator t, bool dark) {
    final i = _zoomed ?? 0;
    final total = _pages.length;
    final s = _zoomScaleNow().clamp(1.0, 8.0).toDouble();
    Widget btn(IconData icon, String tip, VoidCallback? onTap,
        {bool selected = false}) {
      return SizedBox(
          width: 40,
          height: 40,
          child: IconButton(
              tooltip: tip,
              padding: EdgeInsets.zero,
              iconSize: 18,
              isSelected: selected,
              onPressed: onTap,
              icon: Icon(icon)));
    }

    return Material(
        color: glassFillStrong(dark),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: glassBorder(dark))),
        child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              btn(Icons.first_page, t('pdf-nav-premiere'),
                  i <= 0 ? null : () => _goZoomPage(0)),
              btn(Icons.chevron_left, t('pdf-nav-precedente'),
                  i <= 0 ? null : () => _goZoomPage(i - 1)),
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text('${i + 1} / $total',
                      style: const TextStyle(
                          fontSize: kFsLabel, color: Colors.grey))),
              btn(Icons.chevron_right, t('pdf-nav-suivante'),
                  i + 1 >= total ? null : () => _goZoomPage(i + 1)),
              btn(Icons.last_page, t('pdf-nav-derniere'),
                  i + 1 >= total ? null : () => _goZoomPage(total - 1)),
              const VerticalDivider(width: 6),
              btn(Icons.filter_1, t('pdf-nav-une-page'),
                  () => _zoomToMode(PdfViewMode.continuous),
                  selected: _viewMode == PdfViewMode.continuous),
              btn(Icons.apps, t('pdf-nav-multi-pages'),
                  () => _zoomToMode(PdfViewMode.grid),
                  selected: _viewMode == PdfViewMode.grid),
              const VerticalDivider(width: 6),
              btn(Icons.remove, t('pdf-nav-zoom-moins'),
                  s <= 1.001 ? null : () => _zoomStep(1 / 1.25)),
              SizedBox(
                  width: 130,
                  height: 28,
                  child: Slider(
                      min: 1.0,
                      max: 8.0,
                      value: s,
                      onChanged: _zoomSlider)),
              btn(Icons.add, t('pdf-nav-zoom-plus'),
                  s >= 7.999 ? null : () => _zoomStep(1.25)),
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Tooltip(
                      message: t('pdf-nav-zoom-taux'),
                      /* lot 206vingtcinqier: the rate opens its own
                         editor, a click walks the value in */
                      child: InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () => _zoomRateDialog(t),
                          child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 2),
                              child: Text('${(s * 100).round()}%',
                                  style: const TextStyle(
                                      fontSize: kFsLabel,
                                      color: Colors.grey)))))),
            ])));
  }

  /* lot 206vingtcinqier: the editor of the zoom rate, the ask of
     the run: a click on the rate of the bar opens a small card,
     the value walks in by the keyboard ( the field takes its
     percent, the enter applies it ) and the predefined rates of
     the readers sit at its side, a tap on one of them applies it
     at once. The write rides the slider of the lot
     206vingtquartier, the same anchor at the center of the view,
     the same clamp between 100 and 800 */
  Future<void> _zoomRateDialog(Translator t) async {
    final ctrl = TextEditingController(
        text: '${(_zoomScaleNow() * 100).round()}');
    await showDialog<void>(
        context: context,
        builder: (dialog) {
          /* lot 206vingtsixier: the pop of the apply rides the
             context of the dialog itself, never the context of
             the page behind it: the page died with its editor on
             the typed rate of the run of the lot 206vingtcinqier,
             the dialog dies alone now */
          void apply(double v) {
            _zoomSlider(v / 100.0);
            Navigator.of(dialog).pop();
          }

          return AlertDialog(
                title: Text(t('pdf-nav-zoom-taux')),
                content: SizedBox(
                    width: 340,
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                              width: 110,
                              child: TextField(
                                  controller: ctrl,
                                  autofocus: true,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                      hintText: t('pdf-nav-zoom-valeur'),
                                      suffixText: '%'),
                                  onSubmitted: (raw) {
                                    final v = double.tryParse(
                                        raw.replaceAll(',', '.'));
                                    if (v != null && v > 0) apply(v);
                                  })),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final rate in const [
                                      50,
                                      75,
                                      100,
                                      125,
                                      150,
                                      200,
                                      300,
                                      400,
                                      600,
                                      800
                                    ])
                                      ActionChip(
                                          label: Text('$rate%'),
                                          onPressed: () =>
                                              apply(rate.toDouble())),
                                  ])),
                        ])));
        });
    ctrl.dispose();
  }

  /* lot 206undecier: the answers of the crop tile walk to the pill:
     a tile that lands counts one and keeps its size in K ( a tile
     out of the cache lands like a render ), an answer that walks
     back empty counts its failure before the retry of the tile.
     The answer of the tile can land inside the build of the parent
     ( a tile out of the cache walks in from didUpdateWidget ), the
     pill never writes its counters inside that build: every count
     waits for the end of the frame */
  void _cropTile(int kb) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _cropGot++;
        _cropKb = kb;
      });
    });
  }

  void _cropTileError() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _cropErr++);
    });
  }

  /* lot 256: the view package ( the ribbon, the backstage ) talks
     to this screen through PdfEditorActions: the adapters below
     route the calls to the methods that already own the workers
     and the files, the snapshot feeds the ribbon and the
     backstage. The save and the share wear one semantics: the
     annotated copy when marks exist, the original bytes
     otherwise, the destination always asked, the share sheet of
     Android sits at the end of the same road. */
  PdfEditorViewState _viewState() => PdfEditorViewState(
        busy: _busy,
        hasDocument: _cur != null,
        documentPath: _cur?.path,
        pageCount: _pages.length,
        selectedCount: _anySelected ? exportPages(_pages).length : 0,
        marksCount: _marks.length,
        recentPaths: _recent,
        canMakeDefault: !kIsWeb && Platform.isWindows,
        searchOpen: _searchOpen,
        outlineOpen: _outlineOpen,
        railOpen: _railOpen,
        viewMode: _viewMode == PdfViewMode.grid
            ? 0
            : _viewMode == PdfViewMode.continuous
                ? 1
                : 2,
        formatVisible: _zoomed != null &&
            (_tool != PdfMarkTool.select || _selected != null),
        dpi: _dpi,
        quality: _quality,
        activeTool: _tool.name,
        docName: _cur == null ? null : pdfFileBaseName(_cur!.path),
        modified: _marks.isNotEmpty,
        zoomPercent: (_zoomScaleNow() * 100).clamp(25.0, 400.0),
        currentPage:
            _pages.isEmpty ? 0 : (_zoomed ?? 0).clamp(0, _pages.length - 1) + 1,
        fileSizeLabel: _fileSizeLabel(),
        isProtected: false,
        interfaceLang: widget.translator.language,
      );

  /// The human-readable size of the open file ( "1,2 Mo" ), empty
  /// on the empty stage or when the read fails.
  String _fileSizeLabel() {
    final path = _cur?.path;
    if (path == null || path.isEmpty) return '';
    try {
      final kb = File(path).lengthSync() / 1024;
      if (kb < 1024) return '${kb.toStringAsFixed(1)} Ko';
      return '${(kb / 1024).toStringAsFixed(1)} Mo';
    } catch (_) {
      return '';
    }
  }

  @override
  Future<void> open() => _open();

  @override
  Future<void> openPath(String path) => _openPath(path);

  @override
  Future<void> save() async {
    if (_marks.isNotEmpty) {
      await _exportAnnotated();
    } else {
      await _exportOriginal();
    }
  }

  @override
  Future<void> saveAs() => save();

  @override
  Future<void> share() => save();

  @override
  Future<void> printDocument() => _print();

  @override
  Future<void> optimize() => _exportCompressed();

  @override
  Future<void> makeDefault() => _makeDefault();

  @override
  Future<void> openToolbox() async {
    widget.onOpenToolbox?.call();
  }

  @override
  Future<void> closeDocument() async {
    _close();
  }

  @override
  void toggleSelectAll() {
    if (_cur == null || _pages.isEmpty) return;
    final on = !_anySelected;
    setState(() {
      for (final p in _pages) {
        p.selected = on;
      }
    });
  }

  @override
  Future<void> insertBlank() => _insertBlank();

  @override
  Future<void> insertPdf() => _insertPdf();

  @override
  void toggleSearch() => _toggleSearch();

  @override
  void toggleOutline() => unawaited(_toggleOutline());

  @override
  void cycleViewMode() => unawaited(_cycleViewMode());

  @override
  void toggleRail() {
    setState(() => _railOpen = !_railOpen);
  }

  @override
  void showHistory() => unawaited(_showHistory());

  @override
  void showDocInfo() => unawaited(_showDocInfo());

  @override
  void showDiagnostics() => unawaited(_showDiagnostics());

  @override
  Future<void> exportOriginal() => _exportOriginal();

  @override
  Future<void> exportAnnotated() => _exportAnnotated();

  @override
  Future<void> exportCompressed() => _exportCompressed();

  @override
  Future<void> exportPdfa() => _exportPdfa();

  @override
  Future<void> exportJpeg() => _exportJpeg();

  @override
  void undoMark() => _undoMark();

  @override
  void redoMark() => _redoMark();

  @override
  void setDpi(int v) {
    if (v == _dpi || _busy) return;
    setState(() => _dpi = v);
  }

  @override
  void setQuality(int v) {
    if (v < 30 || v > 95 || _busy) return;
    setState(() => _quality = v);
  }

  @override
  void runCommand(String command) {
    /* lot 283: the mockup ribbon dispatches its buttons here. The
       commands the editor owns answer their feature, the others
       land in the design log ( debug runs alone ) so a maquette
       button is never a silent dead tap. */
    switch (command) {
      case 'b_cut':
        _copyMark();
        _deleteSelected();
        return;
      case 'b_copy':
        _copyMark();
        return;
      case 'b_paste':
        _pasteMark();
        return;
      case 'b_commentList':
        unawaited(_showAnnots(widget.translator));
        return;
      case 'b_select':
        _pickTool(PdfMarkTool.select);
        return;
      case 'b_textbox':
        _pickTool(PdfMarkTool.text);
        return;
      case 'b_rect':
        _pickTool(PdfMarkTool.rect);
        return;
      case 'b_ellipse':
        _pickTool(PdfMarkTool.ellipse);
        return;
      case 'b_line':
        _pickTool(PdfMarkTool.line);
        return;
      case 'b_arrow':
        _pickTool(PdfMarkTool.arrow);
        return;
      case 'b_highlight':
        _pickTool(PdfMarkTool.highlight);
        return;
      case 'b_pencil':
        _pickTool(PdfMarkTool.freehand);
        return;
      case 'b_markRedact':
        _pickTool(PdfMarkTool.redact);
        return;
      case 'b_layoutSingle':
        setState(() => _viewMode = PdfViewMode.grid);
        return;
      case 'b_layoutTwo':
        setState(() => _viewMode = PdfViewMode.doublePage);
        return;
      case 'b_layoutContinuous':
        setState(() => _viewMode = PdfViewMode.continuous);
        return;
      case 'b_zoomIn':
        _zoomStep(1.25);
        return;
      case 'b_zoomOut':
        _zoomStep(0.8);
        return;
      case 'b_hand':
        /* no dedicated pan tool: the hand is the default select mode */
        _pickTool(PdfMarkTool.select);
        pdfViewLog('hand: pan mode (select tool)');
        return;
      case 'b_deletePage':
        _deleteSelected();
        return;
      case 'b_bookmarkPanel':
        unawaited(_toggleOutline());
        return;
      case 'b_guideLines':
        setState(() => _guideLines = !_guideLines);
        pdfViewLog('guide lines: $_guideLines');
        return;
      case 'b_rulers':
        setState(() => _rulers = !_rulers);
        pdfViewLog('rulers: $_rulers');
        return;
      case 'b_focus':
        setState(() => _focusMode = !_focusMode);
        pdfViewLog('focus mode: $_focusMode');
        return;
      case 'b_fitWidth':
        _fitZoom(widthOnly: true);
        return;
      case 'b_fitPage':
        _fitZoom(widthOnly: false);
        return;
      case 'b_themeLight':
        _applyThemeMode('clair');
        return;
      case 'b_themeDark':
        _applyThemeMode('sombre');
        return;
      case 'b_themeSystem':
        _applyThemeMode('systeme');
        return;
    }
    pdfViewLog('runCommand not wired yet: $command');
  }

  /// Fits the zoomed page to the stage: width only, or the whole
  /// page when [widthOnly] is false.
  void _fitZoom({required bool widthOnly}) {
    final i = _zoomed;
    if (i == null || i < 0 || i >= _pages.length) {
      pdfViewLog('fit: no zoomed page');
      return;
    }
    final g = _zoomGeom[_pages[i].uid];
    if (g == null || g.boxW <= 0 || g.boxH <= 0 || g.area.width <= 0) {
      pdfViewLog('fit: geometry missing');
      return;
    }
    final sx = g.area.width / g.boxW;
    final s =
        widthOnly ? sx : math.min(sx, g.area.height / g.boxH);
    _zoomWriteScale(s, g.area);
    setState(() {});
  }

  /// Persists [mode] ( clair, sombre, systeme ) and hands it to the
  /// root so the whole app rebuilds in it.
  void _applyThemeMode(String mode) {
    pdfViewLog('theme mode: $mode');
    unawaited(SharedPreferences.getInstance()
        .then((p) => p.setString('theme', mode)));
    widget.onThemeModeChanged?.call(mode);
  }

  @override
  void minimizeWindow() {
    if (!_desktopWindow) return;
    unawaited(windowManager.minimize());
  }

  @override
  void maximizeOrRestoreWindow() {
    if (!_desktopWindow) return;
    unawaited(windowManager.isMaximized().then((max) {
      if (max) {
        return windowManager.unmaximize();
      }
      return windowManager.maximize();
    }));
  }

  @override
  void closeWindow() {
    if (!_desktopWindow) return;
    unawaited(windowManager.close());
  }

  /// Starts the window drag from the title bar ( desktop only ).
  void dragWindow() {
    if (!_desktopWindow) return;
    unawaited(windowManager.startDragging());
  }

  /// True on the desktop platforms that draw a steerable window.
  bool get _desktopWindow =>
      !kIsWeb &&
      (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

  @override
  void setZoomPercent(double percent) {
    final p = percent.clamp(25.0, 400.0);
    if (_zoomed == null) {
      pdfViewLog('zoom $p%: no zoomed page');
      return;
    }
    _zoomSlider(p / 100);
  }

  @override
  void zoomDelta(double deltaPercent) {
    setZoomPercent(_zoomScaleNow() * 100 + deltaPercent);
  }

  @override
  void goToPage(int page) {
    if (_pages.isEmpty) return;
    final target = page.clamp(1, _pages.length);
    if (_zoomed != null) {
      _goZoomPage(target - 1);
    } else {
      _zoomTo(target - 1);
    }
    pdfViewLog('goToPage: $target');
  }

  @override
  void stepPage(int delta) {
    goToPage((_zoomed ?? 0) + 1 + delta);
  }

  @override
  void setLayoutMode(int mode) {
    final target = mode == 0
        ? PdfViewMode.grid
        : mode == 1
            ? PdfViewMode.doublePage
            : PdfViewMode.continuous;
    if (_viewMode == target) return;
    setState(() => _viewMode = target);
    pdfViewLog('layout mode: $mode');
  }

  @override
  void fitWidth() => _fitZoom(widthOnly: true);

  @override
  void fitHeight() => _fitZoom(widthOnly: false);

  @override
  void toggleTheme() {
    /* the root owns the theme mode: the button cycles light, dark,
       system from the mode the shell reports */
    final cb = widget.onThemeModeChanged;
    if (cb == null) {
      pdfViewLog('toggleTheme: no shell callback');
      return;
    }
    cb(_dark ? 'clair' : 'sombre');
  }

  @override
  void setInterfaceLang(String lang) {
    pdfViewLog('interface lang: $lang');
    unawaited(SharedPreferences.getInstance()
        .then((p) => p.setString('langue', lang)));
    widget.onLanguageChanged?.call(lang);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    /* lot 206septier: the glass shell of the tool was a panel the
       size of the window ( blur, rounded corners, shadow, accent
       bar ) and it read as a dead block behind the document: the
       build paints the content straight on the tool zone now, the
       20 px margin of the old card stays so the layout keeps its
       breath */
    final dark = Theme.of(context).brightness == Brightness.dark;
    _dark = dark;
    final view = _viewState();
    /* lot 284: the window wears the mockup's frame: the title bar on
       top ( it steers the frameless window on the desktop ), the
       status bar at the bottom, the stage between them */
    return Stack(children: [
      Column(children: [
        PdfTitleBar(
            translator: t,
            dark: _dark,
            state: view,
            actions: this,
            onDragWindow: dragWindow),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
          Text(t('pdf-pages-titre'),
              style: const TextStyle(
                  fontSize: kFsHeading, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(t('pdf-pages-aide'),
              style:
                  const TextStyle(fontSize: kFsBody, color: Colors.grey)),
          const SizedBox(height: 10),
          PdfRibbon(
              translator: t,
              dark: dark,
              state: view,
              actions: this,
              tab: _ribbonTab,
              onSelectTab: (v) => setState(() => _ribbonTab = v),
              onOpenFile: () => setState(() => _fileOpen = true),
              fileOpen: _fileOpen),
          if (_searchOpen && _cur != null) _searchBar(t),
          if (_outlineOpen && _outline.isNotEmpty) _outlinePanel(t),
          if (_tabs.isNotEmpty) _tabStrip(t),
          if (_cur != null) ...[
            const SizedBox(height: 8),
            if (_pages.isNotEmpty)
              Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                      '${_pages.length} ${t('pdf-pages')}${_anySelected ? ', ${exportPages(_pages).length} ${t('pdf-pages-selection')}' : ''}${_marks.isNotEmpty ? ', ${_marks.length} ${t('pdf-pages-annotations')}' : ''}',
                      style: const TextStyle(
                          fontSize: kFsLabel, color: Colors.grey))),
            if (_busy)
              Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: LinearProgressIndicator(value: _progress)),
          ],
          if (_result.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SelectableText(_result,
                    style: const TextStyle(fontSize: kFsBody))),
          if (_pages.isNotEmpty)
            Expanded(
                child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    /* the grid of the thumbnails answers the zoom of
                       the wheel ( Ctrl held ) and of the pinch, the
                       whole page answers the double click */
                    child: _area(t)))
          else
            Expanded(
                child: Center(
                    child: _busy
                        ? const SizedBox.shrink()
                        : _recent.isEmpty
                            ? Text(t('pdf-pages-ouvrir'),
                                style: const TextStyle(
                                    fontSize: kFsBody, color: Colors.grey))
                            : _recentList(t))),
            ]))),
        PdfStatusBar(
            translator: t, dark: _dark, state: view, actions: this),
      ]),
      if (_fileOpen)
        Positioned.fill(
            child: ButtonFile(
                translator: t,
                dark: dark,
                state: view,
                actions: this,
                onClose: () => setState(() => _fileOpen = false))),
    ]);
  }

  /* The strip of the tabs ( lot 180 ): one chip per opened file,
     even a single one like the web browsers show, the cross closes
     the tab, the plus opens a file in a new tab */
  Widget _tabStrip(Translator t) => Padding(
      padding: const EdgeInsets.only(top: 10),
      /* lot 197: the strip carries a key, the drag of a tab reads its
         global rect to tell a release inside from one outside */
      child: SizedBox(
          key: _stripKey,
          height: 38,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (var i = 0; i < _tabs.length; i++) _draggableTab(t, i),
            const SizedBox(width: 4),
            SizedBox(
                height: 38,
                child: IconButton(
                    tooltip: t('pdf-pages-ouvrir'),
                    onPressed: _busy ? null : _open,
                    icon: const Icon(Icons.add))),
          ])));

  Widget _tabChip(Translator t, int i) {
    final tab = _tabs[i];
    final active = i == _tab;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
        padding: const EdgeInsets.only(right: 6),
        child: Material(
            color: active ? scheme.primaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _selectTab(i),
                child: Container(
                    constraints: const BoxConstraints(maxWidth: 190),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.picture_as_pdf,
                          size: 16,
                          color: active
                              ? scheme.onPrimaryContainer
                              : scheme.primary),
                      const SizedBox(width: 6),
                      ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 118),
                          child: Text('${tab.base}.pdf',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: kFsBody,
                                  fontWeight: active ? FontWeight.w600 : null,
                                  color: active
                                      ? scheme.onPrimaryContainer
                                      : scheme.onSurface))),
                      const SizedBox(width: 2),
                      InkWell(
                          onTap: () => _closeTab(i),
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                              padding: const EdgeInsets.all(2),
                              /* the dot of the unsaved changes ( lot
                                 184 ) replaces the cross, like the
                                 editors do */
                              child: tab.dirty
                                  ? Icon(Icons.circle,
                                      size: 10, color: scheme.primary)
                                  : Icon(Icons.close,
                                      size: 15,
                                  color: active
                                      ? scheme.onPrimaryContainer
                                      : Colors.grey))),
                    ])))));
  }

  /* lot 197: a tab chip wrapped in a Draggable, a drag that ends
     outside the strip detaches the tab into its own editor window,
     like a browser tab dragged out of its window */
  Widget _draggableTab(Translator t, int i) {
    final tab = _tabs[i];
    final key = _chipKeys.putIfAbsent(tab.path, () => GlobalKey());
    return Draggable<int>(
        key: key,
        data: i,
        feedback: _tabFeedback(t, i),
        childWhenDragging: Opacity(opacity: 0.3, child: _tabChip(t, i)),
        onDragStarted: () => _draggingTab = i,
        onDragEnd: (details) => _onTabDragEnd(i, details),
        child: _tabChip(t, i));
  }

  /* the chip that follows the pointer while the tab is dragged */
  Widget _tabFeedback(Translator t, int i) {
    final tab = _tabs[i];
    final scheme = Theme.of(context).colorScheme;
    return Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(8),
        color: scheme.primaryContainer,
        child: Container(
            constraints: const BoxConstraints(maxWidth: 190),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.picture_as_pdf,
                  size: 16, color: scheme.onPrimaryContainer),
              const SizedBox(width: 6),
              ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 118),
                  child: Text('${tab.base}.pdf',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 13, color: scheme.onPrimaryContainer))),
            ])));
  }

  /* lot 197: the release of the drag outside the strip ( with its
     margin of forgiveness ) detaches the tab into a new window; a
     drag that never started ( the strip scrolled instead ) stays */
  void _onTabDragEnd(int i, DraggableDetails details) {
    final wasDragging = _draggingTab == i;
    _draggingTab = null;
    if (!wasDragging) return;
    if (i < 0 || i >= _tabs.length) return;
    if (!shouldDetachFromStrip(details.offset, _stripRect())) return;
    unawaited(_detachTabToWindow(i, details.offset));
  }

  /* the global rect of the strip, null before the first layout */
  Rect? _stripRect() {
    final box = _stripKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return null;
    final origin = box.localToGlobal(Offset.zero);
    return origin & box.size;
  }

  /* the global rect of one chip, the strip as a fallback */
  Rect _tabChipRect(int i) {
    final path = _tabs[i].path;
    final box =
        _chipKeys[path]?.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.attached) {
      final origin = box.localToGlobal(Offset.zero);
      return origin & box.size;
    }
    return _stripRect() ?? Rect.zero;
  }

  /* lot 197: while the new window spawns, a ghost chip flies from the
     slot the tab left to the release point, then the entry goes away */
  void _showDetachGhost(Rect from, Offset to, String label) {
    final overlay = Overlay.of(context);
    /* the ghost removes its own entry: the closure reads the
       variable after its late final assignment */
    late final OverlayEntry entry;
    entry = OverlayEntry(
        builder: (context) => TabDetachGhost(
            from: from, to: to, label: label, onDone: () => entry.remove()));
    overlay.insert(entry);
  }

  /* lot 197: detaches the tab into its own editor window: a dirty tab
     asks first ( the save lands on the file the new window opens ),
     the ghost flies, the same exe relaunches detached on the file,
     the tab leaves this window */
  Future<void> _detachTabToWindow(int i, Offset release) async {
    if (i < 0 || i >= _tabs.length) return;
    final tab = _tabs[i];
    if (tab.dirty) {
      final ok = await _confirmCloseTab(tab);
      if (!ok || !mounted || i >= _tabs.length) return;
    }
    _showDetachGhost(_tabChipRect(i), release, '${tab.base}.pdf');
    final spawned =
        await spawnDetachedEditorWindow(Platform.resolvedExecutable, tab.path);
    if (!spawned && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(widget.translator('pdf-pages-detachement-echec'))));
    }
    await _removeTab(i);
  }

  /* the raw pointers of the pinch: a Listener keeps out of the
     gesture arena, the drag of a tile keeps its own recognizer, the
     zoom only answers the day two fingers live on the screen */
  final Map<int, Offset> _pointers = {};
  double? _pinchStart, _pinchExtent;

  double _pinchDistance() {
    final positions = _pointers.values.toList();
    return (positions[0] - positions[1]).distance;
  }

  /* The grid of the thumbnails: the wheel of the mouse with Ctrl
     held grows the tiles, a pinch of two fingers does the same on
     a touch screen, a double click ( or a double tap ) opens one
     page over the whole block */
  Widget _grid(Translator t) {
    final area = ReorderableGridView.extent(
      maxCrossAxisExtent: _extent,
      childAspectRatio: 0.62,
      onReorder: (oldIndex, newIndex) => setState(() {
        reorderPages(_pages, oldIndex, newIndex);
        _touch();
      }),
      children: [
        for (var i = 0; i < _pages.length; i++) _tile(t, i),
      ],
    );
    return Tooltip(
        message: t('pdf-pages-zoom'),
        child: Listener(
            /* the wheel of the mouse zooms the tiles when Ctrl is
               held ( the pointer events carry no modifier, the
               hardware keyboard answers ) */
            onPointerSignal: (signal) {
              if (signal is PointerScrollEvent &&
                  HardwareKeyboard.instance.isControlPressed &&
                  !_busy) {
                _setExtent(_extent - signal.scrollDelta.dy / 4);
              }
            },
            /* the pinch of two fingers grows and shrinks the tiles:
               the distance between the two fingers multiplies the
               extent the pinch starts from */
            onPointerDown: (e) {
              _pointers[e.pointer] = e.localPosition;
              if (_pointers.length == 2) {
                _pinchStart = _pinchDistance();
                _pinchExtent = _extent;
              }
            },
            onPointerMove: (e) {
              if (!_pointers.containsKey(e.pointer)) return;
              _pointers[e.pointer] = e.localPosition;
              if (_pointers.length == 2 &&
                  !_busy &&
                  _pinchStart != null &&
                  _pinchStart! > 1 &&
                  _pinchExtent != null) {
                _setExtent(_pinchExtent! * _pinchDistance() / _pinchStart!);
              }
            },
            onPointerUp: (e) => _pointers.remove(e.pointer),
            onPointerCancel: (e) => _pointers.remove(e.pointer),
            child: area));
  }

  /* One tile of the grid: the live thumbnail of the page ( pdfium
     renders it, the rotation of the model overrides the one of the
     page ), the badge of the original number, a tap selects, a
     double click opens the page over the whole block, the small
     buttons pivot and delete ( 40 px of touch surface each ) */
  Widget _tile(Translator t, int index) {
    final m = _pages[index];
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      key: ValueKey('page-${m.uid}'),
      padding: const EdgeInsets.all(4),
      child: Material(
        color: m.selected
            ? Theme.of(context).colorScheme.primary.withValues(alpha: .25)
            : glassFill(dark),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(
                color: m.selected
                    ? Theme.of(context).colorScheme.primary
                    : glassBorder(dark),
                width: m.selected ? 2 : 1)),
        child: InkWell(
          onTap: _busy
              ? null
              : () => setState(() => m.selected = !m.selected),
          onDoubleTap: _busy ? null : () => _zoomTo(index),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Expanded(
                child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: LayoutBuilder(
                        builder: (context, box) =>
                            _pageView(m, box.maxWidth)))),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 2, 2),
              child: Row(children: [
                Text('${m.number}',
                    style: const TextStyle(
                        fontSize: kFsLabel, color: Colors.grey)),
                const Spacer(),
                SizedBox(
                    width: 40,
                    height: 40,
                    child: IconButton(
                        tooltip: t('pdf-pages-pivoter'),
                        padding: EdgeInsets.zero,
                        iconSize: 18,
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                  m.rotation = (m.rotation + 90) % 360;
                                  _touch();
                                }),
                        icon: const Icon(Icons.rotate_90_degrees_cw))),
                SizedBox(
                    width: 40,
                    height: 40,
                    child: IconButton(
                        tooltip: t('supprimer'),
                        padding: EdgeInsets.zero,
                        iconSize: 18,
                        onPressed: _busy
                            ? null
                            : () {
                                final gone = _pages[index];
                                setState(() {
                                  _pages.removeAt(index);
                                  _marks
                                      .removeWhere((k) => k.page == gone.uid);
                                  if (_pages.isEmpty) _closeZoom();
                                  _touch();
                                });
                              },
                        icon: const Icon(Icons.delete_outline))),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  /* The page opened over the whole block: the swipe of a finger or
     a trackpad walks the pages, the pinch and the wheel of the
     mouse pan and zoom inside the page, the Escape key and the
     button of the corner come back to the grid. The editor draws
     its marks over the page ( lot 172 ): the bar of tools at the
     top left, the layer of ink over the page answers the gestures
     of the tool on stage */
  Widget _zoomView(Translator t) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): _closeZoom,
          /* the lot 174 walks the bar from the keyboard: the
             digits pick their tool, Ctrl + Z undoes, Delete
             removes the selected mark, Ctrl + C and Ctrl + V
             copy and paste it across the pages */
          const SingleActivator(LogicalKeyboardKey.digit1): () =>
              _pickTool(PdfMarkTool.select),
          const SingleActivator(LogicalKeyboardKey.digit2): () =>
              _pickTool(PdfMarkTool.text),
          const SingleActivator(LogicalKeyboardKey.digit3): () =>
              _pickTool(PdfMarkTool.rect),
          const SingleActivator(LogicalKeyboardKey.digit4): () =>
              _pickTool(PdfMarkTool.ellipse),
          const SingleActivator(LogicalKeyboardKey.digit5): () =>
              _pickTool(PdfMarkTool.line),
          const SingleActivator(LogicalKeyboardKey.digit6): () =>
              _pickTool(PdfMarkTool.arrow),
          const SingleActivator(LogicalKeyboardKey.digit7): () =>
              _pickTool(PdfMarkTool.highlight),
          const SingleActivator(LogicalKeyboardKey.digit8): () =>
              _pickTool(PdfMarkTool.freehand),
          const SingleActivator(LogicalKeyboardKey.digit9): () =>
              _pickTool(PdfMarkTool.redact),
          const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
              _undoMark,
          const SingleActivator(LogicalKeyboardKey.keyY, control: true):
              _redoMark,
          const SingleActivator(LogicalKeyboardKey.delete): _deleteSelected,
          const SingleActivator(LogicalKeyboardKey.keyC, control: true):
              _copyMark,
          const SingleActivator(LogicalKeyboardKey.keyV, control: true):
              _pasteMark,
          /* the lot 186: the search opens from the keyboard and
             the print walks the pages of the run */
          const SingleActivator(LogicalKeyboardKey.keyF, control: true):
              _toggleSearch,
          const SingleActivator(LogicalKeyboardKey.keyP, control: true):
              _print,
          /* lot 205: the arrows walk the pages of the zoom */
          const SingleActivator(LogicalKeyboardKey.arrowLeft):
              () => _walkZoomPage(-1),
          const SingleActivator(LogicalKeyboardKey.arrowRight):
              () => _walkZoomPage(1),
        },
        child: Focus(
            autofocus: true,
            child: Stack(children: [
              /* lot 206sextier: the listener of the wheel sits at
                 the level of the whole zoom area instead of inside
                 the items: the opaque behaviour hears the wheel
                 even over the void around the page, the hit test of
                 the item never gates the zoom again, and the handler
                 walks the matrix of the page on stage */
              Positioned.fill(
                  child: LayoutBuilder(
                      builder: (context, box) => Listener(
                          behavior: HitTestBehavior.opaque,
                          onPointerSignal: (e) =>
                              _onZoomAreaSignal(e, box.biggest),
                          child: PageView.builder(
                /* lot 206vingtseptier: the neighbours of the page on
                   stage sit built and sharp, the swipe lands on a
                   page already loaded ( the whole page before and
                   after render like the one on stage ) */
                allowImplicitScrolling: true,
                itemCount: _pages.length,
                controller: _pageController!,
                onPageChanged: (i) => setState(() {
                  _zoomed = i;
                  _selected = null;
                  _lensShot?.dispose();
                  _lensShot = null;
                  _lensAt = null;
                }),
                itemBuilder: (context, i) {
                  final m = _pages[i];
                  /* lot 206vingthuitier: the render of the page ON
                     STAGE passes before its neighbour ( pri 1 ) and
                     before every thumbnail ( pri 2 ): the single
                     worker walks its queue by priority */
                  final pri = i == _zoomed ? 0 : 1;
                  /* the pan of the zoom gives way to the draw: the
                     tool on stage owns the drag of one finger, the
                     wheel of the mouse owns the zoom of the page (
                     lot 206, the pinch of the trackpad died with the
                     internal zoom of the viewer ), the select tool
                     keeps the pan of the navigation */
                  /* lot 205: the controller of the page walks the
                     zoom, the boost re-renders the tile at the scale
                     of the zoom, the hand of the select tool glides
                     the page */
                  final ctrl = _zoomCtrls.putIfAbsent(
                      m.uid, () => _newZoomCtrl(m.uid));
                  /* lot 206vingtseptier: the sharp layer of the zoom
                     is the whole page ( the crop of the visible area
                     died with it: every pan asked its new tile and
                     the stale one stretched into the frame of the
                     new one while its copy rendered, the run read
                     its a-coup at 400 % ) */
                  final sharp = _zoomSharps[m.uid];
                  /* lot 206sextier: the wheel of the mouse writes the
                     matrix of the zoom from the listener of the whole
                     zoom area: the internal zoom of the InteractiveViewer
                     is off ( its anchor walked the page away from the
                     finger on the build of the field ), the drag keeps
                     the pan and the clamp of the InteractiveViewer */
                  return InteractiveViewer(
                      transformationController: ctrl,
                      scaleEnabled: false,
                      panEnabled: _tool == PdfMarkTool.select &&
                          _selected == null && !_sel.active,
                      child: MouseRegion(
                          cursor: _zoomCursor(),
                          child: Listener(
                              onPointerDown: (_) =>
                                  setState(() => _pageGrab = true),
                              onPointerUp: (_) =>
                                  setState(() => _pageGrab = false),
                              onPointerCancel: (_) =>
                                  setState(() => _pageGrab = false),
                              child: Center(
                          child: AspectRatio(
                              aspectRatio: _aspectRatioOf(m),
                              child: LayoutBuilder(
                                  /* lot 206octier: the builder of the
                                     page frame stores the geometry of
                                     the page on stage ( the viewport of
                                     the zoom area, the frame of the
                                     page, the page in display points ),
                                     the debounce of the matrix reads it
                                     to compute the crop of the tile */
                                  builder: (context, frame) {
                            final (dispW, dispH) = _displaySizeOf(m);
                            _zoomGeom[m.uid] = _ZoomGeom(
                                area: box.biggest,
                                boxW: frame.maxWidth,
                                boxH: frame.maxHeight,
                                dispW: dispW,
                                dispH: dispH);
                            return RepaintBoundary(
                                key:
                                    _lensBoundaries.putIfAbsent(m.uid, GlobalKey.new),
                                child: Stack(children: [
                                        Positioned.fill(
                                            child: _pageView(
                                                m, frame.maxWidth,
                                                sharp: sharp,
                                                pri: pri)),
                                        /* the lot 186: the hits of the
                                           search wash over the page */
                                        Positioned.fill(
                                            child: _hitsLayer(
                                                m, frame.biggest)),
                                        Positioned.fill(
                                            child: _marksLayer(t, m,
                                                frame.biggest, frame)),
                                        /* lot 238: the text
                                           selection rides over
                                           the marks */
                                        Positioned.fill(
                                            child: _selectionLayer(
                                                t, m, frame.biggest)),
                                      ]));
                          }))))));
                },
              )))),
                            if (_lensShot != null && _lensAt != null)
                Positioned(
                    top: 8,
                    left: 8,
                    /* the lens sits in the free corner: the glass never
                       eats the touch of the finger */
                    child: IgnorePointer(
                        child: CustomPaint(
                            painter: _LensPainter(
                                shot: _lensShot!,
                                at: _lensAt!,
                                dark: dark),
                            size: const Size(kLensSize, kLensSize)))),
Positioned(
                  top: 8,
                  right: 8,
                  /* a small pill of glass over the page, the chip
                     keeps its own size ( a nested glass card would
                     stretch over the whole area ) */
                  child: Material(
                      color: glassFillStrong(dark),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: glassBorder(dark))),
                      child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                child: Text(
                                    /* lot 206undecier: the pill reads the
                                       crop of the tile too: the crops the
                                       debounce computed, the tiles that
                                       landed, the answers that failed and
                                       the size in K of the last tile. A
                                       read of the run tells the road that
                                       dies: the crop ( zero computed ),
                                       the worker ( failures that climb ),
                                       the encode of the debug VM ( tiles
                                       that land behind a wait ) */
                                    '${_zoomed! + 1} / ${_pages.length} · x${_zoomScaleNow().toStringAsFixed(1)} · molette $_wheelSeen · crop $_cropSeen/$_cropGot/$_cropErr ${_cropKb}K',
                                    style: const TextStyle(
                                        fontSize: kFsLabel,
                                        color: Colors.grey))),
                            SizedBox(
                                width: 40,
                                height: 40,
                                child: IconButton(
                                    tooltip: t('pdf-pages-pivoter'),
                                    padding: EdgeInsets.zero,
                                    iconSize: 18,
                                    onPressed: () => setState(() {
                                          final m = _pages[_zoomed!];
                                          m.rotation =
                                              (m.rotation + 90) % 360;
                                          _touch();
                                        }),
                                    icon: const Icon(
                                        Icons.rotate_90_degrees_cw))),
                            SizedBox(
                                width: 40,
                                height: 40,
                                child: IconButton(
                                    tooltip: t('pdf-sel-activer'),
                                    padding: EdgeInsets.zero,
                                    iconSize: 18,
                                    onPressed: () => setState(
                                        () => _sel.active = !_sel.active),
                                    icon: Icon(_sel.active
                                        ? Icons.text_fields
                                        : Icons.text_fields_outlined))),
                            SizedBox(
                                width: 40,
                                height: 40,
                                child: IconButton(
                                    tooltip: t('pdf-annots-titre'),
                                    padding: EdgeInsets.zero,
                                    iconSize: 18,
                                    onPressed: () => _showAnnots(t),
                                    icon: const Icon(
                                        Icons.comment_outlined))),


                            SizedBox(
                                width: 40,
                                height: 40,
                                child: IconButton(
                                    tooltip: t('pdf-pages-retour'),
                                    padding: EdgeInsets.zero,
                                    iconSize: 18,
                                    onPressed: _closeZoom,
                                    icon: const Icon(Icons.grid_view))),
                          ])))),
              /* the bar of tools of the editor: the six tools, the
                 palette, the size of the text, the undo and the
                 delete, everything answers a surface of 40 px */
              Positioned(
                  top: 8,
                  left: 8,
                  child: Material(
                      color: glassFillStrong(dark),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: glassBorder(dark))),
                      child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 2),
                          child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    for (final e in [
                                      (PdfMarkTool.select,
                                          Icons.near_me,
                                          'pdf-pages-outil-selection'),
                                      (PdfMarkTool.text, Icons.text_fields,
                                          'pdf-pages-outil-texte'),
                                      (PdfMarkTool.rect, Icons.crop_square,
                                          'pdf-pages-outil-rectangle'),
                                      (PdfMarkTool.ellipse, Icons.circle_outlined,
                                          'pdf-pages-outil-ellipse'),
                                      (PdfMarkTool.line, Icons.linear_scale,
                                          'pdf-pages-outil-ligne'),
                                      (PdfMarkTool.arrow, Icons.north_east,
                                          'pdf-pages-outil-fleche'),
                                      (PdfMarkTool.highlight,
                                          Icons.highlight,
                                          'pdf-pages-outil-surlignage'),
                                      (PdfMarkTool.freehand, Icons.gesture,
                                          'pdf-pages-outil-main'),
                                      (PdfMarkTool.redact,
                                          Icons.visibility_off,
                                          'pdf-pages-outil-caviardage'),
                                      /* the lot 186: the polygon, the
                                         cloud, the stamp, the double
                                         arrow and the pipette */
                                      (PdfMarkTool.polygon,
                                          Icons.change_history,
                                          'pdf-outil-poly'),
                                      (PdfMarkTool.cloud,
                                          Icons.cloud_outlined,
                                          'pdf-outil-nuage'),
                                      (PdfMarkTool.stamp,
                                          Icons.label_outline,
                                          'pdf-outil-tampon'),
                                      (PdfMarkTool.arrow2,
                                          Icons.compare_arrows,
                                          'pdf-outil-fleche2'),
                                      (PdfMarkTool.pipette,
                                          Icons.colorize,
                                          'pdf-outil-pipette'),
                                    ])
                                      SizedBox(
                                          width: 40,
                                          height: 40,
                                          child: IconButton(
                                              tooltip: t(e.$3),
                                              padding: EdgeInsets.zero,
                                              iconSize: 18,
                                              isSelected:
                                                  _tool == e.$1,
                                              onPressed: () => setState(() {
                                                    _tool = e.$1;
                                                    _selected = null;
                                                  }),
                                              icon: Icon(e.$2))),
                                                                        const VerticalDivider(width: 6),
                                    SizedBox(
                                        width: 40,
                                        height: 40,
                                        child: IconButton(
                                            tooltip: t('pdf-pages-signature'),
                                            padding: EdgeInsets.zero,
                                            iconSize: 18,
                                            onPressed: _sign,
                                            icon: const Icon(
                                                Icons.history_edu))),
const VerticalDivider(width: 6),
                                    for (final c in kMarkColors)
                                      Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 1),
                                          child: InkWell(
                                              onTap: () => setState(
                                                  () => _markColor = c),
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              child: Container(
                                                  width: 28,
                                                  height: 28,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                        color: _markColor == c
                                                            ? Colors.white
                                                            : Colors
                                                                .transparent,
                                                        width: 2),
                                                  ),
                                                  child: Padding(
                                                      padding:
                                                          const EdgeInsets.all(
                                                              5),
                                                      child: Container(
                                                          decoration:
                                                              BoxDecoration(
                                                        shape:
                                                            BoxShape.circle,
                                                        color: Color(c),
                                                      )))))),
                                    /* the lot 186: the dashed stroke of
                                       the drawn shapes */
                                    if (_drawing) ...[
                                      const VerticalDivider(width: 6),
                                      SizedBox(
                                          width: 40,
                                          height: 40,
                                          child: IconButton(
                                              tooltip: t('pdf-pointille'),
                                              padding: EdgeInsets.zero,
                                              iconSize: 18,
                                              isSelected: _dashed,
                                              onPressed: () => setState(
                                                  () => _dashed = !_dashed),
                                              icon: const Icon(
                                                  Icons.horizontal_rule))),
                                    ],
                                    if (_tool == PdfMarkTool.text ||
                                        _tool == PdfMarkTool.freehand) ...[
                                      const VerticalDivider(width: 6),
                                      SizedBox(
                                          width: 40,
                                          height: 40,

                                          child: IconButton(
                                              tooltip: t('pdf-pages-taille'),
                                              padding: EdgeInsets.zero,
                                              iconSize: 18,
                                              onPressed: () => setState(() =>
                                                  _markFont = (_markFont - 2)
                                                      .clamp(8.0, 96.0)
                                                      .toDouble()),
                                              icon: const Icon(
                                                  Icons.text_decrease))),
                                      SizedBox(
                                          width: 34,
                                          child: Text('${_markFont.round()}',
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                  fontSize: kFsLabel))),
                                      SizedBox(
                                          width: 40,
                                          height: 40,
                                          child: IconButton(
                                              tooltip: t('pdf-pages-taille'),
                                              padding: EdgeInsets.zero,
                                              iconSize: 18,
                                              onPressed: () => setState(() =>
                                                  _markFont = (_markFont + 2)
                                                      .clamp(8.0, 96.0)
                                                      .toDouble()),
                                              icon: const Icon(
                                                  Icons.text_increase))),
                                    ],
                                    const VerticalDivider(width: 6),
                                    SizedBox(
                                        width: 40,
                                        height: 40,
                                        child: IconButton(
                                            tooltip: t('pdf-pages-annuler'),
                                            padding: EdgeInsets.zero,
                                            iconSize: 18,
                                            onPressed: _marks.isEmpty ? null : _undoMark,
                                            icon: const Icon(Icons.undo))),
                                    SizedBox(
                                        width: 40,
                                        height: 40,
                                        child: IconButton(
                                            tooltip: t('pdf-pages-refaire'),
                                            padding: EdgeInsets.zero,
                                            iconSize: 18,
                                            onPressed: _redoMarks.isEmpty
                                                ? null
                                                : _redoMark,
                                            icon: const Icon(Icons.redo))),
                                    SizedBox(
                                        width: 40,
                                        height: 40,
                                        child: IconButton(
                                            tooltip: t('supprimer'),
                                            padding: EdgeInsets.zero,
                                            iconSize: 18,
                                            onPressed: _selected == null ? null : _deleteSelected,
                                            icon: const Icon(
                                                Icons.delete_outline))),
                                  ]))))),
              /* lot 206vingtquartier: the floating bar of the run,
                 bottom right over the page: the pages walk first,
                 back, forward and last around the number of the
                 page on stage, the reading walks one page under
                 the other or the grid of all of them, the zoom
                 walks its two steps, its slider and its rate */
              Positioned(
                  bottom: 16,
                  right: 16,
                  child: _zoomNavBar(t, dark)),
            ])));
  }

  /* The preferences of the reading ( lot 186 ): the recently
     opened files, the view mode and the allowed url domains come
     back at the next start; the lot 205 drops the night mode, the
     pages of the PDF keep their true colours */
  Future<void> _loadPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final recents =
          recentDecode(prefs.getString(kRecentPrefKey) ?? '');
      final mode = viewModeOf(prefs.getString(kViewModePrefKey));
      final allow =
          urlAllowDecode(prefs.getString(kUrlAllowPrefKey) ?? '');
      if (!mounted) return;
      setState(() {
        _recent = recents;
        _viewMode = mode;
        _urlAllow = allow;
      });
    } catch (_) {
      /* broken preferences read as the defaults */
    }
  }

  /* One opened file lands at the head of the recently opened
     files, the list stays capped and in the preferences */
  void _remember(String path) {
    if (kIsWeb) return;
    final next = recentAdd(_recent, path);
    setState(() => _recent = next);
    _persistRecents(next);
  }

  /* One list change stays in the preferences and refreshes the
     taskbar menu at once ( lot 281 ): the jump list shows the
     new recent file without a restart */
  void _persistRecents(List<String> next) {
    unawaited(SharedPreferences.getInstance()
        .then((prefs) => prefs.setString(kRecentPrefKey, recentEncode(next)))
        .then((_) => installTaskbarMenuFromPrefs()));
  }

  /* The recently opened files on the empty stage ( lot 186 ): a
     tap reopens the file, the cross forgets it */
  Widget _recentList(Translator t) => ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(t('pdf-recents-titre'),
            style: const TextStyle(
                fontSize: kFsHeading, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Flexible(
            child: ListView.builder(
                shrinkWrap: true,
                itemCount: _recent.length,
                itemBuilder: (context, i) {
                  final p = _recent[i];
                  return ListTile(
                    leading: const Icon(Icons.picture_as_pdf),
                    title: Text(recentLabel(p)),
                    subtitle: Text(p,
                        style: const TextStyle(
                            fontSize: kFsMicro, color: Colors.grey)),
                    trailing: IconButton(
                        tooltip: t('supprimer'),
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          final next = recentRemove(_recent, p);
                          setState(() => _recent = next);
                          _persistRecents(next);
                        }),
                    onTap: _busy ? null : () => _openPath(p),
                  );
                })),
      ]));

  /* The detailed history ( lot 186 ): one line per action of the
     run, a tap on a line walks the marks back to it */
  void _record(String label) {
    _history.record(label, _marks.length);
  }

  Future<void> _showHistory() async {
    final t = widget.translator;
    final entry = await showDialog<HistoryEntry>(
        context: context,
        builder: (dialog) => AlertDialog(
              title: Text(t('pdf-historique')),
              content: SizedBox(
                  width: 340,
                  child: _history.isEmpty
                      ? Text(t('pdf-historique-vide'))
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: _history.reversed.length,
                          itemBuilder: (context, i) {
                            final e = _history.reversed[i];
                            return ListTile(
                              dense: true,
                              leading: const Icon(Icons.history, size: 18),
                              title: Text(t(e.label)),
                              trailing: Text('${e.markCount}',
                                  style: const TextStyle(
                                      fontSize: kFsLabel,
                                      color: Colors.grey)),
                              onTap: () => Navigator.of(dialog).pop(e),
                            );
                          })),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(dialog).pop(),
                    child: Text(t('pdf-fermer'))),
              ],
            ));
    if (entry == null || !mounted) return;
    _undoTo(entry);
  }

  /* Walks the marks back to the chosen action of the history:
     the marks added after it leave the stage */
  void _undoTo(HistoryEntry entry) {
    setState(() {
      while (_marks.length > entry.markCount) {
        _redoMarks.add(_marks.removeLast());
      }
      _history.truncateFrom(entry);
      _selected = null;
      _touch();
    });
  }

  /* The page area of the lot 186: the zoom view on top, the mode
     of the run below, the rail of thumbnails on the side when it
     is open */
  Widget _area(Translator t) {
    final body = _zoomed == null ? _bodyForMode(t) : _zoomView(t);
    /* lot 206vingtsixier: the rail stays at the side of the zoom
       view too, the run of the lot 206vingtcinqier lost it on the
       first double click and the toggle of the ribbon had no
       effect while the zoom stayed open. A tap on a thumb of the
       rail walks the zoom onto its page through _zoomTo */
    if (!_railOpen || _pages.isEmpty) return body;
    return Row(children: [
      _railPanel(t),
      const SizedBox(width: 8),
      Expanded(child: body),
    ]);
  }

  /* lot 206vingtseptier: the rail of the thumbnails sits in an
     opaque block of the template of the mini-blocs ( the same
     rounded frame and the same border as the floating bar of the
     lot 206vingtquartier, the fill walks opaque: the pages read
     over any background ), the cross at its head closes the block
     ( the ribbon keeps its toggle ), and the list keeps its own
     right lane for the ascenseur: the bar rides beside the
     thumbnails, never over them */
  Widget _railPanel(Translator t) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 116,
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
          color: dark ? const Color(0xff152a3a) : const Color(0xffe2e6f0),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: glassBorder(dark))),
      child: Column(children: [
        Row(children: [
          const Expanded(child: SizedBox()),
          IconButton(
            visualDensity: VisualDensity.compact,
            iconSize: 16,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            tooltip: t('pdf-rail-fermer'),
            onPressed: () => setState(() => _railOpen = false),
            icon: const Icon(Icons.close),
          ),
        ]),
        Expanded(
            child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                child: _rail(t))),
      ]),
    );
  }

  Widget _bodyForMode(Translator t) {
    switch (_viewMode) {
      case PdfViewMode.continuous:
        return _continuousView(t);
      case PdfViewMode.doublePage:
        return _doubleView(t);
      case PdfViewMode.grid:
        return _grid(t);
    }
  }

  /* One page of the reading modes: a tap opens it over the whole
     block like the double click of the grid */
  Widget _readerPage(PdfPageModel m, int i, double width) => Container(
      decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.withValues(alpha: .4)),
          borderRadius: BorderRadius.circular(6)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
          onTap: _busy ? null : () => _zoomTo(i),
          child: AspectRatio(
              aspectRatio: _aspectRatioOf(m),
              child: _pageView(m, width))));

  /* The continuous mode ( lot 186 ): the pages scroll one under
     the other at a fixed width */
  Widget _continuousView(Translator t) => ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _pages.length,
        itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Center(
                child: SizedBox(
                    width: 520, child: _readerPage(_pages[i], i, 520)))),
      );

  /* The double page mode ( lot 186 ): the pages scroll two by
     two like an open book */
  Widget _doubleView(Translator t) {
    final pairs = <List<int>>[];
    for (var i = 0; i < _pages.length; i += 2) {
      pairs.add(i + 1 < _pages.length ? [i, i + 1] : [i]);
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: pairs.length,
      itemBuilder: (context, k) {
        final pair = pairs[k];
        return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Center(
                child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (var j = 0; j < pair.length; j++) ...[
                SizedBox(
                    width: 300,
                    child: _readerPage(_pages[pair[j]], pair[j], 300)),
                if (j != pair.length - 1) const SizedBox(width: 8),
              ],
            ])));
      },
    );
  }

  /* The rail of thumbnails ( lot 186 ): one mini page per row,
     a tap opens the page, the handle drags it to a new place in
     the run */
  Widget _rail(Translator t) => ReorderableListView.builder(
        buildDefaultDragHandles: false,
        /* lot 206vingtseptier: the right lane of the ascenseur, the
           bar rides over the padding of the list, never over the
           thumbnails */
        padding: const EdgeInsets.only(right: 10),
        itemCount: _pages.length,
        onReorder: (oldIndex, newIndex) {
          if (newIndex > oldIndex) newIndex--;
          setState(() {
            reorderPages(_pages, oldIndex, newIndex);
            _touch();
          });
        },
        itemBuilder: (context, i) {
          final m = _pages[i];
          return Container(
            key: ValueKey('rail-${m.uid}'),
            margin: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
                border: Border.all(
                    color: i == _zoomed
                        ? Theme.of(context).colorScheme.primary
                        : Colors.grey.withValues(alpha: .4)),
                borderRadius: BorderRadius.circular(6)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _busy ? null : () => _zoomTo(i),
              child: Stack(children: [
                AspectRatio(
                    aspectRatio: _aspectRatioOf(m),
                    /* lot 206vingthuitier: a thumbnail never
                       passes before the page on stage ( pri 2 in
                       the queue of the worker ) */
                    child: _pageView(m, 88, pri: 2)),
                Positioned(
                    left: 2,
                    top: 2,
                    child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 1),
                        color: Colors.black54,
                        child: Text('${m.number}',
                            style: const TextStyle(
                                fontSize: 10, color: Colors.white)))),
                Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    child: ReorderableDragStartListener(
                        index: i,
                        child: const Center(
                            child: Icon(Icons.drag_handle,
                                size: 18, color: Colors.grey)))),
              ]),
            ),
          );
        },
      );

  /* The search bar ( lot 186 ): the field runs the query on every
     keystroke through the sandbox worker, the arrows walk the
     hits and the page jumps to the current one */
  void _toggleSearch() {
    setState(() {
      _searchOpen = !_searchOpen;
      if (_searchOpen) {
        _runSearch(_searchController.text);
      } else {
        _searchHits = const [];
        _searchTab = const [];
        _hitIndex = -1;
      }
    });
  }

  Widget _searchBar(Translator t) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(children: [
        Expanded(
            child: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: t('pdf-recherche-placeholder'),
            isDense: true,
            prefixIcon: const Icon(Icons.search),
          ),
          onChanged: (v) => _runSearch(v),
          onSubmitted: (v) => _goHit(1),
        )),
        const SizedBox(width: 8),
        Text(_searchHits.isEmpty
            ? (_searchQuery.trim().isEmpty ? '' : t('pdf-recherche-aucun'))
            : '${_hitIndex + 1}/${_searchHits.length}',
            style: const TextStyle(fontSize: kFsLabel, color: Colors.grey)),
        IconButton(
            tooltip: t('pdf-recherche-precedent'),
            onPressed: _searchHits.isEmpty ? null : () => _goHit(-1),
            icon: const Icon(Icons.keyboard_arrow_up)),
        IconButton(
            tooltip: t('pdf-recherche-suivant'),
            onPressed: _searchHits.isEmpty ? null : () => _goHit(1),
            icon: const Icon(Icons.keyboard_arrow_down)),
      ]));

  /* lot 190: the search walks every open tab ( the main file of
     each one ) through the worker, the tab of a hit rides next to
     the hit in _searchTab */
  Future<void> _runSearch(String query) async {
    final q = query.trim();
    setState(() => _searchQuery = q);
    final client = _client;
    if (client == null || q.isEmpty || _tabs.isEmpty) {
      if (mounted) {
        setState(() {
          _searchHits = const [];
          _searchTab = const [];
          _hitIndex = -1;
        });
      }
      return;
    }
    final hits = <SearchHit>[];
    final tabs = <int>[];
    for (var ti = 0; ti < _tabs.length; ti++) {
      final paths = _tabs[ti].docPaths;
      if (paths.isEmpty) continue;
      final found = await client.search(paths.first, q);
      for (final h in found) {
        hits.add(h);
        tabs.add(ti);
      }
    }
    if (!mounted || _searchQuery != q) return;
    setState(() {
      _searchHits = hits;
      _searchTab = tabs;
      _hitIndex = hits.isEmpty ? -1 : 0;
    });
    if (hits.isNotEmpty) _goToHit(0);
  }

  void _goHit(int dir) {
    if (_searchHits.isEmpty) return;
    var i = _hitIndex + dir;
    if (i >= _searchHits.length) i = 0;
    if (i < 0) i = _searchHits.length - 1;
    setState(() => _hitIndex = i);
    _goToHit(i);
  }

  /* lot 190: a hit may live in another tab, the tab wakes first */
  void _goToHit(int index) {
    if (index < 0 || index >= _searchHits.length) return;
    final h = _searchHits[index];
    final tab = index < _searchTab.length ? _searchTab[index] : _tab;
    if (tab != _tab) _selectTab(tab);
    final idx = _pages
        .indexWhere((p) => p.docIndex == 0 && p.number == h.page);
    if (idx >= 0) _zoomTo(idx);
  }

  /* The wash of the occurrences over one page ( lot 186 ): the
     worker answered the rects in PDF coordinates ( y up ), the
     display frame turns them with the rotation of the tile */
  /* lot 238: the overlay of the text selection over the page of the
     zoom: the words come from the worker on the first long press,
     the lines of the span paint like the hits of the search */
  Widget _selectionLayer(Translator t, PdfPageModel m, Size size) {
    final path = _docPathOf(m);
    final psize = _pageSizeOf(m);
    if (path == null || _client == null || psize == null) {
      return const SizedBox.shrink();
    }
    final baseW = psize[0], baseH = psize[1];
    final q = (m.rotation ~/ 90) % 4;
    return PdfSelectionOverlay(
      controller: _sel,
      client: _client,
      path: path,
      page: m.number,
      quarterTurns: q,
      baseW: baseW,
      baseH: baseH,
      dispW: q % 2 == 1 ? baseH : baseW,
      dispH: q % 2 == 1 ? baseW : baseH,
      dark: Theme.of(context).brightness == Brightness.dark,
      translator: t,
      onCopy: () => _copySelection(t),
      onHighlight: () => _highlightSelection(t, m),
      onNote: (x, y) => _addNoteAt(t, m, x, y),
    );
  }

  /* lot 238: the copy walks the clipboard of the system, a snack
     tells the user the text left for the other apps */
  void _copySelection(Translator t) {
    final text = _sel.text;
    if (text.isEmpty) return;
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t('pdf-sel-copie'))));
  }

  /* lot 239: the highlight of the selection: one native /Highlight
     annotation per line of the span, the export bakes them through
     stampAnnots, every reader lists them in its comment panel */
  void _highlightSelection(Translator t, PdfPageModel m) {
    final span = _sel.span;
    if (span.isEmpty) return;
    setState(() {
      _annots.addAll(selectionToHighlightAnnots(span, page: m.number));
      _sel.clear();
    });
  }

  /* lot 239: the panel of the annotations: the ones the file
     already carries and the pending ones of this session, the
     pending ones can leave */
  Future<void> _showAnnots(Translator t) async {
    final path = _docPaths.isEmpty ? null : _docPaths.first;
    var existing = const <PdfAnnot>[];
    if (path != null) {
      try {
        existing = readAnnots(await File(path).readAsBytes());
      } catch (_) {
        /* a broken file lists nothing, the panel stays honest */
      }
    }
    if (!mounted) return;
    await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
              title: Text(t('pdf-annots-titre')),
              content: SizedBox(
                  width: 400,
                  child: ListView(shrinkWrap: true, children: [
                    if (existing.isEmpty && _annots.isEmpty)
                      Text(t('pdf-annots-vide')),
                    for (final a in existing)
                      ListTile(
                          dense: true,
                          leading: Icon(_annotIcon(a.subtype)),
                          title: Text(a.contents.isEmpty
                              ? pdfAnnotSubtypeName(a.subtype)
                              : a.contents),
                          subtitle: Text('p. ${a.page}')),
                    for (var i = 0; i < _annots.length; i++)
                      ListTile(
                          dense: true,
                          leading: Icon(_annotIcon(_annots[i].subtype)),
                          title: Text(_annots[i].contents.isEmpty
                              ? pdfAnnotSubtypeName(_annots[i].subtype)
                              : _annots[i].contents),
                          subtitle: Text('p. ${_annots[i].page}'),
                          trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () {
                                setState(() => _annots.removeAt(i));
                                Navigator.of(dialog).pop();
                                _showAnnots(t);
                              })),
                  ])),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(dialog).pop(),
                    child: Text(t('pdf-defaut-fermer'))),
              ]));
  }

  IconData _annotIcon(PdfAnnotSubtype s) {
    switch (s) {
      case PdfAnnotSubtype.highlight:
        return Icons.format_color_fill;
      case PdfAnnotSubtype.text:
        return Icons.note;
      case PdfAnnotSubtype.freeText:
        return Icons.text_fields;
      default:
        return Icons.comment_outlined;
    }
  }

  /* lot 240: the sticky note of the tap: the point comes back in
     PDF coordinates ( y up ) from the overlay, the note lands
     there as a native /Text annotation, the panel lists it and
     the export bakes it like the highlights */
  Future<void> _addNoteAt(
      Translator t, PdfPageModel m, double x, double y) async {
    final controller = TextEditingController();
    await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
              title: Text(t('pdf-sel-note')),
              content: TextField(
                controller: controller,
                autofocus: true,
                maxLines: 4,
                decoration:
                    InputDecoration(hintText: t('pdf-sel-texte')),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(dialog).pop(),
                    child: Text(t('pdf-defaut-fermer'))),
                TextButton(
                    onPressed: () {
                      final text = controller.text.trim();
                      Navigator.of(dialog).pop();
                      setState(() {
                        _annots.add(
                            noteAnnotAt(m.number, x, y, contents: text));
                      });
                    },
                    child: Text(t('pdf-sel-note'))),
              ]));
    controller.dispose();
  }

  Widget _hitsLayer(PdfPageModel m, Size size) {
    final hits = [
      for (var i = 0; i < _searchHits.length; i++)
        if (i < _searchTab.length &&
            _searchTab[i] == _tab &&
            _searchHits[i].page == m.number &&
            m.docIndex == 0)
          _searchHits[i],
    ];
    if (hits.isEmpty || size.width <= 0) return const SizedBox.shrink();
    final psize = _pageSizeOf(m);
    final baseW = psize?[0] ?? 595.0;
    final baseH = psize?[1] ?? 842.0;
    final q = (m.rotation ~/ 90) % 4;
    final dispW = q % 2 == 1 ? baseH : baseW;
    final dispH = q % 2 == 1 ? baseW : baseH;
    final scale = dispW > 0 ? size.width / dispW : 1.0;
    final current = _hitIndex >= 0 && _hitIndex < _searchHits.length
        ? _searchHits[_hitIndex]
        : null;
    final rects = <List<double>>[];
    for (final h in hits) {
      final cur = identical(h, current);
      for (final r in h.rects) {
        final d = pdfRectToDisplay(
            r[0], r[1], r[2], r[3], q, baseW, baseH, dispW, dispH);
        rects.add(
            [d[0] * scale, d[1] * scale, d[2] * scale, d[3] * scale, cur ? 1 : 0]);
      }
    }
    return IgnorePointer(
        child: CustomPaint(
            painter: _HitsPainter(rects), size: Size.infinite));
  }

  /* The outline panel ( lot 186 ): the worker reads the outline
     once, the panel flattens it and a tap walks to the page */
  Future<void> _toggleOutline() async {
    final open = !_outlineOpen;
    setState(() => _outlineOpen = open);
    if (!open || _outlineLoaded) return;
    final client = _client;
    final path = _docPaths.isEmpty ? null : _docPaths.first;
    if (client == null || path == null) return;
    final nodes = await client.outline(path);
    if (!mounted) return;
    setState(() {
      _outline = nodes;
      _outlineLoaded = true;
      if (nodes.isEmpty) _outlineOpen = false;
    });
  }

  Widget _outlinePanel(Translator t) {
    final rows = flattenOutline(_outline);
    return Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(8),
        constraints: const BoxConstraints(maxHeight: 240),
        decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.withValues(alpha: .4)),
            borderRadius: BorderRadius.circular(8)),
        child: rows.isEmpty
            ? Text(t('pdf-sommaire-vide'),
                style: const TextStyle(fontSize: kFsBody, color: Colors.grey))
            : ListView.builder(
                shrinkWrap: true,
                itemCount: rows.length,
                itemBuilder: (context, i) {
                  final row = rows[i];
                  final depth = row[0] as int;
                  return ListTile(
                    dense: true,
                    contentPadding:
                        EdgeInsets.only(left: 8.0 + depth * 16.0, right: 8),
                    leading: const Icon(Icons.bookmark_outline, size: 18),
                    title: Text('${row[1]}',
                        style: const TextStyle(fontSize: kFsBody)),
                    trailing: Text('p. ${row[2]}',
                        style: const TextStyle(
                            fontSize: kFsLabel, color: Colors.grey)),
                    onTap: () => _goOutline(row[2] as int),
                  );
                }));
  }

  void _goOutline(int page) {
    final idx = _pages
        .indexWhere((p) => p.docIndex == 0 && p.number == page);
    if (idx >= 0) _zoomTo(idx);
  }

  /* The view mode cycles grid, continuous, double page and stays
     in the preferences */
  Future<void> _cycleViewMode() async {
    final next = PdfViewMode
        .values[(_viewMode.index + 1) % PdfViewMode.values.length];
    setState(() => _viewMode = next);
    unawaited(SharedPreferences.getInstance().then((prefs) =>
        prefs.setString(kViewModePrefKey, viewModeName(next))));
  }

  /* The print ( lot 227 ): the dialog of the platform receives a
     true vector PDF, the driver of the printer owns its raster
     alone, its DPI of the hardware decides for every printer of
     the world, the app never guesses a resolution. The run
     carries marks, the annotated bytes are baked once ( the same
     bytes the export saves ) and the chosen pages copy from it;
     the selection walks the preview dialog of the lot 227, its
     thumbnails render in the sandbox, its answer orders the
     pages of the print. */
  Future<void> _print() async {
    final t = widget.translator;
    if (_busy || _pages.isEmpty) return;
    setState(() {
      _busy = true;
      _result = '';
      _progress = null;
    });
    String? annPath;
    try {
      final client = await _ensureClient();
      final kept = _kept();
      WorkerDoc? annDoc;
      if (_marks.isNotEmpty) {
        final annotated = await _annotatedBytes();
        if (annotated != null && client != null) {
          annPath =
              '${Directory.systemTemp.path}/lestang-print-$_nextUid.pdf';
          await File(annPath).writeAsBytes(annotated, flush: true);
          /* lot 225: our own baked file asks no password */
          annDoc = await client.open(annPath);
          if (annDoc != null) {
            _workerDocs[annPath] = annDoc;
          } else {
            annPath = null;
          }
        }
      }
      if (!mounted) return;
      final selection = await showDialog<Set<int>>(
        context: context,
        builder: (dialog) => PdfPrintSelectionDialog(
          translator: t.call,
          pageCount: kept.length,
          thumbnail: (i) => _printThumbnail(annPath, kept, i, client),
        ),
      );
      /* the cancel answers nothing, the run keeps its silence */
      if (selection == null) return;
      if (selection.isEmpty) {
        if (mounted) setState(() => _result = t('pdf-print-vide'));
        return;
      }
      final order = [...selection]..sort();
      final ann = annPath;
      final bytes = ann != null
          ? await _vectorPagesOf(File(ann), order)
          : await _vectorKeptPages(kept, order);
      await Printing.layoutPdf(
          onLayout: (_) async => bytes, name: '$_base.pdf');
    } catch (e) {
      if (mounted) setState(() => _result = '${t('pdf-pages-erreur')} ($e)');
    } finally {
      if (annPath != null && _client != null) {
        await _client!.closeDoc(annPath);
        _workerDocs.remove(annPath);
        try {
          await File(annPath).delete();
        } catch (_) {}
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  /* The pages of a baked file travel vector: the fresh document
     references the pages of the annotated copy, the shapes of
     the run reach the driver of the printer, never a raster of
     ours. */
  Future<Uint8List> _vectorPagesOf(File file, List<int> order) async {
    final src = await PdfDocument.openFile(file.path);
    try {
      final out = await PdfDocument.createNew(sourceName: '$_base.pdf');
      try {
        out.pages = [for (final i in order) src.pages[i]];
        return await out.encodePdf();
      } finally {
        await out.dispose();
      }
    } finally {
      await src.dispose();
    }
  }

  /* The pages of the run travel vector: every chosen page copies
     from its document with its rotation, the sources keep their
     work, the print owns its copy alone. */
  Future<Uint8List> _vectorKeptPages(
      List<PdfPageModel> kept, List<int> order) async {
    final docs = await _materializeDocs();
    final out = await PdfDocument.createNew(sourceName: '$_base.pdf');
    try {
      out.pages = [
        for (final i in order)
          docs[kept[i].docIndex].pages[kept[i].number - 1]
              .rotatedTo(_rotationOf(kept[i]))
      ];
      return await out.encodePdf();
    } finally {
      await out.dispose();
    }
  }

  /* The preview of the print dialog ( lot 227 ): the sandbox
     renders the page at the weight of a thumbnail, the marks of
     the annotated copy ride along, the dialog caches its
     futures, the worker never renders one page twice. */
  Future<Uint8List?> _printThumbnail(String? annPath,
      List<PdfPageModel> kept, int i, PdfRenderClient? client) async {
    if (client == null) return null;
    final scale = _thumbScaleOf(kept[i]);
    if (annPath != null) {
      return client.renderJpeg(annPath, i + 1, scale);
    }
    final m = kept[i];
    final path = _docPathOf(m);
    if (path == null) return null;
    return client.renderJpeg(path, m.number, scale,
        rotation: (m.rotation ~/ 90) % 4);
  }

  /* one thumbnail answers its longest side of 300 pixels: the
     grid reads it, the eye of the user reads it, the worker
     keeps its budget */
  double _thumbScaleOf(PdfPageModel m) {
    final size = _pageSizeOf(m);
    final w = size?[0] ?? 595.0;
    final h = size?[1] ?? 842.0;
    return 300 / math.max(w, h);
  }

  /* The archival export ( lot 226 ): the pages flatten into the
     sandbox ( the marks of the stamper ride along ), the writer
     of the app glues the rasters inside a PDF/A-2b archive: the
     XMP, the OutputIntent, the ICC profile of sRGB built in pure
     Dart. The honest trade answers the price the industry pays
     too: the vectors die in the pixels, the file of tomorrow
     keeps its guarantee, its colours declared, its reading free
     of every script. */
  Future<void> _exportPdfa() async {
    final t = widget.translator;
    if (_busy || _pages.isEmpty) return;
    setState(() {
      _busy = true;
      _result = '';
      _progress = null;
    });
    String? annPath;
    try {
      final client = await _ensureClient();
      final docs = await _materializeDocs();
      final kept = _kept();
      WorkerDoc? annDoc;
      if (_marks.isNotEmpty) {
        final annotated = await _annotatedBytes();
        if (annotated != null && client != null) {
          annPath =
              '${Directory.systemTemp.path}/lestang-pdfa-$_nextUid.pdf';
          await File(annPath).writeAsBytes(annotated, flush: true);
          /* lot 225: our own baked file asks no password */
          annDoc = await client.open(annPath);
          if (annDoc != null) {
            _workerDocs[annPath] = annDoc;
          } else {
            annPath = null;
          }
        }
      }
      final pages = <PdfaPage>[];
      for (var i = 0; i < kept.length; i++) {
        final m = kept[i];
        final size = _pageSizeOf(m);
        final w = size?[0] ?? 595.0;
        final h = size?[1] ?? 842.0;
        final scale = math.min(300 / 72, 4096 / math.max(w, h));
        final odd = (m.rotation ~/ 90) % 2 == 1;
        Uint8List? jpeg;
        if (annPath != null && client != null) {
          jpeg = await client.renderJpeg(annPath, i + 1, scale);
        } else {
          final path = _docPathOf(m);
          if (client != null && path != null) {
            jpeg = await client.renderJpeg(path, m.number, scale,
                rotation: (m.rotation ~/ 90) % 4);
          }
          if (jpeg == null && m.docIndex < docs.length) {
            final docPages = docs[m.docIndex].pages;
            if (m.number >= 1 && m.number <= docPages.length) {
              jpeg = await _renderJpeg(docPages[m.number - 1]);
            }
          }
        }
        if (jpeg == null) continue;
        pages.add(PdfaPage(
            jpeg: jpeg, width: odd ? h : w, height: odd ? w : h));
      }
      if (pages.isEmpty) {
        if (mounted) {
          setState(() => _result = t('pdf-pages-erreur'));
        }
        return;
      }
      final archive = buildPdfaArchive(pages,
          title: _base, created: DateTime.now());
      final saved = await saveBytes('$_base-PDFA.pdf', archive);
      if (saved && mounted) {
        setState(() => _result =
            '${pages.length} ${t('pdf-pages')} '
            '${t('pdf-pages-enregistré')}');
      }
    } catch (e) {
      if (mounted) setState(() => _result = '${t('pdf-pages-erreur')} ($e)');
    } finally {
      if (annPath != null && _client != null) {
        await _client!.closeDoc(annPath);
        _workerDocs.remove(annPath);
        try {
          await File(annPath).delete();
        } catch (_) {}
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  /* The link under a tap ( lot 186 ): the links of the document
     load once per file through the worker, the rects turn from
     PDF coordinates to the display frame */
  PageLink? _linkAt(PdfPageModel m, double px, double py) {
    final path = _docPathOf(m);
    if (path == null || _client == null) return null;
    final links = _linksCache[path];
    if (links == null) {
      final client = _client!;
      unawaited(client.links(path).then((l) {
        if (mounted) setState(() => _linksCache[path] = l);
      }));
      return null;
    }
    final psize = _pageSizeOf(m);
    final baseW = psize?[0] ?? 595.0;
    final baseH = psize?[1] ?? 842.0;
    final q = (m.rotation ~/ 90) % 4;
    final dispW = q % 2 == 1 ? baseH : baseW;
    final dispH = q % 2 == 1 ? baseW : baseH;
    return linkAt(links, m.number, px, py, (l) => [
          for (final r in l.rects)
            pdfRectToDisplay(
                r[0], r[1], r[2], r[3], q, baseW, baseH, dispW, dispH)
        ]);
  }

  /* lot 189: an external url opens only after a confirmation that
     shows the domain, the box can allow the domain once for all
     ( the list persists in the preferences ) */
  Future<void> _confirmUrl(String url) async {
    final t = widget.translator;
    if (!schemeAllowed(url)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(t('pdf-url-refuse'))));
      }
      return;
    }
    final domain = domainOf(url);
    if (domain != null && urlAllows(_urlAllow, domain)) {
      unawaited(launchUrl(Uri.parse(url)));
      return;
    }
    var always = false;
    final open = await showDialog<bool>(
        context: context,
        builder: (dialog) => StatefulBuilder(
            builder: (dialog, setState) => AlertDialog(
                  title: Text(t('pdf-url-titre')),
                  content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t('pdf-url-texte')),
                        const SizedBox(height: 6),
                        SelectableText(url,
                            style: const TextStyle(fontSize: kFsBody)),
                        if (domain != null) ...[
                          const SizedBox(height: 6),
                          Text(t('pdf-url-domaine')
                              .replaceAll('{domain}', domain)),
                          const SizedBox(height: 6),
                          Row(children: [
                            Checkbox(
                                value: always,
                                onChanged: (v) =>
                                    setState(() => always = v ?? false)),
                            Expanded(child: Text(t('pdf-url-toujours'))),
                          ]),
                        ],
                      ]),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.of(dialog).pop(false),
                        child: Text(t('annuler'))),
                    FilledButton(
                        onPressed: () => Navigator.of(dialog).pop(true),
                        child: Text(t('pdf-url-ouvrir'))),
                  ])));
    if (open != true || !mounted) return;
    if (always && domain != null) {
      final next = urlAllowAdd(_urlAllow, domain);
      setState(() => _urlAllow = next);
      unawaited(SharedPreferences.getInstance().then((prefs) =>
          prefs.setString(kUrlAllowPrefKey, urlAllowEncode(next))));
    }
    unawaited(launchUrl(Uri.parse(url)));
  }

  /* lot 224: the diagnostics of the app itself. The trust panel
     speaks about one document, this snapshot speaks about the
     run: the platform, the display language, the sandboxed
     worker ( running confined, the in-process fallback of the
     lot 218 when the respawns gave up, or stopped between two
     spawns ), the incidents of the window, the open documents and
     the tail of the security log */
  Future<void> _showDiagnostics() async {
    final client = _client;
    final state = client != null
        ? WorkerState.running
        : (_clientFailed ? WorkerState.fallback : WorkerState.stopped);
    final pid = client?.process.pid ?? client?.process.process?.pid;
    final logPath = securityLogPath();
    final snapshot = DiagnosticsSnapshot(
      platform:
          '${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
      language: widget.translator.language,
      workerState: state,
      workerPid: pid,
      incidentCount: _respawns.incidentCount(DateTime.now()),
      documentCount: _docPaths.length,
      logPath: logPath,
      logLines: securityLogTail(logPath),
    );
    await showDialog<void>(
        context: context,
        builder: (dialog) => DiagnosticsDialog(
            translator: widget.translator.call, snapshot: snapshot));
  }

  /* lot 187: the trust panel of the document, the worker scans the
     raw file inside the sandbox ( the Info dictionary, the
     encryption, the embedded JavaScript that never runs, the open
     action, the signature ) */
  Future<void> _showDocInfo() async {
    /* lot 206vingtseptier: one card at a time, the clicks of the
       run stacked the same dialog over itself */
    if (_docInfoOpen) return;
    _docInfoOpen = true;
    try {
      await _docInfoCard();
    } finally {
      _docInfoOpen = false;
    }
  }

  Future<void> _docInfoCard() async {
    final t = widget.translator;
    final client = _client ?? await _ensureClient();
    final path = _docPaths.isEmpty ? null : _docPaths.first;
    if (client == null || path == null) return;
    final info =
        await FetchDocInfoUseCase(workerDocInfo(client)).call(path);
    if (!mounted || info == null) return;
    final warnings = docWarningKeys(info);
    /* lot 221: the plain navigation of the open action says itself
       in grey ( a guide that opens on its page 3 changes the view,
       never the behaviour ), the orange keeps the honest cases */
    final notes = docNoteKeys(info);
    /* lot 241: the signatures of the file, verified inside the
       sandbox by the worker ( digest of the ByteRange, RSA of the
       CMS, chain and dates of the certificates ) */
    final sigs = await _signaturesOf(client, path);
    await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
              title: Text(t('pdf-infos-titre')),
              content: SizedBox(
                  width: 400,
                  child: ListView(shrinkWrap: true, children: [
                    _infoRow(t('pdf-doc-fichier'), recentLabel(path)),
                    _infoRow(t('pdf-doc-pages'), '${info.pageCount}'),
                    _infoRow(t('pdf-doc-titre'), info.title),
                    _infoRow(t('pdf-doc-auteur'), info.author),
                    _infoRow(t('pdf-doc-sujet'), info.subject),
                    _infoRow(t('pdf-doc-motscles'), info.keywords),
                    _infoRow(t('pdf-doc-createur'), info.creator),
                    _infoRow(t('pdf-doc-producteur'), info.producer),
                    _infoRow(t('pdf-doc-creation'), info.creationDate),
                    _infoRow(
                        t('pdf-doc-modification'), info.modDate),
                    const Divider(),
                    if (warnings.isEmpty)
                      Text(t('pdf-doc-risque-ok'),
                          style: const TextStyle(color: Colors.green))
                    else
                      for (final w in warnings)
                        Padding(
                            padding: const EdgeInsets.only(top: 4),
                            /* lot 219: the warning copies like the
                               values, the technical line travels
                               with the fallback families too */
                            child: SelectableText(t(w),
                                style: const TextStyle(
                                    color: Colors.orange,
                                    fontFamilyFallback:
                                        kUserTextFallbackFamilies))),
                    for (final n in notes)
                      Padding(
                          padding: const EdgeInsets.only(top: 4),
                          /* lot 221: the neutral note answers the
                             same selectable text, in grey */
                          child: SelectableText(t(n),
                              style: const TextStyle(
                                  color: Colors.grey,
                                  fontFamilyFallback:
                                      kUserTextFallbackFamilies))),
                    ..._sigRows(t, sigs),
                  ])),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(dialog).pop(),
                    child: Text(t('pdf-defaut-fermer'))),
              ],
            ));
  }

  /* lot 241: the rows of the signatures in the info card: the
     signer, valid or not ( the green shield or the red warning ),
     and the button that trusts the certificate ( its sha256
     fingerprint joins the store of the app ) */
  List<Widget> _sigRows(Translator t, List<PdfSignatureInfo> sigs) {
    if (sigs.isEmpty) {
      return [
        Text(t('pdf-sig-aucune'),
            style: const TextStyle(color: Colors.grey)),
      ];
    }
    return [
      const Divider(),
      Text(t('pdf-sig-titre'),
          style: const TextStyle(fontWeight: FontWeight.bold)),
      for (final s in sigs)
        Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(children: [
              Icon(s.valid ? Icons.verified_user : Icons.gpp_bad,
                  color: s.valid ? Colors.green : Colors.red, size: 18),
              const SizedBox(width: 6),
              Expanded(
                  child: Text(
                      '${t(s.valid ? 'pdf-sig-valide' : 'pdf-sig-invalide')}'
                      ' · ${t('pdf-sig-auteur')}: ${s.signer}',
                      style: const TextStyle(fontSize: kFsLabel))),
              if (!s.trusted)
                TextButton(
                    onPressed: () => _trustCert(s.certFingerprint),
                    child: Text(t('pdf-sig-approuver'))),
            ])),
    ];
  }

  /* lot 241: the signatures of the open file, asked to the worker
     with the fingerprints the user already trusts */
  Future<List<PdfSignatureInfo>> _signaturesOf(
      PdfRenderClient? client, String path) async {
    if (client == null) return const [];
    final trusted = await _trustedCerts();
    try {
      return await client.signatures(path, trusted: [...trusted]);
    } catch (_) {
      return const [];
    }
  }

  /* lot 241: the trust store of the app: the sha256 fingerprints
     of the certificates the user approved, kept in the shared
     preferences of the machine */
  Future<Set<String>> _trustedCerts() async {
    try {
      final sp = await SharedPreferences.getInstance();
      return {...(sp.getStringList('pdf-trusted-certs') ?? const [])};
    } catch (_) {
      return const {};
    }
  }

  Future<void> _trustCert(String fingerprint) async {
    try {
      final sp = await SharedPreferences.getInstance();
      final list = [
        ...(sp.getStringList('pdf-trusted-certs') ?? const <String>[])
      ];
      if (!list.contains(fingerprint)) {
        list.add(fingerprint);
        await sp.setStringList('pdf-trusted-certs', list);
      }
    } catch (_) {
      /* a store that cannot be written changes nothing */
    }
    if (mounted) setState(() {});
  }

  Widget _infoRow(String label, String value) {
    final t = widget.translator;
    return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child:
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
              width: 130,
              child: Text(label,
                  style: const TextStyle(
                      fontSize: kFsLabel, color: Colors.grey))),
          /* lot 219: the value answers a selectable text, the
             title, the author or the keywords copy to the
             clipboard without a retyping. The fallback families
             walk the hanzi and the other scripts of the metadata:
             the title of a manual of Shanghai reads its glyphs
             instead of one tofu box per character */
          Expanded(
              child: SelectableText(
                  value.isEmpty ? t('pdf-doc-vide') : value,
                  style: const TextStyle(
                      fontSize: kFsBody,
                      fontFamilyFallback: kUserTextFallbackFamilies))),
        ]));
  }

  /* lot 187: a risky file warns once per path at its open, the
     worker scans it and the snackbar tells what it found */
  Future<void> _warnIfRisky(String path) async {
    final client = _client;
    if (client == null || _warnedPaths.contains(path)) return;
    _warnedPaths.add(path);
    final info =
        await FetchDocInfoUseCase(workerDocInfo(client)).call(path);
    if (!mounted || info == null) return;
    /* lot 206vingtseptier: the bar of the status speaks for the HIGH
       risk alone ( the encryption, the JavaScript ): a bare open
       action reads low since this lot, most of the guides of the
       brands carry one and it changes the view, never the behaviour
       ( the panel of the informations keeps its note ) */
    if (riskOf(info) != DocRisk.high) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.translator('pdf-doc-avert-ouvert'))));
  }

  /* The pipette ( lot 186 ): one fresh render of the page, the
     pixel under the tap hands its colour to the palette */
  Future<void> _pickColorAt(PdfPageModel m, Offset pos,
      {required Size box, required BoxConstraints constraints}) async {
    final client = _client;
    final path = _docPathOf(m);
    if (client == null || path == null || box.width <= 0) return;
    final psize = _pageSizeOf(m);
    final baseW = psize?[0] ?? 595.0;
    final baseH = psize?[1] ?? 842.0;
    final q = (m.rotation ~/ 90) % 4;
    final dispW = q % 2 == 1 ? baseH : baseW;
    final scale = box.width / dispW;
    final jpeg = await client.renderJpeg(path, m.number, scale,
        rotation: q, invert: false);
    if (jpeg == null || !mounted) return;
    final decoded = img.decodeJpg(jpeg);
    if (decoded == null) return;
    /* the tap is already in display pixels of the render */
    var x = pos.dx.round();
    var y = pos.dy.round();
    if (x < 0) x = 0;
    if (y < 0) y = 0;
    if (x >= decoded.width) x = decoded.width - 1;
    if (y >= decoded.height) y = decoded.height - 1;
    final px = decoded.getPixel(x, y);
    final color = 0xff000000 |
        (px.r.toInt() << 16) |
        (px.g.toInt() << 8) |
        px.b.toInt();
    setState(() => _markColor = color);
  }

  /* The stamp ( lot 186 ): the dialogue asks the words of the
     stamp or the date of the day, the mark frames them at the
     point of the tap */
  Future<void> _askStamp(Translator t, PdfPageModel m, double x,
          double y) =>
      showDialog<String>(
          context: context,
          builder: (context) {
            final controller = TextEditingController();
            return AlertDialog(
              title: Text(t('pdf-outil-tampon')),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                  controller: controller,
                  autofocus: true,
                  decoration:
                      InputDecoration(hintText: t('pdf-tampon-texte')),
                  onSubmitted: (v) => Navigator.of(context).pop(v),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop('__date__'),
                    icon: const Icon(Icons.today),
                    label: Text(t('pdf-tampon-date'))),
              ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(t('annuler'))),
                FilledButton(
                    onPressed: () =>
                        Navigator.of(context).pop(controller.text),
                    child: Text(t('pdf-pages-ecrire'))),
              ],
            );
          }).then((words) {
        if (words is! String || words.trim().isEmpty) return;
        var text = words.trim();
        if (text == '__date__') {
          final now = DateTime.now();
          text =
              '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
        }
        final fs = _markFont;
        final w = (text.length * fs * 0.62 + 12).clamp(60.0, 400.0);
        final h = fs * 1.8;
        setState(() {
          _redoMarks.clear();
          _addMark(PdfMarkModel(
              type: PdfMarkType.stamp,
              page: m.uid,
              x: x,
              y: y,
              w: w,
              h: h,
              text: text,
              color: _markColor,
              fontSize: fs,
              dashed: _dashed));
        });
      });

  /* One mutation of the run ( lot 184 ): the tab wears its dot, the
     global flag wakes the guards of the navigation and of the
     window, the session file follows on a short delay. No setState
     here: the callers already rebuild. */
  void _touch() {
    final c = _cur;
    if (c == null) return;
    c.dirty = true;
    pdfPagesDirty.value = _tabs.any((t) => t.dirty);
    _scheduleAutosave();
  }

  void _scheduleAutosave() {
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) _writeSession();
    });
  }

  /* Every new mark walks through here: the redo pile clears and the
     tab turns dirty */
  void _addMark(PdfMarkModel m) {
    _redoMarks.clear();
    _marks.add(m);
    /* the lot 186: the detailed history records the action */
    _record('pdf-hist-ajouter');
    _touch();
  }

  /* The session file ( lot 184 ): every open tab with its paths,
     its pages and its marks, written atomically */
  Future<void> _writeSession() async {
    final tabs = <Map<String, dynamic>>[];
    for (final tab in _tabs) {
      tabs.add({
        'path': tab.path,
        'base': tab.base,
        'dirty': tab.dirty,
        'docPaths': tab.docPaths,
        'pages': [
          for (final p in tab.pages)
            pageToMap(p.number, p.docIndex, p.uid, p.rotation, p.selected)
        ],
        'marks': [
          for (final m in tab.marks)
            markToMap(
                type: m.type.index,
                page: m.page,
                x: m.x,
                y: m.y,
                w: m.w,
                h: m.h,
                points: m.points,
                text: m.text,
                color: m.color,
                fontSize: m.fontSize,
                dashed: m.dashed)
        ],
        'redoMarks': [
          for (final m in tab.redoMarks)
            markToMap(
                type: m.type.index,
                page: m.page,
                x: m.x,
                y: m.y,
                w: m.w,
                h: m.h,
                points: m.points,
                text: m.text,
                color: m.color,
                fontSize: m.fontSize,
                dashed: m.dashed)
        ],
      });
    }
    await writePdfSession(sessionEncode(tabs));
  }

  /// One saved mark map back to a model, null when it is not one.
  PdfMarkModel? _markFromSaved(dynamic mm) {
    final m = markFromMap(mm);
    if (m == null) return null;
    final ti = (m['t'] as int).clamp(0, PdfMarkType.values.length - 1);
    return PdfMarkModel(
      type: PdfMarkType.values[ti],
      page: m['p'] as int,
      x: m['x'] as double,
      y: m['y'] as double,
      w: m['w'] as double,
      h: m['h'] as double,
      points: (m['pts'] as List).cast<double>(),
      text: m['txt'] as String,
      color: m['c'] as int,
      fontSize: m['fs'] as double,
      dashed: m['d'] == 1,
    );
  }

  /* The session of the last run ( lot 184 ): the app crashed or was
     killed, the tabs come back with their pages, their marks and
     their dot; the temp files of the inserted pages may be gone,
     their pages drop out */
  Future<void> _restoreSession() async {
    if (kIsWeb) return;
    /* lot 197: a window detached from a tab drag opens on its file
       alone, the session belongs to the window it came from */
    if (!pdfSessionRestoreEnabled.value) return;
    try {
      final f = await pdfSessionFile();
      if (!await f.exists()) return;
      final saved = sessionDecode(await f.readAsString());
      if (saved.isEmpty) return;
      var dirtyTabs = 0;
      /* lot 233: the lazy restore. The old road opened every
         document of the session before the first pixel, the
         docinfo scan of three files of 39 mo read a minute of
         clock at every launch. The last valid path opens alone (
         it owns the active tab of the saved session ), the
         others land as closed tabs and their documents open
         behind _openTabDocs on the first walk of the user */
      var active = '';
      for (final st in saved) {
        final path = st['path'];
        if (path is! String || path.isEmpty) continue;
        if (!File(path).existsSync()) continue;
        active = path;
      }
      for (final st in saved) {
        final path = st['path'];
        if (path is! String || path.isEmpty) continue;
        if (!File(path).existsSync()) continue;
        if (path == active) {
          await _openPath(path);
        } else if (!_tabs.any((t) => t.path == path)) {
          /* a closed tab: the strip shows it, its documents open
             on the first walk of the user */
          setState(() {
            _tabs.add(PdfTab(path, pdfFileBaseName(path)));
          });
          _remember(path);
        }
        final matches = _tabs.where((t) => t.path == path).toList();
        if (matches.isEmpty) continue;
        final tab = matches.first;
        final savedPaths =
            ((st['docPaths'] as List?) ?? const []).whereType<String>().toList();
        final savedPages =
            ((st['pages'] as List?) ?? const []).whereType<Map>().toList();
        final docIndexes = [
          for (final p in savedPages) (p['d'] as num?)?.toInt() ?? 0
        ];
        final existing = {
          for (final p in savedPaths)
            if (File(p).existsSync()) p
        };
        final remap = remapRestoredPaths(
            mainPath: path,
            savedPaths: savedPaths.isEmpty ? [path] : savedPaths,
            pageDocIndexes: docIndexes,
            existing: existing);
        final paths = (remap[0] as List).cast<String>();
        final newIndexes = (remap[1] as List).cast<int>();
        tab.docPaths..clear()..addAll(paths);
        final pages = <PdfPageModel>[];
        final keptUids = <int>{};
        for (var i = 0; i < savedPages.length; i++) {
          final di = i < newIndexes.length ? newIndexes[i] : -1;
          final pm = pageFromMap(savedPages[i]);
          if (di < 0 || pm == null) continue;
          pages.add(PdfPageModel(pm['n'] as int,
              docIndex: di,
              uid: pm['u'] as int,
              rotation: pm['r'] as int,
              selected: pm['s'] as bool));
          keptUids.add(pm['u'] as int);
        }
        tab.pages = pages;
        tab.marks
          ..clear()
          ..addAll([
            for (final mm in ((st['marks'] as List?) ?? const []))
              if (_markFromSaved(mm) case final mk?)
                if (keptUids.contains(mk.page)) mk,
          ]);
        tab.redoMarks
          ..clear()
          ..addAll([
            for (final mm in ((st['redoMarks'] as List?) ?? const []))
              if (_markFromSaved(mm) case final mk?)
                if (keptUids.contains(mk.page)) mk,
          ]);
        tab.dirty = st['dirty'] == true;
        if (tab.dirty) dirtyTabs++;
      }
      if (!mounted) return;
      pdfPagesDirty.value = _tabs.any((t) => t.dirty);
      if (_tabs.isNotEmpty) {
        setState(() {});
        if (dirtyTabs > 0 && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(widget.translator('pdf-pages-session-restauree'))));
        }
      }
    } catch (_) {
      /* a broken session never blocks the start */
    }
  }

  /* The confirmation of a dirty tab ( lot 184 ): save the annotated
     export, close without saving, or stay */
  Future<bool> _confirmCloseTab(PdfTab tab) async {
    final t = widget.translator;
    final choice = await showDialog<String>(
        context: context,
        builder: (dialog) => AlertDialog(
              title: Text(t('pdf-pages-fermer-titre')),
              content: Text(t('pdf-pages-fermer-corps')
                  .replaceAll('{name}', tab.base)),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(dialog).pop('cancel'),
                    child: Text(t('annuler'))),
                TextButton(
                    onPressed: () => Navigator.of(dialog).pop('discard'),
                    child: Text(t('pdf-pages-sans-enregistrer'))),
                FilledButton(
                    onPressed: () => Navigator.of(dialog).pop('save'),
                    child: Text(t('enregistrer'))),
              ],
            ));
    if (choice == 'save') {
      final ok = await _exportAnnotated();
      if (!ok) return false;
      tab.dirty = false;
      pdfPagesDirty.value = _tabs.any((t) => t.dirty);
      return true;
    }
    return choice == 'discard';
  }

  /* The sandbox worker starts on the first open ( lot 182 ): the
     child runs under the OS sandbox profile, a worker that cannot
     start ( no sandbox on this machine, the spawn is fail closed
     since the lot 191 ) disables itself for the session and the
     engine answers in the parent like before. The lot 191 adds the
     watch: a confined child that leaves its job is killed. The lot
     218 hands the clock to the respawn policy: every incident (
     a death, a violation, a failed spawn ) walks the schedule (
     1, 2, 4, 8 then 30 s over a window of ten minutes ), more
     incidents than the cap close the sandbox road for the session
     and the app falls back to the in-process render */
  Future<PdfRenderClient?> _ensureClient() async {
    if (_client != null) return _client;
    if (_clientFailed) return null;
    if (_respawns.gaveUp) {
      /* lot 218: the give up may land inside a death or a
         violation, the next attempt closes the road once */
      _giveUpSandbox('too many incidents in the window');
      return null;
    }
    final wait = _respawns.waitBeforeNextSpawn(DateTime.now());
    if (wait > Duration.zero) {
      /* lot 206quatorzecier: a spawn that waits its backoff says
         so, the run sees a road that comes back */
      renderDebugLog('client spawn skipped ( backoff of '
          '${wait.inSeconds} s )');
      return null;
    }
    try {
      final c = await PdfRenderClient.start();
      c.onViolation = _onSandboxViolation;
      c.onDied = _onWorkerDied;
      _client = c;
      /* lot 206quatorzecier: the spawn that lands says so, the
         sandbox road is open. The lot 218 never clears the clock
         on a success: the decay of the window alone forgives an
         old incident, a worker that flaps keeps its backoff */
      renderDebugLog('client spawn ok');
      return _client;
    } catch (e) {
      /* lot 206quatorzecier: the spawn that dies says its reason:
         the missing bundle of the container, the absent native
         sandbox, the wrapper of the platform, the run reads the
         exact leg that broke */
      renderDebugLog('client spawn failed: $e');
      _respawns.recordIncident(DateTime.now());
      if (_respawns.gaveUp) {
        _giveUpSandbox('the spawn failed too often');
      }
      return null;
    }
  }

  /* lot 218: the policy gave up, the sandbox road closes for the
     session ( the pages render in the parent ), the security log
     keeps the reason next to the event log and the user reads the
     snackbar of the fallback */
  void _giveUpSandbox(String reason) {
    if (_clientFailed) return;
    _clientFailed = true;
    renderDebugLog('client spawn gave up: $reason');
    securityLog('pdf render worker gave up ($reason)');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(widget.translator('pdf-sandbox-echec'))));
    }
  }

  /* lot 206: the worker died on its own ( the memory cap of its
     job killed it mid tile, a crash ): a death is no escape, no
     alarm, the client goes and a fresh worker re-opens the
     documents of the tabs. The lot 218 counts the death in the
     respawn policy, a worker that flaps waits its backoff and
     the flood of the instant respawns dies out */
  void _onWorkerDied() {
    logSecurityEvent('pdf render worker died, respawn');
    /* lot 218: the security log keeps the readable twin of the
       event log, the release writes it too */
    securityLog('pdf render worker died, respawn');
    _respawns.recordIncident(DateTime.now());
    /* lot 206quatorzecier: the death lands in the debug log too, a
       spawn that lands and dies right after tells its own story */
    renderDebugLog('worker died on its own, the client respawns');
    final old = _client;
    _client = null;
    if (old != null) unawaited(old.dispose());
    unawaited(_reopenWorkerDocs());
  }

  /* lot 191: the watchdog saw the worker leave its confinement, the
     child is killed, the event lands in the Windows event log and
     the snackbar tells the user, the next open respawns. The lot
     218 counts the violation in the respawn policy ( the snackbar
     stays bounded: too many incidents close the road ) and the
     security log keeps the readable twin of the event log */
  void _onSandboxViolation(String msg) {
    logSecurityEvent('pdf worker sandbox: $msg');
    securityLog('pdf worker sandbox: $msg');
    _respawns.recordIncident(DateTime.now());
    /* lot 206quatorzecier: the violation lands in the debug log
       with its technical line, the run pairs it with the spawn */
    renderDebugLog('worker sandbox violation: $msg');
    final old = _client;
    _client = null;
    if (old != null) unawaited(old.dispose());
    if (mounted) {
      /* lot 206quater: the technical line rides along the
         localized one, the next sighting of the banner tells
         which wall broke instead of a bare label */
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              '${widget.translator('pdf-sandbox-alerte')}\n$msg')));
    }
    /* lot 205: the documents of the tabs lived in the working folder
       of the dead worker, the respawn hands them over again, the
       tiles render again instead of staying broken */
    unawaited(_reopenWorkerDocs());
  }

  /* lot 205: the worker that replaced a dead one re-opens every
     document of the tabs, the copies live in its fresh working
     folder; the backoff of the spawn walks its own clock, the loop
     tries until the client comes back or gives up */
  Future<void> _reopenWorkerDocs() async {
    final paths = _workerDocs.keys.toList();
    if (paths.isEmpty) return;
    for (var attempt = 0; attempt < 6 && mounted; attempt++) {
      final client = await _ensureClient();
      if (client != null) {
        for (final p in paths) {
          /* lot 225: the re-open of a respawn rides the password
             the user already typed, no dialog asks twice */
          final w = await client.open(p, password: _docPasswords[p]);
          if (mounted) {
            setState(() {
              if (w != null) {
                _workerDocs[p] = w;
              } else {
                _workerDocs.remove(p);
              }
            });
          }
        }
        /* the tiles of the dead worker never answer again: the cache
           drops and every page asks its fresh copy */
        if (mounted) setState(() => _jpegCache.clear());
        return;
      }
      await Future<void>.delayed(const Duration(seconds: 5));
    }
  }

  /// The path of the document a page lives in, null when the tab
  /// holds no path for it.
  String? _docPathOf(PdfPageModel m) {
    final c = _cur;
    if (c == null || m.docIndex < 0 || m.docIndex >= c.docPaths.length) {
      return null;
    }
    return c.docPaths[m.docIndex];
  }

  /// The width and height of the page in points, read from the
  /// sandbox worker, null when the worker holds no size for it.
  List<double>? _pageSizeOf(PdfPageModel m) {
    final path = _docPathOf(m);
    if (path == null) return null;
    final w = _workerDocs[path];
    final i = m.number - 1;
    if (w == null || i < 0 || i >= w.sizes.length) return null;
    return w.sizes[i];
  }

  /* The opens of the user files ( lot 225 ): pdfium asks its
     password provider while the empty first attempt refuses, the
     dialog of the app answers, a provider that returns null ends
     the tries and the open dies its honest death. The answer of
     the user walks to the map on success alone, the worker
     re-opens and the second open of the same path never ask
     twice. */
  Future<PdfDocument> _openPdf(String path) async {
    await pdfrxFlutterInitialize();
    var remembered = false;
    String? typed;
    var asked = false;
    final doc = await PdfDocument.openFile(
        path,
        passwordProvider: () async {
          if (!remembered && _docPasswords.containsKey(path)) {
            /* the path opened before, its password answers one
               try alone, a stale memory never loops */
            remembered = true;
            return _docPasswords[path];
          }
          final answer = await _askDocPassword(path, retry: asked);
          asked = true;
          if (answer == null) return null;
          typed = answer;
          return answer;
        });
    /* the closure writes its captured variable, a null check can
       never promote it: a fresh local carries the answer out */
    final given = typed;
    if (given != null) _docPasswords[path] = given;
    return doc;
  }

  /* The password dialog ( lot 225 ): one field without echo, a
     retry note when the previous answer refused. The answer walks
     to pdfium alone, the result line, the logs and the
     diagnostics never see it. */
  Future<String?> _askDocPassword(String path,
      {required bool retry}) async {
    final t = widget.translator;
    final controller = TextEditingController();
    try {
      return await showDialog<String>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(t('pdf-pass-titre')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(pdfFileBaseName(path),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: controller,
                autofocus: true,
                obscureText: true,
                onSubmitted: (v) => Navigator.of(dialog).pop(v),
              ),
              const SizedBox(height: 8),
              Text(
                retry ? t('pdf-pass-erreur') : t('pdf-pass-note'),
                style: const TextStyle(
                    fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(),
              child: Text(t('pdf-defaut-fermer')),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialog).pop(controller.text),
              child: Text(t('pdf-pass-ok')),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  /* The exports still walk the engine in the parent ( the lot 183
     moves them to the pure package ): the documents materialise here,
     only at the export, never during the navigation */
  Future<List<PdfDocument>> _materializeDocs() async {
    final c = _cur;
    if (c == null) return const [];
    await pdfrxFlutterInitialize();
    while (c.docs.length < c.docPaths.length) {
      c.docs.add(await _openPdf(c.docPaths[c.docs.length]));
    }
    return c.docs;
  }

  /* One page on stage ( lot 182 ): the sandbox worker renders it to
     a JPEG, the tile and the zoom show the image; without a worker
     the engine view answers like before */
  /* the boost of the lot 205: the zoom view asks its tile at the
     scale of the zoom, every other view keeps the width it shows */
  Widget _pageView(PdfPageModel m, double targetWidth,
      {double? sharp, int pri = 0}) {
    final path = _docPathOf(m);
    final wdoc = path == null ? null : _workerDocs[path];
    if (_client == null || wdoc == null) {
      /* lot 206quatorzecier: the fallback of the tile road tells
         its missing leg once per page, the zoom counts crops that
         no tile ever asks while the road stays off */
      if (_tileRoadLogged.add('${m.docIndex}|${m.number}')) {
        renderDebugLog('tile road off: client=${_client == null} '
            'doc=${wdoc == null} path=$path');
      }
      if (m.docIndex >= _docs.length) {
        return Container(color: Colors.white);
      }
      return PdfPageView(
        document: _docs[m.docIndex],
        pageNumber: m.number,
        rotationOverride: _rotationOf(m),
        alignment: Alignment.center,
        backgroundColor: Colors.white,
      );
    }
    final i = m.number - 1;
    final size =
        (i >= 0 && i < wdoc.sizes.length) ? wdoc.sizes[i] : const [595.0, 842.0];
    final base = _SandboxPage(
      client: _client!,
      /* the worker answers only for a page with a path: the view
         of the sandbox never runs without one */
      path: path!,
      page: m.number,
      rotation: _rotationOf(m).index,
      pageW: size[0],
      pageH: size[1],
      /* lot 206octier: the base tile stays the page at the width of
         its box, the crop of the visible area rides over it */
      targetWidth: targetWidth,
      budget: _tilePixels,
      cache: _jpegCache,
      cacheLimit: _cacheFloor,
      /* lot 206vingthuitier: the priority rides the queue of the
         single worker: the page on stage first, the neighbour
         behind, the thumbnails last */
      pri: pri,
    );
    if (sharp == null || sharp <= 0) return base;
    /* lot 206vingtseptier: the sharp layer of the zoom is the WHOLE
       page at the scale of the matrix, riding the raw road of the
       worker ( pdfium renders it natively, the parent owns the gpu
       texture ): the budget sits at the ceiling of the tiles, the
       clamp keeps a sane heap on a giant zoom, and the pans of the
       hand never ask anything new */
    return Stack(children: [
      base,
      Positioned.fill(
          child: _SandboxPage(
        client: _client!,
        path: path,
        page: m.number,
        rotation: _rotationOf(m).index,
        pageW: size[0],
        pageH: size[1],
        targetWidth: sharp,
        budget: kMaxTilePixels,
        cache: _jpegCache,
        cacheLimit: _cacheFloor,
        sharpFull: true,
        pri: pri,
        /* lot 206undecier: the answers of the sharp tile walk to
           the pill of the zoom, the read of the run tells the
           road that dies */
        onTile: _cropTile,
        onTileError: _cropTileError,
      )),
    ]);
  }

  /* lot 206octier: the size of the page [m] in display points: the
     axes swap on an odd rotation, the same frame the tiles of the
     worker render */
  (double, double) _displaySizeOf(PdfPageModel m) {
    final path = _docPathOf(m);
    final wdoc = path == null ? null : _workerDocs[path];
    final i = m.number - 1;
    final size = (wdoc != null && i >= 0 && i < wdoc.sizes.length)
        ? wdoc.sizes[i]
        : const [595.0, 842.0];
    final odd = (_rotationOf(m).index & 1) == 1;
    return odd ? (size[1], size[0]) : (size[0], size[1]);
  }

  /* The layer of ink over one page: the painter draws the marks
     in the frame of the display, the gestures answer the tool on
     stage ( the tap of the text writes its words, the drag of the
     shapes draws their box, the freehand follows the finger, the
     select tool taps and moves ). The layer never eats the pinch
     of two fingers: the zoom of the page keeps working under the
     draw */
  Widget _marksLayer(
      Translator t, PdfPageModel m, Size size, BoxConstraints constraints) {
    /* the points of the display: the page counts its points at 72
       dpi, the widget counts its pixels, the scale walks between
       them */
    final psize = _pageSizeOf(m);
    final displayW = ((m.rotation ~/ 90) % 2) == 1
        ? (psize?[1] ?? 842.0)
        : (psize?[0] ?? 595.0);
    final scale = displayW > 0 ? size.width / displayW : 1.0;
    final marks = [
      for (final k in _marks)
        if (k.page == m.uid) k,
      ?_draft,
    ];

      Widget layer = CustomPaint(
        painter: _MarksPainter(
            marks: marks,
            scale: scale,
            selected: _selected,
            theme: Theme.of(context)),
        size: Size.infinite);

    if (_tool == PdfMarkTool.pipette) {
      /* the lot 186: the pipette reads the colour of the page at
         the point of the tap and hands it to the palette */
      layer = GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTapUp: (d) => _pickColorAt(
              m, d.localPosition, box: size, constraints: constraints),
          child: layer);
    } else if (_tool == PdfMarkTool.stamp) {
      /* the lot 186: the stamp asks its words ( or the date ) and
         frames them at the point of the tap */
      layer = GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTapUp: (d) => _askStamp(t, m,
              d.localPosition.dx / scale, d.localPosition.dy / scale),
          child: layer);
    } else if (_tool == PdfMarkTool.text) {
      /* the tap of the text tool asks its words: the dialogue
         writes at the point of the tap, the mark lands under the
         finger */
      layer = GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTapUp: (d) => _askText(t, m,
              d.localPosition.dx / scale, d.localPosition.dy / scale),
          child: layer);
    } else if (_drawing) {
      /* the shapes and the freehand draw under the drag of one
         finger, the draft lives until the finger lifts */
      layer = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (d) => setState(() {
                _drawStart = d.localPosition;
                if (_tool == PdfMarkTool.freehand) {
                  _draft = PdfMarkModel(
                      type: PdfMarkType.freehand,
                      page: m.uid,
                      points: [
                        d.localPosition.dx / scale,
                        d.localPosition.dy / scale
                      ],
                      color: _markColor,
                      dashed: _dashed);
                } else if (_tool == PdfMarkTool.arrow ||
                    _tool == PdfMarkTool.arrow2) {
                /* the arrow keeps its two ends: the head lands
                at the end of the drag, the double arrow heads both */
                _draft = PdfMarkModel(
                type: _tool == PdfMarkTool.arrow2
                    ? PdfMarkType.arrow2
                    : PdfMarkType.arrow,
                page: m.uid,
                dashed: _dashed,
                points: [
                d.localPosition.dx / scale,
                d.localPosition.dy / scale,
                d.localPosition.dx / scale,
                d.localPosition.dy / scale
                ],
                color: _markColor);
                } else if (_tool == PdfMarkTool.polygon) {
                /* the lot 186: the polygon grows its run of points
                   under the finger */
                _draft = PdfMarkModel(
                    type: PdfMarkType.polygon,
                    page: m.uid,
                    points: [
                      d.localPosition.dx / scale,
                      d.localPosition.dy / scale
                    ],
                    color: _markColor,
                    dashed: _dashed);
                } else {
                _draft = PdfMarkModel(
                type: _markTypeOf(_tool),
                page: m.uid,
                color: _markColor,
                dashed: _dashed);
                }
              }),
          onPanUpdate: (d) {
            if (_draft == null) return;
            setState(() {
              if (_tool == PdfMarkTool.freehand ||
                  _tool == PdfMarkTool.polygon) {
                final pts = _draft!.points;
                final x = d.localPosition.dx / scale,
                    y = d.localPosition.dy / scale;
                /* the points of the freehand keep their step: a slow
                   draw never bloats the ink */
                if ((pts[pts.length - 2] - x).abs() >=
                        kMarkFreehandStep ||
                    (pts[pts.length - 1] - y).abs() >= kMarkFreehandStep) {
                  pts..add(x)..add(y);
                }
              } else if ((_tool == PdfMarkTool.arrow ||
                      _tool == PdfMarkTool.arrow2) &&
                  _drawStart != null) {
              final x1 = _drawStart!.dx / scale,
                  y1 = _drawStart!.dy / scale;
              var x2 = d.localPosition.dx / scale,
                  y2 = d.localPosition.dy / scale;
              /* the magnetism ( lot 177 ): the head sticks to the
              frames of the neighbours first, the aim walks to
              its ray of 45 degrees when no frame answers */
              final end = snappedPointToMarks(x2, y2,
                  [for (final k in _marks) if (k.page == m.uid) k]);
              if (end[0] == x2 && end[1] == y2) {
                final ray = snappedLineEnd(x1, y1, x2, y2);
                x2 = ray[0];
                y2 = ray[1];
              } else {
                x2 = end[0];
                y2 = end[1];
              }
              /* the box keeps the square that holds the ends */
              _draft = _draft!.withBox(
                  x: x1 < x2 ? x1 : x2,
                  y: y1 < y2 ? y1 : y2,
                  w: (x2 - x1).abs(),
                  h: (y2 - y1).abs(),
                  points: [x1, y1, x2, y2]);
              _refreshLens(m.uid, d.localPosition);
              } else if (_tool == PdfMarkTool.line &&
                  _drawStart != null) {
              final x1 = _drawStart!.dx / scale,
                  y1 = _drawStart!.dy / scale;
              final x2 = d.localPosition.dx / scale,
                  y2 = d.localPosition.dy / scale;
              /* the magnetism ( lot 177 ): the end sticks to the
              frames of the neighbours first, the aim walks to
              its ray of 45 degrees when no frame answers */
              var end = snappedPointToMarks(x2, y2,
                  [for (final k in _marks) if (k.page == m.uid) k]);
              if (end[0] == x2 && end[1] == y2) {
                end = snappedLineEnd(x1, y1, x2, y2);
              }
              final ex = end[0], ey = end[1];
              _draft = _draft!.withBox(
                  x: x1 < ex ? x1 : ex,
                  y: y1 < ey ? y1 : ey,
                  w: (ex - x1).abs(),
                  h: (ey - y1).abs(),
                  points: [x1, y1, ex, ey]);
              _refreshLens(m.uid, d.localPosition);
              } else if (_drawStart != null) {
              final x1 = _drawStart!.dx / scale,
                    y1 = _drawStart!.dy / scale;
                final x2 = d.localPosition.dx / scale,
                    y2 = d.localPosition.dy / scale;
                _draft = _draft!.withBox(
                    x: x1 < x2 ? x1 : x2,
                    y: y1 < y2 ? y1 : y2,
                    w: (x2 - x1).abs(),
                    h: (y2 - y1).abs());
              }
            });
          },
          onPanEnd: (d) {
            final draft = _draft;
            _hideLens();
            setState(() => _draft = null);
            if (draft == null) return;
            /* the trembles of the hand never leave a dot: the box
               keeps a floor, the freehand keeps its first stretch */
            if (draft.type == PdfMarkType.freehand ||
                draft.type == PdfMarkType.polygon) {
              /* the lot 186: the polygon keeps at least three
                 points, the freehand its first stretch */
              if (draft.points.length >=
                  (draft.type == PdfMarkType.polygon ? 6 : 4)) {
                setState(() {
                  _redoMarks.clear();
                  _addMark(draft);
                });
              }
            } else if (draft.type == PdfMarkType.line ||
                draft.type == PdfMarkType.arrow ||
                draft.type == PdfMarkType.arrow2) {
            /* the flat runs keep their length: an arrow along
            one axis never dies at the floor of the box */
            if (draft.w >= kMarkMinSize || draft.h >= kMarkMinSize) {
            setState(() {
              _redoMarks.clear();
              _addMark(draft);
            });
            }
            } else if (draft.type == PdfMarkType.cloud) {
            /* the lot 186: the cloud keeps its scallops in its
               points at the end of the drag */
            if (draft.w >= kMarkMinSize && draft.h >= kMarkMinSize) {
            setState(() {
              _redoMarks.clear();
              _addMark(draft.withBox(
                  points: cloudPoints(
                      draft.x, draft.y, draft.w, draft.h)));
            });
            }
            } else if (draft.w >= kMarkMinSize && draft.h >= kMarkMinSize) {
            setState(() {
              _redoMarks.clear();
              _addMark(draft);
            });
            }
          },
          onPanCancel: () {
            setState(() => _draft = null);
            _hideLens();
          },
          child: layer);
    } else {
      /* the select tool taps a mark, the drag of a selected mark
         moves it around its page; the lot 205 frees the drag of the
         empty page: without a mark under the selection the pan
         recognizers stay out of the arena and the hand of the
         InteractiveViewer glides the page */
      layer = GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTapUp: (d) {
            final px = d.localPosition.dx / scale,
                py = d.localPosition.dy / scale;
            /* the lot 186: a tap on a link of the document walks to
               its destination or opens its url before any mark */
            final link = _linkAt(m, px, py);
            if (link != null) {
              if (link.destPage != null) {
                final idx = _pages.indexWhere((p) =>
                    p.docIndex == m.docIndex && p.number == link.destPage);
                if (idx >= 0) _zoomTo(idx);
              } else if (link.url != null) {
                /* lot 189: an external url opens only after a
                   confirmation that shows the domain, the domain
                   can be allowed once for all */
                _confirmUrl(link.url!);
              }
              return;
            }
            setState(() {
              PdfMarkModel? hit;
              for (final k in marks) {
                if (k.hits(px, py)) hit = k;
              }
              _selected = hit;
            });
          },
          onPanStart: _selected == null
              ? null
              : (DragStartDetails d) {
                  _drawStart = d.localPosition;
                },
          onPanUpdate: _selected == null
              ? null
              : (DragUpdateDetails d) {
            final s = _selected;
            if (s == null) return;
            final dx =
                (d.localPosition.dx - (_drawStart?.dx ?? 0)) / scale;
            final dy =
                (d.localPosition.dy - (_drawStart?.dy ?? 0)) / scale;
            _drawStart = d.localPosition;
            final moved = s.moved(dx, dy);
            setState(() {
              _redoMarks.clear();
              final i = _marks.indexOf(s);
              if (i >= 0) _marks[i] = moved;
              _selected = moved;
              _refreshLens(m.uid, d.localPosition);
              _touch();
            });
          },
          onPanEnd: _selected == null
              ? null
              : (DragEndDetails d) {
                  _drawStart = null;
                  _hideLens();
                },
          child: layer);
    }
    return layer;
  }

    /* The lens of the precision ( lot 177 ): the boundary of the
     page gives its shot while the drag runs, the capture waits
     its turn, a slow finger never piles the frames */
  Future<void> _refreshLens(int uid, Offset at) async {
    if (_lensBusy) return;
    _lensBusy = true;
    try {
      /* lot 206vingthuitier: the boundary of THE page that draws */
      final ctx = _lensBoundaries[uid]?.currentContext;
      if (ctx == null) return;
      final boundary = ctx.findRenderObject() as RenderRepaintBoundary;
      final shot = await boundary.toImage(pixelRatio: kLensRatio);

      if (!mounted) {
        shot.dispose();
        return;
      }
      final old = _lensShot;
      setState(() {
        _lensShot = shot;
        _lensAt = at;
      });
      old?.dispose();
    } catch (_) {
      /* a capture on a frame that tears down never breaks the
         draw */
    } finally {
      _lensBusy = false;
    }
  }

  /* the finger lifts: the bubble leaves the stage */
  void _hideLens() {
    final old = _lensShot;
    if (old == null && _lensAt == null) return;
    setState(() {
      _lensShot = null;
      _lensAt = null;
    });
    old?.dispose();
  }

  /* The signature ( lot 177 ): the hand writes its ink once, the
     preference keeps the trace, every page takes it back at the
     size the user picks */
  Future<void> _sign() async {
    if (_zoomed == null) return;
    final t = widget.translator;
    if (!_signatureLoaded) {
      _signatureLoaded = true;
      try {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString('pdf-pages-signature');
        if (raw != null && raw.isNotEmpty) {
          _signature = (jsonDecode(raw) as List)
              .map((e) => (e as num).toDouble())
              .toList();
        }
      } catch (_) {
        /* a broken preference never blocks the pad */
      }
    }
    if (!mounted) return;
    if (_signature == null) {
      await _askSignature(t);
      if (_signature != null) _placeSignature(0.32);
      return;
    }
    await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
                title: Text(t('pdf-pages-signature')),
                content: Wrap(spacing: 6, runSpacing: 6, children: [
                  OutlinedButton(
                      onPressed: () {
                        Navigator.of(dialog).pop();
                        _placeSignature(0.22);
                      },
                      child: const Text('S')),
                  OutlinedButton(
                      onPressed: () {
                        Navigator.of(dialog).pop();
                        _placeSignature(0.32);
                      },
                      child: const Text('M')),
                  OutlinedButton(
                      onPressed: () {
                        Navigator.of(dialog).pop();
                        _placeSignature(0.45);
                      },
                      child: const Text('L')),
                  OutlinedButton(
                      onPressed: () {
                        Navigator.of(dialog).pop();
                        _askSignature(t);
                      },
                      child: Text(t('pdf-pages-signature-retenter'))),
                ])));
  }

  /* the pad of the first call: the finger writes its single
     stroke, the save walks the trace into the preference */
  Future<void> _askSignature(Translator t) async {
    const padSize = Size(320, 180);
    final pad = <double>[];
    await showDialog<void>(
        context: context,
        builder: (dialog) => StatefulBuilder(
            builder: (_, redraw) => AlertDialog(
                    title: Text(t('pdf-pages-signature')),
                    content: SizedBox(
                        width: padSize.width,
                        height: padSize.height + 34,
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(t('pdf-pages-signature-aide'),
                                  style: const TextStyle(fontSize: kFsBody)),
                              const SizedBox(height: 6),
                              Expanded(
                                  child: DecoratedBox(
                                      decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: Colors.grey)),
                                      child: GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onPanStart: (d) => redraw(() {
                                                pad
                                                  ..clear()
                                                  ..add(d.localPosition.dx)
                                                  ..add(d.localPosition.dy);
                                              }),
                                          onPanUpdate: (d) => redraw(() {
                                                final x = d.localPosition.dx,
                                                    y = d.localPosition.dy;
                                                if (pad.length >= 2 &&
                                                    ((pad[pad.length - 2] -
                                                                    x)
                                                                .abs() >=
                                                            kMarkFreehandStep ||
                                                        (pad[pad.length - 1] -
                                                                    y)
                                                                .abs() >=
                                                            kMarkFreehandStep)) {
                                                  pad..add(x)..add(y);
                                                }
                                              }),
                                          child: CustomPaint(
                                              painter: _PadPainter(pad),
                                              size: padSize)))),
                            ])),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.of(dialog).pop(),
                          child: Text(t('annuler'))),
                      FilledButton(
                          onPressed: () {
                            Navigator.of(dialog).pop();
                            if (pad.length < 4) return;
                            final norm = <double>[];
                            for (var i = 0; i + 1 < pad.length; i += 2) {
                              norm
                                ..add((pad[i] / padSize.width)
                                    .clamp(0.0, 1.0))
                                ..add((pad[i + 1] / padSize.height)
                                    .clamp(0.0, 1.0));
                            }
                            _signature = norm;
                            SharedPreferences.getInstance().then((prefs) =>
                                prefs.setString('pdf-pages-signature',
                                    jsonEncode(norm)));
                          },
                          child: Text(t('enregistrer'))),
                    ])));
  }

  /* the saved hand lands on the page on stage: the trace keeps
     the ratio of the pad, the mark answers the drag like every
     mark of the stage */
  void _placeSignature(double factor) {
    final sig = _signature;
    final i = _zoomed;
    if (sig == null || i == null || i >= _pages.length) return;
    final m = _pages[i];
    final size = _pageSizeOf(m);
    final turn = (m.rotation ~/ 90) % 2 == 1;
    final displayW =
        turn ? (size?[1] ?? 842.0) : (size?[0] ?? 595.0);
    final displayH =
        turn ? (size?[0] ?? 595.0) : (size?[1] ?? 842.0);
    final w = displayW * factor, h = w / 2;
    final x = (displayW - w) / 2, y = displayH * 0.72 - h / 2;
    final points = <double>[];
    for (var k = 0; k + 1 < sig.length; k += 2) {
      points
        ..add(x + sig[k] * w)
        ..add(y + sig[k + 1] * h);
    }
    final mark = PdfMarkModel(
        type: PdfMarkType.freehand,
        page: m.uid,
        x: x,
        y: y,
        w: w,
        h: h,
        points: points,
        color: kMarkColors.last);
    setState(() {
      _addMark(mark);
      _selected = mark;
    });
  }

/* The helpers of the bar and of the keyboard ( lot 174 ): one
   behaviour answers the button and its shortcut */
  void _pickTool(PdfMarkTool tool) {
    /* the redaction warns once per document: its boxes burn the
       text under them for good in the export, the user opens
       the tool knowing it */
    if (tool == PdfMarkTool.redact && !_warnedRedact) {
      final t = widget.translator;
      showDialog<void>(
          context: context,
          builder: (dialog) => AlertDialog(
                  title: Text(t('pdf-pages-outil-caviardage')),
                  content: Text(t('pdf-pages-caviardage-aide')),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.of(dialog).pop(),
                        child: Text(t('annuler'))),
                    FilledButton(
                        onPressed: () {
                          Navigator.of(dialog).pop();
                          setState(() {
                            _warnedRedact = true;
                            _tool = tool;
                            _selected = null;
                          });
                        },
                        child: Text(t('pdf-pages-caviardage-ok'))),
                  ]));
      return;
    }
    setState(() {
      _tool = tool;
      _selected = null;
    });
  }

  void _undoMark() => setState(() {
    if (_marks.isEmpty) return;
    /* the last mark leaves the stage into the pile of the
       redo: Ctrl + Y drops it back */
    _redoMarks.add(_marks.removeLast());
    _selected = null;
    _touch();
  });

  /* the redo of the lot 176: the pile answers from its top, the
     mark lands back at the end of the stage */
  void _redoMark() => setState(() {
    if (_redoMarks.isEmpty) return;
    final back = _redoMarks.removeLast();
    _marks.add(back);
    _selected = back;
    _touch();
  });

  void _deleteSelected() => setState(() {
        if (_selected == null) return;
        _redoMarks.clear();
        _marks.remove(_selected);
        _selected = null;
        /* the lot 186: the detailed history records the removal */
        _record('pdf-hist-supprimer');
        _touch();
      });

  void _copyMark() {
    if (_selected != null) _markClip = _selected;
  }

  /* the paste drops the copy on the page on stage, the offset
     keeps the paste apart from its original when both live on
     the same page */
  void _pasteMark() {
    final clip = _markClip;
    final i = _zoomed;
    if (clip == null || i == null || i >= _pages.length) return;
    setState(() {
      final dropped = PdfMarkModel(
          type: clip.type,
          page: _pages[i].uid,
          x: clip.x + 12,
          y: clip.y + 12,
          w: clip.w,
          h: clip.h,
          points:
              clip.points.isEmpty ? clip.points : List.of(clip.points),
          text: clip.text,
          color: clip.color,
          fontSize: clip.fontSize,
          dashed: clip.dashed);
      _addMark(dropped);
      _selected = dropped;
    });
  }

  /* The insertions of the lot 174: the blank page writes its
     tiny PDF to a temp file, the engine opens it like any other
     document, the pages of another PDF open the same way. The
     new pages land after the last selected tile, at the end
     when nothing is selected */
  int _insertAt() {
    for (var i = _pages.length - 1; i >= 0; i--) {
      if (_pages[i].selected) return i + 1;
    }
    return _pages.length;
  }

  Future<void> _insertBlank() async {
    final t = widget.translator;
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await pdfrxFlutterInitialize();
      final doc = pw.Document();
      doc.addPage(pw.Page(
          pageFormat: pdfx.PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (c) => pw.SizedBox()));
      final tmp = File(
          '${Directory.systemTemp.path}/lestang-blanc-$_nextUid.pdf');
      await tmp.writeAsBytes(await doc.save(), flush: true);
      /* lot 182: the blank page opens in the worker like any file */
      final client = await _ensureClient();
      WorkerDoc? w;
      if (client != null) {
        w = await client.open(tmp.path);
        if (w != null) _workerDocs[tmp.path] = w;
      }
      PdfDocument? blank;
      if (w == null) blank = await PdfDocument.openFile(tmp.path);
      setState(() {
        if (blank != null) _docs.add(blank);
        _docPaths.add(tmp.path);
        _pages.insert(_insertAt(),
            PdfPageModel(1, docIndex: _docPaths.length - 1, uid: _nextUid++));
        _touch();
      });
      _closeZoom();
    } catch (e) {
      if (mounted) setState(() => _result = '${t('pdf-pages-erreur')} ($e)');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  Future<void> _insertPdf() async {
    final t = widget.translator;
    if (_busy) return;
    final file = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'PDF', extensions: ['pdf'])
    ]);
    if (file == null) return;
    setState(() => _busy = true);
    try {
      await pdfrxFlutterInitialize();
      /* lot 182: the inserted file opens in the worker as well */
      final client = await _ensureClient();
      WorkerDoc? w;
      if (client != null) {
        w = await client.open(file.path,
            password: _docPasswords[file.path]);
        if (w != null) _workerDocs[file.path] = w;
      }
      PdfDocument? doc;
      if (w == null) doc = await _openPdf(file.path);
      /* lot 225: the password of an inserted file walks to the
         worker, the retry keeps the renders inside the sandbox */
      if (w == null &&
          doc != null &&
          _docPasswords.containsKey(file.path) &&
          client != null) {
        w = await client.open(file.path,
            password: _docPasswords[file.path]);
        if (w != null) _workerDocs[file.path] = w;
      }
      final n = w?.pageCount ?? doc!.pages.length;
      setState(() {
        if (doc != null) _docs.add(doc);
        _docPaths.add(file.path);
        _pages.insertAll(_insertAt(), [
          for (var i = 1; i <= n; i++)
            PdfPageModel(i, docIndex: _docPaths.length - 1, uid: _nextUid++)
        ]);
        _touch();
      });
      _closeZoom();
    } catch (e) {
      if (mounted) setState(() => _result = '${t('pdf-pages-erreur')} ($e)');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  PdfMarkType _markTypeOf(PdfMarkTool tool) {
    switch (tool) {
      case PdfMarkTool.rect:
        return PdfMarkType.rect;
      case PdfMarkTool.ellipse:
        return PdfMarkType.ellipse;
      case PdfMarkTool.line:

      return PdfMarkType.line;
      case PdfMarkTool.arrow:
      return PdfMarkType.arrow;
      case PdfMarkTool.highlight:
        return PdfMarkType.highlight;
      case PdfMarkTool.redact:
        return PdfMarkType.redact;
      /* the lot 186 */
      case PdfMarkTool.polygon:
        return PdfMarkType.polygon;
      case PdfMarkTool.cloud:
        return PdfMarkType.cloud;
      case PdfMarkTool.stamp:
        return PdfMarkType.stamp;
      case PdfMarkTool.arrow2:
        return PdfMarkType.arrow2;
      case PdfMarkTool.pipette:
      default:
        return PdfMarkType.freehand;
    }
  }

  /* the dialogue of the text: the words, the size keeps the one of
     the bar, the colour keeps the one of the palette, the mark
     lands at the point of the tap */
  Future<void> _askText(Translator t, PdfPageModel m, double x, double y) =>
      showDialog<String>(
          context: context,
          builder: (context) {
            final controller = TextEditingController();
            return AlertDialog(
              title: Text(t('pdf-pages-outil-texte')),
              content: TextField(
                controller: controller,
                autofocus: true,
                maxLines: null,
                decoration:
                    InputDecoration(hintText: t('pdf-pages-texte-placeholder')),
                onSubmitted: (value) => Navigator.of(context).pop(value),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(t('annuler'))),
                FilledButton(
                    onPressed: () =>
                        Navigator.of(context).pop(controller.text),
                    child: Text(t('pdf-pages-ecrire'))),
              ],
            );
          }).then((words) {
        if (words is! String || words.trim().isEmpty) return;
        setState(() {
          _redoMarks.clear();
          _addMark(PdfMarkModel(
              type: PdfMarkType.text,
              page: m.uid,
              x: x,
              y: y,
              w: 0,
              h: 0,
              text: words,
              color: _markColor,
              fontSize: _markFont));
        });
      });

  /* the true aspect ratio of the page once rotated: the page view
     letterboxes by itself, the ratio keeps the white page from
     stretching on the wide screens */
  double _aspectRatioOf(PdfPageModel m) {
    final size = _pageSizeOf(m);
    final w = size?[0] ?? 595.0;
    final h = size?[1] ?? 842.0;
    final swap = ((m.rotation ~/ 90) % 2) == 1;
    return swap ? h / w : w / h;
  }

  /* Closes the active tab ( lot 180 ): its engine documents die
     with it, the strip lands on a neighbour, an empty strip brings
     the open button back */
  void _close() => _closeTab(_tab);

  /* lot 184: a dirty tab asks before it closes ( save the annotated
     export, close without saving, or stay ) */
  Future<void> _closeTab(int i) async {
    if (i < 0 || i >= _tabs.length) return;
    final tab = _tabs[i];
    if (tab.dirty) {
      final ok = await _confirmCloseTab(tab);
      if (!ok || !mounted) return;
    }
    await _removeTab(i);
  }

  /* lot 197: the removal of a tab without the confirmation, shared by
     the close and the detach into a new window */
  Future<void> _removeTab(int i) async {
    if (i < 0 || i >= _tabs.length) return;
    final tab = _tabs[i];
    _chipKeys.remove(tab.path);
    final old = List.of(tab.docs);
    /* the worker closes the documents of this tab, the cache drops
       their rendered tiles */
    final client = _client;
    if (client != null) {
      for (final p in tab.docPaths) {
        _workerDocs.remove(p);
        unawaited(client.closeDoc(p));
      }
    }
    _jpegCache.removeWhere(
        (k, _) => tab.docPaths.any((p) => k.startsWith('$p|')));
    setState(() {
      _tabs.removeAt(i);
      _tab = tabAfterClose(_tabs.length, i);
      _zoomed = null;
      _result = '';
      _progress = null;
      final oldController = _pageController;
      _pageController = null;
      if (oldController != null) {
        WidgetsBinding.instance
            .addPostFrameCallback((_) => oldController.dispose());
      }
    });
    for (final d in old) {
      d.dispose();
    }
    unawaited(_writeSession());
  }

  /* Walks the strip to another tab: the zoom closes, the editor
     reads the state of the new active tab */
  void _selectTab(int i) {
    if (i < 0 || i >= _tabs.length || i == _tab) return;
    _closeZoom();
    setState(() => _tab = i);
    /* lot 233: the tab of the lazy restore opens its documents
       behind the walk, the user reads the strip at once */
    unawaited(_openTabDocs(_tabs[i]));
  }

  /* lot 233: the documents of a tab of the lazy restore open on
     the first walk of the user. The road stays the proven one of
     _ensureClient ( the engine init, the respawn clock, the
     password of the lot 225 the memory still holds ), it walks
     WITHOUT the ui of the open: the tab already shows, no busy
     pill, no result line. The attempts give the client the time
     of its backoffs, a road that never lands gives up quietly
     and the next walk retries */
  Future<void> _openTabDocs(PdfTab tab) async {
    for (final p in tab.docPaths) {
      if (_workerDocs.containsKey(p)) continue;
      var opened = false;
      for (var attempt = 0; attempt < 6 && !opened; attempt++) {
        if (attempt > 0) {
          await Future<void>.delayed(
              const Duration(seconds: 5));
        }
        if (!mounted) return;
        final client = await _ensureClient();
        if (client == null) continue;
        final w =
            await client.open(p, password: _docPasswords[p]);
        if (w == null) continue;
        opened = true;
        if (!mounted) return;
        setState(() => _workerDocs[p] = w);
      }
    }
  }

  Future<void> _open() async {
    final file = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'PDF', extensions: ['pdf'])
    ]);
    if (file == null) return;
    await _openPath(file.path);
  }

  /* The door of the system files and of the picker ( lots 178 and
     180 ): the command line of the explorer and the second run hand
     their file over, the picker opens a new one; a file already on
     a tab wakes its tab, a new file opens a new tab, the strip shows
     the tabs even when a single one lives */
  Future<void> _openPath(String path) async {
    final t = widget.translator;
    setState(() {
      _busy = true;
      _result = '';
      _progress = null;
    });
    try {
      /* the document API runs before any pdfrx widget builds, the
         engine wants its one time init first */
      await pdfrxFlutterInitialize();
      /* lot 182: the file opens in the sandbox worker, the parent
         never runs pdfium on it; without a worker the engine opens
         in the parent like before */
      final client = await _ensureClient();
      WorkerDoc? wdoc;
      if (client != null) {
        wdoc = await client.open(path,
            password: _docPasswords[path]);
        /* lot 206quatorzecier: the open of the tab tells its road:
           the worker answers or the parent renders alone, the log
           of the run pairs the two legs */
        renderDebugLog('open of the tab: ${wdoc == null
            ? 'the parent answers alone'
            : '${wdoc.pageCount} pages in the worker'}');
        if (wdoc != null) _workerDocs[path] = wdoc;
      }
      PdfDocument? doc;
      if (wdoc == null) doc = await _openPdf(path);
      /* lot 225: an encrypted file handed its password to the
         parent, the worker retries its open with the answer: the
         sandbox keeps the renders of its pages, the parent keeps
         its fallback role alone */
      if (wdoc == null &&
          doc != null &&
          _docPasswords.containsKey(path) &&
          client != null) {
        wdoc = await client.open(path,
            password: _docPasswords[path]);
        if (wdoc != null) _workerDocs[path] = wdoc;
      }
      final pageCount = wdoc?.pageCount ?? doc!.pages.length;
      /* lot 215: the base name walks the shared helper, the local
         strip carried a doubled backslash inside its raw string (
         a literal backslash before the dot, never a match ), the
         tab and the save names showed the extension twice */
      final base = pdfFileBaseName(path);
      var i = tabOfPath(_tabs.map((e) => e.path).toList(), path);
      List<PdfDocument> old = const [];
      setState(() {
        if (i >= 0) {
          final tab = _tabs[i];
          old = List.of(tab.docs);
          tab.docs.clear();
          if (doc != null) tab.docs.add(doc);
          tab.docPaths..clear()..add(path);
          tab.pages = [
            for (var k = 1; k <= pageCount; k++)
              PdfPageModel(k, uid: k)
          ];
          tab.marks.clear();
          tab.redoMarks.clear();
          tab.draft = null;
          tab.selected = null;
        } else {
          final tab = PdfTab(path, base);
          if (doc != null) tab.docs.add(doc);
          tab.docPaths.add(path);
          tab.pages = [
            for (var k = 1; k <= pageCount; k++)
              PdfPageModel(k, uid: k)
          ];
          _tabs.add(tab);
          i = _tabs.length - 1;
        }
        _tab = i;
        _zoomed = null;
        /* lot 206vingtcinqier: every open lands on the first page
           under the vertical band of the thumbnails, whatever the
           saved mode says: the grid in the middle asked its N
           tiles to the worker and the first page waited behind
           them, the pages scroll one under the other and the
           thumbnails of the band walk in alone, the worker answers
           the visible ones first */
        _viewMode = PdfViewMode.continuous;
        _railOpen = true;
        final oldController = _pageController;
        _pageController = null;
        if (oldController != null) {
          WidgetsBinding.instance
              .addPostFrameCallback((_) => oldController.dispose());
        }
      });
      for (final d in old) {
        d.dispose();
      }
      _remember(path);
      /* lot 187: a risky file warns once at its open */
      unawaited(_warnIfRisky(path));
    } catch (e) {
      if (mounted) setState(() => _result = '${t('pdf-pages-erreur')} ($e)');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  /* The registration of the association ( lot 178 ): the keys
     of the registry live under HKCU, no admin password asks
     for its turn, the settings of Windows open on the page
     of the defaults, the click of the user alone signs the
     choice */
  Future<void> _makeDefault() async {
    final t = widget.translator;
    final go = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
                title: Text(t('pdf-pages-defaut')),
                content: Text(t('pdf-pages-defaut-aide')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.of(dialog).pop(false),
                      child: Text(t('annuler'))),
                  FilledButton(
                      onPressed: () => Navigator.of(dialog).pop(true),
                      child: Text(t('pdf-pages-defaut'))),
                ]));
    if (go != true) return;
    final done = await registerPdfReader();
    if (!mounted) return;
    await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
                title: Text(t('pdf-pages-defaut')),
                content: Text(done
                    ? t('pdf-pages-defaut-ok')
                    : t('pdf-pages-defaut-echec')),
                actions: [
                  FilledButton(
                      onPressed: () => Navigator.of(dialog).pop(),
                      child: Text(t('oui'))),
                ]));
  }


  /* The pages of one run: the selection when it holds one page at
     least, every displayed page otherwise */
  List<PdfPageModel> _kept() => exportPages(_pages);

  /* The original export keeps the pages intact: a new pdfium
     document takes the pages of the run one by one, each one
     wrapped in its rotation, the encoder writes a true PDF, the
     vectors and the text of the source never rasterise.
     lot 215: the save keeps the work of the user. The marks on
     the kept pages ride along through the stamper of the annotated
     export ( the rectangles, the texts, the redactions with their
     raster ), a save that dropped them silently lost the work:
     the run of the lot 215 saw a file heavier than its source (
     the re-encode of the pages alone ) without one of the drawn
     rectangles. The dedicated annotated export keeps its own
     button, the main save never writes a degraded file: when the
     stamp refuses, the annotated leg tells the reason and the save
     stops. */
  Future<void> _exportOriginal() async {
    final t = widget.translator;
    final docs = await _materializeDocs();
    if (docs.isEmpty) return;
    final pages = _kept();
    setState(() {
      _busy = true;
      _result = '';
      _progress = null;
    });
    try {
      Uint8List bytes;
      final marked =
          _marks.any((k) => pages.any((m) => m.uid == k.page));
      if (marked) {
        /* _annotatedBytes re-encodes the kept pages and stamps the
           marks on top, its own materialisation of the documents
           answers at once ( the tab holds them already ) */
        final stamped = await _annotatedBytes();
        /* null tells its reason in the result line ( every marked
           page left the run, a refused leg ), the save never
           writes the file without the marks the user drew */
        if (stamped == null) return;
        bytes = stamped;
      } else {
        final out = await PdfDocument.createNew(sourceName: '$_base.pdf');
        try {
          out.pages = [
            for (final m in pages)
              docs[m.docIndex].pages[m.number - 1].rotatedTo(_rotationOf(m))
          ];
          bytes = await out.encodePdf();
        } finally {
          await out.dispose();
        }
      }
      final saved =
          await saveBytes('$_base-${t('pdf-pages-organisé')}.pdf', bytes);
      if (saved && mounted) {
        setState(() => _result =
            '${pages.length} ${t('pdf-pages')} ${t('pdf-pages-enregistré')}');
      }
    } catch (e) {
      if (mounted) setState(() => _result = '${t('pdf-pages-erreur')} ($e)');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  /* The compressed export rasterises the kept pages: every page
     renders at the DPI of the run, the encode writes the JPEG of
     the quality of the run, the assembly of the package pdf glues
     the images on pages of the size of the source. The text
     becomes an image, the file shrinks, the run of the compressor
     answers the same trade */
  Future<void> _exportCompressed() async {
    final t = widget.translator;
    final docs = await _materializeDocs();
    if (docs.isEmpty) return;
    final pages = _kept();
    setState(() {
      _busy = true;
      _result = '';
      _progress = 0.0;
    });
    try {
      final document = pw.Document();
      var done = 0;
      for (final m in pages) {
        final page = docs[m.docIndex].pages[m.number - 1].rotatedTo(_rotationOf(m));
        final jpeg = await _renderJpeg(page);
        document.addPage(pw.Page(
          pageFormat:
              pdfx.PdfPageFormat(page.width, page.height),
          margin: pw.EdgeInsets.zero,
          build: (c) => pw.Center(
              child: pw.Image(pw.MemoryImage(jpeg), fit: pw.BoxFit.cover)),
        ));
        done++;
        if (mounted) {
          setState(() => _progress = done / pages.length);
        }
      }
      final bytes = await document.save();
      final saved =
          await saveBytes('$_base-${t('pdf-compressé')}.pdf', bytes);
      if (saved && mounted) {
        setState(() => _result =
            '${pages.length} ${t('pdf-pages')} ${t('pdf-pages-enregistré')}');
      }
    } catch (e) {
      if (mounted) setState(() => _result = '${t('pdf-pages-erreur')} ($e)');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  /* The annotated export ( lot 172 ): the kept pages assemble the
     same vector way as the original export ( the reorders, the
     rotations and the deletions ride along ), then the marks bake
     into the fresh file as true PDF content: the stamper appends
     its streams to the pages, the file opens in every reader with
     its texts, its shapes and its highlights in place. The marks
     follow their page: the un-rotation walks them from the display
     frame back into the media frame, the y axis flips under them */
  /* The fonts of the annotations read from the assets: the
     manifest lists the files of the folder, the name of the file
     gives the key of the font ( NotoSansSC-Regular.ttf reads as
     NotoSansSC ). A missing folder, a missing manifest or a
     broken font never blocks the export: the Latin keeps its
     Helvetica, the other scripts report at the end. */
  Future<Map<String, Uint8List>> _fontAssets() async {
    final out = <String, Uint8List>{};
    try {
      final manifest =
          jsonDecode(await rootBundle.loadString('AssetManifest.json'))
              as Map<String, dynamic>;
      const prefix = 'assets/fonts/';
      for (final key in manifest.keys) {
        if (!key.startsWith(prefix)) continue;
        final name = key.substring(prefix.length);
        if (name.isEmpty ||
            name.contains('/') ||
            !name.toLowerCase().endsWith('.ttf')) {
          continue;
        }
        final stop = name.indexOf(RegExp(r'[-\[]'));
        final fontKey = stop > 0
            ? name.substring(0, stop)
            : name.substring(0, name.length - 4);
        final data = await rootBundle.load(key);
        out[fontKey] =
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      }
    } catch (_) {
      /* no manifest or no fonts: the pure Latin keeps its path */
    }
    return out;
  }

  /* The annotated run as bytes ( lot 190 ): the kept pages with the
     marks baked in, the same bytes the export saves and the print
     rasterises. Null when there is nothing to bake. */
  Future<Uint8List?> _annotatedBytes() async {
    final t = widget.translator;
    final docs = await _materializeDocs();
    if (docs.isEmpty || (_marks.isEmpty && _annots.isEmpty)) return null;
    final pages = _kept();
    /* lot 239: the annotations of the session join the run only
       when the run is the first document straight ( the page p of
       an annot lands on the kept page p of doc 0 ) */
    final runAnnots = <PdfAnnot>[
      for (final a in _annots)
        if (a.page >= 1 &&
            a.page <= pages.length &&
            pages[a.page - 1].docIndex == 0 &&
            pages[a.page - 1].number == a.page)
          a,
    ];
    if (!pages.any((m) =>
        _marks.any((k) => k.page == m.uid) ||
        runAnnots.any((a) => a.page == m.number && m.docIndex == 0))) {
      /* every marked page left the run: nothing to bake, the run
         keeps its honesty */
      if (mounted) {
        setState(() => _result = t('pdf-pages-marque-hors'));
      }
      return null;
    }
    try {
      /* the fonts of the assets shape the texts of the marks: a
         font the user never downloaded never blocks the export (
         its scripts report at the end, the rest draws ) */
      final encoder = PdfTextEncoder(assets: await _fontAssets());

      /* the redaction of the lot 176 cooks its pages: the pages
         that carry a redaction lose their text for good, the run
         rasterises them at the DPI of the bar ( the image under
         the black boxes answers nothing to any reader ), the
         pages without redaction keep their vectors */
      final redacted = <int>{
        for (final k in _marks)
          if (k.type == PdfMarkType.redact) k.page,
      };
      PdfDocument? rasterDoc;
      File? rasterFile;
      if (redacted.isNotEmpty) {
        final raster = pw.Document();
        for (final m in pages) {
          if (!redacted.contains(m.uid)) continue;
          final page = docs[m.docIndex]
              .pages[m.number - 1]
              .rotatedTo(_rotationOf(m));
          final jpeg = await _renderJpeg(page);
          final boxes = [
            for (final k in _marks)
              if (k.page == m.uid && k.type == PdfMarkType.redact) k,
          ];
          raster.addPage(pw.Page(
              pageFormat: pdfx.PdfPageFormat(page.width, page.height),
              margin: pw.EdgeInsets.zero,
              build: (c) => pw.Stack(fit: pw.StackFit.expand, children: [
                    pw.Image(pw.MemoryImage(jpeg), fit: pw.BoxFit.cover),
                    for (final k in boxes)
                      pw.Positioned(
                          left: k.x,
                          top: k.y,
                          right: page.width - k.x - k.w,
                          bottom: page.height - k.y - k.h,
                          child: pw.Container(color: pdfx.PdfColors.black)),
                  ])));
        }
        rasterFile = File(
            '${Directory.systemTemp.path}/lestang-caviarde-$_nextUid.pdf');
        await rasterFile.writeAsBytes(await raster.save(), flush: true);
        rasterDoc = await PdfDocument.openFile(rasterFile.path);
      }

      /* the stamps of every kept page that carries marks: the
         marks un-rotate by the rotation of the tile ( the display
         turned the page by it, the reader turns the page the same
         way ), the media frame opens under the file rotation of
         the engine page ; the rasterised pages answer in the
         frame of the display, the redaction lives inside their
         image already */
      final stamps = <PdfStamp>[];
      for (var i = 0; i < pages.length; i++) {
        final m = pages[i];
        final pageMarks = [
          for (final k in _marks)
            if (k.page == m.uid) k,
        ];
        if (pageMarks.isEmpty) continue;
        if (redacted.contains(m.uid)) {
          final page = docs[m.docIndex]
              .pages[m.number - 1]
              .rotatedTo(_rotationOf(m));
          final rest = [
            for (final k in pageMarks)
              if (k.type != PdfMarkType.redact) k,
          ];
          if (rest.isEmpty) continue;
          stamps.add(PdfStamp(i + 1,
              pdfMarkContent(rest,
                  pageW: page.width, pageH: page.height,
                  encoder: encoder)));
          continue;
        }
        final engine = docs[m.docIndex].pages[m.number - 1];
        final fileTurns = engine.rotation.index;
        final mediaW = (fileTurns & 1) == 1 ? engine.height : engine.width;
        final mediaH = (fileTurns & 1) == 1 ? engine.width : engine.height;
        final inMedia = [
          for (final k in pageMarks)
            unrotateMark(k, (m.rotation ~/ 90) % 4, mediaW, mediaH),
        ];
        stamps.add(PdfStamp(i + 1,
            pdfMarkContent(inMedia,
                pageW: mediaW, pageH: mediaH, encoder: encoder)));
      }

      final out = await PdfDocument.createNew(sourceName: '$_base.pdf');
      Uint8List bytes;
      try {
        var rasterAt = 0;
        out.pages = [
          for (final m in pages)
            redacted.contains(m.uid)
                ? rasterDoc!.pages[rasterAt++]
                : docs[m.docIndex]
                    .pages[m.number - 1]
                    .rotatedTo(_rotationOf(m))
        ];
        bytes = await out.encodePdf();
      } finally {
        await out.dispose();
      }
      /* the raster leaves with its file: its pages travelled
         into the run */
      await rasterDoc?.dispose();
      final burn = rasterFile;
      if (burn != null) {
        try {
          await burn.delete();
        } catch (_) {}
      }

      /* the subsets of the fonts the marks used ride with the
         stamps: the stamper embeds them once, the texts of the
         languages of the site read in every reader */
      final embeds = encoder.embeds();

      /* the stamp runs off the interface thread: the big files
         never freeze the run */
      final stamped =
          await compute(stampPdfTask, (bytes, stamps, embeds));
      /* lot 239: the native annotations ride the same incremental
         update, one more isolate call for the two */
      final withAnnots = runAnnots.isEmpty
          ? stamped
          : await compute(stampAnnotsTask, (
              stamped,
              [for (final a in runAnnots) a.toMap()],
              const <int>[],
            ));
      _lastMissingFonts = encoder.missingChars.isNotEmpty ||
          encoder.missingFonts.isNotEmpty;
      return withAnnots;
    } catch (e) {
      if (mounted) setState(() => _result = '${t('pdf-pages-erreur')} ($e)');
      return null;
    }
  }

  Future<bool> _exportAnnotated() async {
    final t = widget.translator;
    setState(() {
      _busy = true;
      _result = '';
      _progress = null;
    });
    try {
      final stamped = await _annotatedBytes();
      if (stamped == null) return false;
      final saved = await saveBytes('$_base-${t('pdf-pages-annoté')}.pdf',
          stamped);
      if (saved && mounted) {
        /* the characters no font drew tell the user: nothing drops
           silently, the run keeps its honesty */
        setState(() => _result = _lastMissingFonts
            ? t('pdf-pages-police-manquante')
            : '${_kept().length} ${t('pdf-pages')} '
                '${t('pdf-pages-enregistré')}');
      }
      return saved;
    } catch (e) {
      if (mounted) setState(() => _result = '${t('pdf-pages-erreur')} ($e)');
      return false;
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  /* One page to a JPEG buffer: the render of pdfium at the DPI of
     the run, the encode of the package image at the quality of the
     run, the bytes answer to the compressed export and to the
     JPEG series of the folder */
  Future<Uint8List> _renderJpeg(PdfPage page) async {
    final scale = _dpi / 72.0;
    /* the pixel size of the render grows with the DPI of the
       run, the clamp keeps the giant pages of the PDF posters
       inside a sane buffer */
    final w = (page.width * scale).round().clamp(1, 8192).toInt();
    final h = (page.height * scale).round().clamp(1, 8192).toInt();
    final rendered = await page.render(
        width: w,
        height: h,
        fullWidth: w.toDouble(),
        fullHeight: h.toDouble());
    if (rendered == null) throw Exception('render: ${page.pageNumber}');
    try {
      /* the render hands its pixels over as a plain byte list on
         some engines: the copy feeds the record the encode wants */
      final jpeg = await compute(bgraToJpeg,
          (Uint8List.fromList(rendered.pixels), rendered.width,
              rendered.height, _quality));
      if (jpeg == null) throw Exception('encode: ${page.pageNumber}');
      return jpeg;
    } finally {
      rendered.dispose();
    }
  }

  /* The JPEG export renders every kept page at the chosen DPI, the
     numbers of the series grow one by one and jump over the names
     already taken in the folder, the writes never overwrite */
  Future<void> _exportJpeg() async {
    final t = widget.translator;
    final docs = await _materializeDocs();
    if (docs.isEmpty) return;
    final pages = _kept();
    final dir = await getDirectoryPath(
        confirmButtonText: t('pdf-pages-export-jpeg'));
    if (dir == null) return;
    setState(() {
      _busy = true;
      _result = '';
      _progress = 0.0;
    });
    try {
      final taken = <String>{};
      try {
        for (final entry in Directory(dir).listSync()) {
          taken.add(entry.uri.pathSegments.last);
        }
      } catch (_) {
        /* an empty or silent folder simply starts at 001 */
      }
      var n = firstFreeNumber(taken, _base);
      var done = 0;
      for (final m in pages) {
        final page = docs[m.docIndex].pages[m.number - 1].rotatedTo(_rotationOf(m));
        final jpeg = await _renderJpeg(page);
        await File('$dir/${jpegName(_base, n)}')
            .writeAsBytes(jpeg, flush: true);
        n++;
        done++;
        if (mounted) {
          setState(() => _progress = done / pages.length);
        }
      }
      if (mounted) {
        setState(() =>
            _result = '$done ${t('pdf-pages')} ${t('pdf-pages-enregistré')}');
      }
    } catch (e) {
      if (mounted) setState(() => _result = '${t('pdf-pages-erreur')} ($e)');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }
}

/* One page rendered by the sandbox worker ( lot 182 ): the tile and
   the zoom ask their JPEG at the width they show, the worker bakes
   the rotation of the tile into the pixels, the cache keeps every
   exact size once rendered. The lot 205 walks the width with the
   zoom: the tile re-renders in steps inside the pixel budget, the
   page stays sharp at any zoom */

/* the ceiling of the pixel budget of one tile ( lot 205, the
   budget itself walks with the ram of the machine since the lot
   206bis ): the render of the worker and the decode of the parent
   never cross their budget, a giant zoom keeps the sharpest copy
   the budget allows */
const int kMaxTilePixels = 8 * 1024 * 1024;

/* lot 206vingtseptier: the crop of the visible area of the lots
   206octier to 206vingtcinqier is gone with its class: the zoom
   renders the whole page at the scale of its matrix, the pans of
   the hand never ask a new tile */

/* lot 206octier: the geometry of one page on stage of the zoom: the
   viewport of the zoom area, the frame of the page box in pixels,
   the page in display points. The debounce of the matrix reads it to
   compute the crop of the tile */
class _ZoomGeom {
  final Size area;
  final double boxW;
  final double boxH;
  final double dispW;
  final double dispH;
  const _ZoomGeom(
      {required this.area,
      required this.boxW,
      required this.boxH,
      required this.dispW,
      required this.dispH});
}

class _SandboxPage extends StatefulWidget {
  final PdfRenderClient client;
  final String path;
  final int page;
  final int rotation;
  final double pageW;
  final double pageH;
  final double targetWidth;
  final int budget;
  final Map<String, Uint8List> cache;
  final int cacheLimit;
  /* lot 206vingtseptier: the sharp whole page of the zoom: the raw
     road of the worker ( the bgra of pdfium lands as a gpu texture )
     at the scale of the matrix, the whole page in one tile, the
     pans of the hand never ask a new one */
  final bool sharpFull;
  /* lot 206vingthuitier: the priority in the queue of the worker
     ( 0 the page on stage, 1 the neighbour of the implicit
     scrolling, 2 the thumbnails of the rail ): the single worker
     walks its files by priority, the visible page never waits
     behind a background render */
  final int pri;
  /* lot 206undecier: the answers of the tile report to the pill of
     the zoom ( onTile hands the size in K of the tile that lands,
     onTileError counts the answer that walks back empty ), the
     base tiles answer nobody, the tile of the crop alone tells
     the pill the road that dies: the crop, the worker or the
     encode */
  final void Function(int kb)? onTile;
  final VoidCallback? onTileError;

  const _SandboxPage({
    required this.client,
    required this.path,
    required this.page,
    required this.rotation,
    required this.pageW,
    required this.pageH,
    required this.targetWidth,
    required this.budget,
    required this.cache,
    required this.cacheLimit,
    this.sharpFull = false,
    this.pri = 0,
    this.onTile,
    this.onTileError,
  });

  @override
  State<_SandboxPage> createState() => _SandboxPageState();
}

class _SandboxPageState extends State<_SandboxPage> {
  Uint8List? _jpeg;
  bool _loading = false;
  String? _key;

  /* lot 206douzecier: the gpu texture of the raw crop tile: the
     worker answers the BGRA clip natively rendered, the parent
     owns the decode and the native memory, the old texture leaves
     with the swap */
  ui.Image? _raw;

  /* the content of the tile on stage ( path, page, rotation, lot
     205 ): a sharper copy of the same content swaps in without a
     flash, a different content clears the stage first */
  String _content = '';

  /* the retries of a failed render ( lot 205 ): a worker that dies
     mid tile comes back, the tile tries again, a broken tile never
     sticks to the page */
  int _attempts = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    /* lot 206douzecier: the texture of the last crop leaves with
       the tile, the native memory never outlives the widget */
    _raw?.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _SandboxPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    /* lot 205: a respawned worker hands over a new client, a tile
       left broken by the dead one renders again */
    if (oldWidget.client != widget.client) {
      _key = null;
      _attempts = 0;
    }
    _load();
  }

  void _load() {
    final swap = (widget.rotation & 1) == 1;
    final dispW = swap ? widget.pageH : widget.pageW;
    final dispH = swap ? widget.pageW : widget.pageH;
    if (dispW <= 0 || dispH <= 0) return;
    final content =
        '${widget.path}|${widget.page}|${widget.rotation}';
    /* the tile never crosses the pixel budget ( lot 205, the
       budget walks with the ram of the machine since the lot
       206bis ): the decoded bitmap of the parent and the render
       buffer of the worker stay inside a sane heap */
    double scale = widget.targetWidth / dispW;
    final maxScale = math.sqrt(widget.budget / (dispW * dispH));
    if (scale > maxScale) scale = maxScale;
    final String key = '$content|${(scale * 1000).round()}';
    if (key == _key) return;
    _key = key;
    final sameContent = _content == content;
    _content = content;
    final cached = widget.cache[key];
    if (cached != null) {
      setState(() {
        _jpeg = cached;
        _loading = false;
        _attempts = 0;
      });
      /* lot 206undecier: a tile out of the cache lands like a
         render, the pill of the zoom sees it too */
      widget.onTile?.call(cached.lengthInBytes ~/ 1024);
      return;
    }
    setState(() {
      _loading = true;
      /* the stale tile of the same content stays on stage while its
         sharper copy renders, a different content never shows its
         stale picture */
      if (!sameContent) _jpeg = null;
    });
    /* lot 206douzecier: the crop rides the raw road, the whole
       page keeps the JPEG road: the BGRA clip of the worker lands
       in seconds ( pdfium renders it natively ), the pure Dart
       JPEG of a zoomed crop asked half a minute to minutes of the
       debug VM and never landed inside the window of the client */
    /* lot 206vingtseptier: the sharp whole page rides the raw road
       too ( no crop, the full page at the scale of the zoom ), the
       crops keep their rect */
    /* lot 234: the page on stage walks the raw road even without
       the sharp flag: the pool of the lot 230 renders it on its
       front shard, the raw answer crosses the channel without an
       encode and the page the user looks at lands sooner than its
       jpeg. The neighbours ( pri 1 ) and the rail ( pri 2 ) keep
       the jpeg road of the tile cache of the lot 231 */
    if (widget.sharpFull || widget.pri == 0) {
      widget.client
          .renderRaw(widget.path, widget.page, scale,
              rotation: widget.rotation,
              pri: widget.pri,
              crop: null)
          .then((t) {
        if (!mounted || key != _key) return;
        if (t == null) {
          _tileFailed();
          return;
        }
        _decodeBgra(t).then((img) {
          if (!mounted || key != _key) {
            img?.dispose();
            return;
          }
          if (img == null) {
            _tileFailed();
            return;
          }
          /* lot 206undecier: the tile lands, its size in K walks
             to the pill of the zoom */
          /* lot 206trezecier: the landed raw tile lands in the
             debug log with its size */
          renderDebugLog('raw tile landed ${t.width}x${t.height} ${t.pixels.lengthInBytes} B');
          widget.onTile?.call(t.pixels.lengthInBytes ~/ 1024);
          final old = _raw;
          setState(() {
            _loading = false;
            _raw = img;
            _attempts = 0;
          });
          old?.dispose();
        });
      });
      return;
    }
    widget.client
        .renderJpeg(widget.path, widget.page, scale,
            rotation: widget.rotation, pri: widget.pri)
        .then((j) {
      if (!mounted || key != _key) return;
      if (j == null) {
        _tileFailed();
        return;
      }
      /* the cache keeps a floor: a long zoom never piles the tiles
         of every step ( lot 205 ) */
      if (widget.cache.length > widget.cacheLimit) {
        widget.cache.clear();
      }
      widget.cache[key] = j;
      /* lot 206undecier: the tile lands, its size in K walks to
         the pill of the zoom */
      /* lot 206trezecier: the landed jpeg tile lands in the debug
         log with its size */
      renderDebugLog('jpeg tile landed ${j.lengthInBytes} B');
      widget.onTile?.call(j.lengthInBytes ~/ 1024);
      setState(() {
        _loading = false;
        _jpeg = j;
        _attempts = 0;
      });
    });
  }

  /* lot 206douzecier: the failed answer of a tile walks the same
     road whatever the payload: the pill counts the failure, the
     spaced retries cover the return of the renderer */
  void _tileFailed() {
    /* lot 206undecier: the empty answer counts its failure in the
       pill before the retry */
    /* lot 206trezecier: the failure lands in the debug log with
       its attempt count */
    renderDebugLog('tile failed attempts=$_attempts');
    widget.onTileError?.call();
    setState(() {
      _loading = false;
      /* a render that fails ( the worker died, the document left )
         tries again: lot 206 walks the death of a worker through
         a slow road ( the watchdog sees it in three seconds, the
         respawn and the re-opening of the documents take a few
         more ), the eight spaced retries of the tile cover the
         return of the renderer */
      if (_attempts < 8) {
        _attempts++;
        _key = null;
        Timer(Duration(milliseconds: 500 + _attempts * 500), () {
          if (mounted) _load();
        });
      }
    });
  }

  /* lot 206douzecier: the BGRA buffer of the worker walks to a gpu
     texture, the raster thread owns the copy, a broken buffer
     answers like a failed render */
  Future<ui.Image?> _decodeBgra(PdfRawTile t) {
    final c = Completer<ui.Image?>();
    try {
      ui.decodeImageFromPixels(
          t.pixels, t.width, t.height, ui.PixelFormat.bgra8888,
          (img) => c.complete(img));
    } catch (_) {
      c.complete(null);
    }
    return c.future;
  }

  @override
  Widget build(BuildContext context) {
    /* lot 206octier: the tile of a crop rides over the base tile:
       its waiting shows nothing ( the base tile stays visible under
       it ), a white stage or a broken icon would flash over the
       page */
    /* lot 206vingtseptier: the sharp whole page of the zoom rides
       the rule of the crop ( its waiting shows nothing, the base
       tile stays visible under it ) and it keeps the aspect of the
       page: contain, never fill */
    final overlay = widget.sharpFull;
    return Container(
      color: overlay ? null : Colors.white,
      alignment: Alignment.center,
      /* lot 206douzecier: the raw crop fills its frame ( the box
         of the overlay wears the aspect of the crop ), the bytes
         land as a gpu texture, the base tiles keep their JPEG */
      child: _raw != null
          ? RawImage(
              image: _raw,
              fit: BoxFit.contain)
          : (_jpeg == null
              ? (overlay
                  ? const SizedBox.shrink()
                  : (_loading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.broken_image, color: Colors.grey)))
              : Image.memory(_jpeg!,
                  fit: BoxFit.contain, gaplessPlayback: true)),
    );
  }
}

/* The filled head of one arrow end ( lot 186 ): the double arrow
   reuses it for both ends, the painter mirrors the stream */
void _arrowHead(Canvas canvas, Paint wash, Offset from, Offset to,
    double scale) {
  final v = to - from;
  if (v.distance < 1) return;
  final u = v / v.distance;
  final n = Offset(-u.dy, u.dx);
  const head = 10.0;
  final hs = head * scale;
  final tip = to;
  final base = tip - u * hs;
  final path = Path()
    ..moveTo(tip.dx, tip.dy)
    ..lineTo(base.dx + n.dx * hs * 0.4, base.dy + n.dy * hs * 0.4)
    ..lineTo(base.dx - n.dx * hs * 0.4, base.dy - n.dy * hs * 0.4)
    ..close();
  canvas.drawPath(path, wash);
}

/* The painter of the hits of the search ( lot 186 ): a wash over
   every rect of every occurrence, the current one in a deeper
   orange */
class _HitsPainter extends CustomPainter {
  /* every rect is [ left, top, right, bottom ] in display pixels,
     plus a flag: 1 for the current hit */
  final List<List<double>> rects;

  const _HitsPainter(this.rects);

  @override
  void paint(Canvas canvas, Size size) {
    for (final r in rects) {
      final cur = r.length > 4 && r[4] > 0;
      final p = Paint()
        ..style = PaintingStyle.fill
        ..color = cur ? const Color(0x66ff9800) : const Color(0x44ffeb3b);
      canvas.drawRect(Rect.fromLTRB(r[0], r[1], r[2], r[3]), p);
    }
  }

  @override
  bool shouldRepaint(_HitsPainter old) => !identical(old.rects, rects);
}

/* The painter of the layer of ink: every mark draws in the frame
   of the display, the scale of the page walks its points into
   pixels, the selected mark wears the frame of the theme. The
   painter mirrors the operators of the generator of the marks
   ( the stamp writes the same shapes into the file ) */
class _MarksPainter extends CustomPainter {
  final List<PdfMarkModel> marks;
  final double scale;
  final PdfMarkModel? selected;
  final ThemeData theme;

  const _MarksPainter({
    required this.marks,
    required this.scale,
    required this.selected,
    required this.theme,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = kMarkStroke * scale;
    final wash = Paint()..style = PaintingStyle.fill;

    for (final m in marks) {
      final color = Color(m.color);
      final rect = Rect.fromLTWH(m.x * scale, m.y * scale, m.w * scale,
          m.h * scale);
      /* the lot 186: a dashed mark wears the [4 3] dash array of
         the export, a Paint carries no dash effect in Flutter: the
         dashes are cut out of the measured path */
      final dash = m.dashed;
      switch (m.type) {
        case PdfMarkType.rect:
          stroke.color = color;
          _stroke(canvas, stroke, Path()..addRect(rect), dash);
          break;
        case PdfMarkType.ellipse:
          stroke.color = color;
          _stroke(canvas, stroke, Path()..addOval(rect), dash);
          break;
        case PdfMarkType.line:
          stroke.color = color;
          final line = Path();
          if (m.points.length >= 4) {
            line.moveTo(m.points[0] * scale, m.points[1] * scale);
            line.lineTo(m.points[2] * scale, m.points[3] * scale);
          } else {
            line.moveTo(rect.topLeft.dx, rect.topLeft.dy);
            line.lineTo(rect.bottomRight.dx, rect.bottomRight.dy);
          }
          _stroke(canvas, stroke, line, dash);
          break;
        case PdfMarkType.arrow:
        /* the arrow runs its points tail to head, the filled
        triangle of the head closes the run: the painter
        mirrors the operators of the stream */
        if (m.points.length < 4) break;
        stroke.color = color;
        wash.color = color;
        final tail = Offset(m.points[0] * scale, m.points[1] * scale);
        final tip = Offset(m.points[2] * scale, m.points[3] * scale);
        _stroke(
            canvas,
            stroke,
            Path()
              ..moveTo(tail.dx, tail.dy)
              ..lineTo(tip.dx, tip.dy),
            dash);
        final v = tip - tail;
        if (v.distance < 1) break;
        final u = v / v.distance;
        final n = Offset(-u.dy, u.dx);
        const head = 10.0;
        final hs = head * scale;
        final base = tip - u * hs;
        final path = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(base.dx + n.dx * hs * 0.4, base.dy + n.dy * hs * 0.4)
        ..lineTo(base.dx - n.dx * hs * 0.4, base.dy - n.dy * hs * 0.4)
        ..close();
        canvas.drawPath(path, wash);
        break;
        case PdfMarkType.highlight:
          wash.color = color.withValues(alpha: 0.4);
          canvas.drawRect(rect, wash);
          break;
        case PdfMarkType.redact:
          /* the redaction fills in the plain opaque black: the
             painter mirrors the export, the text under it never
             shows through */
          wash.color = const Color(0xff000000);
          canvas.drawRect(rect, wash);
          break;
        case PdfMarkType.freehand:
          if (m.points.length < 4) break;
          stroke.color = color;
          final path = Path()
            ..moveTo(m.points[0] * scale, m.points[1] * scale);
          for (var i = 2; i + 1 < m.points.length; i += 2) {
            path.lineTo(m.points[i] * scale, m.points[i + 1] * scale);
          }
          _stroke(canvas, stroke, path, dash);
          break;
        /* the lot 186: the polygon closes its run of points */
        case PdfMarkType.polygon:
          if (m.points.length < 6) break;
          stroke.color = color;
          final poly = Path()
            ..moveTo(m.points[0] * scale, m.points[1] * scale);
          for (var i = 2; i + 1 < m.points.length; i += 2) {
            poly.lineTo(m.points[i] * scale, m.points[i + 1] * scale);
          }
          poly.close();
          _stroke(canvas, stroke, poly, dash);
          break;
        /* the lot 186: the cloud scallops around its box, the
           points carry the bumps */
        case PdfMarkType.cloud:
          if (m.points.length < 6) break;
          stroke.color = color;
          final scallop = Path()
            ..moveTo(m.points[0] * scale, m.points[1] * scale);
          for (var i = 2; i + 1 < m.points.length; i += 2) {
            scallop.lineTo(m.points[i] * scale, m.points[i + 1] * scale);
          }
          scallop.close();
          _stroke(canvas, stroke, scallop, dash);
          break;
        /* the lot 186: the double arrow heads both ends */
        case PdfMarkType.arrow2:
          if (m.points.length < 4) break;
          stroke.color = color;
          wash.color = color;
          _stroke(
              canvas,
              stroke,
              Path()
                ..moveTo(m.points[0] * scale, m.points[1] * scale)
                ..lineTo(m.points[2] * scale, m.points[3] * scale),
              dash);
          _arrowHead(canvas, wash,
              Offset(m.points[0] * scale, m.points[1] * scale),
              Offset(m.points[2] * scale, m.points[3] * scale), scale);
          _arrowHead(canvas, wash,
              Offset(m.points[2] * scale, m.points[3] * scale),
              Offset(m.points[0] * scale, m.points[1] * scale), scale);
          break;
        /* the lot 186: the stamp frames its text */
        case PdfMarkType.stamp:
          stroke.color = color;
          _stroke(canvas, stroke, Path()..addRect(rect), dash);
          if (m.text.isNotEmpty) {
            final stp = TextPainter(
                text: TextSpan(
                    text: m.text,
                    style: TextStyle(
                        color: color, fontSize: m.fontSize * scale)),
                textDirection: TextDirection.ltr)
              ..layout();
            stp.paint(canvas,
                Offset((m.x + 4) * scale, (m.y + 3) * scale));
          }
          break;
        case PdfMarkType.text:
          if (m.text.isEmpty) break;
          final tp = TextPainter(
              text: TextSpan(
                  text: m.text,
                  style: TextStyle(color: color, fontSize: m.fontSize * scale)),
              textDirection: TextDirection.ltr)
            ..layout();
          tp.paint(canvas, Offset(m.x * scale, m.y * scale));
          break;
      }
      /* the frame of the selection: the mark on stage answers the
         delete button of the bar */
      if (identical(m, selected)) {
        final frame = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = theme.colorScheme.primary;
        canvas.drawRect(rect.inflate(3 * scale.clamp(0.5, 4.0)), frame);
      }
    }
  }

  /* the screen twin of the [4 3] dash array of the export ( the
     lot 186 ): a Paint carries no dash effect in Flutter, the
     dashes are cut out of the measured path */
  Path _dashed(Path source) {
    final out = Path();
    for (final metric in source.computeMetrics()) {
      var distance = 0.0;
      var draw = true;
      while (distance < metric.length) {
        final len = draw ? 4 * scale : 3 * scale;
        if (draw) {
          out.addPath(
              metric.extractPath(distance, distance + len), Offset.zero);
        }
        distance += len;
        draw = !draw;
      }
    }
    return out;
  }

  /* one stroked shape: the dashed marks walk through the dash
     cutter, the plain ones draw their path as it is */
  void _stroke(Canvas canvas, Paint stroke, Path source, bool dashed) {
    canvas.drawPath(dashed ? _dashed(source) : source, stroke);
  }

  @override
  bool shouldRepaint(_MarksPainter old) =>
      old.scale != scale ||
      old.selected != selected ||
      /* the list builds again at every layer: a mark that moved
         keeps the length of the list, the identity answers it */
      !identical(old.marks, marks);
}
/* The lens of the precision ( lot 177 ): the bubble reads the
   shot of the boundary around the finger, the glass keeps the
   exact word at the triple, the red cross of the centre aims
   it. */
class _LensPainter extends CustomPainter {
  final ui.Image shot;
  final Offset at;
  final bool dark;

  const _LensPainter({
    required this.shot,
    required this.at,
    required this.dark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.width < size.height ? size.width : size.height;
    final glass = Rect.fromLTWH(0, 0, side, side);
    /* the source keeps its centre on the finger: the glass walks
       with the aim, the frame of the shot never runs out */
    var src = Rect.fromCenter(
        center: at * kLensRatio,
        width: side / kLensMag * kLensRatio,
        height: side / kLensMag * kLensRatio);
    final frame =
        Rect.fromLTWH(0, 0, shot.width.toDouble(), shot.height.toDouble());
    if (src.left < frame.left) {
      src = src.shift(Offset(frame.left - src.left, 0));
    }
    if (src.top < frame.top) {
      src = src.shift(Offset(0, frame.top - src.top));
    }
    if (src.right > frame.right) {
      src = src.shift(Offset(frame.right - src.right, 0));
    }
    if (src.bottom > frame.bottom) {
      src = src.shift(Offset(0, frame.bottom - src.bottom));
    }
    canvas.save();
    canvas.clipPath(Path()..addOval(glass));
    canvas.drawImageRect(
        shot,
        src,
        glass,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..isAntiAlias = true);
    canvas.restore();
    /* the red cross of the centre aims the exact word */
    final cross = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xffdc2626);
    final c = glass.center;
    canvas.drawLine(c - const Offset(10, 0), c + const Offset(10, 0), cross);
    canvas.drawLine(c - const Offset(0, 10), c + const Offset(0, 10), cross);
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = dark ? Colors.white : const Color(0xff171717);
    canvas.drawPath(Path()..addOval(glass), border);
  }

  @override
  bool shouldRepaint(_LensPainter old) => old.shot != shot || old.at != at;
}

/* the pad of the signature: the trace of the finger reads in
   the ink of the site */
class _PadPainter extends CustomPainter {
  final List<double> points;

  const _PadPainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 4) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.5
      ..color = const Color(0xff171717);
    final path = Path()..moveTo(points[0], points[1]);
    for (var i = 2; i + 1 < points.length; i += 2) {
      path.lineTo(points[i], points[i + 1]);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_PadPainter old) => old.points != points;
}
