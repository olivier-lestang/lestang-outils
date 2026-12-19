/* Lot 283: the ribbon of the mockup converted to Flutter: the tabs
   read translated, File opens the backstage, Format shows only
   while the state says so, the strip wires the commands the
   editor owns and routes the others to runCommand.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/core/l10n.dart';

import 'package:lestang_outils/pdf_editor/pdf_editor.dart';

class _FakeActions implements PdfEditorActions {
  final calls = <String>[];

  @override
  Future<void> open() async => calls.add('open');

  @override
  Future<void> openPath(String path) async => calls.add('openPath:$path');

  @override
  void forgetRecent(String path) => calls.add('forgetRecent:$path');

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
  Future<void> openTools() async => calls.add('openTools');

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
  void setDpi(int dpi) => calls.add('dpi:$dpi');

  @override
  void setQuality(int quality) => calls.add('quality:$quality');

  @override
  String get authorName => 'Test';

  @override
  void setAuthor(String name) => calls.add('author:$name');

  @override
  void runCommand(String command) => calls.add('runCommand:$command');

  @override
  void minimizeWindow() => calls.add('minimize');

  @override
  void maximizeOrRestoreWindow() => calls.add('maximize');

  @override
  void closeWindow() => calls.add('closeWindow');

  @override
  void setZoomPercent(double percent) => calls.add('zoom:$percent');

  @override
  void zoomDelta(double deltaPercent) => calls.add('zoomDelta:$deltaPercent');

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

PdfEditorViewState _state({
  bool formatVisible = false,
  String formatSelKind = 'none',
  int marksCount = 2,
  bool canUndo = true,
  bool canRedo = true,
}) =>
    PdfEditorViewState(
      busy: false,
      hasDocument: true,
      documentPath: '/tmp/rapport-283.pdf',
      pageCount: 3,
      selectedCount: 0,
      marksCount: marksCount,
      canUndo: canUndo,
      canRedo: canRedo,
      recentPaths: const ['/tmp/rapport-283.pdf'],
      canMakeDefault: false,
      searchOpen: false,
      outlineOpen: false,
      railOpen: false,
      viewMode: 0,
      formatVisible: formatVisible,
      formatSelKind: formatSelKind,
      dpi: 150,
      quality: 90,
      activeTool: 'select',
      docName: 'rapport-283.pdf',
      modified: false,
      zoomPercent: 100,
      currentPage: 1,
      fileSizeLabel: '1.0 Mo',
      isProtected: false,
      interfaceLang: 'fr',
    );

Widget _host(Widget child) =>
    MaterialApp(home: Scaffold(body: child));

Future<void> _wide(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1600, 600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('the tabs read translated, File opens the backstage',
      (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    var opened = false;

    await tester.pumpWidget(_host(PdfRibbon(
      translator: tr,
      dark: false,
      state: _state(),
      actions: a,
      tab: PdfRibbonTab.home,
      onSelectTab: (_) {},
      onOpenFile: () => opened = true,
      fileOpen: false,
    )));

    expect(find.text(tr.t('pdf-tab-file')), findsOneWidget);
    expect(find.text(tr.t('home')), findsOneWidget);
    expect(find.text(tr.t('pdf-tab-insert')), findsOneWidget);
    expect(find.text(tr.t('pdf-tab-comment')), findsOneWidget);
    expect(find.text(tr.t('pdf-tab-view')), findsOneWidget);
    expect(find.text(tr.t('pdf-tab-organize')), findsOneWidget);
    expect(find.text(tr.t('pdf-tab-convert')), findsOneWidget);
    /* Format sleeps while the state hides it */
    expect(find.text(tr.t('pdf-tab-format')), findsNothing);

    await tester.tap(find.text(tr.t('pdf-tab-file')));
    await tester.pump();

    expect(opened, isTrue);
  });

  testWidgets('Format shows when the state says so, a tab tap is reported',
      (tester) async {
    /* lot 423: the row reads Affichage and Protéger now, nine tabs at
       the test font overflow the 800 px of the default window and the
       tap of Organiser fell out of the viewport: the walk widens it */
    await _wide(tester);
    final tr = Translator('fr');
    final a = _FakeActions();
    var picked = PdfRibbonTab.home;
    /* the screen owns the tab: the callback records it, the host
       rebuilds the ribbon with the picked tab like setState does */
    Widget host(PdfRibbonTab tab) => _host(PdfRibbon(
          translator: tr,
          dark: false,
          state: _state(formatVisible: true),
          actions: a,
          tab: tab,
          onSelectTab: (v) => picked = v,
          onOpenFile: () {},
          fileOpen: false,
        ));

    await tester.pumpWidget(host(PdfRibbonTab.home));
    expect(find.text(tr.t('pdf-tab-format')), findsOneWidget);

    await tester.tap(find.text(tr.t('pdf-tab-organize')));
    await tester.pump();

    expect(picked, PdfRibbonTab.organize);
  });

  testWidgets('the Format categories follow the kind of the selection',
      (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    await _wide(tester);
    await tester.pumpWidget(_host(PdfRibbon(
      translator: tr,
      dark: false,
      state: _state(formatVisible: true, formatSelKind: 'text'),
      actions: a,
      tab: PdfRibbonTab.format,
      onSelectTab: (v) {},
      onOpenFile: () {},
      fileOpen: false,
    )));
    /* lot 347: a text answers Police, Paragraphe, Alignement, the
       Par défaut category walks FIRST in LTR, the search pair of
       the plain strip walks away */
    expect(find.text(tr.t('pdf-group-defaults')), findsOneWidget);
    expect(find.text(tr.t('pdf-group-font')), findsOneWidget);
    expect(find.text(tr.t('pdf-group-paragraph')), findsOneWidget);
    expect(find.text(tr.t('pdf-group-align')), findsOneWidget);
    expect(find.text(tr.t('pdf-group-search')), findsNothing);
    await tester.pumpWidget(_host(PdfRibbon(
      translator: tr,
      dark: false,
      state: _state(formatVisible: true, formatSelKind: 'object'),
      actions: a,
      tab: PdfRibbonTab.format,
      onSelectTab: (v) {},
      onOpenFile: () {},
      fileOpen: false,
    )));
    /* a shape answers Objet, the text categories walk away */
    expect(find.text(tr.t('pdf-group-object')), findsOneWidget);
    expect(find.text(tr.t('pdf-group-font')), findsNothing);
    expect(find.text(tr.t('pdf-group-paragraph')), findsNothing);
    expect(find.text(tr.t('pdf-group-align')), findsNothing);
  });

  testWidgets('the Home strip rides the single runCommand door',
      (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    await _wide(tester);

    await tester.pumpWidget(_host(PdfRibbon(
      translator: tr,
      dark: false,
      state: _state(),
      actions: a,
      tab: PdfRibbonTab.home,
      onSelectTab: (_) {},
      onOpenFile: () {},
      fileOpen: false,
    )));

    /* lot 334: the clipboard rides the door, the command table of the
       screen answers it. Lot 424: the undo pair left this tab, the
       title bar alone carries the history now */
    await tester.tap(find.text(tr.t('pdf-ribbon-cut')));
    await tester.pump();
    expect(a.calls, contains('runCommand:b_cut'));

    /* rotate left travels the same single door */
    await tester.tap(find.text(tr.t('pdf-ribbon-rotate-left')));
    await tester.pump();
    expect(a.calls, contains('runCommand:b_rotateL'));
  });

  testWidgets('a button sleeps while its command needs marks',
      (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    await _wide(tester);

    await tester.pumpWidget(_host(PdfRibbon(
      translator: tr,
      dark: false,
      state: _state(marksCount: 0, formatVisible: false),
      actions: a,
      tab: PdfRibbonTab.home,
      onSelectTab: (_) {},
      onOpenFile: () {},
      fileOpen: false,
    )));

    /* lot 424: the history pair left the tab for the title bar, the
       comments of the selection sleep while the format zone stays
       shut, the tap answers nothing */
    await tester.tap(find.text(tr.t('pdf-ribbon-select-comments')));
    await tester.pump();
    expect(a.calls, isNot(contains('runCommand:b_selectComments')));

    /* the same button answers once the zone shows */
    await tester.pumpWidget(_host(PdfRibbon(
      translator: tr,
      dark: false,
      state: _state(formatVisible: true),
      actions: a,
      tab: PdfRibbonTab.home,
      onSelectTab: (_) {},
      onOpenFile: () {},
      fileOpen: false,
    )));
    await tester.pump();

    await tester.tap(find.text(tr.t('pdf-ribbon-select-comments')));
    await tester.pump();
    expect(a.calls, contains('runCommand:b_selectComments'));
  });

  testWidgets('the Convert strip wears the exports', (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    await _wide(tester);

    await tester.pumpWidget(_host(PdfRibbon(
      translator: tr,
      dark: false,
      state: _state(),
      actions: a,
      tab: PdfRibbonTab.convert,
      onSelectTab: (_) {},
      onOpenFile: () {},
      fileOpen: false,
    )));

    expect(find.text(tr.t('pdf-ribbon-convert-jpeg')), findsOneWidget);
    expect(find.text(tr.t('pdf-ribbon-reduce-size')), findsOneWidget);
    expect(find.text(tr.t('pdf-ribbon-realign')), findsOneWidget);
    /* lot 349: the languages of the recognition join the strip */
    expect(find.text(tr.t('pdf-ribbon-ocr-languages')), findsOneWidget);

    await tester.tap(find.text(tr.t('pdf-ribbon-convert-jpeg')));
    await tester.pump();
    expect(a.calls, contains('runCommand:b_toJpg'));

    await tester.tap(find.text(tr.t('pdf-ribbon-reduce-size')));
    await tester.pump();
    expect(a.calls, contains('runCommand:b_compress'));

    await tester.tap(find.text(tr.t('pdf-ribbon-realign')));
    await tester.pump();
    expect(a.calls, contains('runCommand:b_realign'));

    /* lot 349: the tap of the languages walks its own door */
    await tester.tap(find.text(tr.t('pdf-ribbon-ocr-languages')));
    await tester.pump();
    expect(a.calls, contains('runCommand:b_ocrLangs'));
  });
}
