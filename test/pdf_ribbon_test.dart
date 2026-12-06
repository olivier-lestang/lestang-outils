/* The ribbon of the lot 256: the tabs read translated, File
   opens the backstage, Format shows only when a zoomed page holds
   an active tool or a selected mark, the strip of every tab draws
   the buttons the old stage wore. SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_view/pdf_editor_view.dart';

class _FakeActions implements PdfEditorActions {
  final calls = <String>[];

  @override
  Future<void> open() async => calls.add('open');

  @override
  Future<void> openPath(String path) async => calls.add('openPath:$path');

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
  Future<void> openToolbox() async => calls.add('openToolbox');

  @override
  Future<void> closeDocument() async => calls.add('close');

  @override
  void toggleSelectAll() => calls.add('selectAll');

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
}

PdfEditorViewState _state({bool formatVisible = false}) =>
    PdfEditorViewState(
      busy: false,
      hasDocument: true,
      documentPath: '/tmp/rapport-256.pdf',
      pageCount: 3,
      selectedCount: 0,
      marksCount: 2,
      recentPaths: const ['/tmp/rapport-256.pdf'],
      canMakeDefault: false,
      searchOpen: false,
      outlineOpen: false,
      railOpen: false,
      viewMode: 0,
      formatVisible: formatVisible,
      dpi: 150,
      quality: 90,
    );

Widget _host(Widget child) =>
    MaterialApp(home: Scaffold(body: child));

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
    expect(find.text(tr.t('pdf-onglet-fichier')), findsOneWidget);
    expect(find.text(tr.t('accueil')), findsOneWidget);
    expect(find.text(tr.t('pdf-onglet-organiser')), findsOneWidget);
    /* Format sleeps while no tool is active */
    expect(find.text(tr.t('pdf-onglet-format')), findsNothing);
    await tester.tap(find.text(tr.t('pdf-onglet-fichier')));
    await tester.pump();
    expect(opened, isTrue);
  });

  testWidgets('Format shows when a mark is selected, the strip answers',
      (tester) async {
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
    expect(find.text(tr.t('pdf-onglet-format')), findsOneWidget);
    await tester.tap(find.text(tr.t('pdf-onglet-organiser')));
    await tester.pump();
    expect(picked, PdfRibbonTab.organize);
    /* the strip of Organize holds the select all button */
    await tester.pumpWidget(host(PdfRibbonTab.organize));
    await tester.pump();
    expect(find.text(tr.t('pdf-pages-tout')), findsOneWidget);
    await tester.tap(find.text(tr.t('pdf-pages-tout')));
    await tester.pump();
    expect(a.calls, contains('selectAll'));
  });

  testWidgets('the Home strip wears the open and the close', (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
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
    expect(find.text(tr.t('pdf-pages-fermer')), findsOneWidget);
    await tester.tap(find.text(tr.t('pdf-pages-fermer')));
    await tester.pump();
    expect(a.calls, contains('close'));
  });

  testWidgets('the Convert strip wears the exports and the DPI',
      (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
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
    expect(find.text(tr.t('pdf-pdfa')), findsOneWidget);
    expect(find.text(tr.t('pdf-pages-compression')), findsOneWidget);
    await tester.tap(find.text(tr.t('pdf-pdfa')));
    await tester.pump();
    expect(a.calls, contains('pdfa'));
  });
}
