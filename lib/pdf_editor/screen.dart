/* Lot 285: the standalone editor window, the mockup as its own
   software: the shell ( title bar, ribbon, document tabs, rail,
   page area, status bar, backstage ) hosts here, and this screen
   owns what the view never touches: the render worker, the open
   documents, the page cache, the window. The old editor screen is
   archived ( temp/lot-285-old-editor ), this one replaces it.
   Lot 336: the rendered page moved to ui/viewer/rendered_page.dart,
   the screen sheds its first block past 2 500 lines.
   SPDX-License-Identifier: MIT. */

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
    show tileBudgetFor;
import 'package:lestang_outils/core/memory.dart' show systemMemory;
import 'package:lestang_outils/core/os_sandbox/image_worker_client.dart';
import 'package:lestang_outils/pdf_format/pdf_image_page.dart';
import 'package:lestang_outils/core/pdf_default.dart'
    show registerPdfReader;
import 'package:lestang_outils/core/pdf_names.dart';
import 'package:lestang_outils/render_worker/page_type_repair.dart'
    show repairPageTypeBytes;
import 'package:lestang_outils/render_worker/pdf_client_flight.dart'
    show ClientStartFlight;
import 'package:lestang_outils/render_worker/pdf_render_client.dart'
    show PdfRenderClient, renderDebugLog;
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
        readPageRotations, readSignaturesRaw, replacePdfPagesWithJpegTask,
        saveRewriteTask, stampAnnotsSaveTask, stampSaveInfoTask;

import 'package:lestang_outils/pdf_editor/model/pdf_permissions.dart'
    show EditorPermissions, editorPermissionsOf, permissionRefusalKeyOf,
        saveRefusalKeyOf;
import 'package:lestang_outils/pdf_editor/model/signature_status.dart'
    show needsIncrementalSave, sigStatusOf;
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
