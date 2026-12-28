/* Lot 285: the standalone editor window, the mockup as its own
   software: the shell ( title bar, ribbon, document tabs, rail,
   page area, status bar, backstage ) hosts here, and this screen
   owns what the view never touches: the render worker, the open
   documents, the page cache, the window. The old editor screen is
   archived ( temp/lot-285-old-editor ), this one replaces it.
   Lot 336: the rendered page moved to ui/viewer/rendered_page.dart,
   the screen sheds its first block past 2 500 lines.
   Lot 609: the stage renders the visible area in RAW crops (
   ADR 0017 ): the screen owns the ValueNotifier of the visible
   window the viewer publishes, the page on stage rides the new
   VisiblePage widget, the JPEG road stays the road of the rail
   and of the print dialog and owns its own fit scale (
   overviewScaleOf ), the zoom ceiling walks to 1000 %.
    */

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:flutter/services.dart'
    show HardwareKeyboard, KeyEvent, KeyDownEvent, rootBundle;
import 'package:flutter/material.dart';
import 'package:printing/printing.dart' show Printing;
import 'package:lestang_outils/core/backup.dart' show saveBytesAs;
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/machine_profile.dart'
    show tileBudgetFor, kOverviewTilePixels, overviewScaleOf;
import 'package:lestang_outils/core/memory.dart' show systemMemory;
import 'package:lestang_outils/core/os_sandbox/image_worker_client.dart';
import 'package:lestang_outils/core/os_sandbox/image_worker_protocol.dart'
    show ImageSandboxOptions;
import 'package:lestang_outils/image_convert/image_convert_plan.dart';
import 'package:lestang_outils/pdf_format/pdf_image_page.dart';
import 'package:lestang_outils/core/pdf_default.dart'
    show registerPdfReader;
import 'package:lestang_outils/core/pdf_names.dart';
import 'package:lestang_outils/render_worker/page_type_repair.dart'
    show repairPageTypeBytes;
import 'package:lestang_outils/render_worker/pdf_client_flight.dart'
    show ClientStartFlight;
import 'package:lestang_outils/render_worker/pdf_render_client.dart'
    show PdfRenderClient, PdfRenderClientReads, renderDebugLog;
import 'package:lestang_outils/render_worker/pdf_tile_cache.dart'
    show TileLru;
import 'package:lestang_outils/shared/mock_spinner.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_annot_meta.dart'
    show annotAuthor, pdfAnnotDateTz;
import 'package:lestang_outils/pdf_editor/model/pdf_mark_annots.dart'
    show annotsFromMarks, importAnnotsTask;
import 'package:lestang_outils/pdf_editor/model/comment_thread_annots.dart'
    show readThreadNotesTask, threadsFromSeatNotes, threadWorthSaving;
import 'package:lestang_outils/pdf_editor/model/mark_defaults.dart'
    show MarkDefaults, kMarkDefaultsPrefKey, markDefaultsDecode,
        markDefaultsEncode;
import 'package:lestang_outils/pdf_editor/model/mark_runs.dart'
    show PdfMarkRun, PdfRunStyleDelta, runsFromMaps;
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart'
    show PdfMarkModel, PdfMarkType;
import 'package:lestang_outils/pdf_editor/model/comment_threads.dart'
    show CommentPanelActions, CommentThreadsStore, PdfThreadKind,
        threadKindOfMark;
import 'package:lestang_outils/pdf_editor/ocr/ocr_pool.dart'
    show OcrWorkerPool;
import 'package:lestang_outils/pdf_editor/ocr/ocr_client.dart'
    show OcrWorkerClient;
import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_progress.dart'
    show OcrRealignProgressSnapshot, OcrRealignProgressTracker;
import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_walk.dart'
    show OcrRealignWalk, OcrRealignWalkSummary;
/* Lot 523: the direct DCT road of the realign reads the budgets and the
   eligibility gate of the plan, the quality of the final JPEG reads the
   90 of the road as its default. Lot 525: the gate of the direct road
   walks the native policy core, the /Decode guard of the inverted scans
   answers there. */
import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_plan.dart'
    show kRealignJpegQuality, realignDirectRoadEligible;
/* lot 479: the scale of the raster of a page, read from its size and
   from the two budgets of the reference, never a frozen 300 dpi */
import 'package:lestang_outils/pdf_editor/ocr/ocr_raster.dart'
    show kOcrRasterDpi, ocrRasterScale;
import 'package:lestang_outils/pdf_editor/ui/dialogs/ocr_languages_dialog.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_protocol.dart'
    show OcrWorkerWord;
import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart'
    show PageOcrWord, ocrEndKey, ocrKeepConfident, ocrPagesToWalk,
    ocrPageText, ocrWalkEnd, ocrWordToPage;
import 'package:lestang_outils/pdf_format/pdf_stamper.dart'
    show inspectPdfRealignPagesTask, readDocMdp, readPageOrigins,
        readPageRotations, readSignaturesRaw, realignDirectJpegTask,
        replacePdfPagesWithJpegTask,
        saveRewriteTask, stampAnnotsSaveTask, stampSaveInfoTask;

import 'package:lestang_outils/pdf_editor/model/pdf_permissions.dart'
    show EditorPermissions, editorPermissionsOf, permissionRefusalKeyOf;
import 'package:lestang_outils/pdf_editor/model/save_policy.dart'
    show savePolicyOf;
import 'package:lestang_outils/pdf_editor/model/signature_status.dart'
    show sigStatusOf;
import 'package:lestang_outils/pdf_format/pdf_fonts.dart'
    show PdfFontException, PdfTtfFont, PdfTextEncoder, pdfCp1252;
import 'package:lestang_outils/pdf_format/pdf_annots.dart'
    show PdfAnnot, PdfSeatNote;
import 'package:lestang_outils/pdf_editor/ui/dialogs/'
    'print_selection_dialog.dart'
    show PdfPrintSelectionDialog;
import 'package:lestang_outils/pdf_editor/ui/dialogs/close_confirm.dart'
    show docHasUnsavedChanges, showCloseConfirm;
import 'package:lestang_outils/pdf_editor/io/draft_files.dart'
    show deleteDraft, draftExists, draftPathOf, writeDraft;
import 'package:lestang_outils/pdf_editor/io/edit_temp_files.dart'
    show deleteEditTempFile, isEditTempFile, purgeEditTemps;
import 'package:lestang_outils/pdf_editor/io/file_lock.dart'
    show FileWriteLock;
import 'package:lestang_outils/pdf_editor/model/editor_signals.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor/model/side_buttons.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/comment_row.dart'
    show PdfCommentRow;
import 'package:local_notifier/local_notifier.dart';
import 'package:window_manager/legacy.dart' show windowManager;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart'
    show SearchHit, OutlineRow, flattenOutline, kRecentPrefKey,
        recentAdd, recentDecode, recentEncode, recentRemove;

import 'ui/dialogs/file_backstage.dart';
import 'ui/dialogs/client_start_gate.dart';
import 'ui/dialogs/realign_progress_dialog.dart';
import 'ui/dialogs/realign_options_dialog.dart';
import 'package:lestang_outils/shared/dialogs/dialogs.dart'
    show showSharedConfirm, showSharedMessage;
import 'ui/dialogs/editor_boxes.dart'
    show showPdfEditorComment, showPdfEditorPassword;
import 'ui/dialogs/color_palette_dialog.dart';
import 'ui/viewer/marks_overlay.dart';
import 'model/editor_shortcuts.dart';
import 'model/marks_store.dart';
import 'model/pages_assemble.dart' show assemblePagesTask;
import 'model/realign_undo.dart'
    show RealignUndoState, cloneRealignOcrWords;
import 'model/page_undo_stack.dart';
import 'model/pages_store.dart';
import 'io/export_tasks.dart';
import 'package:lestang_outils/pdf_format/pdf_pages_model.dart'
    show firstFreeNumber, jpegName;
import 'ui/doctabs/doc_tabs.dart';
import 'ui/rail/side_rail.dart';
import 'ui/shell/pdf_editor_shell.dart';
import 'ui/titlebar/pdf_titlebar.dart' show kDesktopWindow;
import 'ui/viewer/pdf_viewer.dart';
import 'ui/viewer/rendered_page.dart';
import 'ui/viewer/ocr_text_layer.dart';

part 'screen_ocr.dart';
part 'screen_io.dart';

/// One open document of the tab strip.
class _EditorDoc {
  _EditorDoc(this.path, this.name, this.pageCount, this.sizeLabel, this.sizes,
      {this.isProtected = false, this.readOnly = false, this.lock,
       this.crypt,
       String author = ''})
      : currentPage = 1,
        sel = List.filled(pageCount, false),
        marks = MarksStore(author: author),
        /* lot 332: every document owns its ONE undo history, the
           marks and the page operations share the list, the
           temps of one tab never leak into another */
        history = DocHistory(
            onDropTemp: (p) => unawaited(deleteEditTempFile(p))),
        threads = CommentThreadsStore(author: author),
        realignUndo = RealignUndoState(
            pageIds: List<int>.generate(pageCount, (i) => i + 1));

  /* lot 288: the path moves when a page operation rebuilds the
     document into a temp file. Lot 326: a save that adopts its
     file renames the document, the title bar and the tab follow */
  String path;
  String name;
  int pageCount;
  String sizeLabel;
  List<List<double>> sizes;
  int currentPage;
  bool modified = false;
  final MarksStore marks;

  /// Lot 419: the comment threads of the document, their own
  /// store the way the marks own theirs.
  final CommentThreadsStore threads;
  int savedMarks = 0;

  /// Lot 332: the unified undo history of the document.
  final DocHistory history;

  /// Lot 511: stable page identities and exact pre-realign snapshots.
  /// The set owns every temporary snapshot until this tab closes, even
  /// when a later history step no longer references one of them.
  RealignUndoState realignUndo;
  final Set<String> realignSnapshotPaths = <String>{};

  /// Opened through a password ( lot 291 ).
  bool isProtected;

  /// Lot 367: the crypt report of the open answer ( the scheme,
  /// the permissions, the open mode ), null when the file carries
  /// no readable /Encrypt. The password never rides it.
  Map<String, dynamic>? crypt;

  /// Lot 371: the signature status of the open document ( 'none',
  /// 'valid', 'partial' ), read on the ORIGINAL bytes: an encrypted
  /// file verifies its signature on the encrypted original, the
  /// decrypted sandbox copy breaks the ByteRange.
  String sigStatus = 'none';

  /// Lot 472: true when the file carries a certification signature
  /// ( /Perms /DocMDP ). The lot 471 removed the confusion of the
  /// lot 371: a certificate ENCRYPTION ( Adobe.PubSec / PPKLite ) is
  /// a lock, not a certification, and only the statement of the
  /// signature forces the incremental save.
  bool certified = false;

  /// Lot 472: the level of the certification signature ( 0 none,
  /// 1 no change, 2 the forms and the signatures, 3 the annotations
  /// too ), ISO 32000-2, 12.8.2.2.
  int docMdp = 0;

  /// Lot 472: what the document lets the editor do: the /P of its
  /// /Encrypt ( lifted by the owner password ) and the certification
  /// that no password lifts. The ribbon and the save read it.
  EditorPermissions perm = const EditorPermissions.free();

  /// Lot 354: the original refuses its write today ( a lock, an
  /// attribute, a permission ), the status bar answers its read
  /// only badge.
  bool readOnly;

  /// Lot 355: the probe found the write back, the badge turns
  /// clickable until the reload answers.
  bool freed = false;

  /// Lot 359: the deny-write handle of the session, the writers
  /// of the other programs answer a sharing violation while the
  /// tab lives, the release walks with the close.
  FileWriteLock? lock;

  /// Lot 363: the network home the tab left behind, armed only
  /// when it answered unreachable ( the watcher of the server
  /// come back walks it ).
  String? strandedFrom;

  /// The selection flag of every page tile ( lot 288 ).
  List<bool> sel;

  /// Lot 400: the OCR words of the pages the recognition walked,
  /// their boxes in the points of the page: the selectable text
  /// layer of the viewer reads them where the page printed them.
  final Map<int, List<PageOcrWord>> ocrWords =
      <int, List<PageOcrWord>>{};

}

/* Lot 311: the temp files of the page walks answer by their
   prefix, the original file of the user never wears it. Lot 317:
   the prefix, the delete and the startup purge live in
   edit_temp_files.dart. */

/// The standalone editor screen, the mockup's whole window.
class PdfEditorScreen extends StatefulWidget {
  const PdfEditorScreen(this.translator,
      {super.key,
      this.onOpenTools,
      this.onLanguageChanged,
      this.onThemeModeChanged,
      this.initialThemeMode = 'system'});

  final Translator translator;
  final void Function()? onOpenTools;
  final void Function(String lang)? onLanguageChanged;
  final void Function(String mode)? onThemeModeChanged;

  /// Lot 425: the mode the window was built with ( light, dark,
  /// system ), so the first tap of the theme button walks to the
  /// NEXT mode of the cycle instead of guessing from a default.
  final String initialThemeMode;

  @override
  State<PdfEditorScreen> createState() => _PdfEditorScreenState();
}

