/* Lot 427: the seven asks of Olivier after the lot 426, one test
   per walk: the square corners of the thumbnails back ( and the ONE
   ink of a tile, the accent frame for the page the stage shows
   alone, the wash and the check for the pages a command will
   touch ), the tie of several visible pages ( the one whose centre
   sits nearest the centre of the window, the left page of a facing
   pair when the two are equally near ), the strip of the file tabs
   at 29 px, the digits of the status bar centred in the WHOLE box,
   the words of the search box on the middle of their own row, and
   the steps of the history that always carry a wording ( a copy, a
   paste, a bold, a text, a move ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/mark_runs.dart'
    show PdfRunStyleDelta;
import 'package:lestang_outils/pdf_editor/model/marks_store.dart'
    show MarksStore, kOpBold, kOpMove, kOpPaste, kOpText, kOpTextBox;
import 'package:lestang_outils/pdf_editor/model/page_undo_stack.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart'
    show PdfMarkModel, PdfMarkType;
import 'package:lestang_outils/pdf_editor/ui/doctabs/doc_tabs.dart'
    show kDocTabHeight, kDocTabsHeight;
import 'package:lestang_outils/pdf_editor/ui/rail/thumbnails_panel.dart'
    show ThumbnailsPanel;
import 'package:lestang_outils/pdf_editor/ui/statusbar/number_field.dart'
    show StatusNumberField, kStatusFieldH;
import 'package:lestang_outils/pdf_editor/ui/titlebar/title_search_box.dart'
    show TitleSearchBox, kTitleSearchHeight;
import 'package:lestang_outils/shared/palette_editor.dart';
import 'package:lestang_outils/shared/visible_page.dart';

class _FakeActions implements PdfEditorActions {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

PageSnapshot _snap(String path) => PageSnapshot(
      path: path,
      marks: const [PdfMarkModel(type: PdfMarkType.rect, page: 1)],
      selection: const [false],
      currentPage: 1,
      savedMarks: 0,
      modified: false,
      temp: false,
    );

PdfMarkModel _text() => const PdfMarkModel(
    type: PdfMarkType.typewriter, page: 1, x: 10, y: 10, w: 80, h: 20,
    text: 'bonjour');

void main() {
  /* ------------------------------------------ the tie of the pages */

  test('a facing pair read whole answers the LEFT page', () {
    /* the two sheets of a spread, both entirely on screen, the
       window on the gutter: the two centres are equally near, the
       first page of the list keeps the seat ( the reading order ) */
    final pages = [
      const Rect.fromLTWH(0, 0, 100, 100),
      const Rect.fromLTWH(100, 0, 100, 100),
    ];
    expect(mostVisiblePage(pages, const Rect.fromLTWH(0, 0, 200, 100)), 0);
  });

  test('three pages read whole answer the one the eye holds', () {
    /* a row of three at a zoomed out view: the old road always
       answered the first, the eye reads the middle one */
    final pages = [
      const Rect.fromLTWH(0, 0, 100, 100),
      const Rect.fromLTWH(100, 0, 100, 100),
      const Rect.fromLTWH(200, 0, 100, 100),
    ];
    /* the window holds the middle sheet whole and a slice of the
       two others, the three of them equally sliced */
    expect(mostVisiblePage(pages, const Rect.fromLTWH(50, 0, 200, 100)), 1);
  });

  test('a greater slice beats a nearer centre', () {
    final pages = [
      const Rect.fromLTWH(0, 0, 100, 100),
      const Rect.fromLTWH(100, 0, 100, 100),
    ];
    /* the left sheet alone sits on screen, its centre is far */
    expect(mostVisiblePage(pages, const Rect.fromLTWH(-40, 0, 90, 100)), 0);
  });

  test('a page the window never meets answers nothing', () {
    final pages = [const Rect.fromLTWH(0, 0, 100, 100)];
    expect(mostVisiblePage(pages, const Rect.fromLTWH(200, 0, 100, 100)), -1);
  });

  /* ------------------------------------------ the square thumbnails */

  testWidgets('the frame of a tile is square and one ink names the page',
      (tester) async {
    final p = editorPalette(false);
    /* a wide rail holds its three tiles on ONE row: every frame of
       the test is built, none hides behind the scroll of the list.
       The Align hands the sized box LOOSE constraints, the seat
       below really measures 700 by 400 ( a sized box under the
       tight constraints of a scaffold takes the whole window ) */
    await tester.pumpWidget(_host(Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 700,
        height: 400,
        child: ThumbnailsPanel(
          dark: false,
          pageCount: 3,
          currentPage: 1,
          onPage: (_) {},
          thumbOf: (page) => Container(color: const Color(0xFFFF0000)),
          /* the second page is the one the operations will touch */
          pageSelected: const [false, true, false],
          tileNamespace: 'k',
        ),
      ),
    )));
    await tester.pump();
    final frames = tester
        .widgetList<Container>(find.descendant(
            of: find.byType(ThumbnailsPanel), matching: find.byType(Container)))
        .map((c) => c.decoration)
        .whereType<BoxDecoration>()
        .where((d) => d.border != null)
        .toList();
    expect(frames.length, 3);
    /* lot 427: the square corners are back, no radius anywhere */
    for (final d in frames) {
      expect(d.borderRadius, isNull);
    }
    /* ONE accent frame: the page the stage shows, alone. The
       selected page wears the frame of the rail and its check. */
    final accented =
        frames.where((d) => (d.border! as Border).top.color == p.accent);
    expect(accented.length, 1);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  /* ------------------------------------------------ the status bar */

  testWidgets('the digits of the status field walk the whole width',
      (tester) async {
    await tester.pumpWidget(_host(Center(
      child: StatusNumberField(
        palette: editorPalette(false),
        width: 34,
        value: '1',
        min: 1,
        max: 9,
        onApply: (_) {},
      ),
    )));
    /* the old road handed the field to an Align: the editable
       shrink-wrapped its digit, textAlign centred nothing and the
       digit read at the left of the frame */
    final field = tester.getSize(find.byType(EditableText));
    expect(field.width, 32);
    final box = tester.getCenter(find.byType(StatusNumberField));
    expect(tester.getCenter(find.byType(EditableText)).dx, closeTo(box.dx, 0.01));
    expect(tester.widget<TextField>(find.byType(TextField)).textAlign,
        TextAlign.center);
    /* lot 430: the frame of the status bar reads 28 px now */
    expect(kStatusFieldH, 28);
  });

  /* ------------------------------------------------ the search box */

  testWidgets('the glyphs of the search box sit on its middle',
      (tester) async {
    /* a seat of 40, the height of the title bar, laid out LOOSE
       ( the tight constraints of a scaffold would stretch it ) */
    await tester.pumpWidget(_host(Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        key: const ValueKey('bar'),
        height: 40,
        width: 400,
        child: Row(children: [
          Expanded(
            child: TitleSearchBox(
              translator: Translator('fr'),
              palette: editorPalette(false),
              actions: _FakeActions(),
            ),
          ),
        ]),
      ),
    )));
    final bar = tester.getRect(find.byKey(const ValueKey('bar')));
    final box = tester.getRect(find.byType(TitleSearchBox));
    expect(box.height, kTitleSearchHeight);
    /* the bar of 40 centres the box, the row of the box centres the
       glyph and the words: the three middles are the same line */
    expect((box.center.dy - bar.center.dy).abs(), lessThan(0.5));
    final glyph = tester.getRect(find.byIcon(Icons.search));
    expect((glyph.center.dy - box.center.dy).abs(), lessThan(0.5));
    final words = tester.getRect(find.byType(EditableText));
    expect((words.center.dy - box.center.dy).abs(), lessThan(1.0));
  });

  /* ------------------------------------------------ the history */

  test('every walk of the store names its step, a copy and a paste too',
      () {
    final store = MarksStore(author: 'test');
    final history = DocHistory();
    history.base(_snap('/a.pdf'));
    /* the closure of the screen: one step of the history per walk,
       the wording of the walk rides with it */
    store.onOp = () => history.push(_snap('/a.pdf'), label: store.lastOp);

    store.add(_text());
    expect(store.lastOp, kOpTextBox);

    /* the copy the user asked for, then the paste: the step reads
       the command ( "Coller" ), never the count of its rank */
    final clip = store.copySelection();
    expect(clip, isNotNull);
    expect(store.paste(clip!), isTrue);
    expect(store.lastOp, kOpPaste);

    /* the bold of a range is one walk, its own word */
    expect(
        store.styleSelectedText('bonjour', 0, 7, const PdfRunStyleDelta(bold: true)),
        isTrue);
    expect(store.lastOp, kOpBold);

    /* the text the user types answers the writing of the glossary */
    expect(store.updateSelectedText('bonsoir'), isTrue);
    expect(store.lastOp, kOpText);

    /* the gesture of the stage reads as the move */
    expect(store.moveSelected(4, 2), isTrue);
    expect(store.lastOp, kOpMove);

    /* the stack of the history walks with them, the newest last */
    final labels = history.undoLabels;
    expect(labels.length, greaterThanOrEqualTo(5));
    expect(labels.last, kOpMove);
    expect(labels.contains(kOpPaste), isTrue);
    expect(labels.contains(kOpBold), isTrue);
    expect(labels.contains(kOpText), isTrue);
    /* the glossary of the window translates every one of them: the
       row of the list never falls back to its count */
    for (final k in labels) {
      expect(k, isNotEmpty);
      expect(translateIn('fr', k), isNot(k));
      expect(translateIn('fr', k), isNotEmpty);
    }
    /* the top of the stack answers the step the undo walks back */
    expect(history.topUndoLabel, kOpMove);
    expect(history.undoCount, labels.length + 1);
    /* the depth the title bar reads is the length of the list */
    expect(labels.length, history.undoCount - 1);
  });

  test('the strip of the file tabs reads 29 px, its tabs 28', () {
    expect(kDocTabsHeight, 29);
    expect(kDocTabHeight, 28);
  });
}
