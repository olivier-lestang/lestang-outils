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

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:flutter/services.dart'
    show HardwareKeyboard, KeyEvent, KeyDownEvent, LogicalKeyboardKey,
        rootBundle;
import 'package:flutter/material.dart';
import 'package:printing/printing.dart' show Printing;
import 'package:lestang_outils/core/backup.dart' show saveBytesAs;
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/machine_profile.dart'
    show tileBudgetFor;
import 'package:lestang_outils/core/memory.dart' show systemMemory;
import 'package:lestang_outils/core/pdf_default.dart'
    show registerPdfReader;
import 'package:lestang_outils/core/pdf_names.dart';
import 'package:lestang_outils/render_worker/page_type_repair.dart'
    show repairPageTypeBytes;
import 'package:lestang_outils/render_worker/pdf_render_client.dart'
    show PdfRenderClient, renderDebugLog;
import 'package:lestang_outils/render_worker/pdf_tile_cache.dart'
    show TileLru;
import 'package:lestang_outils/pdf_editor_v2/model/pdf_annot_meta.dart'
    show annotAuthor, pdfAnnotDateTz;
import 'package:lestang_outils/pdf_editor_v2/model/pdf_mark_annots.dart'
    show annotsFromMarks, importAnnotsTask;
import 'package:lestang_outils/pdf_editor_v2/model/mark_defaults.dart'
    show MarkDefaults, kMarkDefaultsPrefKey, markDefaultsDecode,
        markDefaultsEncode;
import 'package:lestang_outils/pdf_editor_v2/model/mark_runs.dart'
    show PdfMarkRun, PdfRunStyleDelta, runsFromMaps;
import 'package:lestang_outils/pdf_editor_v2/model/pdf_marks.dart'
    show PdfMarkModel, PdfMarkType;
import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_pool.dart'
    show OcrWorkerPool;
import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_client.dart'
    show OcrWorkerClient;
import 'package:lestang_outils/pdf_editor_v2/ui/dialogs/ocr_languages_dialog.dart';
import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_worker_protocol.dart'
    show OcrWorkerWord;
import 'package:lestang_outils/pdf_format/pdf_stamper.dart'
    show readPageOrigins, readPageRotations, saveRewriteTask,
        stampAnnotsSaveTask;
import 'package:lestang_outils/pdf_format/pdf_fonts.dart'
    show PdfFontException, PdfTtfFont, PdfTextEncoder, pdfCp1252;
import 'package:lestang_outils/pdf_format/pdf_annots.dart'
    show PdfAnnot;
import 'package:lestang_outils/pdf_editor_v2/ui/dialogs/'
    'print_selection_dialog.dart'
    show PdfPrintSelectionDialog;
import 'package:lestang_outils/pdf_editor_v2/ui/dialogs/close_confirm.dart'
    show docHasUnsavedChanges, showCloseConfirm;
import 'package:lestang_outils/pdf_editor_v2/io/draft_files.dart'
    show deleteDraft, draftExists, draftPathOf, writeDraft;
import 'package:lestang_outils/pdf_editor_v2/io/edit_temp_files.dart'
    show deleteEditTempFile, isEditTempFile, purgeEditTemps;
import 'package:lestang_outils/pdf_editor_v2/io/file_lock.dart'
    show FileWriteLock;
import 'package:lestang_outils/pdf_editor_v2/model/editor_signals.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor_v2/model/side_buttons.dart';
import 'package:lestang_outils/pdf_editor_v2/io/pdf_view_log.dart';
import 'package:lestang_outils/pdf_editor_v2/ui/rail/comment_row.dart'
    show PdfCommentRow;
import 'package:window_manager/legacy.dart' show windowManager;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart'
    show SearchHit, OutlineRow, flattenOutline, kRecentPrefKey,
        recentAdd, recentDecode, recentEncode, recentRemove;

import 'ui/dialogs/file_backstage.dart';
import 'ui/viewer/marks_overlay.dart';
import 'model/marks_store.dart';
import 'model/pages_assemble.dart' show assemblePagesTask;
import 'model/page_undo_stack.dart';
import 'model/pages_store.dart';
import 'io/export_tasks.dart';
import 'ui/viewer/search_panel.dart';
import 'package:lestang_outils/pdf_format/pdf_pages_model.dart'
    show firstFreeNumber, jpegName;
import 'ui/doctabs/doc_tabs.dart';
import 'ui/rail/side_rail.dart';
import 'ui/shell/pdf_editor_shell.dart';
import 'ui/titlebar/pdf_titlebar.dart' show kDesktopWindow;
import 'ui/viewer/pdf_viewer.dart';
import 'ui/viewer/rendered_page.dart';

/// One open document of the tab strip.
class _V2Doc {
  _V2Doc(this.path, this.name, this.pageCount, this.sizeLabel, this.sizes,
      {this.isProtected = false, this.readOnly = false, this.lock,
       String author = ''})
      : currentPage = 1,
        sel = List.filled(pageCount, false),
        marks = MarksStore(author: author),
        /* lot 332: every document owns its ONE undo history, the
           marks and the page operations share the list, the
           temps of one tab never leak into another */
        history = DocHistory(
            onDropTemp: (p) => unawaited(deleteEditTempFile(p)));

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
  int savedMarks = 0;

  /// Lot 332: the unified undo history of the document.
  final DocHistory history;

  /// Opened through a password ( lot 291 ).
  bool isProtected;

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

  /// The selection flag of every page tile ( lot 288 ).
  List<bool> sel;
}

/* Lot 311: the temp files of the page walks answer by their
   prefix, the original file of the user never wears it. Lot 317:
   the prefix, the delete and the startup purge live in
   edit_temp_files.dart. */

/// The standalone editor screen, the mockup's whole window.
class PdfEditorV2Screen extends StatefulWidget {
  const PdfEditorV2Screen(this.translator,
      {super.key,
      this.onOpenToolbox,
      this.onLanguageChanged,
      this.onThemeModeChanged});

  final Translator translator;
  final void Function()? onOpenToolbox;
  final void Function(String lang)? onLanguageChanged;
  final void Function(String mode)? onThemeModeChanged;

  @override
  State<PdfEditorV2Screen> createState() => _PdfEditorV2ScreenState();
}

