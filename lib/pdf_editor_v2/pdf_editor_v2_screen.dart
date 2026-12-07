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
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:printing/printing.dart' show Printing;
import 'package:lestang_outils/core/backup.dart' show saveBytes;
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/pdf_default.dart'
    show registerPdfReader;
import 'package:lestang_outils/core/pdf_names.dart';
import 'package:lestang_outils/pdf_editor/render_worker/pdf_render_client.dart'
    show PdfRenderClient, renderDebugLog;
import 'package:lestang_outils/pdf_editor_view/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_view/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor_view/pdf_view_log.dart';
import 'package:window_manager/legacy.dart' show windowManager;

import 'backstage/button_file.dart';
import 'doctabs/doc_tabs.dart';
import 'rail/side_rail.dart';
import 'ribbon/ribbon_model.dart';
import 'shell/pdf_editor_shell.dart';
import 'titlebar/pdf_titlebar.dart' show kDesktopWindow;
import 'viewer/pdf_viewer.dart';

/// One open document of the tab strip.
class _V2Doc {
  _V2Doc(this.path, this.name, this.pageCount, this.sizeLabel, this.sizes)
      : currentPage = 1;

  final String path;
  final String name;
  final int pageCount;
  final String sizeLabel;
  final List<List<double>> sizes;
  int currentPage;
  bool modified = false;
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

  double _viewW = 1200;
  double _viewH = 800;

  /// The rendered pages, keyed by path|page|scale.
  final Map<String, Uint8List> _pageCache = {};

  _V2Doc? get _doc => _active >= 0 && _active < _docs.length
      ? _docs[_active]
      : null;

  @override
  void dispose() {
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
      final wdoc = client == null ? null : await client.open(path);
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
          _sizeLabel(bytes), wdoc.sizes);
      setState(() {
        _docs.add(doc);
        _active = _docs.length - 1;
        _pageCache.removeWhere((k, _) => k.startsWith('$path|'));
        _busy = false;
      });
      pdfViewLog('opened $path ( ${wdoc.pageCount} pages )');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
        setState(() => _tool = 'select');
        break;
      case 'b_bookmarkPanel':
        setState(() {
          _panel = RailPanel.bookmarks;
          _railOn = true;
        });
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
      default:
        pdfViewLog('v2: command $command not wired yet');
    }
  }

  /* The business actions of the old editor ( exports, marks ... )
     walk the log door until their lot wires them. */
  void _notWired(String what) => pdfViewLog('v2: $what not wired yet');

  /* lot 286: the save leg of the File menu. The v2 editor holds no
     marks yet, the save writes the original bytes of the active
     document; the destination is always asked ( the shared helper
     of lot 215 ), the app never writes over the file it reads.
     A successful save clears the modified dot of the tab. */
  Future<void> _saveCopy(String suggestedName) async {
    final d = _doc;
    if (d == null || _busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await File(d.path).readAsBytes();
      final ok = await saveBytes(suggestedName, bytes);
      if (ok) {
        pdfViewLog('v2 save: ${d.path} -> $suggestedName');
        if (mounted) setState(() => d.modified = false);
      }
    } catch (e) {
      pdfViewLog('v2 save failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Future<void> save() async {
    final d = _doc;
    if (d == null) return;
    await _saveCopy('${pdfFileBaseName(d.path)}.pdf');
  }

  @override
  Future<void> saveAs() => save();

  /* the save and the share wear one semantics ( lot 256 ): on the
     mobile the shared helper routes the bytes through the system
     share sheet, on the desktop the destination dialog answers */
  @override
  Future<void> share() => save();

  @override
  Future<void> printDocument() async {
    final d = _doc;
    if (d == null || _busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await File(d.path).readAsBytes();
      await Printing.layoutPdf(
          onLayout: (_) async => bytes,
          name: '${pdfFileBaseName(d.path)}.pdf');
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
    await _saveCopy(
        '${pdfFileBaseName(d.path)}-${t('pdf-pages-organisé')}.pdf');
  }

  @override
  Future<void> optimize() async => _notWired('optimize');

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

  @override
  void toggleSelectAll() => _notWired('toggleSelectAll');

  @override
  Future<void> insertBlank() async => _notWired('insertBlank');

  @override
  Future<void> insertPdf() async => _notWired('insertPdf');

  @override
  void toggleSearch() => _notWired('toggleSearch');

  @override
  void toggleOutline() => _notWired('toggleOutline');

  @override
  void showHistory() => _notWired('showHistory');

  @override
  void showDocInfo() => _notWired('showDocInfo');

  @override
  void showDiagnostics() => _notWired('showDiagnostics');

  @override
  Future<void> exportAnnotated() async => _notWired('exportAnnotated');

  @override
  Future<void> exportCompressed() async => _notWired('exportCompressed');

  @override
  Future<void> exportPdfa() async => _notWired('exportPdfa');

  @override
  Future<void> exportJpeg() async => _notWired('exportJpeg');

  @override
  void undoMark() => _notWired('undoMark');

  @override
  void redoMark() => _notWired('redoMark');

  @override
  void setDpi(int dpi) => _notWired('setDpi');

  @override
  void setQuality(int quality) => _notWired('setQuality');

  // ------------------------------------------------------ snapshot

  PdfEditorViewState _snapshot(bool dark) {
    final d = _doc;
    return PdfEditorViewState(
      busy: _busy,
      hasDocument: d != null,
      documentPath: d?.path,
      pageCount: d?.pageCount ?? 0,
      selectedCount: 0,
      marksCount: 0,
      recentPaths: const [],
      canMakeDefault: !kIsWeb && Platform.isWindows,
      searchOpen: false,
      outlineOpen: false,
      railOpen: _railOn,
      viewMode: _layout,
      formatVisible: false,
      dpi: 150,
      quality: 90,
      activeTool: _tool,
      docName: d?.name,
      modified: d?.modified ?? false,
      zoomPercent: _zoom,
      currentPage: d?.currentPage ?? 1,
      fileSizeLabel: d?.sizeLabel ?? '',
      isProtected: false,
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
        viewer: PdfViewer(
          translator: widget.translator,
          dark: dark,
          layout: _layout,
          zoomPercent: _zoom,
          pageCount: state.pageCount,
          currentPage: state.currentPage,
          onPage: goToPage,
          pageOf: _pageOf,
          onOpen: open,
        ),
        onDragWindow: kDesktopWindow
            ? () => unawaited(windowManager.startDragging())
            : null,
        onOpenToolbox: widget.onOpenToolbox,
        thumbOf: _doc == null ? null : _thumbOf,
        backstage: ButtonFile(
          translator: widget.translator,
          dark: dark,
          state: state,
          actions: this,
          onClose: () => setState(() => _backstage = false),
        ),
      );
    });
  }

  /// The thumbnail of a page for the rail, rendered small.
  Widget _thumbOf(int page) {
    final d = _doc;
    final client = _client;
    if (d == null || client == null) return const SizedBox.shrink();
    return _RenderedPage(
        client: client,
        path: d.path,
        page: page,
        scale: 0.3,
        cache: _pageCache);
  }

  /// The rendered page widget, the bytes come from the cache or the
  /// worker.
  Widget _pageOf(int page) {
    final d = _doc;
    final client = _client;
    if (d == null || client == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final scale = 1.2 * _zoom / 100.0;
    return _RenderedPage(
        client: client,
        path: d.path,
        page: page,
        scale: scale,
        cache: _pageCache);
  }
}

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