class _PdfEditorScreenState extends State<PdfEditorScreen>
    implements PdfEditorActions {

  /* lot 357: the extensions of the part files never touch the
     protected setState of the State on their own, this door
     hands the rerender to them */
  void _rerender(VoidCallback fn) => setState(fn);
  PdfRenderClient? _client;
  /* lot 490: the start of the pool is one single flight, the gate
     lives in render_worker/pdf_client_flight.dart */
  late final _clientFlight =
      ClientStartFlight<PdfRenderClient>(_startClient);

  /* lot 339: the pool of the confined OCR workers of the convert
     tab, one warm worker carries the session, a second spawns
     only under a backlog, the models never load in this process */
  OcrWorkerPool? _ocr;

  /* lot 350: the id of the pack the recognition walks ( null
     answers the socle ), the pool dies on a change of the pick */
  String? _ocrPackId;

  final List<_EditorDoc> _docs = [];
  int _active = -1;

  /* lot 430: the digits of the Ctrl+1 to Ctrl+9 walk live in the
     table of the shortcuts ( kDocSlotKeys and kDocPadSlotKeys of
     model/editor_shortcuts.dart ), the screen reads them through
     docSlotOf like every other chord of the window. */

  /* lot 430: the search of the document lives in the box of the
     title bar now ( the bandeau that opened under the strip of the
     tabs walked out ). The screen owns the pair of the field, the
     hits of the query and the rank of the hit the stage shows; the
     box of the bar owns the words and the tail. */
  final TextEditingController _findCtrl = TextEditingController();
  final FocusNode _findFocus = FocusNode();
  List<SearchHit> _findHits = const <SearchHit>[];
  int _findAt = 0;

  bool _backstage = false;
  bool _busy = false;

  /// Lot 509: one realign run owns its measured dialog and cancellation door.
  int _realignRun = 0;
  ValueNotifier<OcrRealignProgressSnapshot>? _realignProgress;
  VoidCallback? _realignCancel;

  /// Lot 501: temporary wheel mode of the test branch. The status bar
  /// selector changes it without rebuilding the render worker.
  WheelScrollMode _wheelMode = WheelScrollMode.impulse;

  /// Lot 425: the theme mode of the window, read from the caller at
  /// the boot ( light, dark, system ) and walked by the button.
  String _themeMode = 'system';

  /* lot 328: the observables of the interaction state, the
     retained UI of the mature software: the zones of the shell
     subscribe to the aspects they draw alone, a walk of the zoom
     slider never rebuilds the ribbon. The defaults carry the old
     fields ( the continuous layout, the rail on, the thumbnails
     panel, the home tab ) */
  final EditorSignals _signals = EditorSignals();

  /* lot 326: the anchor of the Shift tap of the rail, the plain
     tap of a tile seats it */
  int _selAnchor = 0;

  /* lot 290: the outline of the rail, the recently opened files
     of the backstage. The search bar lives in the signals now
     ( lot 328 ). */
  List<OutlineRow>? _outline;
  List<String> _recents = const [];

  /// The author the annotations wear ( /T ): the preference
  /// pdf-annot-author when set, the machine account otherwise.
  String _author = '';

  /* lot 347: the frozen criteria of the Définir par défaut, the
     next marks are born with them ( the prefs of a past session
     walk back at the start ) */
  MarkDefaults _markDefaults = const MarkDefaults();

  /// The debounced write of the author preference ( the field of
  /// the General section types, the disk writes once the typing
  /// rests ).
  Timer? _authorTimer;

  /// Lot 321: the automatic draft. Lot 322 calms the timer to
  /// five minutes, the key of the last write ( path and stacks )
  /// skips the walks nothing changed.
  Timer? _draftTimer;
  String? _draftKey;

  /// Lot 355: the probe of a read only document, one polite pass
  /// asks the file whether its write came back.
  Timer? _readOnlyProbe;

  /* lot 364: the watcher of the homes a save left behind, one
     polite pass each minute by stranded tab */
  Timer? _strandedProbe;
  bool _strandedBusy = false;

  double _viewW = 1200;
  double _viewH = 800;

  /* lot 299: the clipboard of the editor. Two kinds live here:
     the tiles the rail selected ( references of pages ) and the
     mark the stage selected. The last copy wins: the paste walks
     the kind the last copy froze. */
  List<PageRef> _pageClip = [];
  bool _pageClipLast = false;

  /* lot 331: the marks clip lives beside the pages clip, one
     clipboard for every document of the tabs: a copy in one tab
     answers the paste of another. */
  MarksClipboard? _markClip;

  /// The rendered pages, keyed by path|page|scale, under the
  /// byte budget of the machine ( lot 342, the road of the tile
  /// budget of the lot 242: the LRU drops the page the user
  /// left first, the walk of a thousand pages keeps its air ).
  final TileLru _pageCache =
      TileLru(budgetBytes: tileBudgetFor(_machineRamMb()));

  /// Lot 609: the visible window of the stage, page-local rects in
  /// logical pixels published by the viewer after every travel (
  /// ADR 0017 ). The raw cells of [VisiblePage] listen: the window
  /// tells the grid what to render and what to evict, the memory
  /// follows the viewport the way Chrome's tiling does.
  final ValueNotifier<Map<int, Rect>?> _stageVisible =
      ValueNotifier(null);

  /// The ram of the machine in megabytes, null where the platform
  /// keeps its memory silent.
  static int? _machineRamMb() {
    final m = systemMemory();
    return m == null ? null : m.totalBytes ~/ (1024 * 1024);
  }

  _EditorDoc? get _doc => _active >= 0 && _active < _docs.length
      ? _docs[_active]
      : null;

  @override
  void initState() {
    super.initState();
    /* lot 425: the theme mode of the window walks in from the
       caller, the first tap of the button lands on the next one */
    _themeMode = widget.initialThemeMode;
    HardwareKeyboard.instance.addHandler(_onKey);
    /* lot 430: the frame of the box of the search glows while the
       caret sits in it, the signal follows the focus of the field */
    _findFocus.addListener(_onFindFocus);
    /* lot 317: the orphans a crash left behind walk off the disk
       at the start ( older than a day, the temps another window
       holds stay ), the walk never blocks the boot */
    unawaited(purgeEditTemps());
    /* lot 383: the pool builds WHILE the start panel paints: the
       pre-warm of the open only rode the browsing of the picker,
       a file dropped on the window or walked out of the recents
       still paid the sandbox spawns between the click and the
       password box; the screen mounts at the boot of the app, so
       the workers live long before the first open asks them */
    unawaited(_ensureClient());
    /* lot 321: the draft timer walks, lot 322 calms the walk to
       five minutes ( the cadence of the market, a heavy file
       never pays the disk twice a minute ), a crash costs
       minutes instead of the session */
    _draftTimer = Timer.periodic(
        const Duration(minutes: 5), (_) => unawaited(_autosaveDraft()));
    unawaited(SharedPreferences.getInstance().then((sp) {
      if (!mounted) return;
      setState(() {
        _author = annotAuthor(pref: sp.getString('pdf-annot-author'));
        _recents =
            recentDecode(sp.getString(kRecentPrefKey) ?? '');
        _markDefaults =
            markDefaultsDecode(sp.getString(kMarkDefaultsPrefKey) ?? '');
      });
    }));
  }

  /* lot 298: Escape cancels the inline editing of a text box (
     the words walk back, a fresh empty box drops ) or drops the
     selection, the Suppr key removes the selected object. The
     handler answers whatever holds the caret, the editor owns no
     focus plumbing of its own. */
  bool _onKey(KeyEvent e) {
    if (e is! KeyDownEvent) return false;
    /* lot 490: the startup gate is modal for the keyboard too. The
       HardwareKeyboard handler sits above the widget tree, so the
       barrier alone cannot stop a shortcut from opening a file or
       closing a document while the pool is starting. */
    if (_clientFlight.pending != null && !_clientFlight.done) return true;
    /* lot 491: a busy walk is modal too, but a password or print
       route above the screen keeps its own keyboard input. */
    if (_busy && (ModalRoute.of(context)?.isCurrent ?? true)) return true;
    /* lot 326: the debug journal wants the keys of the window as
       well, every key down of the editor answers here, the words
       of a text field included */
    pdfViewLog('key down ${e.logicalKey.debugName ?? '?'}');
    /* lot 430: this handler no longer names a key. The table of the
       chords ( model/editor_shortcuts.dart ) answers which COMMAND
       the key carries with the modifiers down at that moment ( the
       primary modifier of the platform: Ctrl on Windows and Linux,
       Cmd on the Mac, where Ctrl stays read as well ), and every
       branch below answers one command. A remap is an edit of that
       one table, never a walk through this file. */
    final hw = HardwareKeyboard.instance;
    final cmd = commandOf(e.logicalKey,
        ctrl: hw.isControlPressed,
        shift: hw.isShiftPressed,
        alt: hw.isAltPressed,
        meta: hw.isMetaPressed,
        isMac: editorIsMac);
    if (cmd == null) return false;
    final editing = _signals.editingText.value;
    /* lot 430: the field of the search lives in the title bar, in
       the very window whose keys this handler reads. While the caret
       sits in it the field keeps the gestures of a text field ( the
       arrows, the Suppr, the clipboard, the undo, the two keys of
       the zoom ) and the screen keeps the commands of the window (
       Ctrl+O, Ctrl+S, Ctrl+F, the tabs ). Escape leaves the field. */
    if (_findFocus.hasFocus) {
      if (cmd == EditorCommand.escape) {
        _findFocus.unfocus();
        return true;
      }
      if (cmd == EditorCommand.find) {
        /* Ctrl+F in the field puts the caret on the whole query */
        _selectAllFind();
        return true;
      }
      if (_findOwnsKey(cmd)) return false;
    }
    /* lot 323: Ctrl+O answers even an empty stage, the open dialog
       of the start panel walks out */
    if (!editing && cmd == EditorCommand.openFile) {
      unawaited(open());
      return true;
    }
    if (!editing) {
      /* lot 424: the keys of every desktop editor. Ctrl+W closes the
         tab, Ctrl+Shift+S saves under another name and Ctrl+P prints
         ( the browsers and Word answer them the same way ). */
      if (cmd == EditorCommand.closeDocument) {
        if (_doc != null) unawaited(closeDocument());
        return true;
      }
      if (cmd == EditorCommand.saveAs) {
        if (_doc != null) unawaited(saveAs());
        return true;
      }
      if (cmd == EditorCommand.printDocument) {
        if (_doc != null) unawaited(printDocument());
        return true;
      }
      if (cmd == EditorCommand.save) {
        unawaited(save());
        return true;
      }
      /* lot 323 and lot 430: Ctrl+F lands in the field of the search
         of the title bar, the ONE door of the search ( the bandeau
         that opened under the strip of the tabs walked out ) */
      if (cmd == EditorCommand.find) {
        toggleSearch();
        return true;
      }
      if (cmd == EditorCommand.copy) {
        _copySelection();
        return true;
      }
      if (cmd == EditorCommand.cut) {
        _cutSelection();
        return true;
      }
      if (cmd == EditorCommand.paste) {
        _pasteSelection();
        return true;
      }
      if (cmd == EditorCommand.undo) {
        undoMark();
        return true;
      }
      if (cmd == EditorCommand.redo) {
        redoMark();
        return true;
      }
      /* lot 424: the fold of the ribbon owns Ctrl+F1 */
      if (cmd == EditorCommand.toggleRibbon) {
        _signals.ribbonOpen.value = !_signals.ribbonOpen.value;
        _signals.ribbonTransient.value = false;
        return true;
      }
      /* lot 424: Ctrl+1 to Ctrl+9 jump straight to the tab of that
         rank, both rows of the keyboard ( the top row and the pad ) */
      final slot = docSlotOf(e.logicalKey);
      if ((hw.isControlPressed || hw.isMetaPressed) &&
          slot != null &&
          slot <= _docs.length) {
        _selectDoc(slot - 1);
        return true;
      }
      /* lot 428: the keys of the tabs are the ones of the browsers
         and of Excel, Ctrl+Tab and Ctrl+Shift+Tab for the next and
         the previous tab, Ctrl+PageDown and Ctrl+PageUp the same
         way. Shift+PageUp and Shift+PageDown left the strip: they
         read as a page walk to every other reader. The answer lives
         in tabStepForKey, a pure function the tests walk. */
      if (cmd == EditorCommand.nextTab || cmd == EditorCommand.prevTab) {
        final step = tabStepForKey(e.logicalKey,
            ctrl: hw.isControlPressed,
            shift: hw.isShiftPressed,
            meta: hw.isMetaPressed,
            docCount: _docs.length);
        /* the keys of the tabs never fall through to the pages of
           the stage: one open document answers nothing */
        if (step != null) _stepDoc(step);
        return true;
      }
      /* the same guard, kept from the lot 428: a Ctrl+Shift+PageUp
         carries the loose chord of the page walk, the strip of the
         tabs answers nothing for it and the stage must not either */
      if ((hw.isControlPressed || hw.isMetaPressed) &&
          (cmd == EditorCommand.prevPage || cmd == EditorCommand.nextPage)) {
        return true;
      }
    }
    /* lot 424: the first Escape folds a ribbon that came for one
       visit, the gesture of Word, before it touches the stage */
    if (!editing &&
        cmd == EditorCommand.escape &&
        _signals.ribbonTransient.value) {
      _signals.ribbonOpen.value = false;
      _signals.ribbonTransient.value = false;
      return true;
    }
    final d = _doc;
    if (d == null) return false;
    if (cmd == EditorCommand.escape) {
      if (_signals.editingText.value) {
        _signals.editingText.value = false;
        final i = d.marks.selected;
        if (i >= 0 &&
            i < d.marks.marks.length &&
            d.marks.marks[i].text.isEmpty) {
          d.marks.removeSelected();
        }
        _notifyMarks();
        return true;
      }
      if (d.marks.selected >= 0) {
        d.marks.selected = -1;
        _notifyMarks();
        return true;
      }
      return false;
    }
    /* lot 311: the Delete key answers the rail first ( the
       doctrine of the lot 299 clipboard: the tiles win over the
       mark of the stage ), the selected pages walk out, the
       selected mark drops alone when no tile is selected */
    if (cmd == EditorCommand.deleteSelection && !editing) {
      if (_tilesSelected(d)) {
        _deleteSelectedPages();
        return true;
      }
      if (d.marks.selected >= 0) {
        d.marks.removeSelected();
        _notifyMarks();
        return true;
      }
    }
    /* lot 323: the arrows and the page keys walk the pages, the
       plus and the minus answer the zoom of the buttons ( both
       hands answer ), everything sleeps while a text edits */
    if (!editing) {
      if (cmd == EditorCommand.prevPage) {
        stepPage(-1);
        return true;
      }
      if (cmd == EditorCommand.nextPage) {
        stepPage(1);
        return true;
      }
      if (cmd == EditorCommand.zoomIn) {
        zoomDelta(10);
        return true;
      }
      if (cmd == EditorCommand.zoomOut) {
        zoomDelta(-10);
        return true;
      }
    }
    return false;
  }

  /// Lot 430: the commands the field of the search answers itself
  /// while the caret sits in it, the gestures of a text field.
  bool _findOwnsKey(EditorCommand cmd) =>
      cmd == EditorCommand.copy ||
      cmd == EditorCommand.cut ||
      cmd == EditorCommand.paste ||
      cmd == EditorCommand.undo ||
      cmd == EditorCommand.redo ||
      cmd == EditorCommand.deleteSelection ||
      cmd == EditorCommand.prevPage ||
      cmd == EditorCommand.nextPage ||
      cmd == EditorCommand.zoomIn ||
      cmd == EditorCommand.zoomOut;

  /* lot 299: the copy, the cut and the paste of the selection.
     The rail holds the tiles, the stage the mark: a selection of
     tiles answers the pages, everything else the object. The
     paste of the pages splices the clipboard after the last tile
     the rail selected ( at the end when none is ), the numbers of
     the clipboard read the CURRENT document: a cut shifts them,
     the classic trap of the page numbers. */
  bool _tilesSelected(_EditorDoc d) =>
      d.sel.isNotEmpty && d.sel.any((s) => s);

  void _copySelection() {
    final d = _doc;
    if (d == null || _busy) return;
    if (_tilesSelected(d)) {
      _pageClip = copyPagesOf(identityPlan(d.pageCount), d.sel);
      _pageClipLast = _pageClip.isNotEmpty;
      pdfViewLog('v2 copied ${_pageClip.length} pages');
      return;
    }
    final clip = d.marks.copySelection();
    if (clip != null) {
      _markClip = clip;
      _pageClipLast = false;
      pdfViewLog('v2 mark copied');
    }
  }

  void _cutSelection() {
    final d = _doc;
    if (d == null || _busy) return;
    if (_tilesSelected(d)) {
      _copySelection();
      _deleteSelectedPages();
      return;
    }
    final clip = d.marks.cutSelection();
    if (clip != null) {
      _markClip = clip;
      _pageClipLast = false;
      _notifyMarks();
      pdfViewLog('v2 mark cut');
    }
  }

  void _pasteSelection() {
    final d = _doc;
    if (d == null || _busy) return;
    if (_pageClipLast) {
      /* the references the document no longer carries drop out,
         the numbers of the clipboard read the current file */
      final clip = [
        for (final e in _pageClip)
          if (e.page <= d.pageCount) e,
      ];
      if (clip.isEmpty) return;
      final plan =
          pastePagesOf(identityPlan(d.pageCount), clip, d.sel);
      unawaited(_applyPlan(plan, label: kOpPaste));
      return;
    }
    if (_markClip == null) return;
    final pasted = d.marks.paste(_markClip!, page: d.currentPage);
    if (pasted) {
      _notifyMarks();
      pdfViewLog('v2 mark pasted on page ${d.currentPage}');
    }
  }

  void _deleteRealignSnapshots(_EditorDoc d) {
    for (final path in d.realignSnapshotPaths) {
      unawaited(deleteEditTempFile(path));
    }
    d.realignSnapshotPaths.clear();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _findFocus.removeListener(_onFindFocus);
    _findFocus.dispose();
    _findCtrl.dispose();
    _stageVisible.dispose();
    _signals.dispose();
    _authorTimer?.cancel();
    _draftTimer?.cancel();
    _readOnlyProbe?.cancel();
    _strandedProbe?.cancel();
    /* Invalidate the walk before releasing locks or deleting any temporary
       file that a render or a confined worker may still be using. */
    _realignRun++;
    _realignCancel?.call();
    _realignCancel = null;
    _realignProgress?.dispose();
    _realignProgress = null;
    /* lot 321: the drafts stay on the disk here: the walk of a
       crash needs them at the next start, a clean leave deletes
       them with its save or its close */
    /* lot 311: the temps of the page walks drop with the screen:
       the history of every tab deletes its snapshots, the file
       the tab holds deletes when it wears the prefix too, the
       original of the user never does */
    for (final d in _docs) {
      /* lot 359: the deny-write handle leaves before the temps
         walk off the disk, a dead process never keeps a lock:
         the kernel owns that road */
      d.lock?.release();
      d.history.dispose();
      _deleteRealignSnapshots(d);
      if (isEditTempFile(d.path)) unawaited(deleteEditTempFile(d.path));
    }
    unawaited(_client?.dispose());
    unawaited(_ocr?.dispose());
    super.dispose();
  }

  /* lot 490: the boot pre-warm and the first open used to race two
     starts of the pool: the last landing overwrote _client, the
     documents opened on the first pool kept their sandbox copy there
     and every render asked to the second pool answered null ( the
     broken pages of a first open right after the start, fine on the
     next open ). One flight now: every caller awaits the same start,
     the failure stays memorized like before, and a start that lands
     after the close disposes its pool instead of leaking it. */
  Future<PdfRenderClient?> _startClient() async {
    try {
      final c = await PdfRenderClient.start();
      if (!mounted) {
        unawaited(c.dispose());
        return null;
      }
      _client = c;
      return c;
    } catch (_) {
      renderDebugLog('v2 client failed to start');
      return null;
    }
  }

  Future<PdfRenderClient?> _ensureClient() => _clientFlight.call();

  /* lot 339: the pool builds on the first OCR walk and never
     throws, the spawns walk inside it ( a refusal answers the
     recognize of the caller, the walk answers its dialog ).
     Lot 350: the spawn pins the pack the languages dialog
     picked, a change of the pick kills the pool, the next
     recognize spawns the models of the new pack. */
  /* lot 350: the pick of the languages dialog: the pool dies (
     its workers walk the models of the old pack ), the next
     recognize builds the workers of the new pick */
  // ------------------------------------------------------- actions

  @override
  Future<void> open() async {
    /* lot 383: the pool builds WHILE the file dialog browses: the
       first open of a session spent its nine seconds of sandbox
       spawns ( the ACL, the hardening, three workers ) between the
       click and the answer, the protected document asked its
       password only after the dead zone; the pre-warm rides the
       browsing of the picker, the request leaves the moment the
       file answers */
    unawaited(_ensureClient());
    final f = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'PDF', extensions: ['pdf'])
    ]);
    if (f != null) await openPath(f.path);
  }

  @override
  Future<void> openPath(String path) async {
    /* lot 346: a file that left the disk never reaches the worker (
       the lot 291 loop read its refusal as a protected document and
       asked for a password three times ), the dialog says the file
       is gone and offers to walk it out of the recents */
    if (!kIsWeb && !File(path).existsSync()) {
      pdfViewLog('recent file gone: $path');
      final t = widget.translator;
      /* lot 366: the box of the template replaces the raw SDK one (
         lot 346 ): the title says it all, no message, the close
         verb answers the cancel and the delete the confirm */
      final gone = await showSharedConfirm(
        context,
        t,
        title: t('pdf-recent-missing'),
        confirm: t('delete'),
        cancel: t('pdf-default-close'),
      );
      if (gone == true) forgetRecent(path);
      return;
    }
    setState(() => _busy = true);
    try {
      final client = await _ensureClient();
      /* lot 353: the refusal of an open answers its reason, the
         password dialog walks a protected document alone: a
         file that resists its copy or its parse never wears
         the mask of a password */
      var refusal = '';
      void note(String reason) => refusal = reason;
      var wdoc = client == null
          ? null
          : await client.open(path, onRefused: note);
      /* lot 291: a protected document asks its password, three
         tries at most */
      var tries = 0;
      while (wdoc == null &&
          client != null &&
          mounted &&
          refusal == 'password' &&
          tries < 3) {
        final pwd = await _askPassword(again: tries > 0);
        if (pwd == null || pwd.isEmpty) break;
        tries++;
        wdoc = await client.open(path,
            password: pwd, onRefused: note);
      }
      if (wdoc == null) {
        pdfViewLog('open refused by the worker ( $refusal )'
            ': $path');
        final t = widget.translator;
        if (refusal != 'password') {
          /* lot 384: the box of the template replaces the raw SDK
             one ( the barrier wash and the red button of the
             mockup ), the title says it all, no message.
             lot 414: the certificate lock is the one that owns a
             cause, it rides under the statement */
          final cause = openRefusalMessageKey(refusal);
          await showSharedMessage(context, t,
              title: t(openRefusalTitleKey(refusal)),
              message: cause == null ? null : t(cause));
        } else if (tries >= 3) {
          /* lot 384: three refused words answer their word, the
             silence of the lot 291 loop never leaves the user
             alone again */
          await showSharedMessage(context, t,
              title: t('pdf-pass-title'),
              message: t('pdf-pass-final'));
        }
        return;
      }
      /* lot 412: the protection of a document is the /Encrypt it
         carried, not the password typed this once: a file whose user
         password is empty, and a sandbox copy the worker already
         decrypted, open without a dialog and still wear their lock ( the
         lot 291 flag set inside the dialog loop called both "Non
         protégé" ). */
      final isProtected = wdoc.crypt != null;
      final i = _docs.indexWhere((d) => d.path == path);
      if (i >= 0) {
        setState(() {
          _active = i;
          _signals.editingText.value = false;
          _busy = false;
        });
        _syncFromDoc();
        return;
      }
      /* lot 354: the read only badge of the status bar answers
         the file that refuses its write. Lot 359: the OPEN takes
         the deny-write handle itself, the readers of the other
         programs never wait, the writers answer a sharing
         violation while the tab lives. Lot 366: the seat asks
         again politely before the badge lands, a holder that
         lives a blink ( the antivirus, the preview of the shell
         dialog ) never wears it at once */
      final lock = kIsWeb
          ? null
          : await FileWriteLock.acquirePatiently(path);
      final readOnly = lock == null;
      final bytes = await File(path).length();
      final doc = _EditorDoc(path, pdfFileBaseName(path), wdoc.pageCount,
          _sizeLabel(bytes), wdoc.sizes,
          isProtected: isProtected,
          readOnly: readOnly,
          lock: lock,
          crypt: wdoc.crypt,
          author: _author);
      /* lot 371: the signature facts of the open document, read on
         the original bytes; a certified file answers its crypt
         report */
      final facts = await _sigFactsOf(client, path);
      doc.sigStatus = facts.sigStatus;
      doc.docMdp = facts.docMdp;
      doc.certified = facts.docMdp != 0;
      doc.perm = editorPermissionsOf(crypt: doc.crypt, docMdp: facts.docMdp);
      /* lot 471: a certificate ENCRYPTION is not a certification. The
         lock badge already names the scheme ( pdf-crypt-pubsec ), and
         the certified badge is the statement of a /Perms /DocMDP
         signature ( lot 472 ): an encrypted file that carries none is
         not certified. The two words answered the one flag, so every
         file locked by a certificate claimed a certification it never
         had ( ISO 32000-2, 12.8.2.2: the certification is a signature,
         the encryption is a lock ). */
      /* lot 332: the state of the open lands as the base of the
         unified history, every op the marks store lands pushes
         its step after itself */
      doc.marks.onOp =
          () => doc.history.push(_stepOf(doc), label: doc.marks.lastOp);
      doc.history.base(_stepOf(doc));
      setState(() {
        _docs.add(doc);
        _active = _docs.length - 1;
        _signals.editingText.value = false;
        _pageCache.removeWhere((k) => k.startsWith('$path|'));
        _busy = false;
      });
      _syncFromDoc();
      _remember(path);
      /* lot 321: a draft of a past session answers the reopened
         document first, one import answers either way: a yes
         reads the draft ( it holds every mark, the ones the file
         carries too ), a no walks back to the plain file */
      unawaited(_openAnnots(doc));
      pdfViewLog('opened $path ( ${wdoc.pageCount} pages )');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /* lot 355: the reload of a freed document. The other program
     may have SAVED before it left: the bytes on the disk tell a
     new story, the copy of the sandbox walks out with the close,
     the open answers a fresh copy, the tab keeps its seat. The
     marks of the old story walk out with the reload, the confirm
     asks first when the work is not saved. */
  Future<void> _reloadFreedDoc(_EditorDoc d) async {
    final t = widget.translator;
    if (docHasUnsavedChanges(
        modified: d.modified,
        marksCount: d.marks.count,
        savedMarks: d.savedMarks)) {
      final go = await showSharedConfirm(
        context,
        t,
        title: t('pdf-reload-ask'),
        confirm: t('yes'),
        cancel: t('cancel'),
      );
      if (go != true) return;
    }
    setState(() => _busy = true);
    try {
      final client = await _ensureClient();
      /* lot 355: the close walks FIRST, the copy of the sandbox
         leaves with the handle and the open answers the fresh
         bytes of the disk */
      unawaited(_client?.closeDoc(d.path));
      var refusal = '';
      void note(String reason) => refusal = reason;
      var wdoc = client == null
          ? null
          : await client.open(d.path, onRefused: note);
      var tries = 0;
      while (wdoc == null &&
          client != null &&
          mounted &&
          refusal == 'password' &&
          tries < 3) {
        final pwd = await _askPassword(again: tries > 0);
        if (pwd == null || pwd.isEmpty) break;
        tries++;
        wdoc = await client.open(d.path,
            password: pwd, onRefused: note);
      }
      if (wdoc == null) {
        pdfViewLog('reload refused by the worker '
            '( $refusal ): ${d.path}');
        if (refusal != 'password') {
          /* lot 384: the box of the template replaces the raw SDK
             one, the title says it all, no message.
             lot 414: the certificate lock is the one that owns a
             cause, it rides under the statement */
          final cause = openRefusalMessageKey(refusal);
          await showSharedMessage(context, t,
              title: t(openRefusalTitleKey(refusal)),
              message: cause == null ? null : t(cause));
        } else if (tries >= 3) {
          /* lot 384: three refused words answer their word, the
             silence of the lot 291 loop never leaves the user
             alone again */
          await showSharedMessage(context, t,
              title: t('pdf-pass-title'),
              message: t('pdf-pass-final'));
        }
        /* the badge walks back to its read only seat, the probe
           starts again, lot 359: the held handle leaves first
           ( the probe re-asks it on its next pass ) */
        d.lock?.release();
        d.lock = null;
        if (mounted) {
          setState(() => d.freed = false);
          _syncFromDoc();
        }
        return;
      }
      /* lot 412: the protection of a document is the /Encrypt it
         carried, not the password typed this once ( see the open ). */
      final isProtected = wdoc.crypt != null;
      final bytes = await File(d.path).length();
      /* lot 359: the lock the probe acquired walks to the fresh
         document ( the held handle answers writable, a second
         ask would answer against the tab itself ) */
      final lock = d.lock;
      final readOnly = lock == null;
      /* lot 355: the fresh document keeps the seat and the page
         of the tab, the marks of the old story walk out with
         the copy */
      final fresh = _EditorDoc(d.path, d.name, wdoc.pageCount,
          _sizeLabel(bytes), wdoc.sizes,
          isProtected: isProtected,
          readOnly: readOnly,
          lock: lock,
          crypt: wdoc.crypt,
          author: _author);
      /* lot 371: the reloaded document reads its signature facts
         again on the original bytes */
      final facts = await _sigFactsOf(client, d.path);
      fresh.sigStatus = facts.sigStatus;
      fresh.docMdp = facts.docMdp;
      fresh.certified = facts.docMdp != 0;
      fresh.perm =
          editorPermissionsOf(crypt: fresh.crypt, docMdp: facts.docMdp);
      /* lot 471: the reload answered the same confusion as the open, see
         the certified field of _EditorDoc */
      fresh.currentPage =
          d.currentPage.clamp(1, wdoc.pageCount);
      fresh.marks.onOp = () =>
          fresh.history.push(_stepOf(fresh), label: fresh.marks.lastOp);
      fresh.history.base(_stepOf(fresh));
      if (mounted) {
        setState(() {
          final i = _docs.indexOf(d);
          if (i >= 0) {
            _docs[i] = fresh;
            /* lot 359: the held handle walks with the swap */
            d.lock = null;
          }
          _pageCache.removeWhere(
              (k) => k.startsWith('${d.path}|'));
          _busy = false;
        });
        if (!_docs.contains(d)) {
          /* lot 359: the tab left meanwhile, the handle of the
             gone story walks off with it */
          d.lock?.release();
          d.lock = null;
        }
      }
      /* lot 321: the draft of the old story walks out, the next
         edit starts a new one */
      unawaited(deleteDraft(draftPathOf(d.path)));
      _draftKey = null;
      d.history.dispose();
      _deleteRealignSnapshots(d);
      unawaited(_openAnnots(fresh));
      _syncFromDoc();
      pdfViewLog('reloaded ${d.path} '
          '( ${wdoc.pageCount} pages )');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /* lot 298: the annotations the file already carries ( the
     objects a third party wrote, PDF-XChange and friends ) walk
     into the marks store of the document, so they answer the
     selection, the move, the resize and the info dialog: the
     read runs in a background isolate, the seats ride along so
     the save drops them before it writes the marks back. A
     failed import ( encrypted file, exotic structure ) stays
     silent, the document opens plain. Lot 321: [from] answers
     the recovery of a draft, the walk reads that file instead
     while the marks land as unsaved ones ( the pastille and the
     save of the tab react as usual ). */
  /* lot 321: the automatic draft. The timer asks every five
     minutes ( lot 322 ): a tab without unsaved marks answers
     nothing, the
     key of the last write ( the path and the five depths ) skips
     the walk of an idle session, a weak machine never pays twice
     for the same state. The annotated bytes reach a temp file of
     the draft module, the original of the user never hears about
     it, the io never throws. The draft keys on the path the tab
     holds: after a page operation the path becomes a temp, the
     draft of the old path walks out with the purge of a day. */
  /* lot 321: the boot of the annotations. A draft of a past
     session answers the reopened document first: a yes imports
     the marks of the draft as unsaved ones ( the pastille
     reacts, the save writes them natively ), a no deletes the
     draft, the plain file answers in both cases where the
     draft says nothing. The offer never blocks the boot, the
     question never asks twice for the same file. */
  /// The password dialog of a protected document ( lot 291 ): the
  /// password stays in memory, it never lands on disk. Lot 383: the
  /// box of the template replaces the raw SDK one and its STATE owns
  /// the controller, the dispose walks the unmount of the box after
  /// its exit animation; the lot 291 box disposed the controller the
  /// moment the pop future answered, the word still lived inside the
  /// animating route and the tree crashed at the protected open.
  Future<String?> _askPassword({bool again = false}) {
    final t = widget.translator;
    return showPdfEditorPassword(
      context,
      t,
      title: t('pdf-pass-title'),
      /* lot 386: the protected line of the croquis answers under
         the title */
      message: t('pdf-pass-protected'),
      error: again ? t('pdf-pass-error') : null,
      note: t('pdf-pass-note'),
    );
  }

  @override
  Future<void> closeDocument() async {
    if (_doc == null) return;
    await _closeDocAt(_active);
  }

  /// Lot 319: one close path for every tab, front or background:
  /// the worker doc, the history and the temp file always walk off
  /// together, and a modified tab asks before it goes.
  Future<void> _closeDocAt(int i) async {
    if (i < 0 || i >= _docs.length) return;
    final d = _docs[i];
    if (docHasUnsavedChanges(
          modified: d.modified,
          marksCount: d.marks.count,
          savedMarks: d.savedMarks,
        ) &&
        !await showCloseConfirm(context, widget.translator, d.name)) {
      return;
    }
    /* lot 359: the deny-write handle leaves with the tab,
       before the temp of the tab walks off the disk */
    d.lock?.release();
    d.lock = null;
    unawaited(_client?.closeDoc(d.path));
    /* lot 311: the temps of the closed tab walk off the disk, its
       history and the file it holds when it wears the prefix */
    d.history.dispose();
    _deleteRealignSnapshots(d);
    if (isEditTempFile(d.path)) unawaited(deleteEditTempFile(d.path));
    /* lot 321: the closed tab takes its draft along, a save or a
       confirm close ends the story */
    unawaited(deleteDraft(draftPathOf(d.path)));
    if (!mounted) return;
    setState(() {
      final wasActive = _active == i;
      _docs.removeAt(i);
      _pageCache.removeWhere((k) => k.startsWith('${d.path}|'));
      if (_active > i) _active--;
      if (_docs.isEmpty) {
        _active = -1;
      } else if (wasActive) {
        _active = _active.clamp(0, _docs.length - 1);
      }
      if (wasActive) _signals.editingText.value = false;
    });
    _syncFromDoc();
    pdfViewLog('closed ${d.path}');
  }

  @override
  void toggleRail() =>
      _signals.railOn.value = !_signals.railOn.value;

  @override
  void goToPage(int page) => _showVisiblePage(page);

  /* lot 426: the ONE door of the page on stage. The rail ( the
     thumbnail in force ) and the status bar ( the number of its
     field ) read the signal this function writes, so the two never
     answer two pages. The walk to a page of the rail, of the field,
     of the outline and of the search calls goToPage, the scroll of
     the viewer calls this function straight: whichever road the
     user takes, the seat of the document and the two readers move
     together. No setState here: the zones of the shell subscribe to
     the signal, a scroll of the stage never rebuilds the window. */
  void _showVisiblePage(int page) {
    final d = _doc;
    if (d == null || d.pageCount <= 0) return;
    final p = page.clamp(1, d.pageCount);
    if (_signals.page.value == p) return;
    d.currentPage = p;
    _signals.page.value = p;
  }

  @override
  void stepPage(int delta) {
    final d = _doc;
    if (d != null) goToPage(d.currentPage + delta);
  }

  /* lot 360: the bounds of the zoom live in the viewer, the
     badge of the pinch announces the same ceiling the settle
     applies */
  @override
  void setZoomPercent(double percent) => _signals.zoom.value =
      percent.clamp(kZoomMinPercent, kZoomMaxPercent);

  @override
  void zoomDelta(double deltaPercent) =>
      setZoomPercent(_signals.zoom.value + deltaPercent);

  @override
  void setLayoutMode(int mode) => _signals.layout.value = mode % 3;

  @override
  void cycleViewMode() =>
      setLayoutMode(_signals.layout.value + 1);

  @override
  void fitWidth() {
    final avail = _viewW - (railOnWidth());
    setZoomPercent(avail / 595.0 / 1.2 * 100);
  }

  @override
  void fitHeight() {
    final avail = _viewH - 40 - 30 - 100 - 28;
    setZoomPercent(avail / 842.0 / 1.2 * 100);
  }

  double railOnWidth() => _signals.railOn.value ? 200 + 26 : 26;

  @override
  void toggleTheme() {
    _themeMode = _themeMode == 'light'
        ? 'dark'
        : _themeMode == 'dark'
            ? 'system'
            : 'light';
    widget.onThemeModeChanged?.call(_themeMode);
  }

  @override
  void setInterfaceLang(String lang) => widget.onLanguageChanged?.call(lang);

  @override
  void minimizeWindow() {
    if (kDesktopWindow) unawaited(windowManager.minimize());
  }

  @override
  void maximizeOrRestoreWindow() {
    if (!kDesktopWindow) return;
    unawaited(windowManager.isMaximized().then((max) {
      return max ? windowManager.unmaximize() : windowManager.maximize();
    }));
  }

  @override
  void closeWindow() {
    if (kDesktopWindow) unawaited(windowManager.close());
  }

  void _setTool(String tool) {
    _signals.tool.value = tool;
    _signals.editingText.value = false;
  }

  @override
  void runCommand(String command) {
    pdfViewLog('runCommand $command');
    pdfViewLog('runCommand $command');
    /* lot 472: the /P of the /Encrypt and the certification of the
       document refuse HERE, before any state changes: the button
       stays visible but answers its reason, the way the readers of
       reference refuse the command instead of losing the work at
       the save */
    final perms = _doc?.perm ?? const EditorPermissions.free();
    final blocked = permissionRefusalKeyOf(perms, command);
    if (blocked != null) {
      pdfViewLog('runCommand refused by the permissions ( '
          '${perms.docMdp} ): $command');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${widget.translator('pdf-crypt-perms-title')}'
                ' : ${widget.translator(blocked)}')));
      }
      return;
    }
    switch (command) {
      case 'b_hand':
        /* lot 450: the hand button arms the hand tool, the drag
           of the mouse pans the stage */
        _setTool('hand');
        break;
      case 'b_select':
        _setTool('select');
        break;
      case 'b_textbox':
      case 'b_note':
        _setTool('text');
        break;
      case 'b_rect':
        _setTool('rect');
        break;
      case 'b_ellipse':
        _setTool('ellipse');
        break;
      case 'b_line':
        _setTool('line');
        break;
      case 'b_arrow':
        _setTool('arrow');
        break;
      case 'b_highlight':
        _setTool('highlight');
        break;
      case 'b_pencil':
        _setTool('freehand');
        break;
      case 'b_markRedact':
        _setTool('redact');
        break;
      case 'b_eraser':
        _setTool('eraser');
        break;
      case 'b_reloadFreed':
        {
          final d = _doc;
          if (d != null && d.readOnly && d.freed) {
            unawaited(_reloadFreedDoc(d));
          }
        }
        break;
      case 'b_bookmarkPanel':
        _signals.railPanel.value = RailPanel.bookmarks;
        _signals.railOn.value = true;
        unawaited(_loadOutline());
        break;
      case 'b_commentList':
        _signals.railPanel.value = RailPanel.comments;
        _signals.railOn.value = true;
        break;
      case 'b_layoutSingle':
        setLayoutMode(0);
        break;
      case 'b_layoutTwo':
        setLayoutMode(1);
        break;
      case 'b_layoutContinuous':
        setLayoutMode(2);
        break;
      case 'b_zoomIn':
        zoomDelta(10);
        break;
      case 'b_zoomOut':
        zoomDelta(-10);
        break;
      case 'b_fitWidth':
        fitWidth();
        break;
      case 'b_fitPage':
        fitHeight();
        break;
      /* lot 347: the Format commands of the selected mark ( the
         dispatch gates them on the kind of the selection ) */
      case 'b_objRotate':
      case 'b_objRotateL': {
        final dm = _doc;
        if (dm != null) {
          dm.marks.rotateSelected(command == 'b_objRotate' ? 90 : -90);
          _notifyMarks();
          pdfViewLog('v2 mark rotated ${command == 'b_objRotate' ? 90 : -90}');
        }
        break;
      }
      /* lot 353: the opacity button cycles the four steps of the
         ribbon on the selected mark ( 100, 75, 50, 25 % ) */
      case 'b_opacity': {
        final dm = _doc;
        if (dm != null) {
          dm.marks.stepOpacitySelected();
          _notifyMarks();
        }
        break;
      }
      /* lot 358: the paragraph and the colours of the format
         strip act for real: the line spacing cycles its
         steps, the align buttons write the justification,
         the colour buttons open the palette */
      case 'b_lineSpacing': {
        final dm = _doc;
        if (dm != null) {
          dm.marks.stepLineSpacingSelected();
          _notifyMarks();
        }
        break;
      }
      case 'b_alignL':
      case 'b_alignC':
      case 'b_alignR': {
        final dm = _doc;
        if (dm != null) {
          dm.marks.alignSelected(
              command == 'b_alignL' ? 0 : command == 'b_alignC' ? 1 : 2);
          _notifyMarks();
        }
        break;
      }
      case 'b_borderColor':
      case 'b_fillColor':
        unawaited(_pickMarkColor(command == 'b_fillColor'));
        break;
      case 'b_bold':
      case 'b_italic':
        _toggleRunFlag(command == 'b_bold');
        break;
      case 'b_setDefault':
        _freezeMarkDefaults();
        break;
      case 'b_themeLight':
        _themeMode = 'light';
        widget.onThemeModeChanged?.call('light');
        break;
      case 'b_themeDark':
        _themeMode = 'dark';
        widget.onThemeModeChanged?.call('dark');
        break;
      case 'b_themeSystem':
        _themeMode = 'system';
        widget.onThemeModeChanged?.call('system');
        break;
      /* lot 288: the page operations of the organize tab */
      case 'b_rotateL':
        _rotatePages(-90);
        break;
      case 'b_rotateR':
        _rotatePages(90);
        break;
      case 'b_deletePage':
        _deleteSelectedPages();
        break;
      case 'b_duplicatePage':
        _duplicateSelectedPages();
        break;
      case 'b_extractPage':
        unawaited(_extractSelectedPages());
        break;
      /* lot 299: the clipboard buttons of the home ribbon, the
         same walk as the shortcuts: the tiles of the rail win
         over the mark of the stage */
      case 'b_copy':
        _copySelection();
        break;
      case 'b_cut':
        _cutSelection();
        break;
      case 'b_paste':
        _pasteSelection();
        break;
      /* lot 334: the dispatch rides the single door, the commands
         the ribbon owned answer here with the rest of the table */
      case 'b_undo':
        undoMark();
        break;
      case 'b_redo':
        redoMark();
        break;
      case 'b_find':
        toggleSearch();
        break;
      case 'b_blankPage':
      case 'b_insertPage':
        unawaited(insertBlank());
        break;
      case 'b_insertFromFile':
        unawaited(insertPdf());
        break;
      case 'b_imagePage':
        unawaited(_insertImagePage());
        break;
      case 'b_imageFromFile':
        unawaited(_insertImageMark());
        break;
      case 'b_toJpg':
        unawaited(exportJpeg());
        break;
      case 'b_compress':
        unawaited(exportCompressed());
        break;
      case 'b_railV':
        toggleRail();
        break;
      /* lot 338b: the OCR of the convert tab rides the confined
         ocr worker, the bundled PP-OCRv6 models answer inside the
         sandbox of the child process */
      case 'b_ocr':
        unawaited(_runOcr());
        break;
      /* lot 510: realign redresses the pixels in the confined worker and
         installs one JPEG quality 90 per corrected page in a temporary PDF. */
      case 'b_realign':
        unawaited(_runRealign());
        break;
      /* lot 349: the languages of the recognition answer their
         own dialog, the block of the croquis of the 10/12 */
      case 'b_ocrLangs':
        unawaited(_ocrLanguages());
        break;
      default:
        pdfViewLog('v2: command $command not wired yet');
    }
  }

  /* The business actions of the old editor ( exports, marks ... )
     walk the log door until their lot wires them. */

  /* lot 288: a page plan is applied by rebuilding the document:
     the assembler turns the plan into new bytes, the result lands
     in a temp file the worker reopens, the marks follow their pages
     through the remap of the plan. Lot 307: the assembly walks the
     stage isolate, the engine of pdfrx owns the worker that speaks
     to pdfium. */
  /* lot 311: the light state of one instant of the document, the
     bytes stay on the disk, the snapshot owns deep copies of the
     marks alone. Lot 332: the unified history trades these steps
     after every undoable walk of the document. */
  /* lot 332: the restore of a step of the same file: the file
     never hears about it, the marks, the selection and the flags
     of the instant walk back in place, no worker, no busy */
  /* lot 332: the restore of a step of another file: the worker
     reopens it, the marks and the flags ride along, the busy
     flag guards the walk */
  /* lot 311: the file of the snapshot becomes the file of the
     tab: the worker opens it, the old one closes, the deep copies
     of the marks walk into the store, the cache of the old file
     drops. The byte count reads for the size label only, the
     bytes never cross an isolate. */
  /* The rotation walks the selected tiles, the tile on stage when
     nothing is selected. */
  void _rotatePages(int delta) {
    final d = _doc;
    if (d == null || _busy) return;
    unawaited(_applyPlan(
        rotatePlan(identityPlan(d.pageCount), d.sel, d.currentPage, delta),
        label: kOpPageRotate));
  }

  void _deleteSelectedPages() {
    final d = _doc;
    if (d == null || _busy) return;
    final plan = deletePlan(identityPlan(d.pageCount), d.sel);
    if (plan.length == d.pageCount) return;
    unawaited(_applyPlan(plan, label: kOpPageDelete));
  }

  void _duplicateSelectedPages() {
    final d = _doc;
    if (d == null || _busy) return;
    unawaited(_applyPlan(duplicatePlan(identityPlan(d.pageCount), d.sel),
        label: kOpPageDuplicate));
  }

  /* lot 355: the honest no of the protected files: the save, the
     annotated export and the extract refuse to rewrite a
     document the engine opened through a password, the words
     tell it instead of the silent no-op of the old days */
  Future<void> _protectedSaveRefused() async {
    final t = widget.translator;
    await showSharedMessage(
      context,
      t,
      title: t('pdf-save-protected-title'),
      message: t('pdf-save-protected-body'),
    );
  }

  /* The extraction writes the kept tiles as their own PDF, the
     destination dialog answers ( the shared helper of lot 215 ). */
  /* lot 287: the annotated bytes of the active document: every
     mark lands in the /Annots of its page as a native annotation
     ( ISO 32000-1 ) with its appearance stream and its metadata,
     the stamper runs in a background isolate. Null without marks. */
  /* lot 313: the TrueType bytes the wide runs ask: the scan of
     the runs walks the map of the families ( no parse, the
     answer is static ), the root bundle loads the fonts the
     words really need, a family the user never downloaded never
     blocks the save ( the run keeps its gap of always, the
     truth stays in /RC, the log tells it ). Lot 314: the
     license of each font answers before the save, a font that
     forbids the embedding never loads */
  /* The destination is always asked ( the shared helper of lot
     215 ), the app never writes over the file it reads. A
     successful save clears the modified dot of the tab.
     Lot 326: the file the user chose names the document when the
     save adopts it ( the title bar and the tab follow, the
     suggestion of the next save keeps the bare name ), and a
     refused write tells the user on screen, the journal alone
     never hides it. */
  /* lot 287: the save writes the annotated copy when the document
     holds marks, the original bytes otherwise ( the contract of
     the interface ). */
  @override
  Future<void> save() async {
    final d = _doc;
    if (d == null || _busy) return;
    /* lot 524: the save asks one question, the policy answers
       before a single byte is built: the rules with a security
       incidence live in the native core ( native/pdf_policy ),
       the pure Dart twin walks the same clauses when the symbols
       are absent, the words of the refusal answer the user */
    final policy = savePolicyOf(
        perm: d.perm,
        sigStatus: d.sigStatus,
        certified: d.certified,
        protected: d.isProtected,
        contentChanged: d.modified,
        marksChanged: d.marks.count != d.savedMarks);
    if (!policy.allowed) {
      if (policy.protectedRefusal) {
        await _protectedSaveRefused();
      } else {
        pdfViewLog('save refused by the permissions ( ${d.perm.docMdp} )'
            ': ${d.path}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('${widget.translator('pdf-crypt-perms-title')}'
                  ' : ${widget.translator(policy.refusalKey!)}')));
        }
      }
      return;
    }
    final base = d.name;
    final annotated = await _annotatedBytes(d);
    /* lot 303: a save without marks copies the ORIGINAL bytes, a
       file a producer left broken would carry its broken page
       types into the copy ( pdfium readers, Chrome, Edge, would
       answer white ): the copy heals the same way every task
       does */
    final bytes =
        annotated ?? repairPageTypeBytes(await File(d.path).readAsBytes());
    /* lot 324: the save signs the /Info of the file: the Producer
       walks to the name and the version of the editor, the
       ModDate to the moment ( the D: form of the annots ), the
       words of the author cross untouched. Lot 348: the words
       ride a COMPLETE rewrite ( the choice of the 10/12 ): one
       xref stream answers, no /Prev chain, the second /ID
       regenerates at every save, the history of the incremental
       layers of the source drops away. Lot 371 ( the decision of
       Olivier, 12/12 ): a SIGNED or CERTIFIED file only accepts an
       INCREMENTAL save here ( append-only, /Prev, the second /ID
       regenerates ): the signature of the original never breaks */
    final dateTz = pdfAnnotDateTz(DateTime.now());
    final incremental = policy.incremental;
    final saved = incremental
        ? await compute(stampSaveInfoTask, (bytes, dateTz))
        : await compute(saveRewriteTask, (bytes, dateTz));
    if (incremental) {
      pdfViewLog('v2 save incremental ( signed/certified ): ${d.path}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(widget.translator('pdf-save-incremental'))));
      }
    }

    await _saveBytes('$base.pdf', saved, adoptName: true, follow: true);
  }

  @override
  Future<void> saveAs() => save();

  /* the save and the share wear one semantics ( lot 256 ): on the
     mobile the shared helper routes the bytes through the system
     share sheet, on the desktop the destination dialog answers */
  @override
  Future<void> share() => save();

  /* lot 291: the print dialog of lot 227 owns the page choice, the
     picked pages assemble through the lot 288 assembler, the
     annotated copy prints when the document carries marks. */
  @override
  Future<void> printDocument() async {
    final d = _doc;
    if (d == null || _busy) return;
    final client = await _ensureClient();
    if (client == null) return;
    setState(() => _busy = true);
    try {
      var path = d.path;
      var opened = false;
      if (d.marks.count > 0) {
        final annotated = await _annotatedBytes(d);
        if (annotated != null) {
          path = '${Directory.systemTemp.path}/lestang-v2-print-'
              '${DateTime.now().millisecondsSinceEpoch}.pdf';
          await File(path).writeAsBytes(annotated, flush: true);
          opened = await client.open(path) != null;
          if (!opened) path = d.path;
        }
      }
      try {
        final t = widget.translator;
        final selection = await showDialog<Set<int>>(
          context: context,
          builder: (c) => PdfPrintSelectionDialog(
            translator: t.call,
            pageCount: d.pageCount,
            thumbnail: (i) {
              final s = i >= 0 &&
                      i < d.sizes.length &&
                      d.sizes[i].length >= 2
                  ? d.sizes[i]
                  : const [595.0, 842.0];
              /* lot 609: the dialog owns its fit: a giant page asks
                 the scale that fits its own pixel budget (
                 overviewScaleOf of the machine profile, ADR 0017 ),
                 never the 0.25 of the box alone */
              return client.renderJpeg(
                  path,
                  i + 1,
                  overviewScaleOf(s[0], s[1], 0.25, kOverviewTilePixels),
                  pri: 2);
            },
          ),
        );
        if (selection == null || selection.isEmpty) return;
        final order = [...selection]..sort();
        /* lot 307: the stage isolate, never compute ( see the
           _applyPlan walk above ) */
        final bytes = await assemblePagesTask((
          [await File(path).readAsBytes()],
          [for (final i in order) [0, i + 1, 0]],
        ));
        await Printing.layoutPdf(
            onLayout: (_) async => bytes, name: '${d.name}.pdf');
      } finally {
        if (opened) unawaited(client.closeDoc(path));
      }
    } catch (e) {
      pdfViewLog('v2 print failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Future<void> exportOriginal() async {
    final d = _doc;
    if (d == null) return;
    final t = widget.translator;
    await _saveBytes(
        '${d.name}-${t('pdf-pages-organized')}.pdf',
        /* lot 303: the original heals in its copy, the broken
           page types never travel into an export */
        repairPageTypeBytes(await File(d.path).readAsBytes()));
  }

  /* lot 289: the raster exports share one walk of the pages
     ( see _exportJpegs ): every page renders as a JPEG through
     the sandbox worker at the chosen DPI, the assembly runs in
     an isolate, the result goes through the save dialog. */
  int _dpi = 150;
  int _quality = 80;

  /* Lot 523: the JPEG quality of the realign answers its own fold-out
     menu before every walk, the 90 of the road keeps the default. */
  int _realignQuality = kRealignJpegQuality;

  @override
  Future<void> optimize() => exportCompressed();

  @override
  Future<void> makeDefault() async {
    final t = widget.translator;
    final go = await showSharedConfirm(
      context,
      t,
      title: t('pdf-pages-default'),
      message: t('pdf-pages-default-help'),
      confirm: t('pdf-pages-default'),
      cancel: t('cancel'),
    );
    if (go != true || !mounted) return;
    final done = await registerPdfReader();
    if (!mounted) return;
    await showSharedMessage(
      context,
      t,
      title: t('pdf-pages-default'),
      message:
          done ? t('pdf-pages-default-ok') : t('pdf-pages-default-failed'),
    );
  }

  @override
  Future<void> openTools() async => widget.onOpenTools?.call();

  /* lot 288: the page selection of the thumbnails, one tile per
     long press, the ribbon walks every tile at once. */
  @override
  void toggleSelectAll() {
    final d = _doc;
    if (d == null) return;
    d.sel = toggleAllOf(d.sel);
    _notifySelection();
  }

  @override
  void togglePageSelect(int page) {
    final d = _doc;
    if (d == null || page < 1 || page > d.sel.length) return;
    d.sel = toggleAtOf(d.sel, page - 1);
    _notifySelection();
  }

  /* lot 302: the plain tap of a thumbnail tile selects the page
     and walks it on stage, the walk of Foxit and PDF-XChange: a
     tap then Ctrl+C ( or the Copier of the ribbon ) carries the
     page, the operations of the ribbon answer the tapped tile
     alone. The Ctrl tap keeps the door of the multi-selection.
     Lot 326: the plain tap anchors the range of the Shift tap. */
  @override
  void selectPageTile(int page) {
    final d = _doc;
    if (d == null || page < 1 || page > d.pageCount) return;
    d.currentPage = page;
    d.sel = [for (var i = 1; i <= d.pageCount; i++) i == page];
    _selAnchor = page;
    _signals.page.value = page;
    _notifySelection();
  }

  /* lot 326: the Shift tap of a tile selects the whole span that
     runs from the anchored tile to the tapped one, the group
     operations of the ribbon answer the span at once; the anchor
     keeps its seat, a second Shift tap extends or shrinks the
     span around it */
  void _selectPageRange(int to) {
    final d = _doc;
    if (d == null || to < 1 || to > d.pageCount) return;
    final from = _selAnchor >= 1 ? _selAnchor : d.currentPage;
    d.currentPage = to;
    final lo = from < to ? from : to;
    final hi = from < to ? to : from;
    d.sel = [for (var i = 1; i <= d.pageCount; i++) i >= lo && i <= hi];
    _signals.page.value = to;
    _notifySelection();
  }

  /* lot 326: the Ctrl drag of a thumbnail tile copies the page
     instead of moving it: the plan walks the assembler like the
     move, the original keeps its seat */
  void copyPage(int from, int to) {
    final d = _doc;
    if (d == null || _busy) return;
    if (from < 1 || from > d.pageCount || to < 1 || to > d.pageCount) {
      return;
    }
    unawaited(_applyPlan(copyPagePlan(identityPlan(d.pageCount), from, to),
        label: kOpPageDuplicate));
  }

  /* lot 300: the drag of a thumbnail tile moves the page: the
     plan walks the assembler, the stage reloads behind it. */
  @override
  void movePage(int from, int to) {
    final d = _doc;
    if (d == null || _busy) return;
    if (from < 1 || from > d.pageCount || to < 1 || to > d.pageCount) return;
    unawaited(_applyPlan(movePlan(identityPlan(d.pageCount), from, to),
        label: kOpPageMove));
  }

  @override
  Future<void> insertBlank() async {
    final d = _doc;
    if (d == null || _busy) return;
    await _applyPlan(insertBlankPlan(identityPlan(d.pageCount), d.sel),
        label: kOpPageBlank);
  }

  @override
  Future<void> insertPdf() async {
    final d = _doc;
    if (d == null || _busy) return;
    final f = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'PDF', extensions: ['pdf'])
    ]);
    if (f == null) return;
    final bytes = await File(f.path).readAsBytes();
    await _applyPlan(
        insertDocPlan(identityPlan(d.pageCount), d.sel, 1),
        extraSrcs: [bytes],
        label: kOpPageInsert);
  }

  /* lot 290: the search of the document, the outline lives in the
     bookmarks panel of the rail, the history is the File backstage
     with its recent documents.
     lot 430: the one door of the search is the box of the title bar.
     The bandeau that opened under the strip of the tabs walked out
     with the Ctrl+F of the old road: the command puts the caret in
     the field of the bar and selects the query it already holds, so
     a second Ctrl+F starts a new search on the same words. */
  @override
  void toggleSearch() {
    _selectAllFind();
    _findFocus.requestFocus();
    _signals.searchOn.value = true;
  }

  /// Lot 430: the whole query of the search under the caret.
  void _selectAllFind() {
    if (_findCtrl.text.isEmpty) return;
    _findCtrl.selection = TextSelection(
        baseOffset: 0, extentOffset: _findCtrl.text.length);
  }

  /// Lot 430: the signal of the search follows the caret of the field.
  void _onFindFocus() {
    final on = _findFocus.hasFocus;
    if (_signals.searchOn.value != on) _signals.searchOn.value = on;
  }

  /// Lot 430: one query of the field, the hits of the answer and the
  /// stage on the first of them ( the words of a search of one
  /// letter answer nothing, the walk of the worker would cost more
  /// than it tells ).
  Future<void> _findRun(String query) async {
    final q = query.trim();
    if (q.length < 2) {
      if (_findHits.isNotEmpty || _findAt != 0) {
        setState(() {
          _findHits = const <SearchHit>[];
          _findAt = 0;
        });
      }
      return;
    }
    final hits = await _search(q);
    /* the answer of a query the field left behind never lands */
    if (!mounted || _findCtrl.text.trim() != q) return;
    setState(() {
      _findHits = hits;
      _findAt = 0;
    });
    if (hits.isNotEmpty) goToPage(hits.first.page);
  }

  /// Lot 430: the walk of the hits, Enter walks on and Shift+Enter
  /// back, the ring of the counts.
  void _findStep(int delta) {
    if (_findHits.isEmpty) {
      unawaited(_findRun(_findCtrl.text));
      return;
    }
    final n = _findHits.length;
    final at = ((_findAt + delta) % n + n) % n;
    setState(() => _findAt = at);
    goToPage(_findHits[at].page);
  }

  /// Lot 430: Enter in the field of the search.
  void _findSubmitted() {
    final back = HardwareKeyboard.instance.isShiftPressed;
    _findStep(back ? -1 : 1);
  }

  /// Lot 430: the tail of the box ("2/7"), empty without a hit.
  String get _findTail =>
      _findHits.isEmpty ? '' : '${_findAt + 1}/${_findHits.length}';

  @override
  void toggleOutline() {
    if (_signals.railOn.value &&
        _signals.railPanel.value == RailPanel.bookmarks) {
      _signals.railOn.value = false;
      return;
    }
    _signals.railPanel.value = RailPanel.bookmarks;
    _signals.railOn.value = true;
    unawaited(_loadOutline());
  }

  /// The outline of the open document, flattened for the rail.
  Future<void> _loadOutline() async {
    final d = _doc;
    final client = _client;
    if (d == null || client == null) return;
    try {
      final nodes = await client.outline(d.path);
      if (!mounted) return;
      setState(() => _outline = flattenOutline(nodes));
    } catch (e) {
      pdfViewLog('v2 outline failed: $e');
    }
  }

  /// One query against the sandbox worker, the hits ride back.
  Future<List<SearchHit>> _search(String query) async {
    final d = _doc;
    final client = _client;
    if (d == null || client == null) return const [];
    try {
      return await client.search(d.path, query);
    } catch (e) {
      pdfViewLog('v2 search failed: $e');
      return const [];
    }
  }

  /// One opened file lands at the head of the recents.
  void _remember(String path) {
    if (kIsWeb) return;
    final next = recentAdd(_recents, path);
    setState(() => _recents = next);
    unawaited(SharedPreferences.getInstance().then(
        (sp) => sp.setString(kRecentPrefKey, recentEncode(next))));
  }

  /// Lot 346: a recent that left the disk walks out of the list ( the
  /// removal button of the backstage and the gone-file dialog walk
  /// here ), the removal persists the same way the remember writes.
  @override
  void forgetRecent(String path) {
    if (kIsWeb) return;
    final next = recentRemove(_recents, path);
    setState(() => _recents = next);
    unawaited(SharedPreferences.getInstance().then(
        (sp) => sp.setString(kRecentPrefKey, recentEncode(next))));
  }

  @override
  void showHistory() => setState(() => _backstage = true);

  @override
  void showDocInfo() {
    final d = _doc;
    final client = _client;
    final t = widget.translator;
    if (d == null || client == null) return;
    showSharedMessage(
      context,
      t,
      title: t('info'),
      content: FutureBuilder<(Map<String, dynamic>, int)>(
          future: _docFacts(client, d.path),
          builder: (c, snap) {
            final info = snap.data?.$1 ?? const {};
            final sigs = snap.data?.$2 ?? 0;
            /* lot 367: the raw crypt map never prints as is, its
               translated rows walk instead */
            final crypt = d.crypt ?? info['crypt'];
            final rows = <String>[
              for (final e in info.entries)
                if (e.key != 'crypt') '${e.key}: ${e.value}',
              if (crypt is Map) ..._cryptRows(crypt, t.call),
              sigs == 0
                  ? t('pdf-sig-none')
                  : '${t('pdf-sig-title')}: $sigs',
              /* lot 371: the explicit status of the document ( the
                 decision of Olivier, 12/12 ): signed valid or
                 partial, certified, and the warning of an
                 encrypted signed file ( its decrypted copy breaks
                 the ByteRange ) */
              if (d.sigStatus == 'valid') t('pdf-sig-valid'),
              if (d.sigStatus == 'partial') t('pdf-sig-partial'),
              if (d.certified) t('pdf-sig-certified'),
              if (crypt != null && d.sigStatus != 'none')
                t('pdf-sig-encrypted-warn'),
              if (d.sigStatus != 'none' || d.certified)
                t('pdf-save-incremental'),
            ];
            return ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                  child: Text(rows.join('\n'))),
            );
          },
      ),
    );
  }

  /// The raw document information and the signature count.
  Future<(Map<String, dynamic>, int)> _docFacts(
      PdfRenderClient client, String path) async {
    final info =
        await client.docInfoRaw(path) ?? <String, dynamic>{};
    final sigs = await client.signatures(path);
    return (info, sigs.length);
  }

  /// Lot 371: the signature status of [path], read on the ORIGINAL
  /// bytes ( the raw /ByteRange seats of the skeleton ) crossed with
  /// the cryptographic verdicts of the worker. The decrypted sandbox
  /// copy would break the ByteRange of an encrypted signed file.
  Future<({String sigStatus, int docMdp})> _sigFactsOf(
      PdfRenderClient? client, String path) async {
    if (client == null) return (sigStatus: 'none', docMdp: 0);
    try {
      final src = await File(path).readAsBytes();
      final rawSigs = readSignaturesRaw(src);
      /* lot 472: the same bytes answer the certification signature
         ( /Perms /DocMDP ) the gates of the session read */
      final level = readDocMdp(src);
      final infos = await client.signatures(path);
      return (
        sigStatus:
            sigStatusOf(rawSigs, src.length, [for (final i in infos) i.valid]),
        docMdp: level?.p ?? 0,
      );
    } catch (_) {
      return (sigStatus: 'none', docMdp: 0);
    }
  }

  /// Lot 367: the l10n key of the crypt scheme of [d], '' when the
  /// file carries no readable /Encrypt: the lock badge of the status
  /// bar translates it.
  String _cryptKeyOf(_EditorDoc? d) {
    final c = d?.crypt;
    if (c == null) return '';
    final k = c['labelKey'];
    return k is String ? k : '';
  }

  /// Lot 367: the translated rows of the crypt report of the info
  /// dialog: the scheme, the revision, the open mode and the granted
  /// / denied permissions. The password never rides the report.
  List<String> _cryptRows(
      Map<dynamic, dynamic> c, String Function(String) t) {
    final labelKey = c['labelKey'] is String
        ? c['labelKey'] as String
        : 'pdf-crypt-unknown';
    final r = c['r'] is int ? c['r'] as int : 0;
    final bits = c['lengthBits'] is int ? c['lengthBits'] as int : 0;
    final openKey = c['userEmpty'] == true
        ? 'pdf-crypt-open-free'
        : c['ownerValid'] == true
            ? 'pdf-crypt-open-owner'
            : 'pdf-crypt-open-user';
    String keysOf(dynamic v) => v is List
        ? [for (final k in v) if (k is String) t(k)].join(', ')
        : '';
    return <String>[
      t('pdf-crypt-title'),
      '${t(labelKey)} · R$r · $bits ${t('pdf-crypt-bits')}',
      t(openKey),
      t('pdf-crypt-perms-title'),
      if (keysOf(c['permsGranted']).isNotEmpty)
        '${t('pdf-crypt-granted')}: ${keysOf(c['permsGranted'])}',
      if (keysOf(c['permsDenied']).isNotEmpty)
        '${t('pdf-crypt-denied')}: ${keysOf(c['permsDenied'])}',
    ];
  }

  @override
  void showDiagnostics() {
    final d = _doc;
    final t = widget.translator;
    showSharedMessage(
      context,
      t,
      title: t('pdf-diag-title'),
      message:
          '${d?.name ?? ''}\n'
          '${d?.pageCount ?? 0} p.\n'
          '${d?.sizeLabel ?? ''}\n'
          '${t('pdf-diag-incidents')}: 0',
    );
  }

  /* lot 287: the annotated copy as native annotations with their
     metadata ( author, dates, appearance ), asked destination. */
  @override
  Future<void> exportAnnotated() async {
    final d = _doc;
    if (d == null || _busy) return;
    /* lot 524: the save asks one question, the policy answers
       before a single byte is built: the rules with a security
       incidence live in the native core ( native/pdf_policy ),
       the pure Dart twin walks the same clauses when the symbols
       are absent, the words of the refusal answer the user */
    final policy = savePolicyOf(
        perm: d.perm,
        sigStatus: d.sigStatus,
        certified: d.certified,
        protected: d.isProtected,
        contentChanged: d.modified,
        marksChanged: d.marks.count != d.savedMarks);
    if (!policy.allowed) {
      if (policy.protectedRefusal) {
        await _protectedSaveRefused();
      } else {
        pdfViewLog('save refused by the permissions ( ${d.perm.docMdp} )'
            ': ${d.path}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('${widget.translator('pdf-crypt-perms-title')}'
                  ' : ${widget.translator(policy.refusalKey!)}')));
        }
      }
      return;
    }
    final t = widget.translator;
    final annotated = await _annotatedBytes(d);
    var bytes = annotated ?? await File(d.path).readAsBytes();
    /* lot 300: the save compresses the whole file the way Foxit
       and PDF-XChange do: the objects inside object streams, the
       cross reference as a filtered xref stream, the incremental
       history flattened away. The task answers the original bytes
       when the file resists ( encrypted, broken ), the save then
       keeps what it read. */
    /* lot 348: the annotated copy of a PLAIN file rides the
       complete rewrite of the save: the signature of the lot 324
       lands first ( in memory ), the rewrite of the lot 300 flattens
       every layer behind it, one xref stream answers, no /Prev
       chain, and the second /ID regenerates at every save. Lot 371
       ( the decision of Olivier, 12/12 ): a SIGNED or CERTIFIED
       file only accepts the INCREMENTAL save here too, the
       signature rides the annotated copy unbroken */
    final dateTz = pdfAnnotDateTz(DateTime.now());
    final incremental = policy.incremental;
    bytes = incremental
        ? await compute(stampSaveInfoTask, (bytes, dateTz))
        : await compute(saveRewriteTask, (bytes, dateTz));
    if (incremental) {
      pdfViewLog('v2 export annotated incremental ( signed/certified )'
          ': ${d.path}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(widget.translator('pdf-save-incremental'))));
      }
    }
    final name =
        '${d.name}-${t('pdf-pages-annotated')}.pdf';
    await _saveBytes(name, bytes);
  }

  @override
  Future<void> exportCompressed() async {
    final d = _doc;
    if (d == null || _busy) return;
    final t = widget.translator;
    setState(() => _busy = true);
    try {
      final jpegs = await _exportJpegs(d);
      if (jpegs == null || jpegs.isEmpty) return;
      final bytes = await compute(compressTask, (jpegs, d.sizes));
      await _saveBytes(
          '${d.name}-${t('pdf-pages-compressed')}.pdf', bytes);
    } catch (e) {
      pdfViewLog('v2 exportCompressed failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Future<void> exportPdfa() async {
    final d = _doc;
    if (d == null || _busy) return;
    setState(() => _busy = true);
    try {
      final jpegs = await _exportJpegs(d);
      if (jpegs == null || jpegs.isEmpty) return;
      final bytes = await compute(pdfaTask, (jpegs, d.sizes, d.name));
      await _saveBytes('${d.name}-PDFA.pdf', bytes);
    } catch (e) {
      pdfViewLog('v2 exportPdfa failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Future<void> exportJpeg() async {
    final d = _doc;
    if (d == null || _busy) return;
    final t = widget.translator;
    final dir = await getDirectoryPath(
        confirmButtonText: t('pdf-pages-export-jpeg'));
    if (dir == null) return;
    setState(() => _busy = true);
    try {
      /* lot 517: the tiles the rail selected answer the export, every
         page otherwise ( the DPI and the quality of the backstage keep
         their seats ) */
      final picked = <int>[
        for (var i = 0; i < d.sel.length; i++)
          if (d.sel[i]) i + 1,
      ];
      final jpegs = picked.isEmpty
          ? await _exportJpegs(d)
          : await _exportJpegs(d, pages: picked);
      if (jpegs == null || jpegs.isEmpty) return;
      final taken = <String>{};
      try {
        for (final e in Directory(dir).listSync()) {
          taken.add(e.uri.pathSegments.last);
        }
      } catch (_) {
        /* an empty folder simply starts at 001 */
      }
      var n = firstFreeNumber(taken, d.name);
      for (final jpeg in jpegs) {
        await File('$dir/${jpegName(d.name, n)}')
            .writeAsBytes(jpeg, flush: true);
        n++;
      }
    } catch (e) {
      pdfViewLog('v2 exportJpeg failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /* lot 338 + 339: the OCR walk of the convert tab ( b_ocr ). The
     tiles the rail selected answer, the page on stage otherwise:
     every page renders through the pdf worker at 144 dpi and the
     JPEG bytes walk to the pool of the confined OCR workers, the
     pinned models and the onnxruntime run inside their sandbox
     and this process keeps its memory flat. The pages walk
     CONCURRENT, the pool answers one page per worker, the order
     of the answer follows the order of the pages. The words land
     in a dialog, a refusal or a death answers its own line, no
     word is faked. */
  /* lot 349: the dialog of the languages the recognition
     reads ( the croquis of the 10/12 ): the base pack button on
     one side, the sorted scrollable list of the selected pack
     in the middle, one button per installed pack on the other
     side, the row mirrors under RTL. Lot 350: the pick rides
     to the pool, the next recognize walks the new models. */
  /* lot 338b: the answer of the walk, one honest line or the
     recognized text, the words stay selectable for a copy */
  /* lot 332: the unified walk. The history holds every undoable
     walk of the document in order ( a mark gesture, a paste, a
     text edit, a page operation ), the undo trades the current
     state against the previous entry: a step of another file
     reopens it, a step of the same file restores the marks in
     place. */
  @override
  void undoMark() {
    final d = _doc;
    if (d == null || _busy || !d.history.canUndo) return;
    final snap =
        d.history.undo(_stepOf(d), label: d.history.topUndoLabel);
    if (snap == null) return;
    if (snap.path != d.path) {
      unawaited(_restorePageStep(d, snap));
      return;
    }
    setState(() => _restoreInPlace(d, snap));
    pdfViewLog('v2 undo: ${d.marks.count} marks left');
  }

  /* lot 425: the list of the steps of the title bar walks n steps
     at once. One walk of the history trades one state, so n steps
     are n walks: the undo of the row answers the last one, the
     list answers the span ( Word and Excel read their list the
     same way ). The guard of every walk keeps the run safe while
     a worker holds the document. */
  void undoSteps(int steps) {
    for (var i = 0; i < steps; i++) {
      undoMark();
    }
  }

  void redoSteps(int steps) {
    for (var i = 0; i < steps; i++) {
      redoMark();
    }
  }

  @override
  void redoMark() {
    final d = _doc;
    if (d == null || _busy || !d.history.canRedo) return;
    final snap = d.history.redo();
    if (snap == null) return;
    if (snap.path != d.path) {
      unawaited(_restorePageStep(d, snap));
      return;
    }
    setState(() => _restoreInPlace(d, snap));
    pdfViewLog('v2 redo: ${d.marks.count} marks');
  }

  @override
  void setDpi(int dpi) {
    if (dpi >= 36 && dpi <= 600) _dpi = dpi;
  }

  @override
  void setQuality(int quality) {
    if (quality >= 10 && quality <= 100) _quality = quality;
  }

  /// Lot 295: the author the new annotations carry, the field of
  /// the General section reads it.
  @override
  String get authorName => _author;

  /// Lot 295: the field of the General section sets the author:
  /// every open document wears it on its next mark, the hover
  /// shows it, the save writes it as the /T of the annotations (
  /// ISO 32000-1 ). An empty name walks back to the account of
  /// the machine, the default the boot reads when the user never
  /// set one. The preference writes once the typing rests.
  @override
  void setAuthor(String name) {
    var n = name.trim();
    if (n.isEmpty) n = annotAuthor();
    if (n == _author) return;
    _author = n;
    for (final d in _docs) {
      d.marks.author = n;
      d.threads.author = n;
    }
    _notifyMarks();
    _authorTimer?.cancel();
    _authorTimer = Timer(const Duration(milliseconds: 600), () {
      unawaited(SharedPreferences.getInstance()
          .then((sp) => sp.setString('pdf-annot-author', n)));
    });
    pdfViewLog('v2 annot author set');
  }

  /* lot 328: the digests of the observables. After every mutation
     of a store the screen rebuilds the digest, the zones that
     watch it rebuild alone, the whole window never pays for a
     mark that moved one page. */
  EditorMarks _marksDigest() {
    final d = _doc;
    final ms = d?.marks.marks;
    /* lot 347: the Format categories follow the kind of the
       selected mark ( the typewriter answers a text, every other
       object answers an object ), the selection bumps land here */
    final si = d?.marks.selected ?? -1;
    final selKind = si >= 0 && ms != null && si < ms.length
        ? (ms[si].type == PdfMarkType.typewriter ? 'text' : 'object')
        : 'none';
    /* lot 419: the threads whose anchor walked away ( the
         erasure of the object, the undo of its birth ) leave
         before the digest reads */
    if (d != null) {
      d.threads.pruneOrphans([for (final m in d.marks.marks) m.uid]);
    }
    return EditorMarks(
      count: d?.marks.count ?? 0,
      selKind: selKind,
      /* lot 422: the uid of the selected object, the comments panel
         wears the red border on the thread of that anchor */
      selUid: si >= 0 && ms != null && si < ms.length ? ms[si].uid : -1,
      /* lot 332: the unified history answers the buttons, the
         marks and the page operations walk one list */
      canUndo: d != null && d.history.canUndo,
      canRedo: d != null && d.history.canRedo,
      /* lot 320: the marks of the tab walk in as the comment rows
         of the rail panel, the panel filters them and opens them */
      comments: [
        if (ms != null)
          for (var i = 0; i < ms.length; i++)
            PdfCommentRow(
              page: ms[i].page,
              mark: i,
              tool: widget.translator(markToolKey(ms[i].type)),
              author: ms[i].author ?? '',
              text: ms[i].text,
              color: ms[i].color,
            ),
      ],
      /* lot 419: the threads of the document and the author of
         the session walk in */
      threads: d?.threads.threads ?? const [],
      selfAuthor: d?.marks.author ?? '',
      /* lot 426: the wording of the two stacks of the history, the
         list of the chevrons of the title bar reads it ( the depth
         of each stack answers the length of its list ) */
      undoLabels: d?.history.undoLabels ?? const [],
      redoLabels: d?.history.redoLabels ?? const [],
    );
  }

  /// Lot 328: rebuilds the marks digest after a store mutation.
  void _notifyMarks() => _signals.marks.value = _marksDigest();

  /// Lot 328: rebuilds the page selection digest of the rail.
  void _notifySelection() {
    final d = _doc;
    _signals.selection.value = EditorSelection(
      flags: d?.sel ?? const [],
      count: d == null ? 0 : selectedCountOf(d.sel),
    );
  }

  /* lot 423: the walk between the open documents ( Ctrl+Tab,
     Ctrl+Shift+Tab; lot 428: Ctrl+PageUp, Ctrl+PageDown ). The strip
     turns around: the last tab hands to the first, like the tabs
     of a browser. */
  void _stepDoc(int delta) {
    if (_docs.length < 2) return;
    final from = _active < 0 ? 0 : _active;
    final n = _docs.length;
    final next = ((from + delta) % n + n) % n;
    _selectDoc(next);
  }

  /* lot 424: Ctrl+1 to Ctrl+9 walk straight to the tab of that
     rank, the keys of the browsers and of Word. */
  void _selectDoc(int i) {
    if (i < 0 || i >= _docs.length || i == _active) return;
    setState(() => _active = i);
    _signals.editingText.value = false;
    _syncFromDoc();
  }

  /* lot 328: after a lifecycle walk ( an open, a close, a page
     operation, a tab switch ) the signals read the stores again,
     the zones and the screen stay honest with one another */
  void _syncFromDoc() {
    final d = _doc;
    _signals.page.value = d?.currentPage ?? 1;
    _notifySelection();
    _notifyMarks();
    _syncReadOnlyProbe();
    _syncStrandedProbe();
  }

  /* lot 355: the probe of a read only document. One polite pass
     asks the ORIGINAL whether its write came back: ten seconds
     on the local disk, sixty on a network share ( a UNC path ),
     each pass is one open and one close, nothing else. The pass
     that finds the write flips the badge of the status bar, the
     click of the badge answers the reload. */
  void _syncReadOnlyProbe() {
    final d = _doc;
    final want = !kIsWeb && d != null && d.readOnly && !d.freed;
    if (!want) {
      _readOnlyProbe?.cancel();
      _readOnlyProbe = null;
      return;
    }
    if (_readOnlyProbe != null) return;
    _readOnlyProbe = Timer.periodic(
        probeDelayOf(d.path), (_) => _probePass());
  }

  /* lot 364: the watcher of the homes a save left behind. The
     tab points its file elsewhere, the network home it left
     answered unreachable at the save ( strandedFrom ): one
     polite pass each minute asks only whether the old road
     answered again, the toast of the come back tells the user,
     the watcher stops once every tab came home */
  void _syncStrandedProbe() {
    final want = !kIsWeb && _docs.any((d) => d.strandedFrom != null);
    if (!want) {
      _strandedProbe?.cancel();
      _strandedProbe = null;
      return;
    }
    if (_strandedProbe != null) return;
    _strandedProbe = Timer.periodic(const Duration(seconds: 60),
        (_) => _probeStranded());
  }

  Future<void> _probeStranded() async {
    if (_strandedBusy) return;
    _strandedBusy = true;
    try {
      for (final d in List<_EditorDoc>.of(_docs)) {
        final p = d.strandedFrom;
        if (p == null) continue;
        if (await File(p).exists()) {
          _rerender(() => d.strandedFrom = null);
          _toastServerBack(pdfFileBaseName(p));
        }
      }
    } finally {
      _strandedBusy = false;
      if (mounted) _syncStrandedProbe();
    }
  }

  /* lot 364: the toast of the server come back walks the native
     notifier of the platform, the click shows the window, one
     toast by file by episode of cut */
  void _toastServerBack(String name) {
    try {
      final n = LocalNotification(
          title: 'Lestang Outils',
          body: serverBackToastBody(name, widget.translator.call));
      n.onClick = () {
        windowManager.show();
        windowManager.focus();
      };
      unawaited(n.show());
    } catch (_) {
      /* a platform that refuses answers the log alone */
    }
  }

  Future<void> _probePass() async {
    final d = _doc;
    if (d == null || !d.readOnly || d.freed) {
      _syncReadOnlyProbe();
      return;
    }
    /* lot 359: the pass takes the deny-write handle itself:
       the file stays ours between the badge and the click of the
       reload, no writer sneaks in between */
    final lock = FileWriteLock.acquire(d.path);
    if (lock == null) return;
    if (!mounted || d != _doc || !d.readOnly || d.freed) {
      lock.release();
      return;
    }
    pdfViewLog('read only probe: the write came back');
    _readOnlyProbe?.cancel();
    _readOnlyProbe = null;
    setState(() {
      d.lock = lock;
      d.freed = true;
    });
  }

  // ------------------------------------------------------ snapshot

  PdfEditorViewState _snapshot(bool dark) {
    final d = _doc;
    /* lot 328: the interaction fields read the signals ( the
       digests answer the marks and the selection ), the lifecycle
       fields stay with the screen */
    final marks = _signals.marks.value;
    final sel = _signals.selection.value;
    return PdfEditorViewState(
      busy: _busy,
      hasDocument: d != null,
      documentPath: d?.path,
      pageCount: d?.pageCount ?? 0,
      selectedCount: sel.count,
      pageSelected: sel.flags,
      comments: marks.comments,
      marksCount: marks.count,
      canUndo: marks.canUndo,
      canRedo: marks.canRedo,
      /* lot 425: the depth of the two stacks of the history, read
         by the lists of the chevrons of the title bar ( the base of
         the open never counts as a step ) */
      undoDepth: d == null ? 0 : (d.history.undoCount - 1).clamp(0, 999).toInt(),
      redoDepth: d == null ? 0 : d.history.redoCount,
      recentPaths: _recents,
      canMakeDefault: !kIsWeb && Platform.isWindows,
      /* lot 347: a mark under the plain select tool wakes the
         Format tab too, the categories follow the kind */
      formatVisible: d != null &&
          (_signals.tool.value != 'select' ||
              _signals.marks.value.selKind != 'none'),
      formatSelKind: _signals.marks.value.selKind,
      searchOpen: _signals.searchOn.value,
      outlineOpen: _signals.railOn.value &&
          _signals.railPanel.value == RailPanel.bookmarks,
      railOpen: _signals.railOn.value,
      viewMode: _signals.layout.value,
      dpi: _dpi,
      quality: _quality,
      activeTool: _signals.tool.value,
      docName: d == null ? null : _docLabel(d.name),
      modified: d != null && docHasUnsavedChanges(
            modified: d.modified,
            marksCount: d.marks.count,
            savedMarks: d.savedMarks,
          ),
      zoomPercent: _signals.zoom.value,
      currentPage: _signals.page.value,
      fileSizeLabel: d?.sizeLabel ?? '',
      isProtected: d?.isProtected ?? false,
      isReadOnly: d?.readOnly ?? false,
      isFreed: d != null && d.readOnly && d.freed,
      cryptKey: _cryptKeyOf(d),
      sigStatus: d?.sigStatus ?? 'none',
      certified: d?.certified ?? false,
      interfaceLang: widget.translator.language,
    );
  }

  // -------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final state = _snapshot(dark);
    return LayoutBuilder(builder: (context, c) {
      _viewW = c.maxWidth;
      _viewH = c.maxHeight;
      final shell = PdfEditorShell(
        translator: widget.translator,
        dark: dark,
        state: state,
        signals: _signals,
        actions: this,
        wheelMode: _wheelMode,
        onWheelModeChanged: (mode) =>
            setState(() => _wheelMode = mode),
        onSelectRibbonTab: (t) => _signals.tab.value = t,
        /* lot 383: the backstage pre-warms the pool too, a recent
           walks the open without the file dialog */
        onOpenFile: () {
          unawaited(_ensureClient());
          setState(() => _backstage = true);
        },
        backstageOpen: _backstage,
        docs: [
          for (final d in _docs)
            DocTabData(
              d.path,
              /* lot 326: the tab shows the extension of the file */
              _docLabel(d.name),
              /* lot 319: the tab dot reads the same truth as the
                 close confirm, marks included */
              modified: docHasUnsavedChanges(
                modified: d.modified,
                marksCount: d.marks.count,
                savedMarks: d.savedMarks,
              ),
            )
        ],
        activeDoc: _active,
        onSelectDoc: _selectDoc,
        onCloseDoc: (i) => unawaited(_closeDocAt(i)),
        onAddDoc: open,
        onSelectPanel: (p) => _signals.railPanel.value = p,
        onToggleRail: toggleRail,
        /* lot 325: the click log of the stage lives inside the
           zone of the viewer ( lot 328 ) */
        viewer: _viewerZone(state, dark),
        outlineRows: _outline,
        onOutlineGo: goToPage,
        /* lot 320: a comment row walks the stage to its page and
           selects its mark */
        onOpenComment: (page, mark) {
          goToPage(page);
          final d = _doc;
          if (d == null) return;
          d.marks.selected = mark;
          _notifyMarks();
        },
        /* lot 419: the comment threads of the rail walk the store
           of the active document */
        commentActions: _commentActionsOf(),
        onDragWindow: kDesktopWindow
            ? () => unawaited(windowManager.startDragging())
            : null,
        onOpenTools: widget.onOpenTools,
        /* lot 425: the chevrons of the history of the title bar */
        onUndoSteps: undoSteps,
        onRedoSteps: redoSteps,
        /* lot 430: the search of the document, the box of the title
           bar is its ONE door ( Ctrl+F lands in the field ) */
        findController: _findCtrl,
        findFocus: _findFocus,
        findTail: _findTail,
        onFindChanged: (q) => unawaited(_findRun(q)),
        onFindSubmitted: _findSubmitted,
        thumbOf: _doc == null ? null : _thumbOf,
        pageSizeOf: _doc == null ? null : _pageSizeOf,
        /* lot 326: the rail selects spans, copies a dragged tile
           and stamps its tiles with the file state */
        onRangeSelect: _selectPageRange,
        onCopyPage: copyPage,
        onUndoRealign: (pages) => unawaited(_undoRealignPages(pages)),
        realignUndoablePages:
            _doc?.realignUndo.undoablePages ?? const <int>[],
        thumbNamespace: _doc?.path,
        backstage: FileBackstage(
          translator: widget.translator,
          dark: dark,
          state: state,
          actions: this,
          onClose: () => setState(() => _backstage = false),
        ),
      );

      /* lot 333: the raw side buttons of the mouse ride the undo
         and the redo over the whole window ( back walks back,
         forward walks the traded branch again ), the same answer
         as the Ctrl+Z and the Ctrl+Y of the keys; a mouse that
         speaks the keyboard rides the key handler already */
      return ClientStartGate<PdfRenderClient>(
        future: _clientFlight.pending,
        busy: _busy,
        busyTitle: widget.translator('pdf-status-busy'),
        busyDialog: _realignProgress == null || _realignCancel == null
            ? null
            : RealignProgressDialog(
                translator: widget.translator,
                dark: dark,
                progress: _realignProgress!,
                onCancel: _realignCancel!,
              ),
        translator: widget.translator,
        dark: dark,
        child: Listener(
          onPointerDown: (e) {
            if (_signals.editingText.value) return;
            final ride = sideRideOf(e.buttons);
            if (ride < 0) {
              undoMark();
            } else if (ride > 0) {
              redoMark();
            }
          },
          child: shell,
        ),
      );
    });
  }

  /* lot 328: the stage zone, the only place of the shell that
     answers the zoom, the layout and the walk of the pages: the
     subscriber rebuilds alone, the ribbon never hears about it */
  Widget _viewerZone(PdfEditorViewState state, bool dark) {
    final s = _signals;
    return AnimatedBuilder(
      animation: Listenable.merge([
        s.zoom,
        s.layout,
        s.page,
        s.marks,
        s.editingText,
        s.tool,
      ]),
      builder: (context, _) => Stack(children: [
        Listener(
          onPointerDown: (e) => pdfViewLog(
              'pointer down window ${e.position.dx.round()}'
              ' ${e.position.dy.round()}'),
          child: PdfViewer(
            translator: widget.translator,
            dark: dark,
            /* lot 450: the viewer follows the active tool, the
               hand pans the stage with the mouse */
            tool: s.tool.value,
            wheelMode: _wheelMode,
            layout: s.layout.value,
            zoomPercent: s.zoom.value,
            pageCount: state.pageCount,
            currentPage: s.page.value,
            onPage: goToPage,
            /* lot 426: the scroll of the stage tells the window
               which page it shows, the rail and the status bar
               follow the ONE door of the page */
            onVisiblePage: _showVisiblePage,
            /* lot 609: the window of the stage feeds the raw cells
               of the visible area ( ADR 0017 ): every page the
               viewport touches reads its local rect, the grid asks
               its crops and evicts behind the travel */
            onStageVisible: (m) => _stageVisible.value = m,
            pageOf: _pageOf,
            onOpen: open,
            onPinchSettle: setZoomPercent,
            pageSizeOf: _doc == null ? null : _pageSizeOf,
          ),
        ),
      ]),
    );
  }

  /// The real size of a 1-based page in PDF points, the A4 box
  /// when the document does not tell ( lot 293: the page boxes of
  /// the viewer and the thumbnails follow it ).
  List<double> _pageSizeOf(int page) {
    final d = _doc;
    if (d != null &&
        page >= 1 &&
        page <= d.sizes.length &&
        d.sizes[page - 1].length >= 2) {
      return d.sizes[page - 1];
    }
    return [595.0, 842.0];
  }

  /// The thumbnail of a page for the rail, rendered small. Lot
  /// 295: the tiles fill the rail now, the render walks to 0.5 of
  /// the page so the wide tiles stay crisp on the hi-dpi screens (
  /// the rows stay lazy, only the visible tiles ask the worker ).
  Widget _thumbOf(int page) {
    final d = _doc;
    final client = _client;
    if (d == null || client == null) return const SizedBox.shrink();
    final size = page >= 1 && page <= d.sizes.length &&
            d.sizes[page - 1].length >= 2
        ? d.sizes[page - 1]
        : [595.0, 842.0];
    /* lot 326: the vignette tells the story of the page, its
       marks ride above the bitmap, read only */
    return Stack(children: [
      RenderedPage(
          client: client,
          path: d.path,
          page: page,
          scale: 0.5,
          /* lot 429: the rail rides at pri 2, the routing sends
             the thumbnail behind the page on stage */
          pri: 2,
          /* lot 609: the vignette owns its fit: a giant page asks
             the scale that fits its own pixel budget ( ADR 0017 ),
             never the 0.5 of the box alone */
          pageSize: size,
          cache: _pageCache),
      Positioned.fill(child: _thumbMarksOf(page, size)),
    ]);
  }

  /* lot 326: the marks of a thumbnail, read only: no handle, no
     caret, no hover, the painter draws the plain shapes of the
     page at the scale of the vignette */
  Widget _thumbMarksOf(int page, List<double> size) {
    final d = _doc;
    if (d == null) return const SizedBox.shrink();
    return IgnorePointer(
        child: MarksOverlay(
      page: page,
      pdfW: size[0],
      pdfH: size[1],
      tool: 'select',
      marks: d.marks.ofPage(page),
      selected: -1,
      multi: const {},
      translator: widget.translator,
      onAdd: (_) {},
      onEraseAt: (x, y) {},
      onSelect: (i) {},
      onMoveSelected: (dx, dy) {},
      onTextAt: (x, y, w, h) {},
      onEditText: () {},
      onResizeSelected: (x, y, w, h, pts) {},
      onRotateSelected: (deg) {},
      onCommitText: (_) {},
      onAddComment: () {},
      onGestureStart: () {},
      onGestureEnd: () {},
    ));
  }

  /* lot 326: the title bar and the tab show the extension of the
     file, the suggestions of the save keep the bare name */
  String _docLabel(String name) =>
      name.toLowerCase().endsWith('.pdf') ? name : '$name.pdf';

  /// The rendered page widget, the bytes come from the cache or the
  /// worker; the marks layer rides above it ( lot 287 ).
  Widget _pageOf(int page) {
    final d = _doc;
    final client = _client;
    if (d == null || client == null) {
      /* lot 423: the wheel of the mockup, one gabarit */
      return const Center(child: MockSpinner(size: 28));
    }
    final scale = 1.2 * _signals.zoom.value / 100.0;
    final size = page >= 1 &&
            page <= d.sizes.length &&
            d.sizes[page - 1].length >= 2
        ? d.sizes[page - 1]
        : [595.0, 842.0];
    /* lot 451: the page rides a key of its own scale, a new zoom gets
       a fresh state and a fresh render, never the bitmap of the
       previous zoom stretched in the box.
       Lot 609: the stage renders the visible area in RAW crops (
       ADR 0017 ): the widget asks the crop of every cell of the
       window at the physical scale and paints its pixels one to
       one, the page never crosses the channel whole anymore, the
       budget of the byte cache stays the eviction trigger of the
       margin. */
    final rendered = VisiblePage(
        key: ValueKey('${d.path}|$page|$scale'),
        client: client,
        path: d.path,
        page: page,
        scale: scale,
        pageSize: size,
        visible: _stageVisible,
        byteBudget: _pageCache.budgetBytes,
        pri: 0);
    /* lot 325: each page keeps its own raster layer: the hover and
       the drag of the marks repaint the overlay alone, the page
       bitmap behind stays cached */
    return RepaintBoundary(
        child: Stack(children: [
      /* lot 451: the bitmap fills the page box ( tight constraints,
         BoxFit.fill stretches it ): a non-positioned child of the
         stack kept the intrinsic size of the bitmap, and a bitmap
         smaller than the box ( a clamp of the worker, a light dpi
         scale ) left the white of the page bare at the bottom and
         the right of the content */
      Positioned.fill(child: rendered),
      /* lot 401: the words of the OCR ride ABOVE the marks:
         the stack stops at the first child that claims, the
         translucent gestures of the marks starve a layer
         riding below, the gate of the layer claims the boxes
         of the words alone, an armed tool or the inline
         editor ignores the words */
      Positioned.fill(
          child: IgnorePointer(
              ignoring: _signals.tool.value != 'select' ||
                  _signals.editingText.value,
              child: OcrTextLayer(
                  words: d.ocrWords[page] ?? const [],
                  marks: [
                    for (final m in d.marks.ofPage(page))
                      Rect.fromLTWH(m.x, m.y, m.w, m.h),
                  ],
                  pdfW: size[0],
                  pdfH: size[1]))),
      Positioned.fill(child: MarksOverlay(
        page: page,
        pdfW: size[0],
        pdfH: size[1],
        tool: _signals.tool.value,
        /* lot 401: the beam of the text answers the pages that carry
           the words of the OCR, the reader sees the drag coming */
        textSelect: _signals.tool.value == 'select' &&
            (d.ocrWords[page]?.isNotEmpty ?? false),
        marks: d.marks.ofPage(page),
        selected: d.marks.selectedOnPage(page),
        multi: d.marks.multiOnPage(page),
        /* lot 300: the Ctrl tap toggles the mark in the Ctrl
           selection, the whole set moves, copies and drops at
           once */
        onToggleSelect: (i) {
          d.marks.toggleMultiOnPage(page, i);
          _signals.editingText.value = false;
          _notifyMarks();
        },
        textEditing: _signals.editingText.value,
        translator: widget.translator,
        onStyleText: (start, end, text, delta) {
          /* lot 316: the format bar of the inline editor styles
             the range of the selection, the words and the style
             land ONE undo op */
          if (d.marks.styleSelectedText(text, start, end, delta)) {
            _notifyMarks();
            pdfViewLog('v2 mark styled on page $page');
          }
        },
        onAdd: (m) {
          /* lot 347: a shape is born with the frozen criteria of
             the Définir par défaut, the colour and the dash of the
             objects walk into the store */
          d.marks.add(m.styled(
              color: _markDefaults.color, dashed: _markDefaults.dashed));
          _notifyMarks();
          pdfViewLog('v2 mark ${m.type.name} on page $page');
        },
        onEraseAt: (x, y) {
          if (d.marks.eraseAt(x, y)) {
            _notifyMarks();
            pdfViewLog('v2 mark erased on page $page');
          }
        },
        onSelect: (i) {
          d.marks.selectOnPage(page, i);
          _signals.editingText.value = false;
          _notifyMarks();
        },
        onMoveSelected: (dx, dy) {
          d.marks.moveSelected(dx, dy);
          _notifyMarks();
        },
        /* lot 298: the text box lands on the page at once, its
           words walk inline inside its box, the double tap of any
           other object opens its comment entry ( lot 347 ) */
        onTextAt: (x, y, w, h) {
          /* lot 347: the words of a fresh text box wear the frozen
             colour and size of the Définir par défaut */
          d.marks.add(PdfMarkModel(
              type: PdfMarkType.typewriter,
              page: page,
              x: x,
              y: y,
              w: w,
              h: h,
              color: _markDefaults.color,
              fontSize: _markDefaults.fontSize));
          _signals.editingText.value = true;
          _notifyMarks();
          pdfViewLog('v2 text mark on page $page');
        },
        onEditText: () => _signals.editingText.value = true,
        onResizeSelected: (x, y, w, h, pts) {
          d.marks.resizeSelected(x, y, w, h, pts);
          _notifyMarks();
        },
        /* lot 340: the rotation handle walks the angle of the
           selected frame, one undo op per gesture */
        onRotateSelected: (deg) {
          d.marks.rotateSelected(deg);
          _notifyMarks();
        },
        /* lot 298: the drag of a move or a grab handle brackets
           itself, the release pushes one undo op for the whole
           gesture */
        onGestureStart: () => d.marks.beginGesture(),
        onGestureEnd: () {
          d.marks.endGesture();
          _notifyMarks();
        },
        onCommitText: (text) {
          _signals.editingText.value = false;
          if (text.isEmpty) {
            d.marks.removeSelected();
          } else {
            d.marks.updateSelectedText(text);
          }
          _notifyMarks();
          pdfViewLog('v2 text mark committed on page $page');
        },
        onAddComment: () => _openMarkComment(d),
        /* lot 419: the carriers of a thread open or create theirs,
           the flow walks the rail on the comments tab */
        onOpenThread: () => _openThreadOfSelected(d),
      )),
      /* lot 401: the words of the OCR ride ABOVE the marks:
         the stack stops at the first child that claims, the
         translucent gestures of the marks starve a layer
         riding below, the gate of the layer claims the boxes
         of the words alone, an armed tool or the inline
         editor ignores the words */
      Positioned.fill(
          child: IgnorePointer(
              ignoring: _signals.tool.value != 'select' ||
                  _signals.editingText.value,
              child: OcrTextLayer(
                  words: d.ocrWords[page] ?? const [],
                  marks: [
                    for (final m in d.marks.ofPage(page))
                      Rect.fromLTWH(m.x, m.y, m.w, m.h),
                  ],
                  pdfW: size[0],
                  pdfH: size[1]))),
    ]));
  }

  /* Lot 287, lot 295, lot 298: the words of a text box walk
     inline inside its own box ( the caret of the editor, Enter or
     a click away commits ), the double tap of any other object
     opens its info dialog: the tool it wears, its author, its
     dates and its words ride next to the field, the save writes
     everything back on the mark. */
  /// Lot 347: the bold and the italic of the Format tab walk the
  /// words of the selected typewriter as ONE undo op, the flag
  /// toggles: the whole words wear it or drop it together.
  /* lot 358: the palette of the border and of the fill: the
     picked swatch lands on the selection, the store answers
     one undo op per object the way the move does */
  Future<void> _pickMarkColor(bool fill) async {
    final dm = _doc;
    if (dm == null) return;
    final t = widget.translator;
    final picked = await showColorPalette(
        context,
        t,
        t(fill ? 'pdf-ribbon-fill-color' : 'pdf-ribbon-border-color'));
    if (picked == null || !mounted) return;
    final landed = fill
        ? dm.marks.fillSelected(picked)
        : dm.marks.colorSelected(picked);
    if (landed) _notifyMarks();
  }

  void _toggleRunFlag(bool bold) {
    final d = _doc;
    final i = d?.marks.selected ?? -1;
    if (d == null || i < 0 || i >= d.marks.marks.length) return;
    final m = d.marks.marks[i];
    if (m.type != PdfMarkType.typewriter || m.text.isEmpty) return;
    final runs = m.runs.isEmpty ? [PdfMarkRun(text: m.text)] : m.runs;
    final all = runs.every((r) => bold ? r.bold : r.italic);
    d.marks.styleSelectedText(
        m.text,
        0,
        m.text.length,
        bold ? PdfRunStyleDelta(bold: !all) : PdfRunStyleDelta(italic: !all));
    _notifyMarks();
    pdfViewLog('v2 mark ${bold ? 'bold' : 'italic'} ${!all}');
  }

  /// Lot 347: Définir par défaut reads the selected mark and
  /// freezes its criteria ( the colour, the size of the words, the
  /// dash ): the next marks are born with them, the freeze walks
  /// the preferences and lives past the sessions.
  void _freezeMarkDefaults() {
    final d = _doc;
    final i = d?.marks.selected ?? -1;
    if (d == null || i < 0 || i >= d.marks.marks.length) return;
    final next = MarkDefaults.ofMark(d.marks.marks[i]);
    setState(() => _markDefaults = next);
    unawaited(SharedPreferences.getInstance().then(
        (sp) => sp.setString(kMarkDefaultsPrefKey, markDefaultsEncode(next))));
    pdfViewLog('v2 mark defaults frozen: ${markDefaultsEncode(next)}');
  }

  /* lot 347: the double tap of an object opens the comment entry
     ( the rotated text box walks here too, its words never edit
     inline ), the info line of the metadata stays, the words walk
     into the comments panel of the rail. Lot 384: the box of the
     template replaces the raw SDK one, the controller lives in the
     state of the box ( the lot 291 box never disposed it ) and the
     OK action reads the template button, no Material blue. */
  Future<void> _openMarkComment(_EditorDoc d) async {
    final t = widget.translator;
    final i = d.marks.selected;
    if (i < 0 || i >= d.marks.marks.length) return;
    final m = d.marks.marks[i];
    /* the pointer to the object: the author, the creation and the
       modification dates of the ISO 32000-1 metadata */
    final info = [
      if (m.author != null && m.author!.isNotEmpty) m.author!,
      if (m.created != null) m.created!,
      if (m.modified != null) m.modified!,
    ].join(' · ');
    final text = await showPdfEditorComment(context, t,
        title: t('pdf-mark-add-comment'),
        info: info.isEmpty ? null : info,
        initial: m.text,
        hint: t('pdf-pages-text-placeholder'));
    if (text == null || !mounted) return;
    d.marks.updateSelectedText(text);
    _notifyMarks();
    pdfViewLog('v2 mark info edited on page ${m.page}');
  }

  /* lot 419: the double tap of a carrier object ( and the Nouveau
     commentaire button ) opens the thread the object already owns
     or births its empty root: the thread inherits the kind, the
     colour and the page of its object, the words of a highlight
     ride as its quote, the other kinds seat their pin at the
     heart of the box. The rail walks on the comments tab, the
     composer owns the words of the root, the object stays
     selected. */
  void _openThreadOfSelected(_EditorDoc d) {
    final i = d.marks.selected;
    if (i < 0 || i >= d.marks.marks.length) return;
    final m = d.marks.marks[i];
    final kind = threadKindOfMark(m.type);
    if (kind == null) {
      unawaited(_openMarkComment(d));
      return;
    }
    final thread = d.threads.openOrCreate(
      markUid: m.uid,
      kind: kind,
      color: m.color,
      page: m.page,
      quote: m.text.isEmpty ? null : m.text,
      pin: kind == PdfThreadKind.highlight
          ? null
          : [m.x + m.w / 2, m.y + m.h / 2],
    );
    _signals.railPanel.value = RailPanel.comments;
    _signals.railOn.value = true;
    _notifyMarks();
    pdfViewLog(
        'v2 comment thread ${thread.id} of the ${kind.name} on page ${m.page}');
  }

  /* lot 419: the bundle of the rail of the ACTIVE document,
     null on the empty stage ( the tab switch rebuilds the shell
     and the bundle walks the new document ). */
  CommentPanelActions? _commentActionsOf() {
    final d = _doc;
    return d == null ? null : _commentActions(d);
  }

  /* lot 419: the bundle the rail calls: every walk lands on the
     store of its document then the digest rebuilds, the panel
     stays dumb. */
  CommentPanelActions _commentActions(_EditorDoc d) {
    /* lot 420: the words, the states, the locks and the markings
       of the threads live in the FILE now, a walk leaves the tab
       unsaved; the fold alone never does ( it stays in the
       session, no reader has a word for it ) */
    void changed() {
      d.modified = true;
      _notifyMarks();
    }

    return CommentPanelActions(
        onNewComment: () => _openThreadOfSelected(d),
        onLocate: (thread) {
          final marks = d.marks.marks;
          for (var i = 0; i < marks.length; i++) {
            if (marks[i].uid == thread.markUid) {
              goToPage(marks[i].page);
              d.marks.selected = i;
              _notifyMarks();
              return;
            }
          }
          goToPage(thread.page);
        },
        onSendRoot: (id, text) {
          if (d.threads.sendRoot(id, text)) changed();
        },
        onCancelRoot: (id) {
          d.threads.cancelRoot(id);
          _notifyMarks();
        },
        onReply: (id, parentId, text) {
          if (d.threads.reply(id, text, messageId: parentId) != null) {
            changed();
          }
        },
        onEditMessage: (id, messageId, text) {
          if (d.threads.editMessage(id, messageId, text)) changed();
        },
        onSetStatus: (id, messageId, state) {
          if (d.threads.setStatus(id, messageId, state)) changed();
        },
        onToggleLock: (id, messageId) {
          if (d.threads.toggleLock(id, messageId)) changed();
        },
        onToggleMarked: (id, messageId) {
          if (d.threads.toggleMarked(id, messageId)) changed();
        },
        onToggleCollapse: (id) {
          d.threads.toggleCollapse(id);
          _notifyMarks();
        },
        onDeleteMessage: (id, messageId) {
          if (d.threads.removeMessage(id, messageId)) changed();
        });
  }
}

/* Lot 298: the glossary key of the name of the tool one mark
   wears, the info dialog reads it as its title. */
String markToolKey(PdfMarkType type) {
  switch (type) {
    case PdfMarkType.typewriter:
      /* lot 310: the mark answers the typewriter of the readers,
         the text box key waits for the real zone tool */
      return 'pdf-ribbon-typewriter';
    case PdfMarkType.rect:
      return 'pdf-pages-tool-rectangle';
    case PdfMarkType.ellipse:
      return 'pdf-pages-tool-ellipse';
    case PdfMarkType.line:
      return 'pdf-pages-tool-line';
    case PdfMarkType.arrow:
    case PdfMarkType.arrow2:
      return 'pdf-pages-tool-arrow';
    case PdfMarkType.highlight:
      return 'pdf-pages-tool-highlight';
    case PdfMarkType.freehand:
      return 'pdf-ribbon-pencil';
    case PdfMarkType.redact:
      return 'pdf-pages-tool-redaction';
    case PdfMarkType.stamp:
      return 'pdf-ribbon-stamp';
    case PdfMarkType.cloud:
      return 'pdf-tool-cloud';
    case PdfMarkType.polygon:
      return 'pdf-tool-polygon';
    case PdfMarkType.image:
      return 'pdf-ribbon-image-from-file';
  }
}

/* lot 354: the honest dialog picks its words by the reason of
   the refusal, the password keeps its own loop above */
String openRefusalTitleKey(String refusal) {
  switch (refusal) {
    case 'locked':
      return 'pdf-open-locked';
    case 'denied':
      return 'pdf-open-denied';
    case 'unreachable':
      return 'pdf-open-unreachable';
    /* lot 462: the worker that timed out or died answers the engine,
       never the file. The two reasons answered 'pdf-open-refused'
       once, so a killed 173 MB open read "the file refuses to open"
       and the user looked for a fault of his own document */
    case 'timeout':
    case 'dead':
      return 'pdf-open-slow';
    /* lot 414: a certificate lock is a refusals of ours, the statement
       of the box says so and the cause rides under it ( the certificate
       scheme of the crypt panel, one key of the seventeen glossaries ) */
    case 'certificate':
    /* lot 471: the scheme of the standard handler the core does not
       implement is a refusal of OURS, and the cause under the statement
       is the name of the scheme, never a password the box would ask */
    case 'unsupported':
      return 'pdf-open-refused';
    default:
      return 'pdf-open-refused';
  }
}

/* Lot 414: the cause a refusal of the OPEN owns, under the statement
   of the box. A certificate-encrypted file ( Adobe.PubSec, the
   /Recipients of a PKCS#7 envelope ) has no password at all: the
   reader needs the private key of its recipient, which no password
   dialog ever asks. Null for every other reason, the box keeps its
   single statement ( lot 384 ). */
String? openRefusalMessageKey(String refusal) => switch (refusal) {
      'certificate' => 'pdf-crypt-pubsec',
      /* lot 471: /V 4 /CFM /None, /V 3, an unmapped crypt filter: the
         box names the scheme it cannot read instead of asking a word */
      'unsupported' => 'pdf-crypt-unknown',
      _ => null,
    };

/* lot 355: the polite cadence of the probe of a read only
   document: ten seconds on the local disk, sixty on a network
   share ( a UNC path ), each pass is one open and one close */
Duration probeDelayOf(String path) =>
    isUncPath(path)
        ? const Duration(seconds: 60)
        : const Duration(seconds: 10);

/* lot 363: the network home of a path, the UNC road of Windows
   ( the double backslash or the double slash ) */
bool isUncPath(String path) =>
    path.startsWith('\\\\') || path.startsWith('//');

/* lot 363: the memory of the home the tab left behind arms only
   when the old home answers unreachable: a plain copy elsewhere,
   a server alive, never arms a watcher */
String? strandedFromOf(
        String oldPath, String dest, bool oldReachable) =>
    !oldReachable && oldPath != dest && isUncPath(oldPath)
        ? oldPath
        : null;

/* lot 364: the body of the toast of the server come back: the
   name of the file walks in front, the translator answers the
   words of the language of the user */
String serverBackToastBody(String name, String Function(String) t) =>
    '$name ${t('pdf-toast-server-back')}';

/// "1,2 Mo" and friends, locale-free ( the status bar shows it raw ).
String _sizeLabel(int bytes) {
  if (bytes < 1024) return '$bytes o';
  if (bytes < 1048576) return '${(bytes / 1024).toStringAsFixed(1)} Ko';
  return '${(bytes / 1048576).toStringAsFixed(1)} Mo';
}
