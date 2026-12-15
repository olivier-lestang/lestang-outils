/* Lot 327: the shared numeric field of the status bar ( the
   gabarit of number_field.dart ): Escape leaves with the value
   of the state and never asks the screen, Enter and the blur
   apply the typed number, the number clamps to the range of the
   caller. The zoom field opens its preset panel above the bar
   the way the mockup draws it, a pick walks setZoomPercent, and
   the rail resizes behind its handle. Lot 366: the resize waits
   for the release before the panel re-flows. */
// SPDX-License-Identifier: MIT.

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/side_rail.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/thumbnails_panel.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/number_field.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/zoom_control.dart';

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

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

StatusNumberField _field(ValueChanged<int> onApply) =>
    StatusNumberField(
      palette: editorPalette(false),
      width: 34,
      value: '5',
      min: 1,
      max: 9,
      onApply: onApply,
    );

void main() {
  testWidgets('Escape cancels the typed number of the field',
      (tester) async {
    final applied = <int>[];
    await tester.pumpWidget(_host(Center(child: _field(applied.add))));
    await tester.pump();

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '9');
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();

    /* the words read the value of the state again, the typed
       number never reached the screen */
    expect(find.text('5'), findsOneWidget);
    expect(find.text('9'), findsNothing);
    expect(applied, isEmpty);
  });

  testWidgets('Enter applies the typed number of the field',
      (tester) async {
    final applied = <int>[];
    await tester.pumpWidget(_host(Center(child: _field(applied.add))));
    await tester.pump();

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '9');
    await tester.pump();
    /* the SDK doc of onSubmitted: sendKeyEvent never walks the
       submit in a test, the engine translates the Enter key into
       a done action, the test IME plays the engine */
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(applied, [9]);
    /* Enter unfocuses, the field wears the applied number */
    expect(find.text('9'), findsOneWidget);
  });

  testWidgets('the blur applies and clamps the typed number',
      (tester) async {
    final applied = <int>[];
    await tester.pumpWidget(_host(Center(child: _field(applied.add))));
    await tester.pump();

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '99');
    await tester.pump();
    /* a tap outside the field walks the focus out: the blur
       applies, the number clamps to the range of the caller */
    /* the SDK doc of the tap outside: a touch never walks the
       focus out on a mobile platform, the test host reads
       android, the mouse plays the desktop */
    await tester.tapAt(const Offset(10, 10),
        kind: PointerDeviceKind.mouse);
    await tester.pump();

    expect(applied, [9]);
    expect(find.text('9'), findsOneWidget);
  });

  testWidgets('the zoom field opens its preset panel and the pick walks',
      (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_host(Align(
      alignment: Alignment.bottomRight,
      child: ZoomControl(
        translator: tr,
        palette: editorPalette(false),
        actions: a,
        zoomPercent: 100,
      ),
    )));
    await tester.pump();

    /* the focus opens the panel above the field: the presets of
       the zoom and the two fits of the mockup read in it */
    await tester.tap(find.text('100 %'));
    await tester.pump();
    expect(find.text('150 %'), findsOneWidget);
    expect(find.text(tr.t('pdf-sb-fit-width')), findsOneWidget);
    /* the pick of a preset walks setZoomPercent */
    await tester.tap(find.text('150 %'));
    await tester.pump();
    expect(a.calls, contains('zoom'));
    /* the blur closes the panel */
    expect(find.text(tr.t('pdf-sb-fit-width')), findsNothing);
  });

  testWidgets('the zoom field cancels its typed number on Escape',
      (tester) async {
    final tr = Translator('fr');
    final a = _FakeActions();
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_host(Align(
      alignment: Alignment.bottomRight,
      child: ZoomControl(
        translator: tr,
        palette: editorPalette(false),
        actions: a,
        zoomPercent: 100,
      ),
    )));
    await tester.pump();

    await tester.tap(find.text('100 %'));
    await tester.pump();
    /* the node the zoom lends the gabarit answers the Escape the
       way the node of the gabarit does */
    await tester.enterText(find.byType(TextField), '99');
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();

    expect(find.text('100 %'), findsOneWidget);
    expect(find.text('99'), findsNothing);
    expect(a.calls.where((c) => c.startsWith('zoom')), isEmpty);
    /* the cancel closes the panel too: the road out never
       applied anything */
    expect(find.text(tr.t('pdf-sb-fit-width')), findsNothing);
  });

  testWidgets('the rail resizes behind its handle', (tester) async {
    final tr = Translator('fr');
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_host(ResizableSideRail(
      translator: tr,
      dark: false,
      panel: RailPanel.thumbnails,
      onPanel: (_) {},
      onHide: () {},
      child: const SizedBox(),
    )));
    await tester.pump();

    /* lot 419: the rail opens at the stride of its panel, the
       thumbnails read 220 */
    expect(tester.getSize(find.byType(SideRail)).width,
        kRailPanelWidth(RailPanel.thumbnails));
    final handle = find.byKey(const ValueKey('rail-resize'));
    final gesture = await tester.startGesture(tester.getCenter(handle),
        kind: PointerDeviceKind.mouse);
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    await gesture.up();
    /* the double tap recognizer of the handle wakes a 40 ms
       countdown at every press and never cancels it: the clock
       walks past it so the test ends with a quiet pocket */
    await tester.pump(const Duration(milliseconds: 100));
    /* the walk counts from the press ( dragStartBehavior.down ):
       the 40 px land whole on the width */
    final w = tester.getSize(find.byType(SideRail)).width;
    expect(w, allOf(greaterThan(255), lessThan(265)));
  });

  /* lot 366: the drag of the handle follows the pointer, the
     panel keeps the width the drag started from, the re-flow
     walks once at the release */
  testWidgets('the rail waits for the release to re-flow the panel',
      (tester) async {
    final tr = Translator('fr');
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_host(ResizableSideRail(
      translator: tr,
      dark: false,
      panel: RailPanel.thumbnails,
      onPanel: (_) {},
      onHide: () {},
      child: ThumbnailsPanel(
        dark: false,
        pageCount: 2,
        currentPage: 1,
        onPage: (_) {},
      ),
    )));
    await tester.pump();

    final w0 = tester.getSize(find.byType(ThumbnailsPanel)).width;
    final handle = find.byKey(const ValueKey('rail-resize'));
    final gesture = await tester.startGesture(tester.getCenter(handle),
        kind: PointerDeviceKind.mouse);
    await gesture.moveBy(const Offset(120, 0));
    await tester.pump();
    /* the frame follows the pointer, the body keeps its width */
    expect(tester.getSize(find.byType(SideRail)).width,
        allOf(greaterThan(w0 + 115), lessThan(w0 + 125)));
    expect(tester.getSize(find.byType(ThumbnailsPanel)).width, w0);
    await gesture.up();
    await tester.pump();
    /* the release walks the re-flow of the panel */
    expect(tester.getSize(find.byType(ThumbnailsPanel)).width,
        allOf(greaterThan(w0 + 115), lessThan(w0 + 125)));
    await tester.pump(const Duration(milliseconds: 100));
  });
}
