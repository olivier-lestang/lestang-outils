/* Lot 285: the standalone editor shell ( the whole mockup window ):
   the title bar, the ribbon, the document tabs, the side rail, the
   page area and the status bar assemble in one pure widget, the
   backstage covers the stage under the title bar when the File tab
   opens. The screen
   behind ( the worker, the files ) is not under test here.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/editor_signals.dart';
import 'package:lestang_outils/pdf_editor/pdf_editor.dart';
import 'package:lestang_outils/pdf_editor/ui/doctabs/doc_tabs.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/side_rail.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/thumbnails_panel.dart';
import 'package:lestang_outils/pdf_editor/ui/shell/pdf_editor_shell.dart';
import 'package:lestang_outils/pdf_editor/ui/shell/stage_shadow.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/pdf_viewer.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

class _FakeActions implements PdfEditorActions {
  final calls = <String>[];
  @override
  Future<void> open() async => calls.add('open');
  @override
  Future<void> openPath(String path) async => calls.add('openPath');
  @override
  void forgetRecent(String path) => calls.add('forgetRecent');
  @override
  Future<void> save() async => calls.add('save');
  @override
  Future<void> saveAs() async => calls.add('saveAs');
  @override
  Future<void> share() async => calls.add('share');
  @override
  Future<void> printDocument() async => calls.add('print');
  @override
  Future<void> optimize() async => calls.add('optimize');
  @override
  Future<void> makeDefault() async => calls.add('makeDefault');
  @override
  Future<void> openTools() async => calls.add('tools');
  @override
  Future<void> closeDocument() async => calls.add('close');
  @override
  void toggleSelectAll() => calls.add('selectAll');

  @override
  void togglePageSelect(int page) => calls.add('pageSel:$page');
  @override
  void selectPageTile(int page) => calls.add('tileSel:$page');
  @override
  void movePage(int from, int to) {}
  @override
  Future<void> insertBlank() async => calls.add('insertBlank');
  @override
  Future<void> insertPdf() async => calls.add('insertPdf');
  @override
  void toggleSearch() => calls.add('search');
  @override
  void toggleOutline() => calls.add('outline');
  @override
  void cycleViewMode() => calls.add('viewMode');
  @override
  void toggleRail() => calls.add('rail');
  @override
  void showHistory() => calls.add('history');
  @override
  void showDocInfo() => calls.add('docInfo');
  @override
  void showDiagnostics() => calls.add('diagnostics');
  @override
  Future<void> exportOriginal() async => calls.add('original');
  @override
  Future<void> exportAnnotated() async => calls.add('annotated');
  @override
  Future<void> exportCompressed() async => calls.add('compressed');
  @override
  Future<void> exportPdfa() async => calls.add('pdfa');
  @override
  Future<void> exportJpeg() async => calls.add('jpeg');
  @override
  void undoMark() => calls.add('undo');
  @override
  void redoMark() => calls.add('redo');
  @override
  void setDpi(int dpi) => calls.add('dpi');
  @override
  void setQuality(int quality) => calls.add('quality');

  @override
  String get authorName => 'Test';

  @override
  void setAuthor(String name) => calls.add('author');
  @override
  void runCommand(String command) => calls.add('cmd:$command');
  @override
  void minimizeWindow() => calls.add('min');
  @override
  void maximizeOrRestoreWindow() => calls.add('max');
  @override
  void closeWindow() => calls.add('closeWin');
  @override
  void setZoomPercent(double percent) => calls.add('zoom');
  @override
  void zoomDelta(double deltaPercent) => calls.add('zoomDelta');
  @override
  void goToPage(int page) => calls.add('page:$page');
  @override
  void stepPage(int delta) => calls.add('step:$delta');
  @override
  void setLayoutMode(int mode) => calls.add('layout:$mode');
  @override
  void fitWidth() => calls.add('fitWidth');
  @override
  void fitHeight() => calls.add('fitHeight');
  @override
  void toggleTheme() => calls.add('theme');
  @override
  void setInterfaceLang(String lang) => calls.add('lang:$lang');
}

PdfEditorViewState _state({required bool hasDoc, double zoom = 100}) =>
    PdfEditorViewState(
      busy: false,
      hasDocument: hasDoc,
      documentPath: hasDoc ? '/tmp/contrat.pdf' : null,
      pageCount: hasDoc ? 3 : 0,
      selectedCount: 0,
      marksCount: 0,
      recentPaths: const [],
      canMakeDefault: false,
      searchOpen: false,
      outlineOpen: false,
      railOpen: true,
      viewMode: 2,
      formatVisible: false,
      dpi: 150,
      quality: 90,
      activeTool: 'select',
      docName: hasDoc ? 'contrat.pdf' : null,
      modified: hasDoc,
      zoomPercent: zoom,
      currentPage: 1,
      fileSizeLabel: hasDoc ? '2.4 Mo' : '',
      isProtected: false,
      interfaceLang: 'fr',
    );

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

Future<void> _wide(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

PdfViewer _viewer(Translator tr, PdfEditorViewState s) => PdfViewer(
      translator: tr,
      dark: false,
      layout: 2,
      zoomPercent: s.zoomPercent,
      pageCount: s.pageCount,
      currentPage: s.currentPage,
      onPage: (_) {},
      pageOf: (page) => Container(key: ValueKey('p$page'), color: Colors.grey),
      onOpen: () {},
    );

void main() {
  testWidgets('empty stage: the mockup window with the empty viewer',
      (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    await _wide(tester);
    final s = _state(hasDoc: false);
    final sig = EditorSignals();

    await tester.pumpWidget(_host(PdfEditorShell(
      translator: tr,
      dark: false,
      state: s,
      signals: sig,
      actions: a,
      onSelectRibbonTab: (_) {},
      onOpenFile: () {},
      backstageOpen: false,
      docs: const [],
      activeDoc: -1,
      onSelectDoc: (_) {},
      onCloseDoc: (_) {},
      onAddDoc: () {},
      onSelectPanel: (_) {},
      onToggleRail: a.toggleRail,
      viewer: _viewer(tr, s),
      onDragWindow: null,
    )));
    await tester.pump();

    /* the empty state of the viewer, the four rail panels, the tabs */
    expect(find.text(tr.t('pdf-v2-empty-title')), findsOneWidget);
    expect(find.text(tr.t('pdf-v2-panel-thumbnails')), findsOneWidget);
    expect(find.text(tr.t('pdf-v2-panel-bookmarks')), findsOneWidget);
    expect(find.text(tr.t('pdf-v2-panel-comments')), findsOneWidget);
    expect(find.text(tr.t('pdf-v2-panel-redaction')), findsOneWidget);
  });

  testWidgets('a document opens: tab, badge, page nav, thumbnails',
      (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    await _wide(tester);
    /* zoom 25 %: the three pages fit the viewport, the lazy list
       builds them all */
    final s = _state(hasDoc: true, zoom: 25);
    final sig = EditorSignals(zoom: 25);

    await tester.pumpWidget(_host(PdfEditorShell(
      translator: tr,
      dark: false,
      state: s,
      signals: sig,
      actions: a,
      onSelectRibbonTab: (_) {},
      onOpenFile: () {},
      backstageOpen: false,
      docs: const [
        DocTabData('/tmp/contrat.pdf', 'contrat.pdf', modified: true)
      ],
      activeDoc: 0,
      onSelectDoc: (_) {},
      onCloseDoc: (_) {},
      onAddDoc: () {},
      onSelectPanel: (_) {},
      onToggleRail: a.toggleRail,
      viewer: _viewer(tr, s),
      onDragWindow: null,
    )));
    await tester.pump();

    /* the title bar badge and the document tab both wear the name */
    expect(find.text('contrat.pdf'), findsWidgets);
    /* the glossary reads Modifie twice now ( the tab badge and the
       title bar chip share the French text ), so the badge of the
       document tab is scoped to DocTabs */
    expect(
        find.descendant(
            of: find.byType(DocTabs),
            matching: find.text(tr.t('pdf-v2-badge-modified'))),
        findsOneWidget);
    /* the status bar reads Page 1 sur 3 through the glossary */
    expect(find.textContaining('sur 3'), findsOneWidget);
    /* the continuous viewer lists the three pages */
    final seat = tester.getRect(find.byType(PdfViewer));
    final first = tester.getRect(find.byKey(const ValueKey('p1')));
    final list = tester
        .widget<ListView>(find
            .descendant(
                of: find.byType(PdfViewer), matching: find.byType(ListView))
            .first);
    final pos = tester
        .state<ScrollableState>(find
            .descendant(
                of: find.byType(PdfViewer),
                matching: find.byType(Scrollable))
            .first)
        .position;
    expect(
        find.byKey(const ValueKey('p3')),
        findsOneWidget,
        reason: 'seat $seat first $first '
            'items ${list.childrenDelegate.estimatedChildCount} '
            'view ${pos.viewportDimension} max ${pos.maxScrollExtent}');
    /* the rail lists three thumbnails ( the page field of the
       status bar shows the current page, so 2 and 3 are unique );
       the full width tiles of lot 295 stand far taller than the
       old fixed ones, the third row starts below the cache zone
       of the lazy list, the rail travels to it */
    expect(find.text('2'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('3'),
      150,
      scrollable: find.descendant(
          of: find.byType(ThumbnailsPanel),
          matching: find.byType(Scrollable)),
    );
    await tester.pump();
    expect(find.text('3'), findsOneWidget);
  });

  /* lot 302: the plain tap of a thumbnail tile selects the page
     ( it walks on stage through the same door ), so the copy of
     the vignette then Ctrl+C carries the page, the walk of Foxit
     and PDF-XChange */
  testWidgets('a thumbnail tap selects the page of the tile', (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    await _wide(tester);
    final s = _state(hasDoc: true, zoom: 25);
    final sig = EditorSignals(zoom: 25);

    await tester.pumpWidget(_host(PdfEditorShell(
      translator: tr,
      dark: false,
      state: s,
      signals: sig,
      actions: a,
      onSelectRibbonTab: (_) {},
      onOpenFile: () {},
      backstageOpen: false,
      docs: const [DocTabData('/tmp/contrat.pdf', 'contrat.pdf')],
      activeDoc: 0,
      onSelectDoc: (_) {},
      onCloseDoc: (_) {},
      onAddDoc: () {},
      onSelectPanel: (_) {},
      onToggleRail: a.toggleRail,
      viewer: _viewer(tr, s),
      onDragWindow: null,
    )));
    await tester.pump();

    /* the full width tiles of the rail stand far taller than the
       viewport, the tile of the page 2 travels into view first */
    await tester.scrollUntilVisible(
      find.text('2'),
      150,
      scrollable: find.descendant(
          of: find.byType(ThumbnailsPanel),
          matching: find.byType(Scrollable)),
    );
    await tester.pump();
    await tester.tap(find.text('2'));
    await tester.pump();
    expect(a.calls, contains('tileSel:2'));
    /* the tile never walks the plain goToPage door anymore, the
       stage follows the page the selection carries */
    expect(a.calls, isNot(contains('page:2')));
  });

  testWidgets('the rail hides and the backstage covers the window',
      (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    await _wide(tester);
    final s = _state(hasDoc: true);
    final sig = EditorSignals(railOn: false);

    await tester.pumpWidget(_host(PdfEditorShell(
      translator: tr,
      dark: false,
      state: s,
      signals: sig,
      actions: a,
      onSelectRibbonTab: (_) {},
      onOpenFile: () {},
      backstageOpen: true,
      docs: const [DocTabData('/tmp/contrat.pdf', 'contrat.pdf')],
      activeDoc: 0,
      onSelectDoc: (_) {},
      onCloseDoc: (_) {},
      onAddDoc: () {},
      onSelectPanel: (_) {},
      onToggleRail: a.toggleRail,
      viewer: _viewer(tr, s),
      onDragWindow: null,
      backstage: Container(key: const ValueKey('bs'), color: Colors.red),
    )));
    await tester.pump();

    /* the backstage covers everything */
    expect(find.byKey(const ValueKey('bs')), findsOneWidget);
    /* lot 366: the title bar keeps its seat over the backstage */
    expect(find.byType(PdfTitleBar), findsOneWidget);
    /* the rail is hidden: only its show button stays */
    expect(find.byType(RailShowButton), findsOneWidget);
    expect(find.byType(SideRail), findsNothing);

    /* backstage closed: the show button answers */
    await tester.pumpWidget(_host(PdfEditorShell(
      translator: tr,
      dark: false,
      state: s,
      signals: sig,
      actions: a,
      onSelectRibbonTab: (_) {},
      onOpenFile: () {},
      backstageOpen: false,
      docs: const [DocTabData('/tmp/contrat.pdf', 'contrat.pdf')],
      activeDoc: 0,
      onSelectDoc: (_) {},
      onCloseDoc: (_) {},
      onAddDoc: () {},
      onSelectPanel: (_) {},
      onToggleRail: a.toggleRail,
      viewer: _viewer(tr, s),
      onDragWindow: null,
    )));
    await tester.pump();
    await tester.tap(find.byType(RailShowButton));
    await tester.pump();
    expect(a.calls, contains('rail'));
  });

  /* lot 328: the retained UI. A walk of the zoom rebuilds the
     status bar alone, the ribbon keeps the state it was built
     with: every zone subscribes to the aspects it draws */
  testWidgets('a zoom walk never rebuilds the ribbon', (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    await _wide(tester);
    final s = _state(hasDoc: true);
    final sig = EditorSignals();

    await tester.pumpWidget(_host(PdfEditorShell(
      translator: tr,
      dark: false,
      state: s,
      signals: sig,
      actions: a,
      onSelectRibbonTab: (_) {},
      onOpenFile: () {},
      backstageOpen: false,
      docs: const [DocTabData('/tmp/contrat.pdf', 'contrat.pdf')],
      activeDoc: 0,
      onSelectDoc: (_) {},
      onCloseDoc: (_) {},
      onAddDoc: () {},
      onSelectPanel: (_) {},
      onToggleRail: a.toggleRail,
      viewer: _viewer(tr, s),
      onDragWindow: null,
    )));
    await tester.pump();

    sig.zoom.value = 250;
    await tester.pump();

    /* the status bar follows the walk of the slider, the ribbon
       never heard about it ( it kept the state of its build ) */
    expect(
        tester
            .widget<PdfStatusBar>(find.byType(PdfStatusBar))
            .state
            .zoomPercent,
        250);
    expect(
        tester.widget<PdfRibbon>(find.byType(PdfRibbon)).state.zoomPercent,
        100);
  });

  /* lot 436: the stage wears the two shadows of the chrome, and both
     stop at the rail, the title bar takes the tone of the tab strip */
  testWidgets('the stage sits between two shadows, the rail outside',
      (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    await _wide(tester);
    final s = _state(hasDoc: true);
    final sig = EditorSignals();
    const stageKey = ValueKey('stage');

    await tester.pumpWidget(_host(PdfEditorShell(
      translator: tr,
      dark: false,
      state: s,
      signals: sig,
      actions: a,
      onSelectRibbonTab: (_) {},
      onOpenFile: () {},
      backstageOpen: false,
      docs: const [DocTabData('/tmp/contrat.pdf', 'contrat.pdf')],
      activeDoc: 0,
      onSelectDoc: (_) {},
      onCloseDoc: (_) {},
      onAddDoc: () {},
      onSelectPanel: (_) {},
      onToggleRail: a.toggleRail,
      viewer: const ColoredBox(key: stageKey, color: Colors.grey),
      onDragWindow: null,
    )));
    await tester.pump();

    final bands = find.byType(StageShadow);
    expect(bands, findsNWidgets(2));
    expect(tester.widget<StageShadow>(bands.at(0)).top, isTrue);
    expect(tester.widget<StageShadow>(bands.at(1)).top, isFalse);
    final stage = tester.getRect(find.byKey(stageKey));
    final under = tester.getRect(bands.at(0));
    final above = tester.getRect(bands.at(1));
    /* the band of the tabs hugs the top of the stage, the band of the
       status bar hugs its bottom */
    expect((under.top - stage.top).abs(), lessThan(0.5));
    expect((above.bottom - stage.bottom).abs(), lessThan(0.5));
    expect(under.height, kStageShadowHeight);
    /* the bands cover the page area alone: they start and stop on the
       very edges of the stage, never over the rail */
    expect(under.left, closeTo(stage.left, 0.5));
    expect(under.right, closeTo(stage.right, 0.5));
    expect(above.left, closeTo(stage.left, 0.5));
    expect(above.right, closeTo(stage.right, 0.5));
    /* a band never steals a click of the pages */
    expect(
        find.descendant(
            of: bands.at(0), matching: find.byType(IgnorePointer)),
        findsOneWidget);
    /* the bar of the title reads the tone of the strip of the tabs */
    final bar = tester.widget<Material>(find
        .descendant(
            of: find.byType(PdfTitleBar), matching: find.byType(Material))
        .first);
    expect(bar.color, editorPalette(false).strip);
  });
}
