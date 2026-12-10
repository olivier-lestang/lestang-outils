/* The backstage of the lot 256 ( the File menu ): the eight
   entries answer, the recent documents list and the details
   column read the picked file, the trailing button of the lot 346
   walks a stale recent out, the close walks the user back,
   and the blank PDF builder writes a file that never lies about
   itself ( the offsets of the xref compute while the objects
   append ). SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_v2/pdf_editor_v2.dart';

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
  Future<void> openToolbox() async => calls.add('openToolbox');

  @override
  Future<void> closeDocument() async => calls.add('close');

  @override
  void toggleSelectAll() {}

  @override
  void togglePageSelect(int page) {}
  @override
  void selectPageTile(int page) {}
  @override
  void movePage(int from, int to) {}

  @override
  Future<void> insertBlank() async {}

  @override
  Future<void> insertPdf() async {}

  @override
  void toggleSearch() {}

  @override
  void toggleOutline() {}

  @override
  void cycleViewMode() {}

  @override
  void toggleRail() {}

  @override
  void showHistory() {}

  @override
  void showDocInfo() {}

  @override
  void showDiagnostics() {}

  @override
  Future<void> exportOriginal() async {}

  @override
  Future<void> exportAnnotated() async {}

  @override
  Future<void> exportCompressed() async {}

  @override
  Future<void> exportPdfa() async {}

  @override
  Future<void> exportJpeg() async {}

  @override
  void undoMark() {}

  @override
  void redoMark() {}

  @override
  void setDpi(int dpi) {}

  @override
  void setQuality(int quality) {}

  @override
  String get authorName => 'Test';

  @override
  void setAuthor(String name) {}

  @override
  void runCommand(String command) {}

  @override
  void minimizeWindow() {}

  @override
  void maximizeOrRestoreWindow() {}

  @override
  void closeWindow() {}

  @override
  void setZoomPercent(double percent) {}

  @override
  void zoomDelta(double deltaPercent) {}

  @override
  void goToPage(int page) {}

  @override
  void stepPage(int delta) {}

  @override
  void setLayoutMode(int mode) {}

  @override
  void fitWidth() {}

  @override
  void fitHeight() {}

  @override
  void toggleTheme() {}

  @override
  void setInterfaceLang(String lang) {}
}

PdfEditorViewState _state() => const PdfEditorViewState(
      busy: false,
      hasDocument: false,
      documentPath: null,
      pageCount: 0,
      selectedCount: 0,
      marksCount: 0,
      recentPaths: ['/tmp/rapport-256.pdf'],
      canMakeDefault: false,
      searchOpen: false,
      outlineOpen: false,
      railOpen: false,
      viewMode: 0,
      formatVisible: false,
      dpi: 150,
      quality: 90,
      activeTool: 'select',
      docName: null,
      modified: false,
      zoomPercent: 100,
      currentPage: 0,
      fileSizeLabel: '',
      isProtected: false,
      interfaceLang: 'fr',
    );

void main() {
  testWidgets('the eight entries sit in the first column',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tr = Translator('fr');
    final a = _FakeActions();
    var closed = false;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: FileBackstage(
      translator: tr,
      dark: false,
      state: _state(),
      actions: a,
      onClose: () => closed = true,
    ))));
    expect(find.text(tr.t('pdf-bs-new')), findsOneWidget);
    expect(find.text(tr.t('pdf-bs-open')), findsOneWidget);
    expect(find.text(tr.t('pdf-bs-save')), findsOneWidget);
    expect(find.text(tr.t('pdf-bs-save-as')), findsOneWidget);
    expect(find.text(tr.t('pdf-bs-print')), findsOneWidget);
    expect(find.text(tr.t('pdf-bs-share')), findsOneWidget);
    expect(find.text(tr.t('pdf-bs-optimize')), findsOneWidget);
    expect(find.text(tr.t('pdf-bs-settings')), findsOneWidget);
    expect(find.text(tr.t('pdf-bs-general')), findsOneWidget);
    expect(find.text(tr.t('pdf-bs-info')), findsOneWidget);
    expect(find.text(tr.t('pdf-bs-license')), findsOneWidget);
    expect(find.text(tr.t('pdf-bs-account')), findsOneWidget);
    /* the back arrow walks the user back */
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump();
    expect(closed, isTrue);
  });

  testWidgets('the recent opens from the details column',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tr = Translator('fr');
    final a = _FakeActions();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: FileBackstage(
      translator: tr,
      dark: false,
      state: _state(),
      actions: a,
      onClose: () {},
    ))));
    /* the recent documents column lists the file */
    expect(find.text('rapport-256'), findsOneWidget);
    await tester.tap(find.text('rapport-256'));
    await tester.pump();
    /* the details column shows the folder, the open button fires */
    expect(find.text(tr.t('pdf-file-folder')), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, tr.t('open')));
    await tester.pump();
    expect(a.calls, contains('openPath:/tmp/rapport-256.pdf'));
  });

  testWidgets('the trailing button walks a stale recent out', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tr = Translator('fr');
    final a = _FakeActions();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: FileBackstage(
      translator: tr,
      dark: false,
      state: _state(),
      actions: a,
      onClose: () {},
    ))));
    /* the removal button of the row fires the forget, the picked
       recent empties with it */
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pump();
    expect(a.calls, contains('forgetRecent:/tmp/rapport-256.pdf'));
  });

  test('the blank PDF carries a truthful xref', () {
    final bytes = blankPdfBytes();
    final text = String.fromCharCodes(bytes);
    expect(text.startsWith('%PDF-1.4'), isTrue);
    expect(text.contains('/Type /Page'), isTrue);
    expect(text.contains('/MediaBox [0 0 595 842]'), isTrue);
    expect(text.trimRight().endsWith('%%EOF'), isTrue);
    /* startxref points at the xref table */
    final mark = text.lastIndexOf('startxref\n') + 'startxref\n'.length;
    final xrefAt = int.parse(text.substring(mark, text.indexOf('\n', mark)));
    expect(text.substring(xrefAt, xrefAt + 4), 'xref');
    /* the first entry of the table points at the first object */
    final entry = RegExp(r'\n(\d{10}) 00000 n').firstMatch(text)!;
    final objAt = int.parse(entry.group(1)!);
    expect(text.substring(objAt, objAt + 7), '1 0 obj');
  });
}
