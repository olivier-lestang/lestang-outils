/* Lot 285: the standalone editor window, the mockup as its own
   software: the shell ( title bar, ribbon, document tabs, rail,
   page area, status bar, backstage ) hosts here, and this screen
   owns what the view never touches: the render worker, the open
   documents, the page cache, the window. The old editor screen is
   archived ( temp/lot-285-old-editor ), this one replaces it.
   SPDX-License-Identifier: MIT. */

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:flutter/material.dart';
import 'package:printing/printing.dart' show Printing;
import 'package:lestang_outils/core/backup.dart' show saveBytes;
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/pdf_default.dart'
    show registerPdfReader;
import 'package:lestang_outils/core/pdf_names.dart';
import 'package:lestang_outils/render_worker/pdf_render_client.dart'
    show PdfRenderClient, renderDebugLog;
import 'package:lestang_outils/pdf_editor_v2/marks/pdf_annot_meta.dart'
    show annotAuthor;
import 'package:lestang_outils/pdf_editor_v2/marks/pdf_mark_annots.dart'
    show annotsFromMarks;
import 'package:lestang_outils/pdf_editor_v2/marks/pdf_marks.dart'
    show PdfMarkModel, PdfMarkType;
import 'package:lestang_outils/pdf_format/pdf_stamper.dart'
    show stampAnnotsTask;
import 'package:lestang_outils/pdf_editor_v2/backstage/print/'
    'print_selection_dialog.dart'
    show PdfPrintSelectionDialog;
import 'package:lestang_outils/pdf_editor_v2/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_v2/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor_v2/pdf_view_log.dart';
import 'package:window_manager/legacy.dart' show windowManager;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart'
    show SearchHit, OutlineRow, flattenOutline, kRecentPrefKey,
        recentAdd, recentDecode, recentEncode;

import 'backstage/file_backstage.dart';
import 'marks/marks_overlay.dart';
import 'marks/marks_store.dart';
import 'pages/pages_assemble.dart' show assemblePagesTask;
import 'pages/pages_store.dart';
import 'export/export_tasks.dart';
import 'viewer/search_panel.dart';
import 'package:lestang_outils/pdf_format/pdf_pages_model.dart'
    show firstFreeNumber, jpegName;
import 'doctabs/doc_tabs.dart';
import 'rail/side_rail.dart';
import 'ribbon/ribbon_model.dart';
import 'shell/pdf_editor_shell.dart';
import 'titlebar/pdf_titlebar.dart' show kDesktopWindow;
import 'viewer/pdf_viewer.dart';

/// One open document of the tab strip.
class _V2Doc {
  _V2Doc(this.path, this.name, this.pageCount, this.sizeLabel, this.sizes,
      {this.isProtected = false, String author = ''})
      : currentPage = 1,
        sel = List.filled(pageCount, false),
        marks = MarksStore(author: author);

  /* lot 288: the path moves when a page operation rebuilds the
     document into a temp file, the name keeps the original file */
  String path;
  final String name;
  int pageCount;
  String sizeLabel;
  List<List<double>> sizes;
  int currentPage;
  bool modified = false;
  final MarksStore marks;
  int savedMarks = 0;

  /// Opened through a password ( lot 291 ).
  bool isProtected;

