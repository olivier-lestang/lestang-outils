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
part 'screen_actions.dart';
part 'screen_view.dart';
part 'screen_impl.dart';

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
  State<PdfEditorScreen> createState() => _PdfEditorScreenStateImpl();
}

/// Foundation of the editor state: fields, lifecycle and client startup.
///
/// The abstract declarations keep methods implemented by the subclasses
/// visible to this base and to the existing IO and OCR extensions.
abstract class _PdfEditorScreenState extends State<PdfEditorScreen>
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

  /* lot 289: the raster exports share one walk of the pages
     ( see _exportJpegs ): every page renders as a JPEG through
     the sandbox worker at the chosen DPI, the assembly runs in
     an isolate, the result goes through the save dialog. */
  int _dpi = 150;
  int _quality = 80;

  /* Lot 523: the JPEG quality of the realign answers its own fold-out
     menu before every walk, the 90 of the road keeps the default. */
  int _realignQuality = kRealignJpegQuality;

  // Implemented by the subclasses below; declared here so the
  // foundation and its extensions can call them with static safety.
  Future<void> _reloadFreedDoc(_EditorDoc d);
  Future<String?> _askPassword({bool again = false});
  Future<void> _closeDocAt(int i);
  void _showVisiblePage(int page);
  double railOnWidth();
  void _setTool(String tool);
  void _rotatePages(int delta);
  void _deleteSelectedPages();
  void _duplicateSelectedPages();
  Future<void> _protectedSaveRefused();
  void _selectPageRange(int to);
  void copyPage(int from, int to);
  void _selectAllFind();
  void _onFindFocus();
  Future<void> _findRun(String query);
  void _findStep(int delta);
  void _findSubmitted();
  String get _findTail;
  Future<void> _loadOutline();
  Future<List<SearchHit>> _search(String query);
  void _remember(String path);
  Future<(Map<String, dynamic>, int)> _docFacts( PdfRenderClient client, String path);
  Future<({String sigStatus, int docMdp})> _sigFactsOf( PdfRenderClient? client, String path);
  String _cryptKeyOf(_EditorDoc? d);
  List<String> _cryptRows( Map<dynamic, dynamic> c, String Function(String) t);
  void undoSteps(int steps);
  void redoSteps(int steps);
  EditorMarks _marksDigest();
  void _notifyMarks();
  void _notifySelection();
  void _stepDoc(int delta);
  void _selectDoc(int i);
  void _syncFromDoc();
  void _syncReadOnlyProbe();
  void _syncStrandedProbe();
  Future<void> _probeStranded();
  void _toastServerBack(String name);
  Future<void> _probePass();
  PdfEditorViewState _snapshot(bool dark);
  Widget _viewerZone(PdfEditorViewState state, bool dark);
  List<double> _pageSizeOf(int page);
  Widget _thumbOf(int page);
  Widget _thumbMarksOf(int page, List<double> size);
  String _docLabel(String name);
  Widget _pageOf(int page);
  Future<void> _pickMarkColor(bool fill);
  void _toggleRunFlag(bool bold);
  void _freezeMarkDefaults();
  Future<void> _openMarkComment(_EditorDoc d);
  void _openThreadOfSelected(_EditorDoc d);
  CommentPanelActions? _commentActionsOf();
  CommentPanelActions _commentActions(_EditorDoc d);
}