class _PdfEditorV2ScreenState extends State<PdfEditorV2Screen>
    implements PdfEditorActions {
  PdfRenderClient? _client;
  bool _clientFailed = false;

  /* lot 339: the pool of the confined OCR workers of the convert
     tab, one warm worker carries the session, a second spawns
     only under a backlog, the models never load in this process */
  OcrWorkerPool? _ocr;

  /* lot 350: the id of the pack the recognition walks ( null
     answers the socle ), the pool dies on a change of the pick */
  String? _ocrPackId;

  final List<_V2Doc> _docs = [];
  int _active = -1;

  bool _backstage = false;
  bool _busy = false;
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

  _V2Doc? get _doc => _active >= 0 && _active < _docs.length
      ? _docs[_active]
      : null;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    /* lot 317: the orphans a crash left behind walk off the disk
       at the start ( older than a day, the temps another window
       holds stay ), the walk never blocks the boot */
    unawaited(purgeEditTemps());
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
    /* lot 326: the debug journal wants the keys of the window as
       well, every key down of the editor answers here, the words
       of a text field included */
    pdfViewLog('key down ${e.logicalKey.debugName ?? '?'}');
    /* lot 323: Ctrl+O answers even an empty stage, the open dialog
       of the start panel walks out */
    if (!_signals.editingText.value &&
        HardwareKeyboard.instance.isControlPressed &&
        e.logicalKey == LogicalKeyboardKey.keyO) {
      unawaited(open());
      return true;
    }
    final d = _doc;
    if (d == null) return false;
    if (e.logicalKey == LogicalKeyboardKey.escape) {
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
    if (e.logicalKey == LogicalKeyboardKey.delete &&
        !_signals.editingText.value) {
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
    /* lot 299: Ctrl+C, Ctrl+X and Ctrl+V. The tiles the rail
       selected win over the mark of the stage, the paste answers
       the kind the last copy froze. Lot 311 adds Ctrl+Z and
       Ctrl+Y, lot 333 answers the Ctrl+Shift+Z of the other
       hand. Lot 323 adds Ctrl+S and Ctrl+F: the save and
       the search of the stage. */
    if (!_signals.editingText.value &&
        HardwareKeyboard.instance.isControlPressed) {
      if (e.logicalKey == LogicalKeyboardKey.keyC) {
        _copySelection();
        return true;
      }
      if (e.logicalKey == LogicalKeyboardKey.keyX) {
        _cutSelection();
        return true;
      }
      if (e.logicalKey == LogicalKeyboardKey.keyV) {
        _pasteSelection();
        return true;
      }
      if (e.logicalKey == LogicalKeyboardKey.keyZ) {
        /* lot 333: Ctrl+Shift+Z answers the redo as well, the
           other hand of the keyboard rides too */
        if (HardwareKeyboard.instance.isShiftPressed) {
          redoMark();
        } else {
          undoMark();
        }
        return true;
      }
      if (e.logicalKey == LogicalKeyboardKey.keyY) {
        redoMark();
        return true;
      }
      if (e.logicalKey == LogicalKeyboardKey.keyS) {
        unawaited(save());
        return true;
      }
      if (e.logicalKey == LogicalKeyboardKey.keyF) {
        toggleSearch();
        return true;
      }
    }
    /* lot 323: the arrows and the page keys walk the pages, the
       plus and the minus answer the zoom of the buttons ( both
       hands answer ), everything sleeps while a text edits */
    if (!_signals.editingText.value) {
      if (e.logicalKey == LogicalKeyboardKey.arrowLeft ||
          e.logicalKey == LogicalKeyboardKey.pageUp) {
        stepPage(-1);
        return true;
      }
      if (e.logicalKey == LogicalKeyboardKey.arrowRight ||
          e.logicalKey == LogicalKeyboardKey.pageDown) {
        stepPage(1);
        return true;
      }
      if (e.logicalKey == LogicalKeyboardKey.equal ||
          e.logicalKey == LogicalKeyboardKey.numpadAdd) {
        zoomDelta(10);
        return true;
      }
      if (e.logicalKey == LogicalKeyboardKey.minus ||
          e.logicalKey == LogicalKeyboardKey.numpadSubtract) {
        zoomDelta(-10);
        return true;
      }
    }
    return false;
  }

  /* lot 299: the copy, the cut and the paste of the selection.
     The rail holds the tiles, the stage the mark: a selection of
     tiles answers the pages, everything else the object. The
     paste of the pages splices the clipboard after the last tile
     the rail selected ( at the end when none is ), the numbers of
     the clipboard read the CURRENT document: a cut shifts them,
     the classic trap of the page numbers. */
  bool _tilesSelected(_V2Doc d) =>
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
      unawaited(_applyPlan(plan));
      return;
    }
    if (_markClip == null) return;
    final pasted = d.marks.paste(_markClip!, page: d.currentPage);
    if (pasted) {
      _notifyMarks();
      pdfViewLog('v2 mark pasted on page ${d.currentPage}');
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _signals.dispose();
    _authorTimer?.cancel();
    _draftTimer?.cancel();
    _readOnlyProbe?.cancel();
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
      if (isEditTempFile(d.path)) unawaited(deleteEditTempFile(d.path));
    }
    unawaited(_client?.dispose());
    unawaited(_ocr?.dispose());
    super.dispose();
  }

  Future<PdfRenderClient?> _ensureClient() async {
    if (_client != null) return _client;
    if (_clientFailed) return null;
    try {
      _client = await PdfRenderClient.start();
      return _client;
    } catch (_) {
      renderDebugLog('v2 client failed to start');
      _clientFailed = true;
      return null;
    }
  }

  /* lot 339: the pool builds on the first OCR walk and never
     throws, the spawns walk inside it ( a refusal answers the
     recognize of the caller, the walk answers its dialog ).
     Lot 350: the spawn pins the pack the languages dialog
     picked, a change of the pick kills the pool, the next
     recognize spawns the models of the new pack. */
  OcrWorkerPool _ensureOcr() => _ocr ??= OcrWorkerPool(
      spawn: () => OcrWorkerClient.start(pack: _ocrPackId));

  /* lot 350: the pick of the languages dialog: the pool dies (
     its workers walk the models of the old pack ), the next
     recognize builds the workers of the new pick */
  void _setOcrPack(String? id) {
    if (id == _ocrPackId) return;
    _ocrPackId = id;
    unawaited(_ocr?.dispose());
    _ocr = null;
  }

  // ------------------------------------------------------- actions

  @override
  Future<void> open() async {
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
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(t('pdf-recent-missing')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(c).pop(),
              child: Text(t('pdf-default-close')),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(c).pop();
                forgetRecent(path);
              },
              child: Text(t('delete')),
            ),
          ],
        ),
      );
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
      var isProtected = false;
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
        isProtected = wdoc != null;
      }
      if (wdoc == null) {
        pdfViewLog('open refused by the worker ( $refusal )'
            ': $path');
        if (refusal != 'password') {
          final t = widget.translator;
          await showDialog<void>(
            context: context,
            builder: (c) => AlertDialog(
              title: Text(t(openRefusalTitleKey(refusal))),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(c).pop(),
                  child: Text(t('pdf-default-close')),
                ),
              ],
            ),
          );
        }
        return;
      }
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
         violation while the tab lives */
      final lock = kIsWeb ? null : FileWriteLock.acquire(path);
      final readOnly = lock == null;
      final bytes = await File(path).length();
      final doc = _V2Doc(path, pdfFileBaseName(path), wdoc.pageCount,
          _sizeLabel(bytes), wdoc.sizes,
          isProtected: isProtected,
          readOnly: readOnly,
          lock: lock,
          author: _author);
      /* lot 332: the state of the open lands as the base of the
         unified history, every op the marks store lands pushes
         its step after itself */
      doc.marks.onOp = () => doc.history.push(_stepOf(doc));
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
  Future<void> _reloadFreedDoc(_V2Doc d) async {
    final t = widget.translator;
    if (docHasUnsavedChanges(
        modified: d.modified,
        marksCount: d.marks.count,
        savedMarks: d.savedMarks)) {
      final go = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(t('pdf-reload-ask')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(c).pop(false),
              child: Text(t('cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(c).pop(true),
              child: Text(t('yes')),
            ),
          ],
        ),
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
      var isProtected = false;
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
        isProtected = wdoc != null;
      }
      if (wdoc == null) {
        pdfViewLog('reload refused by the worker '
            '( $refusal ): ${d.path}');
        if (refusal != 'password') {
          await showDialog<void>(
            context: context,
            builder: (c) => AlertDialog(
              title: Text(t(openRefusalTitleKey(refusal))),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(c).pop(),
                  child: Text(t('pdf-default-close')),
                ),
              ],
            ),
          );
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
      final bytes = await File(d.path).length();
      /* lot 359: the lock the probe acquired walks to the fresh
         document ( the held handle answers writable, a second
         ask would answer against the tab itself ) */
      final lock = d.lock;
      final readOnly = lock == null;
      /* lot 355: the fresh document keeps the seat and the page
         of the tab, the marks of the old story walk out with
         the copy */
      final fresh = _V2Doc(d.path, d.name, wdoc.pageCount,
          _sizeLabel(bytes), wdoc.sizes,
          isProtected: isProtected,
          readOnly: readOnly,
          lock: lock,
          author: _author);
      fresh.currentPage =
          d.currentPage.clamp(1, wdoc.pageCount);
      fresh.marks.onOp = () =>
          fresh.history.push(_stepOf(fresh));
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
        if (_docs.indexOf(d) < 0) {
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
  Future<void> _importAnnots(_V2Doc d, {String? from}) async {
    try {
      final src = await File(from ?? d.path).readAsBytes();
      /* lot 302: the /Rotate of every page rides along, the marks
         land in the display frame the worker reports. Lot 306: the
         origin of the box of the page rides along too, a page
         drawn off the zero corner keeps its annotations in place */
      final rots = await compute(readPageRotations, src);
      final origins = await compute(readPageOrigins, src);
      final seats =
          await compute(importAnnotsTask, (src, d.sizes, rots, origins));
      if (seats.isEmpty || !mounted) return;
      setState(() {
        final ms = <PdfMarkModel>[];
        final nums = <int>[];
        for (final s in seats) {
          final m = s['m'] as Map<String, dynamic>;
          ms.add(PdfMarkModel(
            type: PdfMarkType.values[m['t'] as int],
            page: m['p'] as int,
            x: (m['x'] as num).toDouble(),
            y: (m['y'] as num).toDouble(),
            w: (m['w'] as num).toDouble(),
            h: (m['h'] as num).toDouble(),
            points: (m['pts'] as List)
                .whereType<num>()
                .map((e) => e.toDouble())
                .toList(),
            text: (m['txt'] as String?) ?? '',
            color: (m['c'] as num?)?.toInt() ?? 0xffdc2626,
            fontSize: (m['fs'] as num?)?.toDouble() ?? 14,
            dashed: m['d'] == 1,
            /* lot 351: the /CA of the imported annot rides back
               into the mark */
            opacity: (m['o'] as num?)?.toDouble() ?? 1.0,
            /* lot 340: the angle of the rotation handle rides
               along, the annots of the wild writers answer 0 */
            rotation: (m['rot'] as num?)?.toInt() ?? 0,
            /* lot 312: the styled fragments of the imported
               typewriter ride along, a broken list answers the
               plain words */
            runs: runsFromMaps(
                (m['runs'] as List?)
                    ?.whereType<Map>()
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList()) ??
                const [],
            author: (m['a'] as String?),
            created: (m['cr'] as String?),
            modified: (m['mo'] as String?),
          ));
          nums.add(s['n'] as int);
        }
        d.marks.seedImported(ms, nums);
        _notifyMarks();
        /* lot 332: the seeded state answers the unified history:
           the base walks onto it while no op landed, the import
           walks as a step otherwise ( a mark drawn before the
           read finished undoes first, the chronology stays
           honest ) */
        if (d.history.stepless) {
          d.history.rebase(_stepOf(d));
        } else {
          d.history.push(_stepOf(d));
        }
        pdfViewLog('v2 imported ${ms.length} annots from ${d.name}');
      });
    } catch (e) {
      pdfViewLog('v2 annot import skipped: $e');
    }
  }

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
  Future<void> _autosaveDraft() async {
    final d = _doc;
    if (d == null || _busy || d.marks.count == 0) return;
    if (!docHasUnsavedChanges(
      modified: d.modified,
      marksCount: d.marks.count,
      savedMarks: d.savedMarks,
    )) {
      return;
    }
    final key = '${d.path}|${d.marks.count}|${d.marks.opsCount}|'
        '${d.marks.redoCount}|${d.history.undoCount}|'
        '${d.history.redoCount}';
    if (key == _draftKey) return;
    try {
      final bytes = await _annotatedBytes(d);
      if (bytes == null) return;
      await writeDraft(draftPathOf(d.path), bytes);
      _draftKey = key;
      pdfViewLog('v2 draft saved ( ${d.marks.count} marks )');
    } catch (e) {
      pdfViewLog('v2 draft save failed: $e');
    }
  }

  /* lot 321: the boot of the annotations. A draft of a past
     session answers the reopened document first: a yes imports
     the marks of the draft as unsaved ones ( the pastille
     reacts, the save writes them natively ), a no deletes the
     draft, the plain file answers in both cases where the
     draft says nothing. The offer never blocks the boot, the
     question never asks twice for the same file. */
  Future<void> _openAnnots(_V2Doc d) async {
    final draft = draftPathOf(d.path);
    if (await draftExists(draft)) {
      final t = widget.translator;
      final go = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (c) => AlertDialog(
          title: Text(t('pdf-v2-draft-found-title')),
          content:
              Text(t('pdf-v2-draft-found-body').replaceFirst('{name}', d.name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(c).pop(false),
              child: Text(t('cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(c).pop(true),
              child: Text(t('pdf-v2-draft-recover')),
            ),
          ],
        ),
      );
      if (go == true) {
        await _importAnnots(d, from: draft);
        await deleteDraft(draft);
        pdfViewLog('v2 draft recovered for ${d.path}');
        return;
      }
      await deleteDraft(draft);
    }
    await _importAnnots(d);
  }

  /// The password dialog of a protected document ( lot 291 ): the
  /// password stays in memory, it never lands on disk.
  Future<String?> _askPassword({bool again = false}) async {
    final t = widget.translator;
    final ctrl = TextEditingController();
    final r = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        title: Text(t('pdf-pass-title')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ctrl,
              obscureText: true,
              autofocus: true,
              onSubmitted: (_) => Navigator.of(c).pop(ctrl.text),
            ),
            if (again)
              Text(t('pdf-pass-error'),
                  style: const TextStyle(
                      color: Colors.red, fontSize: 11)),
            Text(t('pdf-pass-note'),
                style: const TextStyle(fontSize: 10)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(null),
            child: Text(t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(c).pop(ctrl.text),
            child: Text(t('yes')),
          ),
        ],
      ),
    );
    ctrl.dispose();
    return r;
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
  void goToPage(int page) {
    final d = _doc;
    if (d == null || d.pageCount <= 0) return;
    d.currentPage = page.clamp(1, d.pageCount);
    _signals.page.value = d.currentPage;
  }

  @override
  void stepPage(int delta) {
    final d = _doc;
    if (d != null) goToPage(d.currentPage + delta);
  }

  @override
  void setZoomPercent(double percent) =>
      _signals.zoom.value = percent.clamp(25, 400);

  @override
  void zoomDelta(double deltaPercent) =>
      setZoomPercent(_signals.zoom.value + deltaPercent);

  /* lot 356: one step of the trackpad pinch of the stage: the
     factor of the update answers a RELATIVE delta of the
     zoom, the signal rebuilds the stage on every step, the
     zoom follows the fingers frame by frame */
  void _pinchZoom(double factor) =>
      zoomDelta(_signals.zoom.value * (factor - 1.0));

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
    switch (command) {
      case 'b_hand':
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
  Future<void> _applyPlan(List<PageRef> plan,
      {List<Uint8List>? extraSrcs}) async {
    final d = _doc;
    if (d == null || _busy) return;
    if (plan.isEmpty) {
      pdfViewLog('v2 page op refused: the plan is empty');
      return;
    }
    setState(() => _busy = true);
    try {
      final srcs = [
        await File(d.path).readAsBytes(),
        ...?extraSrcs,
      ];
      /* lot 307: the assembly answers on the stage isolate, the
         engine of pdfrx walks its own worker for the pdfium calls
         ( a compute isolate refused the Flutter init of the task
         after the pdfrx 3.2.0 upgrade ) */
      final bytes = await assemblePagesTask((
        srcs,
        [for (final e in plan) [e.doc, e.page, e.rotation]],
      ));
      final tmp = File('${Directory.systemTemp.path}/lestang-v2-edit-'
          '${DateTime.now().millisecondsSinceEpoch}.pdf');
      await tmp.writeAsBytes(bytes, flush: true);
      final client = await _ensureClient();
      final w = client == null ? null : await client.open(tmp.path);
      if (w == null) {
        pdfViewLog('v2 page op refused by the worker: ${tmp.path}');
        return;
      }
      unawaited(client?.closeDoc(d.path));
      if (!mounted) return;
      setState(() {
        _pageCache.removeWhere((k) => k.startsWith('${d.path}|'));
        /* lot 302: the marks of a page whose plan entry wears a
           rotation follow the quarter turn of the display, before
           the remap renames their page: the sizes of the worker
           were captured above, they are the display sizes of the
           page BEFORE the turn. The entries of the plan always
           carry the delta of THIS operation ( every plan walks
           out of identityPlan ), an identity entry reads 0. */
        for (final e in plan) {
          final r = normRotation(e.rotation);
          if (e.doc != 0 || r == 0) continue;
          final i = e.page - 1;
          if (i < 0 || i >= d.sizes.length || d.sizes[i].length < 2) {
            continue;
          }
          d.marks.rotatePageDisplay(
              e.page, r, d.sizes[i][0], d.sizes[i][1]);
        }
        /* lot 311: the faithful remap, every occurrence of a page
           of the plan owns its marks ( the first moves, a paste
           or a duplicate lands fresh copies on the others ), the
           legacy first-wins map left the pasted pages empty */
        d.marks.remapPagesOfPlan(plan);
        /* lot 359: the lock follows the file the tab holds */
        d.lock?.release();
        d.lock = FileWriteLock.acquire(tmp.path);
        d.path = tmp.path;
        d.pageCount = w.pageCount;
        d.sizes = w.sizes;
        d.sizeLabel = _sizeLabel(bytes.length);
        d.sel = List.filled(w.pageCount, false);
        d.currentPage = d.currentPage.clamp(1, w.pageCount);
        d.modified = true;
        _syncFromDoc();
      });
      pdfViewLog('v2 page op applied: ${w.pageCount} pages');
      /* lot 332: the state AFTER the plan lands as one step of
         the unified history, the file and the marks ride
         together, a refused or failed plan never lands a step */
      d.history.push(_stepOf(d));
    } catch (e) {
      pdfViewLog('v2 page op failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /* lot 311: the light state of one instant of the document, the
     bytes stay on the disk, the snapshot owns deep copies of the
     marks alone. Lot 332: the unified history trades these steps
     after every undoable walk of the document. */
  PageSnapshot _stepOf(_V2Doc d) => PageSnapshot(
        path: d.path,
        marks: [for (final m in d.marks.marks) m.cloneMark()],
        selection: List.of(d.sel),
        currentPage: d.currentPage,
        savedMarks: d.savedMarks,
        modified: d.modified,
        temp: isEditTempFile(d.path),
      );

  /* lot 332: the restore of a step of the same file: the file
     never hears about it, the marks, the selection and the flags
     of the instant walk back in place, no worker, no busy */
  void _restoreInPlace(_V2Doc d, PageSnapshot snap) {
    d.marks.restore([for (final m in snap.marks) m.cloneMark()]);
    d.sel = List.of(snap.selection);
    d.currentPage = snap.currentPage.clamp(1, d.pageCount);
    d.modified = snap.modified;
    d.savedMarks = snap.savedMarks;
    _syncFromDoc();
  }

  /* lot 332: the restore of a step of another file: the worker
     reopens it, the marks and the flags ride along, the busy
     flag guards the walk */
  Future<void> _restorePageStep(_V2Doc d, PageSnapshot snap) async {
    setState(() => _busy = true);
    try {
      await _restoreSnapshot(d, snap);
    } catch (e) {
      pdfViewLog('v2 page undo failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /* lot 311: the file of the snapshot becomes the file of the
     tab: the worker opens it, the old one closes, the deep copies
     of the marks walk into the store, the cache of the old file
     drops. The byte count reads for the size label only, the
     bytes never cross an isolate. */
  Future<void> _restoreSnapshot(_V2Doc d, PageSnapshot snap) async {
    final oldPath = d.path;
    final byteCount = await File(snap.path).length();
    final client = await _ensureClient();
    final w = client == null ? null : await client.open(snap.path);
    if (w == null) {
      pdfViewLog('v2 page undo refused by the worker: ${snap.path}');
      return;
    }
    unawaited(client?.closeDoc(oldPath));
    if (!mounted) return;
    setState(() {
      _pageCache.removeWhere((k) => k.startsWith('$oldPath|'));
      d.marks.restore([for (final m in snap.marks) m.cloneMark()]);
      /* lot 359: the lock follows the file the tab holds */
      d.lock?.release();
      d.lock = FileWriteLock.acquire(snap.path);
      d.path = snap.path;
      d.pageCount = w.pageCount;
      d.sizes = w.sizes;
      d.sizeLabel = _sizeLabel(byteCount);
      d.sel = List.of(snap.selection);
      d.currentPage = snap.currentPage.clamp(1, w.pageCount);
      d.modified = snap.modified;
      d.savedMarks = snap.savedMarks;
      _syncFromDoc();
    });
  }

  /* The rotation walks the selected tiles, the tile on stage when
     nothing is selected. */
  void _rotatePages(int delta) {
    final d = _doc;
    if (d == null || _busy) return;
    unawaited(_applyPlan(
        rotatePlan(identityPlan(d.pageCount), d.sel, d.currentPage, delta)));
  }

  void _deleteSelectedPages() {
    final d = _doc;
    if (d == null || _busy) return;
    final plan = deletePlan(identityPlan(d.pageCount), d.sel);
    if (plan.length == d.pageCount) return;
    unawaited(_applyPlan(plan));
  }

  void _duplicateSelectedPages() {
    final d = _doc;
    if (d == null || _busy) return;
    unawaited(_applyPlan(duplicatePlan(identityPlan(d.pageCount), d.sel)));
  }

  /* lot 355: the honest no of the protected files: the save, the
     annotated export and the extract refuse to rewrite a
     document the engine opened through a password, the words
     tell it instead of the silent no-op of the old days */
  Future<void> _protectedSaveRefused() async {
    final t = widget.translator;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t('pdf-save-protected-title')),
        content: Text(t('pdf-save-protected-body')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(),
            child: Text(t('yes')),
          ),
        ],
      ),
    );
  }

  /* The extraction writes the kept tiles as their own PDF, the
     destination dialog answers ( the shared helper of lot 215 ). */
  Future<void> _extractSelectedPages() async {
    final d = _doc;
    if (d == null || _busy) return;
    /* lot 355: the protected files answer an honest no, the
       complete rewrite cannot recalculate the encryption */
    if (d.isProtected) {
      await _protectedSaveRefused();
      return;
    }
    final t = widget.translator;
    final plan = extractPlan(identityPlan(d.pageCount), d.sel);
    try {
      final src = await File(d.path).readAsBytes();
      /* lot 307: the stage isolate, never compute ( see the
         _applyPlan walk above ) */
      final bytes = await assemblePagesTask((
        [src],
        [for (final e in plan) [e.doc, e.page, e.rotation]],
      ));
      /* lot 324: the extract signs its own name the way the save
         does: the engine of the assembly never answers PDFium
         anymore, the words of the original cross untouched.
         Lot 348: the signature rides a COMPLETE rewrite, the
         answer holds one xref stream, no /Prev chain, and the
         second /ID regenerates */
      final signed = await compute(
          saveRewriteTask, (bytes, pdfAnnotDateTz(DateTime.now())));
      await _saveBytes(
          '${d.name}-${t('pdf-pages-selection')}.pdf', signed);
    } catch (e) {
      pdfViewLog('v2 extract failed: $e');
    }
  }

  /* lot 287: the annotated bytes of the active document: every
     mark lands in the /Annots of its page as a native annotation
     ( ISO 32000-1 ) with its appearance stream and its metadata,
     the stamper runs in a background isolate. Null without marks. */
  Future<Uint8List?> _annotatedBytes(_V2Doc d) async {
    if (d.marks.count == 0) return null;
    final src = await File(d.path).readAsBytes();
    /* lot 302: the /Rotate of every page of the file on disk, the
       annotations write themselves in the unrotated user space.
       Lot 306: the origin of the box of the page translates the
       walk, a page drawn off the zero corner keeps its marks in
       place */
    final rots = await compute(readPageRotations, src);
    final origins = await compute(readPageOrigins, src);
    final annots = annotsFromMarks(d.marks.marks, d.sizes,
        author: _author,
        /* lot 300: the localized name of the tool rides as the
           /Subj of the annotation, the comment lists of the
           readers show it */
        subjectOf: (type) => widget.translator(markToolKey(type)),
        rotations: rots,
        origins: origins);
    if (annots.isEmpty) return null;
    /* lot 311: the idempotent save, the task reads every seat of
       the source itself and drops them all before the marks
       write back ( ours of a previous save, the ones of a third
       party, the ones a pasted page baked in ): a save on a save
       never doubles an annotation again. Lot 313: the fonts of
       the wide runs load on the root isolate, the task shapes
       the pieces and embeds the subsets */
    final assets = await _wideFontAssets(annots);
    return compute(stampAnnotsSaveTask, (
      src,
      [for (final a in annots) a.toMap()],
      assets,
    ));
  }

  /* lot 313: the TrueType bytes the wide runs ask: the scan of
     the runs walks the map of the families ( no parse, the
     answer is static ), the root bundle loads the fonts the
     words really need, a family the user never downloaded never
     blocks the save ( the run keeps its gap of always, the
     truth stays in /RC, the log tells it ). Lot 314: the
     license of each font answers before the save, a font that
     forbids the embedding never loads */
  Future<Map<String, Uint8List>> _wideFontAssets(
      List<PdfAnnot> annots) async {
    final keys = <String>{};
    for (final a in annots) {
      for (final r in a.runs ?? const <Map<String, dynamic>>[]) {
        final tx = r['tx'];
        if (tx is! String) continue;
        for (final cp in tx.runes) {
          if (cp == 0x0a || pdfCp1252(cp) >= 0) continue;
          final k = PdfTextEncoder.familyOf(cp);
          if (k != null) keys.add(k);
        }
      }
    }
    final out = <String, Uint8List>{};
    for (final k in keys) {
      try {
        final data = await rootBundle.load('assets/fonts/$k.ttf');
        final bytes = data.buffer
            .asUint8List(data.offsetInBytes, data.lengthInBytes);
        /* lot 314: the license of the font reads before the save:
           the fsType field of its OS/2 table decides, a font that
           forbids the embedding never rides the PDF, the run
           keeps its gap and the log tells the law */
        if (!PdfTtfFont.parse(k, bytes).embeddingAllowed) {
          pdfViewLog('v2 font embedding restricted: $k ( the '
              'license refuses, the wide runs keep their gap )');
          continue;
        }
        out[k] = bytes;
      } on PdfFontException {
        pdfViewLog('v2 font broken: $k ( the wide runs keep their '
            'truth in /RC, the appearance leaves a gap )');
      } catch (_) {
        pdfViewLog('v2 font asset missing: $k ( the wide runs keep '
            'their truth in /RC, the appearance leaves a gap )');
      }
    }
    return out;
  }

  /* The destination is always asked ( the shared helper of lot
     215 ), the app never writes over the file it reads. A
     successful save clears the modified dot of the tab.
     Lot 326: the file the user chose names the document when the
     save adopts it ( the title bar and the tab follow, the
     suggestion of the next save keeps the bare name ), and a
     refused write tells the user on screen, the journal alone
     never hides it. */
  Future<void> _saveBytes(String suggestedName, Uint8List bytes,
      {bool adoptName = false}) async {
    final d = _doc;
    if (d == null || _busy) return;
    setState(() => _busy = true);
    try {
      /* lot 359: the write and the rename of its atom walk free
         of the held handle, the lock comes back with the file
         the tab holds after */
      d.lock?.release();
      d.lock = null;
      final dest = await saveBytesAs(suggestedName, bytes);
      if (dest != null) {
        pdfViewLog('v2 save: ${d.path} -> $dest');
        /* lot 321: a save tells the draft its work is done, the
           next edit starts a new story */
        unawaited(deleteDraft(draftPathOf(d.path)));
        _draftKey = null;
        if (mounted) {
          setState(() {
            d.modified = false;
            d.savedMarks = d.marks.count;
            if (adoptName) {
              /* the basename of the chosen file drops its .pdf:
                 the title bar adds it back, the plan of the next
                 save suggests the bare name */
              final slash = dest.lastIndexOf(Platform.pathSeparator);
              var base = slash >= 0 ? dest.substring(slash + 1) : dest;
              final dot = base.toLowerCase().lastIndexOf('.pdf');
              if (dot > 0 && dot == base.length - 4) {
                base = base.substring(0, dot);
              }
              if (base.isNotEmpty) d.name = base;
            }
          });
        }
        /* lot 359: the lock comes back on the file the tab holds
           now ( the rename of the atomic write orphaned the old
           handle ), a refused re-acquisition answers the read
           only badge and wakes the probe again */
        if (!kIsWeb) {
          d.lock = FileWriteLock.acquire(d.path);
          d.readOnly = d.lock == null;
          d.freed = false;
          if (mounted) setState(_syncFromDoc);
        }
      }
    } catch (e) {
      pdfViewLog('v2 save failed: $e');
      if (mounted) {
        await showDialog<void>(
            context: context,
            builder: (dialog) => AlertDialog(
                    title: Text(widget.translator('pdf-save-failed')),
                    content: Text(
                        '${widget.translator('pdf-save-failed-text')}\n\n$e'),
                    actions: [
                      FilledButton(
                          onPressed: () => Navigator.of(dialog).pop(),
                          child: Text(widget.translator('yes'))),
                    ]));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /* lot 287: the save writes the annotated copy when the document
     holds marks, the original bytes otherwise ( the contract of
     the interface ). */
  @override
  Future<void> save() async {
    final d = _doc;
    if (d == null || _busy) return;
    /* lot 355: the protected files answer an honest no, the
       complete rewrite cannot recalculate the encryption */
    if (d.isProtected) {
      await _protectedSaveRefused();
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
       layers of the source drops away */
    final saved = await compute(
        saveRewriteTask, (bytes, pdfAnnotDateTz(DateTime.now())));
    await _saveBytes('$base.pdf', saved, adoptName: true);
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
            thumbnail: (i) => client.renderJpeg(path, i + 1, 0.25),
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

  @override
  Future<void> optimize() => exportCompressed();

  @override
  Future<void> makeDefault() async {
    final t = widget.translator;
    final go = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
                title: Text(t('pdf-pages-default')),
                content: Text(t('pdf-pages-default-help')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.of(dialog).pop(false),
                      child: Text(t('cancel'))),
                  FilledButton(
                      onPressed: () => Navigator.of(dialog).pop(true),
                      child: Text(t('pdf-pages-default'))),
                ]));
    if (go != true || !mounted) return;
    final done = await registerPdfReader();
    if (!mounted) return;
    await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
                title: Text(t('pdf-pages-default')),
                content: Text(done
                    ? t('pdf-pages-default-ok')
                    : t('pdf-pages-default-failed')),
                actions: [
                  FilledButton(
                      onPressed: () => Navigator.of(dialog).pop(),
                      child: Text(t('yes'))),
                ]));
  }

  @override
  Future<void> openToolbox() async => widget.onOpenToolbox?.call();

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
    unawaited(_applyPlan(copyPagePlan(identityPlan(d.pageCount), from, to)));
  }

  /* lot 300: the drag of a thumbnail tile moves the page: the
     plan walks the assembler, the stage reloads behind it. */
  @override
  void movePage(int from, int to) {
    final d = _doc;
    if (d == null || _busy) return;
    if (from < 1 || from > d.pageCount || to < 1 || to > d.pageCount) return;
    unawaited(_applyPlan(movePlan(identityPlan(d.pageCount), from, to)));
  }

  @override
  Future<void> insertBlank() async {
    final d = _doc;
    if (d == null || _busy) return;
    await _applyPlan(insertBlankPlan(identityPlan(d.pageCount), d.sel));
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
        extraSrcs: [bytes]);
  }

  /* lot 290: the search bar overlays the stage, the outline lives
     in the bookmarks panel of the rail, the history is the File
     backstage with its recent documents. */
  @override
  void toggleSearch() =>
      _signals.searchOn.value = !_signals.searchOn.value;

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
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t('info')),
        content: FutureBuilder<(Map<String, dynamic>, int)>(
          future: _docFacts(client, d.path),
          builder: (c, snap) {
            final info = snap.data?.$1 ?? const {};
            final sigs = snap.data?.$2 ?? 0;
            final rows = <String>[
              for (final e in info.entries) '${e.key}: ${e.value}',
              sigs == 0
                  ? t('pdf-sig-none')
                  : '${t('pdf-sig-title')}: $sigs',
            ];
            return ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                  child: Text(rows.join('\n'))),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(),
            child: Text(t('cancel')),
          ),
        ],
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

  @override
  void showDiagnostics() {
    final d = _doc;
    final t = widget.translator;
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t('pdf-diag-title')),
        content: Text(
          '${d?.name ?? ''}\n'
          '${d?.pageCount ?? 0} p.\n'
          '${d?.sizeLabel ?? ''}\n'
          '${t('pdf-diag-incidents')}: 0',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(),
            child: Text(t('cancel')),
          ),
        ],
      ),
    );
  }

  /* lot 287: the annotated copy as native annotations with their
     metadata ( author, dates, appearance ), asked destination. */
  @override
  Future<void> exportAnnotated() async {
    final d = _doc;
    if (d == null || _busy) return;
    /* lot 355: the protected files answer an honest no, the
       complete rewrite cannot recalculate the encryption */
    if (d.isProtected) {
      await _protectedSaveRefused();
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
    /* lot 348: the annotated copy rides the complete rewrite of
       the save: the signature of the lot 324 lands first ( in
       memory ), the rewrite of the lot 300 flattens every layer
       behind it, one xref stream answers, no /Prev chain, and
       the second /ID regenerates at every save */
    bytes = await compute(
        saveRewriteTask, (bytes, pdfAnnotDateTz(DateTime.now())));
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
      final jpegs = await _exportJpegs(d);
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
  Future<void> _runOcr() async {
    final d = _doc;
    if (d == null || _busy) return;
    final client = await _ensureClient();
    if (client == null) return;
    final ocr = _ensureOcr();
    final t = widget.translator;
    final pages = <int>[
      if (_tilesSelected(d))
        for (var i = 0; i < d.sel.length; i++)
          if (d.sel[i]) i + 1
      else
        d.currentPage,
    ];
    setState(() => _busy = true);
    var failed = false;
    final texts = <String>[];
    try {
      /* lot 341: the render worker cooks one page at a time, the
         recognizes leave AS EACH jpeg answers: the pool chews
         the pages already rendered while the render worker
         produces the next one, the wall time of a walk reads
         like the longest of the two lines, not their sum. The
         order of the answers follows the order of the pages, a
         page without its render never asks the pool */
      final answers = <Future<List<OcrWorkerWord>?>>[];
      for (final p in pages) {
        final jpeg = await client.renderJpeg(d.path, p, 2.0);
        if (jpeg == null) continue;
        answers.add(ocr.recognize(jpeg).then((words) {
          if (words != null && words.isNotEmpty) {
            pdfViewLog('v2 ocr page $p: ${words.length} words');
          }
          return words;
        }));
      }
      final done = await Future.wait(answers);
      for (final words in done) {
        if (words == null) {
          failed = true;
          break;
        }
        if (words.isEmpty) continue;
        texts.add([for (final w in words) w.text].join(' '));
      }
    } catch (e) {
      pdfViewLog('v2 ocr failed: $e');
      failed = true;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    if (failed) {
      await _ocrDialog(t('pdf-ocr-failed'));
      return;
    }
    if (texts.isEmpty) {
      await _ocrDialog(t('pdf-ocr-none'));
      return;
    }
    await _ocrDialog(texts.join('\n\n'), selectable: true);
  }

  /* lot 349: the dialog of the languages the recognition
     reads ( the croquis of the 10/12 ): the base pack button on
     one side, the sorted scrollable list of the selected pack
     in the middle, one button per installed pack on the other
     side, the row mirrors under RTL. Lot 350: the pick rides
     to the pool, the next recognize walks the new models. */
  Future<void> _ocrLanguages() async {
    await showDialog<void>(
      context: context,
      builder: (dialog) => OcrLanguagesDialog(
          translator: widget.translator.call,
          initialPackId: _ocrPackId,
          onPackChanged: _setOcrPack),
    );
  }

  /* lot 338b: the answer of the walk, one honest line or the
     recognized text, the words stay selectable for a copy */
  Future<void> _ocrDialog(String body, {bool selectable = false}) async {
    final t = widget.translator;
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(t('pdf-ribbon-recognize-text')),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: selectable ? SelectableText(body) : Text(body),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: Text(t('yes')),
          ),
        ],
      ),
    );
  }

  /// Renders every page of [d] as a JPEG at the chosen DPI and
  /// re-encodes at the chosen quality in an isolate. When the
  /// document carries marks, the annotated copy answers instead.
  Future<List<Uint8List>?> _exportJpegs(_V2Doc d) async {
    final client = await _ensureClient();
    if (client == null) return null;
    var path = d.path;
    var opened = false;
    if (d.marks.count > 0) {
      final annotated = await _annotatedBytes(d);
      if (annotated != null) {
        path = '${Directory.systemTemp.path}/lestang-v2-exp-'
            '${DateTime.now().millisecondsSinceEpoch}.pdf';
        await File(path).writeAsBytes(annotated, flush: true);
        opened = await client.open(path) != null;
        if (!opened) path = d.path;
      }
    }
    try {
      final scale = _dpi / 72.0;
      final raw = <Uint8List>[];
      for (var p = 1; p <= d.pageCount; p++) {
        final jpeg = await client.renderJpeg(path, p, scale);
        if (jpeg == null) return null;
        raw.add(jpeg);
      }
      return await compute(qualityTask, (raw, _quality));
    } finally {
      if (opened) unawaited(client.closeDoc(path));
    }
  }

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
    final snap = d.history.undo(_stepOf(d));
    if (snap == null) return;
    if (snap.path != d.path) {
      unawaited(_restorePageStep(d, snap));
      return;
    }
    setState(() => _restoreInPlace(d, snap));
    pdfViewLog('v2 undo: ${d.marks.count} marks left');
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
    return EditorMarks(
      count: d?.marks.count ?? 0,
      selKind: selKind,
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

  /* lot 328: after a lifecycle walk ( an open, a close, a page
     operation, a tab switch ) the signals read the stores again,
     the zones and the screen stay honest with one another */
  void _syncFromDoc() {
    final d = _doc;
    _signals.page.value = d?.currentPage ?? 1;
    _notifySelection();
    _notifyMarks();
    _syncReadOnlyProbe();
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
        onSelectRibbonTab: (t) => _signals.tab.value = t,
        onOpenFile: () => setState(() => _backstage = true),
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
        onSelectDoc: (i) {
          setState(() => _active = i);
          _signals.editingText.value = false;
          _syncFromDoc();
        },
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
        onDragWindow: kDesktopWindow
            ? () => unawaited(windowManager.startDragging())
            : null,
        onOpenToolbox: widget.onOpenToolbox,
        thumbOf: _doc == null ? null : _thumbOf,
        pageSizeOf: _doc == null ? null : _pageSizeOf,
        /* lot 326: the rail selects spans, copies a dragged tile
           and stamps its tiles with the file state */
        onRangeSelect: _selectPageRange,
        onCopyPage: copyPage,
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
      return Listener(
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
        s.searchOn,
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
            layout: s.layout.value,
            zoomPercent: s.zoom.value,
            pageCount: state.pageCount,
            currentPage: s.page.value,
            onPage: goToPage,
            pageOf: _pageOf,
            onOpen: open,
            onPinch: _pinchZoom,
            pageSizeOf: _doc == null ? null : _pageSizeOf,
          ),
        ),
        if (s.searchOn.value)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SearchPanel(
              dark: dark,
              translator: widget.translator,
              onSearch: _search,
              onGo: goToPage,
              onClose: toggleSearch,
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
      return const Center(child: CircularProgressIndicator());
    }
    final scale = 1.2 * _signals.zoom.value / 100.0;
    final rendered = RenderedPage(
        client: client,
        path: d.path,
        page: page,
        scale: scale,
        cache: _pageCache);
    final size = page >= 1 &&
            page <= d.sizes.length &&
            d.sizes[page - 1].length >= 2
        ? d.sizes[page - 1]
        : [595.0, 842.0];
    /* lot 325: each page keeps its own raster layer: the hover and
       the drag of the marks repaint the overlay alone, the page
       bitmap behind stays cached */
    return RepaintBoundary(
        child: Stack(children: [
      rendered,
      Positioned.fill(child: MarksOverlay(
        page: page,
        pdfW: size[0],
        pdfH: size[1],
        tool: _signals.tool.value,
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
      )),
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
     into the comments panel of the rail */
  Future<void> _openMarkComment(_V2Doc d) async {
    final t = widget.translator;
    final i = d.marks.selected;
    if (i < 0 || i >= d.marks.marks.length) return;
    final m = d.marks.marks[i];
    final controller = TextEditingController(text: m.text);
    /* the pointer to the object: the author, the creation and the
       modification dates of the ISO 32000-1 metadata */
    final info = [
      if (m.author != null && m.author!.isNotEmpty) m.author!,
      if (m.created != null) m.created!,
      if (m.modified != null) m.modified!,
    ].join(' · ');
    final text = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(t('pdf-mark-add-comment')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          if (info.isNotEmpty)
            Text(info,
                style:
                    TextStyle(fontSize: 11, color: Colors.grey[600])),
          TextField(
            controller: controller,
            autofocus: true,
            maxLines: 3,
            decoration:
                InputDecoration(hintText: t('pdf-pages-text-placeholder')),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialog).pop(),
              child: Text(t('cancel'))),
          FilledButton(
              onPressed: () =>
                  Navigator.of(dialog).pop(controller.text.trim()),
              child: Text(t('yes'))),
        ],
      ),
    );
    if (text == null || !mounted) return;
    d.marks.updateSelectedText(text);
    _notifyMarks();
    pdfViewLog('v2 mark info edited on page ${m.page}');
  }}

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
    default:
      return 'pdf-open-refused';
  }
}

/* lot 355: the polite cadence of the probe of a read only
   document: ten seconds on the local disk, sixty on a network
   share ( a UNC path ), each pass is one open and one close */
Duration probeDelayOf(String path) =>
    path.startsWith('\\\\') || path.startsWith('//')
        ? const Duration(seconds: 60)
        : const Duration(seconds: 10);

/// "1,2 Mo" and friends, locale-free ( the status bar shows it raw ).
String _sizeLabel(int bytes) {
  if (bytes < 1024) return '$bytes o';
  if (bytes < 1048576) return '${(bytes / 1024).toStringAsFixed(1)} Ko';
  return '${(bytes / 1048576).toStringAsFixed(1)} Mo';
}
