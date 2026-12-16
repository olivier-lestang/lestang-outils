/* Lot 426: the eight asks of Olivier, one test per walk.
   The page the stage really shows ( the greatest ratio of itself on
   screen, the scroll telling the window which page it reads ), the
   frame of the thumbnails that clips its bitmap instead of letting
   the square corners bite the round ink, the history that NAMES its
   steps ( the chevron of the title bar lists "Mettre en gras" and
   no longer "Annuler 3" ), the strip of the file tabs at 28 px, the
   wash of the charte behind the pages and their shadow, the marker
   of the shortened names ( three points, never a lone dot ), the
   fields of the status bar of the charte and the search box of the
   title bar back on its 24 px.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/mark_runs.dart'
    show PdfRunStyleDelta;
import 'package:lestang_outils/pdf_editor/model/marks_store.dart'
    show MarksStore, kOpBold, kOpTextBox, kOpText;
import 'package:lestang_outils/pdf_editor/model/page_undo_stack.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart'
    show PdfMarkModel, PdfMarkType;
import 'package:lestang_outils/pdf_editor/ui/doctabs/doc_tabs.dart'
    show kDocTabHeight, kDocTabsHeight;
import 'package:lestang_outils/pdf_editor/ui/statusbar/number_field.dart'
    show StatusNumberField;
import 'package:lestang_outils/pdf_editor/ui/titlebar/qat_buttons.dart';
import 'package:lestang_outils/pdf_editor/ui/titlebar/title_search_box.dart'
    show kTitleSearchHeight;
import 'package:lestang_outils/pdf_editor/ui/viewer/pdf_viewer.dart'
    show PdfViewer, kPageShadow;
import 'package:lestang_outils/shared/palette_editor.dart';
import 'package:lestang_outils/shared/rounded_frame.dart';
import 'package:lestang_outils/shared/visible_page.dart';

class _FakeActions implements PdfEditorActions {
  final calls = <String>[];

  @override
  void undoMark() => calls.add('undo');

  @override
  void redoMark() => calls.add('redo');

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

PageSnapshot _snap(String path, {int current = 1, bool temp = false}) =>
    PageSnapshot(
      path: path,
      marks: const [PdfMarkModel(type: PdfMarkType.rect, page: 1)],
      selection: const [false],
      currentPage: current,
      savedMarks: 0,
      modified: false,
      temp: temp,
    );

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

Future<void> _wide(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1600, 600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  /* ------------------------------------------------- the page shown */

  test('the ratio of a page is the part of ITSELF the window shows', () {
    const page = Rect.fromLTWH(0, 0, 100, 100);
    /* whole */
    expect(shownRatio(page, const Rect.fromLTWH(0, 0, 400, 400)), 1);
    /* half, the window covering the left half of the page */
    expect(shownRatio(page, const Rect.fromLTWH(0, 0, 50, 100)), 0.5);
    /* a page the window never meets answers nothing */
    expect(shownRatio(page, const Rect.fromLTWH(200, 200, 50, 50)), 0);
    /* a window taller than the page still counts the page whole */
    expect(shownRatio(page, const Rect.fromLTWH(-50, -50, 400, 400)), 1);
    /* a page without a surface answers nothing */
    expect(shownRatio(const Rect.fromLTWH(0, 0, 0, 100), page), 0);
  });

  test('the page with the greatest ratio shown wins, the ties go left', () {
    /* two pages of a spread, the eye reads the left one first */
    const left = Rect.fromLTWH(0, 0, 100, 100);
    const right = Rect.fromLTWH(120, 0, 100, 100);
    /* the window holds the whole left page and half of the right */
    expect(
        mostVisiblePage(const [left, right], const Rect.fromLTWH(0, 0, 170, 100)),
        0);
    /* the window walks onto the right page alone */
    expect(
        mostVisiblePage(const [left, right], const Rect.fromLTWH(130, 0, 200, 100)),
        1);
    /* half of each: the FIRST page of the row answers the tie */
    expect(
        mostVisiblePage(const [left, right], const Rect.fromLTWH(70, 0, 80, 100)),
        0);
    /* the window meets none of them */
    expect(mostVisiblePage(const [left, right], const Rect.fromLTWH(0, 400, 50, 50)),
        -1);
    /* no page at all */
    expect(mostVisiblePage(const [], const Rect.fromLTWH(0, 0, 100, 100)), -1);
  });

  testWidgets('the scroll of the stage tells the page it shows',
      (tester) async {
    final seen = <int>[];
    await tester.pumpWidget(_host(Center(
      child: SizedBox(
        width: 500,
        height: 600,
        child: PdfViewer(
          translator: Translator('fr'),
          dark: false,
          /* the continuous list, the layout of the phone and of the
             scroll Olivier walked */
          layout: 2,
          zoomPercent: 100,
          pageCount: 3,
          currentPage: 1,
          onPage: (_) {},
          pageOf: (_) => const SizedBox.expand(),
          onOpen: () {},
          onVisiblePage: seen.add,
          pageSizeOf: (_) => const [595, 842],
        ),
      ),
    )));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    /* the second page of the list, 1010 px under the first one */
    await tester.drag(find.byType(ListView), const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(seen, isNotEmpty, reason: 'the scroll never reported its page');
    expect(seen.last, 2);
  });

  /* --------------------------------------------- the named history */

  test('the history keeps one wording per step, newest last', () {
    final h = DocHistory();
    h.base(_snap('a.pdf'));
    expect(h.undoLabels, isEmpty);
    expect(h.topUndoLabel, '');
    h.push(_snap('a.pdf', current: 2), label: kOpBold);
    h.push(_snap('a.pdf', current: 3), label: kOpText);
    expect(h.undoLabels, [kOpBold, kOpText]);
    expect(h.topUndoLabel, kOpText);

    /* the undo trades the name with the state: the redo branch
       answers the very same word */
    h.undo(_snap('a.pdf', current: 3), label: h.topUndoLabel);
    expect(h.undoLabels, [kOpBold]);
    expect(h.redoLabels, [kOpText]);
    expect(h.topUndoLabel, kOpBold);

    /* the redo brings it back unchanged */
    h.redo();
    expect(h.undoLabels, [kOpBold, kOpText]);
    expect(h.redoLabels, isEmpty);

    /* a new walk kills the redo branch and its words */
    h.undo(_snap('a.pdf', current: 3), label: h.topUndoLabel);
    h.push(_snap('a.pdf', current: 9), label: kOpTextBox);
    expect(h.redoLabels, isEmpty);
    expect(h.undoLabels, [kOpBold, kOpTextBox]);

    /* the base of the open owns no wording */
    expect(h.undoLabels.length, h.undoCount - 1);
  });

  test('the store names the walk it lands', () {
    final store = MarksStore(author: 'test');
    var ops = 0;
    store.onOp = () => ops++;

    store.add(const PdfMarkModel(
        type: PdfMarkType.typewriter, page: 1, text: 'bonjour', w: 80, h: 20));
    expect(ops, 1);
    expect(store.lastOp, kOpTextBox);

    /* the bold of a range is one walk, its own word */
    expect(store.styleSelectedText('bonjour', 0, 7,
        const PdfRunStyleDelta(bold: true)), isTrue);
    expect(ops, 2);
    expect(store.lastOp, kOpBold);

    /* the text the user types answers the writing of the glossary */
    expect(store.updateSelectedText('bonsoir'), isTrue);
    expect(store.lastOp, kOpText);

    /* an undo moves the op between the stacks and lands nothing */
    expect(store.undo(), isTrue);
    expect(ops, 3);
    expect(store.lastOp, kOpText);
  });

  testWidgets('the chevron of the undo names the steps of its stack',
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
      undoDepth: 2,
      redoDepth: 0,
      undoLabels: const [kOpText, kOpBold],
      onUndoSteps: (n) => picked = n,
    )));

    await tester.tap(find.byIcon(Icons.arrow_drop_down).first);
    await tester.pumpAndSettle();

    /* newest first: the bold of the last walk opens the list */
    expect(find.text(tr.t(kOpBold)), findsOneWidget);
    expect(find.text(tr.t(kOpText)), findsOneWidget);
    /* the words of the button no longer count the steps */
    expect(find.text('${tr.t('pdf-undo')} 1'), findsNothing);

    await tester.tap(find.text(tr.t(kOpBold)));
    await tester.pumpAndSettle();
    expect(picked, 1);
  });

  testWidgets('a step the store never named keeps the count of the lot 425',
      (tester) async {
    final tr = Translator('fr');
    await _wide(tester);
    await tester.pumpWidget(_host(QatButtons(
      translator: tr,
      palette: editorPalette(false),
      actions: _FakeActions(),
      canUndo: true,
      canRedo: false,
      undoDepth: 2,
      redoDepth: 0,
      undoLabels: const ['', ''],
      onUndoSteps: (_) {},
    )));
    await tester.tap(find.byIcon(Icons.arrow_drop_down).first);
    await tester.pumpAndSettle();
    expect(find.text('${tr.t('pdf-undo')} 1'), findsOneWidget);
    expect(find.text('${tr.t('pdf-undo')} 2'), findsOneWidget);
  });

  /* ------------------------------------------ the rounded gabarit */

  testWidgets('the frame of a thumbnail clips its bitmap inside the border',
      (tester) async {
    await tester.pumpWidget(_host(Center(
      child: SizedBox(
        width: 60,
        height: 40,
        child: RoundedFrame(
          radius: 6,
          border: const Color(0xFF6B7280),
          background: Colors.white,
          child: Container(color: const Color(0xFFFF0000)),
        ),
      ),
    )));

    final clip = tester.widget<ClipRRect>(find.descendant(
        of: find.byType(RoundedFrame), matching: find.byType(ClipRRect)));
    /* the inner edge: the radius of the frame minus its border, so
       the ink of the frame survives at every corner */
    expect(clip.borderRadius, BorderRadius.circular(5));

    /* the OUTER box of the frame walks first: the child of the
       clip is a Container too */
    final box = tester.widget<Container>(find
        .descendant(
            of: find.byType(RoundedFrame), matching: find.byType(Container))
        .first);
    final deco = box.decoration! as BoxDecoration;
    expect(deco.borderRadius, BorderRadius.circular(6));
    expect(deco.color, Colors.white);
    expect(deco.border, isNotNull);
  });

  testWidgets('a frameless frame clips on its own radius', (tester) async {
    await tester.pumpWidget(_host(Center(
      child: SizedBox(
        width: 40,
        height: 40,
        child: RoundedFrame(
          radius: 3,
          child: Container(color: const Color(0xFF00FF00)),
        ),
      ),
    )));
    final clip = tester.widget<ClipRRect>(find.descendant(
        of: find.byType(RoundedFrame), matching: find.byType(ClipRRect)));
    expect(clip.borderRadius, BorderRadius.circular(3));
  });

  /* ------------------------------------------------- the charte */

  test('the strip of the file tabs reads 28 px, its tabs 27', () {
    expect(kDocTabsHeight, 28);
    expect(kDocTabHeight, 27);
  });

  test('the tokens of the charte answer the values Olivier asked', () {
    expect(kBlack33, const Color(0x33000000));
    expect(kGray100, const Color(0xFFECEEF2));
    expect(kGray400, const Color(0xFF9CA3AF));
    /* the wash behind the pages, in both themes */
    expect(editorPalette(false).canvas, kBlack33);
    expect(editorPalette(true).canvas, kBlack33);
    /* the shadow of the pages, strong enough to lift the sheet */
    expect(kPageShadow, isNotEmpty);
    expect(kPageShadow.first.blurRadius, greaterThanOrEqualTo(12));
  });

  testWidgets('the status field wears the ground of the charte',
      (tester) async {
    await tester.pumpWidget(_host(Center(
      child: StatusNumberField(
        palette: editorPalette(false),
        width: 34,
        value: '3',
        min: 1,
        max: 9,
        onApply: (_) {},
      ),
    )));
    expect(tester.takeException(), isNull);
    final box = tester.widget<Container>(find
        .descendant(
            of: find.byType(StatusNumberField),
            matching: find.byType(Container))
        .first);
    final deco = box.decoration! as BoxDecoration;
    expect(deco.color, kGray100);
    expect((deco.border! as Border).top.color, kGray400);
    /* the words sit on the middle of the box */
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.textAlign, TextAlign.center);
  });

  test('the search box of the title bar sits on its 24 px', () {
    expect(kTitleSearchHeight, 24);
    /* the bar of 40 keeps the box on its middle */
    expect(kTitleSearchHeight, lessThan(40));
  });
}
