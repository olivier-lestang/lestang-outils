/* Lot 284: the chrome of the editor window ( the title bar and the
   status bar of the mockup ): the app name, the quick access row,
   the document name with its badge, the theme toggle, and on the
   status bar the page navigation, the layout switch, the zoom
   control and the fit buttons. Lot 366: the quick language
   segment walked out of the bar.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/core/l10n.dart';

import 'package:lestang_outils/pdf_editor/pdf_editor.dart';
import 'package:lestang_outils/shared/mock_spinner.dart';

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
  bool modified = false,
  bool canUndo = true,
  bool canRedo = true,
  bool busy = false,
}) => PdfEditorViewState(
      busy: busy,
      hasDocument: true,
      documentPath: '/tmp/rapport-284.pdf',
      pageCount: 3,
      selectedCount: 0,
      marksCount: 2,
      canUndo: canUndo,
      canRedo: canRedo,
      recentPaths: const ['/tmp/rapport-284.pdf'],
      canMakeDefault: false,
      searchOpen: false,
      outlineOpen: false,
      railOpen: false,
      viewMode: 0,
      formatVisible: false,
      dpi: 150,
      quality: 90,
      activeTool: 'select',
      docName: 'rapport-284.pdf',
      modified: modified,
      zoomPercent: 100,
      currentPage: 1,
      fileSizeLabel: '1.0 Mo',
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

void main() {
  testWidgets('the title bar wears the logo, the doc name and the QAT',
      (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    await _wide(tester);

    await tester.pumpWidget(_host(PdfTitleBar(
      translator: tr,
      dark: false,
      state: _state(modified: true),
      actions: a,
    )));

    /* lot 425: the words of the app left the bar, the logo alone
       speaks it ( the window title and the help carry the name ) */
    expect(find.text(tr.t('pdf-tb-app')), findsNothing);
    expect(find.text('rapport-284.pdf'), findsOneWidget);
    /* the modified badge shows while the document holds changes */
    expect(find.text(tr.t('pdf-tb-modified')), findsOneWidget);

    /* the quick access row answers */
    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(a.calls, contains('undo'));

    await tester.tap(find.byIcon(Icons.print_outlined));
    await tester.pump();
    expect(a.calls, contains('print'));

    /* lot 366: the quick language segment walked out of the bar,
       the whole picker stays in the backstage */
    expect(find.text('FR'), findsNothing);
    expect(find.text('EN'), findsNothing);
    expect(find.text('中文'), findsNothing);

    /* the theme toggle cycles */
    await tester.tap(find.byIcon(Icons.dark_mode_outlined));
    await tester.pump();
    expect(a.calls, contains('theme'));
  });

  /* lot 366: the seat of the interactive clusters: a drag that
     starts on a button of the bar never moves the window, the
     drag of the bar answers the empty surface alone */
  testWidgets('a drag from a button never moves the window',
      (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    var drags = 0;
    await _wide(tester);

    await tester.pumpWidget(_host(PdfTitleBar(
      translator: tr,
      dark: false,
      state: _state(),
      actions: a,
      onDragWindow: () => drags++,
    )));

    /* the drag from the empty surface of the bar moves the window */
    await tester.drag(find.byType(PdfTitleBar), const Offset(40, 0));
    await tester.pump();
    expect(drags, 1);

    /* the drag from the theme toggle never moves the window */
    await tester
        .drag(find.byIcon(Icons.dark_mode_outlined), const Offset(40, 0));
    await tester.pump();
    expect(drags, 1);

    /* the drag from the close control never moves the window */
    await tester.drag(find.byIcon(Icons.close), const Offset(40, 0));
    await tester.pump();
    expect(drags, 1);

    /* the tap of the close control keeps its road ( the double
       click of the bar is read by hand in the tap of the bar,
       no double tap recognizer holds the arena over the button ) */
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(a.calls, contains('closeWindow'));
  });

  /* lot 366: a double click on the empty surface of the bar
     maximizes or restores the window, a single tap does not */
  testWidgets('a double click on the empty bar maximizes the window',
      (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    var drags = 0;
    await _wide(tester);

    await tester.pumpWidget(_host(PdfTitleBar(
      translator: tr,
      dark: false,
      state: _state(),
      actions: a,
      onDragWindow: () => drags++,
    )));

    /* a single tap on the empty surface does nothing */
    await tester.tap(find.byType(PdfTitleBar));
    await tester.pump();
    expect(a.calls, isNot(contains('maximize')));

    /* two quick taps on the empty surface maximize the window */
    await tester.tap(find.byType(PdfTitleBar));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.byType(PdfTitleBar));
    await tester.pump();
    expect(a.calls, contains('maximize'));
    expect(drags, 0);
  });

  testWidgets('the status bar walks the pages, the layout and the zoom',
      (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    await _wide(tester);

    await tester.pumpWidget(_host(PdfStatusBar(
      translator: tr,
      dark: false,
      state: _state(),
      actions: a,
    )));

    expect(find.text(tr.t('pdf-sb-page')), findsOneWidget);
    expect(find.text('${tr.t('sur')} 3'), findsOneWidget);
    expect(find.text('1.0 Mo'), findsOneWidget);

    /* page navigation */
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pump();
    expect(a.calls, contains('step:1'));

    /* layout switch */
    await tester.tap(find.byIcon(Icons.reorder));
    await tester.pump();
    expect(a.calls, contains('layout:2'));

    /* zoom plus */
    await tester.tap(find.byIcon(Icons.zoom_in));
    await tester.pump();
    expect(a.calls, contains('zoomDelta:25.0'));

    /* fit width */
    await tester.tap(find.byIcon(Icons.swap_horiz));
    await tester.pump();
    expect(a.calls, contains('fitWidth'));
  });

  testWidgets('the busy status bar leaves progress to the modal gate',
      (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    await _wide(tester);
    await tester.pumpWidget(_host(PdfStatusBar(
      translator: tr,
      dark: true,
      state: _state(busy: true),
      actions: a,
    )));

    expect(find.byType(MockSpinner), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text(tr.t('pdf-status-busy')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
