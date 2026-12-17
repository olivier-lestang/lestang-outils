/* Lot 425: the title bar loses the words of the app, the groups of
   its row wear a separator ( after the logo, between the print and
   the history, before the name of the document ), the search box
   sits on the middle of the bar and its words on the middle of the
   box, and the chevron of the history opens the steps of its stack.
   The tabs of the ribbon wear their words in 600, the red seat of
   the charte with white words when they are active and the black
   ink when they are not.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_model.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_tab_strip.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/search_field.dart'
    show EditorSearchField;
import 'package:lestang_outils/pdf_editor/ui/titlebar/bar_separator.dart';
import 'package:lestang_outils/pdf_editor/ui/titlebar/pdf_titlebar.dart';
import 'package:lestang_outils/pdf_editor/ui/titlebar/qat_buttons.dart';
import 'package:lestang_outils/pdf_editor/ui/titlebar/title_search_box.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

class _FakeActions implements PdfEditorActions {
  final calls = <String>[];

  @override
  void undoMark() => calls.add('undo');

  @override
  void redoMark() => calls.add('redo');

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

PdfEditorViewState _state({
  String name = 'rapport-425.pdf',
  bool modified = false,
  bool canUndo = true,
  bool canRedo = true,
  int undoDepth = 3,
  int redoDepth = 2,
}) =>
    PdfEditorViewState(
      busy: false,
      hasDocument: true,
      documentPath: '/tmp/$name',
      pageCount: 3,
      selectedCount: 0,
      marksCount: 2,
      canUndo: canUndo,
      canRedo: canRedo,
      undoDepth: undoDepth,
      redoDepth: redoDepth,
      recentPaths: ['/tmp/$name'],
      canMakeDefault: false,
      searchOpen: false,
      outlineOpen: false,
      railOpen: false,
      viewMode: 0,
      formatVisible: false,
      dpi: 150,
      quality: 90,
      activeTool: 'select',
      docName: name,
      modified: modified,
      zoomPercent: 100,
      currentPage: 1,
      fileSizeLabel: '1.0 Mo',
      isProtected: false,
      interfaceLang: 'fr',
    );

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

Future<void> _wide(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1600, 600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('the bar wears its three separators and no app name',
      (tester) async {
    final tr = Translator('fr');
    await _wide(tester);
    await tester.pumpWidget(_host(PdfTitleBar(
      translator: tr,
      dark: false,
      state: _state(),
      actions: _FakeActions(),
      undoDepth: 3,
      redoDepth: 2,
      onUndoSteps: (_) {},
      onRedoSteps: (_) {},
    )));

    /* lot 425: the words of the app left the bar */
    expect(find.text(tr.t('pdf-tb-app')), findsNothing);

    /* the logo, the history, the name */
    final separators = find.byType(TitleBarSeparator);
    expect(separators, findsNWidgets(3));

    double x(IconData icon) => tester.getCenter(find.byIcon(icon)).dx;
    final sep1 = tester.getCenter(separators.at(0)).dx;
    final sep2 = tester.getCenter(separators.at(1)).dx;
    final sep3 = tester.getCenter(separators.at(2)).dx;
    /* the first one follows the logo, before the open button */
    expect(sep1, lessThan(x(Icons.folder_open_outlined)));
    /* the second one splits the print from the history */
    expect(sep2, greaterThan(x(Icons.print_outlined)));
    expect(sep2, lessThan(x(Icons.undo)));
    /* the third one splits the history from the name */
    expect(sep3, greaterThan(x(Icons.redo)));
    expect(sep3, lessThan(tester.getTopLeft(find.text('rapport-425.pdf')).dx));
  });

  testWidgets('the search box sits on the middle of the bar', (tester) async {
    final tr = Translator('fr');
    await _wide(tester);
    await tester.pumpWidget(_host(PdfTitleBar(
      translator: tr,
      dark: false,
      state: _state(),
      actions: _FakeActions(),
    )));

    final bar = tester.getRect(find.byType(PdfTitleBar));
    final box = tester.getRect(find.byType(TitleSearchBox));
    expect((box.center.dy - bar.center.dy).abs(), lessThan(0.5));

    /* lot 425: the words of the field on the middle of the box. Lot 441:
       the invite rides INSIDE the field ( InputDecoration.hintText ),
       the decorator sits it on the very baseline of the words: the
       invite renders under the box, the line of the words keeps the
       middle of the frame */
    final search = tester.widget<EditorSearchField>(find.descendant(
        of: find.byType(TitleSearchBox),
        matching: find.byType(EditorSearchField)));
    expect(search.hint, tr.t('pdf-tb-search'));
    expect(
        tester
            .widget<TextField>(find.descendant(
                of: find.byType(TitleSearchBox),
                matching: find.byType(TextField)))
            .decoration
            ?.hintText,
        isNotNull);
    final words = tester.getRect(find.descendant(
        of: find.byType(TitleSearchBox), matching: find.byType(EditableText)));
    expect((words.center.dy - box.center.dy).abs(), lessThan(1.5));
  });

  testWidgets('the chevron of the undo opens the steps of the stack',
      (tester) async {
    final tr = Translator('fr');
    var picked = 0;
    await _wide(tester);
    await tester.pumpWidget(_host(QatButtons(
      translator: tr,
      palette: editorPalette(false),
      actions: _FakeActions(),
      canUndo: true,
      canRedo: false,
      undoDepth: 3,
      redoDepth: 0,
      onUndoSteps: (n) => picked = n,
    )));

    /* the undo keeps its button, the redo keeps none of its own */
    final chevrons = find.byIcon(Icons.arrow_drop_down);
    expect(chevrons, findsNWidgets(2));

    await tester.tap(chevrons.first);
    await tester.pumpAndSettle();

    /* three steps, the last one reads 3 */
    expect(find.text('${tr.t('pdf-undo')} 1'), findsOneWidget);
    expect(find.text('${tr.t('pdf-undo')} 3'), findsOneWidget);

    await tester.tap(find.text('${tr.t('pdf-undo')} 3'));
    await tester.pumpAndSettle();
    expect(picked, 3);
    /* the list is gone */
    expect(find.text('${tr.t('pdf-undo')} 3'), findsNothing);
  });

  testWidgets('a sleeping history keeps its chevrons asleep',
      (tester) async {
    final tr = Translator('fr');
    await _wide(tester);
    await tester.pumpWidget(_host(QatButtons(
      translator: tr,
      palette: editorPalette(false),
      actions: _FakeActions(),
      canUndo: false,
      canRedo: false,
      undoDepth: 0,
      redoDepth: 0,
      onUndoSteps: (_) {},
      onRedoSteps: (_) {},
    )));

    await tester.tap(find.byIcon(Icons.arrow_drop_down).first);
    await tester.pumpAndSettle();
    /* no step, no list */
    expect(find.textContaining(tr.t('pdf-undo')), findsNothing);
  });

  testWidgets('the active tab of the ribbon wears the red seat',
      (tester) async {
    final tr = Translator('fr');
    await _wide(tester);
    await tester.pumpWidget(_host(RibbonTabStrip(
      translator: tr,
      palette: editorPalette(false),
      tab: PdfRibbonTab.home,
      formatVisible: false,
      fileOpen: false,
      onSelectTab: (_) {},
      onOpenFile: () {},
    )));

    final palette = editorPalette(false);

    Container seat(String label) => tester.widget<Container>(find
        .ancestor(of: find.text(label), matching: find.byType(Container))
        .first);

    final active = seat(tr.t('home')).decoration as BoxDecoration;
    expect(active.color, kRedPrimary);
    final words = tester.widget<Text>(find.text(tr.t('home')));
    expect(words.style?.color, kGray0);
    expect(words.style?.fontWeight, FontWeight.w600);

    final idle = seat(tr.t('pdf-tab-organize')).decoration as BoxDecoration;
    expect(idle.color, isNull);
    final idleWords = tester.widget<Text>(find.text(tr.t('pdf-tab-organize')));
    expect(idleWords.style?.color, palette.ink);
    expect(idleWords.style?.fontWeight, FontWeight.w600);
  });

  test('the ink of the charte reads black in light and near-white in dark',
      () {
    /* lot 425: the black of the charte would vanish on the dark
       chrome, the palette answers the ink of its own brightness */
    expect(editorPalette(false).ink, kBlack900);
    expect(editorPalette(true).ink, isNot(kBlack900));
    expect(kRedPrimary, const Color(0xFFD21339));
    expect(kGray0, const Color(0xFFFFFFFF));
  });
}