  /// The selection flag of every page tile ( lot 288 ).
  List<bool> sel;
}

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

  final List<_V2Doc> _docs = [];
  int _active = -1;

  PdfRibbonTab _tab = PdfRibbonTab.home;
  bool _backstage = false;
  bool _railOn = true;
  RailPanel _panel = RailPanel.thumbnails;
  int _layout = 2; // continuous, like the mockup's default
  double _zoom = 100;
  String _tool = 'select';
  bool _busy = false;
  String _themeMode = 'system';

  /* lot 290: the search bar over the stage, the outline of the
     rail, the recently opened files of the backstage. */
  bool _searchOn = false;
  List<OutlineRow>? _outline;
  List<String> _recents = const [];

  /// The author the annotations wear ( /T ): the preference
  /// pdf-annot-author when set, the machine account otherwise.
  String _author = '';

  /// The debounced write of the author preference ( the field of
  /// the General section types, the disk writes once the typing
  /// rests ).
  Timer? _authorTimer;

  double _viewW = 1200;
  double _viewH = 800;

  /// The rendered pages, keyed by path|page|scale.
  final Map<String, Uint8List> _pageCache = {};

  _V2Doc? get _doc => _active >= 0 && _active < _docs.length
      ? _docs[_active]
      : null;

  @override
  void initState() {
    super.initState();
    unawaited(SharedPreferences.getInstance().then((sp) {
      if (!mounted) return;
      setState(() {
        _author = annotAuthor(pref: sp.getString('pdf-annot-author'));
        _recents =
            recentDecode(sp.getString(kRecentPrefKey) ?? '');
      });
    }));
  }

  @override
  void dispose() {
    _authorTimer?.cancel();
    unawaited(_client?.dispose());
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
    setState(() => _busy = true);
    try {
      final client = await _ensureClient();
      var wdoc = client == null ? null : await client.open(path);
      /* lot 291: a refused open may be a protected document, the
         password dialog answers, three tries at most */
      var isProtected = false;
      var tries = 0;
      while (wdoc == null && client != null && mounted && tries < 3) {
        final pwd = await _askPassword(again: tries > 0);
        if (pwd == null || pwd.isEmpty) break;
        tries++;
        wdoc = await client.open(path, password: pwd);
        isProtected = wdoc != null;
      }
      if (wdoc == null) {
        pdfViewLog('open refused by the worker: $path');
        return;
      }
      final i = _docs.indexWhere((d) => d.path == path);
      if (i >= 0) {
        setState(() {
          _active = i;
          _busy = false;
        });
        return;
      }
      final bytes = await File(path).length();
      final doc = _V2Doc(path, pdfFileBaseName(path), wdoc.pageCount,
          _sizeLabel(bytes), wdoc.sizes,
          isProtected: isProtected, author: _author);
      setState(() {
        _docs.add(doc);
        _active = _docs.length - 1;
        _pageCache.removeWhere((k, _) => k.startsWith('$path|'));
        _busy = false;
      });
      _remember(path);
      pdfViewLog('opened $path ( ${wdoc.pageCount} pages )');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
        title: Text(t('pdf-pass-titre')),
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
              Text(t('pdf-pass-erreur'),
                  style: const TextStyle(
                      color: Colors.red, fontSize: 11)),
            Text(t('pdf-pass-note'),
                style: const TextStyle(fontSize: 10)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(null),
            child: Text(t('annuler')),
          ),
          TextButton(
            onPressed: () => Navigator.of(c).pop(ctrl.text),
            child: Text(t('oui')),
          ),
        ],
      ),
    );
    ctrl.dispose();
    return r;
  }

  @override
  Future<void> closeDocument() async {
    final d = _doc;
    if (d == null) return;
    unawaited(_client?.closeDoc(d.path));
    setState(() {
      _docs.removeAt(_active);
      _pageCache.removeWhere((k, _) => k.startsWith('${d.path}|'));
      _active = _docs.isEmpty ? -1 : _active.clamp(0, _docs.length - 1);
    });
    pdfViewLog('closed ${d.path}');
  }

  @override
  void toggleRail() => setState(() => _railOn = !_railOn);

  @override
  void goToPage(int page) {
    final d = _doc;
    if (d == null || d.pageCount <= 0) return;
    setState(() => d.currentPage = page.clamp(1, d.pageCount));
  }

  @override
  void stepPage(int delta) {
    final d = _doc;
    if (d != null) goToPage(d.currentPage + delta);
  }

  @override
  void setZoomPercent(double percent) =>
      setState(() => _zoom = percent.clamp(25, 400));

  @override
  void zoomDelta(double deltaPercent) => setZoomPercent(_zoom + deltaPercent);

  @override
  void setLayoutMode(int mode) => setState(() => _layout = mode % 3);

  @override
  void cycleViewMode() => setLayoutMode(_layout + 1);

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

  double railOnWidth() => _railOn ? 200 + 26 : 26;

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

  @override
  void runCommand(String command) {
    pdfViewLog('runCommand $command');
    switch (command) {
      case 'b_hand':
      case 'b_select':
        setState(() => _tool = 'select');
        break;
      case 'b_textbox':
      case 'b_note':
        setState(() => _tool = 'text');
        break;
      case 'b_rect':
        setState(() => _tool = 'rect');
        break;
      case 'b_ellipse':
        setState(() => _tool = 'ellipse');
        break;
      case 'b_line':
        setState(() => _tool = 'line');
        break;
      case 'b_arrow':
        setState(() => _tool = 'arrow');
        break;
      case 'b_highlight':
        setState(() => _tool = 'highlight');
        break;
      case 'b_pencil':
        setState(() => _tool = 'freehand');
        break;
      case 'b_markRedact':
        setState(() => _tool = 'redact');
        break;
      case 'b_eraser':
        setState(() => _tool = 'eraser');
        break;
      case 'b_bookmarkPanel':
        setState(() {
          _panel = RailPanel.bookmarks;
          _railOn = true;
        });
        unawaited(_loadOutline());
        break;
      case 'b_commentList':
        setState(() {
          _panel = RailPanel.comments;
          _railOn = true;
        });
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
      default:
        pdfViewLog('v2: command $command not wired yet');
    }
  }

  /* The business actions of the old editor ( exports, marks ... )
     walk the log door until their lot wires them. */

  /* lot 288: a page plan is applied by rebuilding the document:
     the assembler turns the plan into new bytes in an isolate, the
     result lands in a temp file the worker reopens, the marks
     follow their pages through the remap of the plan. */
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
      final bytes = await compute(assemblePagesTask, (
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
        _pageCache.removeWhere((k, _) => k.startsWith('${d.path}|'));
        d.marks.remapPages(remapOf(plan));
        d.path = tmp.path;
        d.pageCount = w.pageCount;
        d.sizes = w.sizes;
        d.sizeLabel = _sizeLabel(bytes.length);
        d.sel = List.filled(w.pageCount, false);
        d.currentPage = d.currentPage.clamp(1, w.pageCount);
        d.modified = true;
      });
      pdfViewLog('v2 page op applied: ${w.pageCount} pages');
    } catch (e) {
      pdfViewLog('v2 page op failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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

  /* The extraction writes the kept tiles as their own PDF, the
     destination dialog answers ( the shared helper of lot 215 ). */
  Future<void> _extractSelectedPages() async {
    final d = _doc;
    if (d == null || _busy) return;
    final t = widget.translator;
    final plan = extractPlan(identityPlan(d.pageCount), d.sel);
    try {
      final src = await File(d.path).readAsBytes();
      final bytes = await compute(assemblePagesTask, (
        [src],
        [for (final e in plan) [e.doc, e.page, e.rotation]],
      ));
      await _saveBytes(
          '${d.name}-${t('pdf-pages-selection')}.pdf', bytes);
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
    final annots =
        annotsFromMarks(d.marks.marks, d.sizes, author: _author);
    if (annots.isEmpty) return null;
    return compute(stampAnnotsTask, (
      src,
      [for (final a in annots) a.toMap()],
      const <int>[],
    ));
  }

  /* The destination is always asked ( the shared helper of lot
     215 ), the app never writes over the file it reads. A
     successful save clears the modified dot of the tab. */
  Future<void> _saveBytes(String suggestedName, Uint8List bytes) async {
    final d = _doc;
    if (d == null || _busy) return;
    setState(() => _busy = true);
    try {
      final ok = await saveBytes(suggestedName, bytes);
      if (ok) {
        pdfViewLog('v2 save: ${d.path} -> $suggestedName');
        if (mounted) {
          setState(() {
            d.modified = false;
            d.savedMarks = d.marks.count;
          });
        }
      }
    } catch (e) {
      pdfViewLog('v2 save failed: $e');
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
    final base = d.name;
    final annotated = await _annotatedBytes(d);
    final bytes = annotated ?? await File(d.path).readAsBytes();
    await _saveBytes('$base.pdf', bytes);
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
        final bytes = await compute(assemblePagesTask, (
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
        '${d.name}-${t('pdf-pages-organisé')}.pdf',
        await File(d.path).readAsBytes());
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
    if (go != true || !mounted) return;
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

  @override
  Future<void> openToolbox() async => widget.onOpenToolbox?.call();

  /* lot 288: the page selection of the thumbnails, one tile per
     long press, the ribbon walks every tile at once. */
  @override
  void toggleSelectAll() {
    final d = _doc;
    if (d == null) return;
    setState(() => d.sel = toggleAllOf(d.sel));
  }

  @override
  void togglePageSelect(int page) {
    final d = _doc;
    if (d == null || page < 1 || page > d.sel.length) return;
    setState(() => d.sel = toggleAtOf(d.sel, page - 1));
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
  void toggleSearch() => setState(() => _searchOn = !_searchOn);

  @override
  void toggleOutline() {
    if (_railOn && _panel == RailPanel.bookmarks) {
      setState(() => _railOn = false);
      return;
    }
    setState(() {
      _panel = RailPanel.bookmarks;
      _railOn = true;
    });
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
        title: Text(t('infos')),
        content: FutureBuilder<(Map<String, dynamic>, int)>(
          future: _docFacts(client, d.path),
          builder: (c, snap) {
            final info = snap.data?.$1 ?? const {};
            final sigs = snap.data?.$2 ?? 0;
            final rows = <String>[
              for (final e in info.entries) '${e.key}: ${e.value}',
              sigs == 0
                  ? t('pdf-sig-aucune')
                  : '${t('pdf-sig-titre')}: $sigs',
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
            child: Text(t('annuler')),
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
        title: Text(t('pdf-diag-titre')),
        content: Text(
          '${d?.name ?? ''}\n'
          '${d?.pageCount ?? 0} p.\n'
          '${d?.sizeLabel ?? ''}\n'
          '${t('pdf-diag-incidents')}: 0',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(),
            child: Text(t('annuler')),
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
    final t = widget.translator;
    final annotated = await _annotatedBytes(d);
    final bytes = annotated ?? await File(d.path).readAsBytes();
    final name =
        '${d.name}-${t('pdf-pages-annoté')}.pdf';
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
          '${d.name}-${t('pdf-pages-compressé')}.pdf', bytes);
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

  @override
  void undoMark() {
    final d = _doc;
    if (d == null || !d.marks.canUndo) return;
    setState(() => d.marks.undo());
    pdfViewLog('v2 undoMark: ${d.marks.count} marks left');
  }

  @override
  void redoMark() {
    final d = _doc;
    if (d == null || !d.marks.canRedo) return;
    setState(() => d.marks.redo());
    pdfViewLog('v2 redoMark: ${d.marks.count} marks');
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
    setState(() {
      _author = n;
      for (final d in _docs) {
        d.marks.author = n;
      }
    });
    _authorTimer?.cancel();
    _authorTimer = Timer(const Duration(milliseconds: 600), () {
      unawaited(SharedPreferences.getInstance()
          .then((sp) => sp.setString('pdf-annot-author', n)));
    });
    pdfViewLog('v2 annot author set');
  }

  // ------------------------------------------------------ snapshot

  PdfEditorViewState _snapshot(bool dark) {
    final d = _doc;
    return PdfEditorViewState(
      busy: _busy,
      hasDocument: d != null,
      documentPath: d?.path,
      pageCount: d?.pageCount ?? 0,
      selectedCount: d == null ? 0 : selectedCountOf(d.sel),
      pageSelected: d?.sel ?? const [],
      marksCount: d?.marks.count ?? 0,
      recentPaths: _recents,
      canMakeDefault: !kIsWeb && Platform.isWindows,
      searchOpen: _searchOn,
      outlineOpen: _railOn && _panel == RailPanel.bookmarks,
      railOpen: _railOn,
      viewMode: _layout,
      formatVisible: d != null && _tool != 'select',
      dpi: _dpi,
      quality: _quality,
      activeTool: _tool,
      docName: d?.name,
      modified:
          d == null ? false : d.modified || d.marks.count != d.savedMarks,
      zoomPercent: _zoom,
      currentPage: d?.currentPage ?? 1,
      fileSizeLabel: d?.sizeLabel ?? '',
      isProtected: d?.isProtected ?? false,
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
      return PdfEditorShell(
        translator: widget.translator,
        dark: dark,
        state: state,
        actions: this,
        ribbonTab: _tab,
        onSelectRibbonTab: (t) => setState(() => _tab = t),
        onOpenFile: () => setState(() => _backstage = true),
        backstageOpen: _backstage,
        docs: [
          for (final d in _docs)
            DocTabData(d.path, d.name, modified: d.modified)
        ],
        activeDoc: _active,
        onSelectDoc: (i) => setState(() => _active = i),
        onCloseDoc: (i) {
          if (i == _active) {
            closeDocument();
          } else {
            setState(() {
              _docs.removeAt(i);
              if (_active > i) _active--;
            });
          }
        },
        onAddDoc: open,
        railOn: _railOn,
        railPanel: _panel,
        onSelectPanel: (p) => setState(() => _panel = p),
        onToggleRail: toggleRail,
        viewer: Stack(children: [
          PdfViewer(
            translator: widget.translator,
            dark: dark,
            layout: _layout,
            zoomPercent: _zoom,
            pageCount: state.pageCount,
            currentPage: state.currentPage,
            onPage: goToPage,
            pageOf: _pageOf,
            onOpen: open,
            pageSizeOf: _doc == null ? null : _pageSizeOf,
          ),
          if (_searchOn)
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
        outlineRows: _outline,
        onOutlineGo: goToPage,
        onDragWindow: kDesktopWindow
            ? () => unawaited(windowManager.startDragging())
            : null,
        onOpenToolbox: widget.onOpenToolbox,
        thumbOf: _doc == null ? null : _thumbOf,
        pageSizeOf: _doc == null ? null : _pageSizeOf,
        backstage: FileBackstage(
          translator: widget.translator,
          dark: dark,
          state: state,
          actions: this,
          onClose: () => setState(() => _backstage = false),
        ),
      );
    });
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
    return _RenderedPage(
        client: client,
        path: d.path,
        page: page,
        scale: 0.5,
        cache: _pageCache);
  }

  /// The rendered page widget, the bytes come from the cache or the
  /// worker; the marks layer rides above it ( lot 287 ).
  Widget _pageOf(int page) {
    final d = _doc;
    final client = _client;
    if (d == null || client == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final scale = 1.2 * _zoom / 100.0;
    final rendered = _RenderedPage(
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
    return Stack(children: [
      rendered,
      Positioned.fill(child: MarksOverlay(
        page: page,
        pdfW: size[0],
        pdfH: size[1],
        tool: _tool,
        marks: d.marks.ofPage(page),
        selected: d.marks.selectedOnPage(page),
        onAdd: (m) {
          setState(() => d.marks.add(m));
          pdfViewLog('v2 mark ${m.type.name} on page $page');
        },
        onEraseAt: (x, y) {
          if (d.marks.eraseAt(x, y)) {
            setState(() {});
            pdfViewLog('v2 mark erased on page $page');
          }
        },
        onSelect: (i) =>
            setState(() => d.marks.selectOnPage(page, i)),
        onMoveSelected: (dx, dy) =>
            setState(() => d.marks.moveSelected(dx, dy)),
        onTextAt: (x, y, w, h) => _askTextMark(d, page, x, y, w, h),
        onEditText: () => _editSelectedText(d),
      )),
    ]);
  }

  /* Lot 287, lot 295: the text tool drops a text mark inside the
     box the drag drew ( a transparent box, the words ask after ),
     the plain tap keeps the default box of the tool; the same
     dialog reopens on a double tap to edit the selected text mark.
     The mark keeps its box: the export writes it as the /Rect of
     the /FreeText annotation ( ISO 32000-1 ). */
  Future<void> _askTextMark(_V2Doc d, int page, double x, double y,
      double w, double h,
      [String initial = '']) async {
    final t = widget.translator;
    final controller = TextEditingController(text: initial);
    final text = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(t('pdf-ruban-zone-texte')),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration:
              InputDecoration(hintText: t('pdf-pages-texte-placeholder')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialog).pop(),
              child: Text(t('annuler'))),
          FilledButton(
              onPressed: () =>
                  Navigator.of(dialog).pop(controller.text.trim()),
              child: Text(t('oui'))),
        ],
      ),
    );
    if (text == null || text.isEmpty || !mounted) return;
    if (initial.isEmpty) {
      setState(() {
        d.marks.add(PdfMarkModel(
            type: PdfMarkType.text,
            page: page,
            x: x,
            y: y,
            w: w,
            h: h,
            text: text));
      });
      pdfViewLog('v2 text mark on page $page');
    } else {
      setState(() => d.marks.updateSelectedText(text));
      pdfViewLog('v2 text mark edited on page $page');
    }
  }

  /// Reopens the words of the selected text mark.
  Future<void> _editSelectedText(_V2Doc d) async {
    final i = d.marks.selected;
    if (i < 0 || i >= d.marks.marks.length) return;
    final m = d.marks.marks[i];
    if (m.type != PdfMarkType.text) return;
    await _askTextMark(d, m.page, m.x, m.y, m.w, m.h, m.text);
  }}

/// One rendered page: the cache answers first, the worker renders
/// once per path|page|scale.
class _RenderedPage extends StatefulWidget {
  const _RenderedPage({
    required this.client,
    required this.path,
    required this.page,
    required this.scale,
    required this.cache,
  });

  final PdfRenderClient client;
  final String path;
  final int page;
  final double scale;
  final Map<String, Uint8List> cache;

  @override
  State<_RenderedPage> createState() => _RenderedPageState();
}

class _RenderedPageState extends State<_RenderedPage> {
  Future<Uint8List?>? _future;

  String get _key => '${widget.path}|${widget.page}|${widget.scale}';

  @override
  void didUpdateWidget(covariant _RenderedPage old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path ||
        old.page != widget.page ||
        old.scale != widget.scale) {
      _future = null;
    }
  }

  Future<Uint8List?> _load() {
    final hit = widget.cache[_key];
    if (hit != null) return Future.value(hit);
    return widget.client
        .renderJpeg(widget.path, widget.page, widget.scale)
        .then((j) {
      if (j != null) widget.cache[_key] = j;
      return j;
    });
  }

  @override
  Widget build(BuildContext context) {
    _future ??= _load();
    return FutureBuilder<Uint8List?>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(
              child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2)));
        }
        final j = snap.data;
        if (j == null) {
          return const Center(child: Icon(Icons.broken_image));
        }
        return Image.memory(j, fit: BoxFit.fill, gaplessPlayback: true);
      },
    );
  }
}

/// "1,2 Mo" and friends, locale-free ( the status bar shows it raw ).
String _sizeLabel(int bytes) {
  if (bytes < 1024) return '$bytes o';
  if (bytes < 1048576) return '${(bytes / 1024).toStringAsFixed(1)} Ko';
  return '${(bytes / 1048576).toStringAsFixed(1)} Mo';
}
