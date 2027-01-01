/* Lot 580: the PDF lot suites of the lots walk one file. Every
   original suite keeps its header, its lot group and its pins
   verbatim below; the consolidation never rewrites an
   assertion, it only packs the suites ( a colliding private
   class walks the prefix of its lot ). The ceiling pin of
   the living comment walks here too (1 pins of 311-646).
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/pixel_snap.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/model/comment_threads.dart';
import 'package:lestang_outils/pdf_editor/model/editor_shortcuts.dart';
import 'package:lestang_outils/pdf_editor/model/mark_runs.dart' show PdfRunStyleDelta;
import 'package:lestang_outils/pdf_editor/model/marks_store.dart' show MarksStore, kOpBold, kOpMove, kOpPageDelete, kOpPageMove, kOpPageRotate, kOpPaste, kOpText, kOpTextBox;
import 'package:lestang_outils/pdf_editor/model/page_undo_stack.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart' show PdfMarkModel, PdfMarkType;
import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_plan.dart' show ocrRealignDirectEligible, realignDirectRoadEligible;
import 'package:lestang_outils/pdf_editor/ui/doctabs/doc_tabs.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/comment_thread_view.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/comments_panel.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/thumbnails_panel.dart' show ThumbnailsPanel;
import 'package:lestang_outils/pdf_editor/ui/ribbon/home/home_tab.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_category_widget.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_model.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_style.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/ink_badge.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/search_bar.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/number_field.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/status_badge.dart';
import 'package:lestang_outils/pdf_editor/ui/titlebar/doc_name_badge.dart';
import 'package:lestang_outils/pdf_editor/ui/titlebar/qat_buttons.dart';
import 'package:lestang_outils/pdf_editor/ui/titlebar/title_search_box.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/pdf_viewer.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart' show inspectPdfRealignPages, kSaveProducer, readInfoDict, stampSaveInfo;
import 'package:lestang_outils/pdf_format/pdf_xmp.dart';
import 'package:lestang_outils/shared/fit_text.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'package:lestang_outils/shared/visible_page.dart';

PageSnapshot _lot426snap(String path, {int current = 1, bool temp = false}) =>
    PageSnapshot(
      path: path,
      marks: const [PdfMarkModel(type: PdfMarkType.rect, page: 1)],
      selection: const [false],
      currentPage: current,
      savedMarks: 0,
      modified: false,
      temp: temp,
    );
Widget _lot426host(Widget child) => MaterialApp(home: Scaffold(body: child));
Future<void> _wide(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1600, 600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _lot426FakeActions implements PdfEditorActions {
  final calls = <String>[];

  @override
  void undoMark() => calls.add('undo');

  @override
  void redoMark() => calls.add('redo');

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Widget _lot427host(Widget child) => MaterialApp(home: Scaffold(body: child));
PageSnapshot _lot427snap(String path) => PageSnapshot(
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

class _lot427FakeActions implements PdfEditorActions {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Widget _lot430host(Widget child) => MaterialApp(home: Scaffold(body: child));
PdfEditorViewState _lot430state({String? name = 'rapport.pdf', bool modified = true}) =>
    PdfEditorViewState(
      busy: false,
      hasDocument: true,
      documentPath: '/a.pdf',
      pageCount: 3,
      selectedCount: 0,
      marksCount: 0,
      recentPaths: const [],
      canMakeDefault: false,
      searchOpen: false,
      outlineOpen: false,
      railOpen: false,
      viewMode: 1,
      formatVisible: false,
      dpi: 150,
      quality: 90,
      activeTool: 'select',
      docName: name,
      modified: modified,
      zoomPercent: 100,
      currentPage: 1,
      fileSizeLabel: '1 Ko',
      isProtected: false,
      interfaceLang: 'fr',
    );
EditorCommand? _q(
  LogicalKeyboardKey key, {
  bool ctrl = false,
  bool shift = false,
  bool alt = false,
  bool meta = false,
  bool isMac = false,
}) =>
    commandOf(key,
        ctrl: ctrl, shift: shift, alt: alt, meta: meta, isMac: isMac);

class _lot430FakeActions implements PdfEditorActions {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

PdfEditorViewState _lot436state({bool modified = true}) => PdfEditorViewState(
      busy: false,
      hasDocument: true,
      documentPath: '/tmp/contrat.pdf',
      pageCount: 3,
      selectedCount: 0,
      marksCount: 0,
      recentPaths: const [],
      canMakeDefault: false,
      searchOpen: false,
      outlineOpen: false,
      railOpen: false,
      viewMode: 0,
      formatVisible: false,
      dpi: 150,
      quality: 90,
      activeTool: 'select',
      docName: 'contrat.pdf',
      modified: modified,
      zoomPercent: 100,
      currentPage: 1,
      fileSizeLabel: '2.4 Mo',
      isProtected: false,
      interfaceLang: 'fr',
    );
Widget _lot436host(Widget child) => MaterialApp(home: Scaffold(body: child));

class _lot436FakeActions implements PdfEditorActions {
  final calls = <String>[];
  @override
  void toggleSearch() => calls.add('search');
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Widget _lot437host(Widget child) =>
    MaterialApp(home: Scaffold(body: SizedBox(width: 452, child: child)));

class _lot437FakeActions implements PdfEditorActions {
  final calls = <String>[];
  @override
  void toggleSearch() => calls.add('search');
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Widget _lot438host(Widget child) =>
    MaterialApp(home: Scaffold(body: SizedBox(width: 452, child: child)));

class _lot438FakeActions implements PdfEditorActions {
  final calls = <String>[];
  @override
  void toggleSearch() => calls.add('search');
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}


class _lot456FakeActions implements PdfEditorActions {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// Reads the editor state across its textual `part` modules so the
/// original source contracts keep seeing every moved declaration.
String _screenSource() => [
      'screen.dart',
      'screen_actions.dart',
      'screen_view.dart',
      'screen_impl.dart',
    ]
        .map((name) => File('lib/pdf_editor/$name').readAsStringSync())
        .join();

void main() {
  group('Lot 426', () {
    // original file: pdf_lot426_test.dart
    /* Lot 426: the eight asks of Olivier, one test per walk.
       The page the stage really shows ( the greatest ratio of itself on
       screen, the scroll telling the window which page it reads ), the
       history that NAMES its steps ( the chevron of the title bar lists
       "Mettre en gras" and no longer "Annuler 3" ), the strip of the
       file tabs ( 28 px at the lot 426, 29 at the lot 427, the frame of
       the thumbnails lost its round corners with the shared module ), the
       wash of the charte behind the pages and their shadow, the marker
       of the shortened names ( three points, never a lone dot ), the
       fields of the status bar of the charte and the search box of the
       title bar back on its 24 px.
       SPDX-License-Identifier: MIT. */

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
        await tester.pumpWidget(_lot426host(Center(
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
        h.base(_lot426snap('a.pdf'));
        expect(h.undoLabels, isEmpty);
        expect(h.topUndoLabel, '');
        h.push(_lot426snap('a.pdf', current: 2), label: kOpBold);
        h.push(_lot426snap('a.pdf', current: 3), label: kOpText);
        expect(h.undoLabels, [kOpBold, kOpText]);
        expect(h.topUndoLabel, kOpText);

        /* the undo trades the name with the state: the redo branch
           answers the very same word */
        h.undo(_lot426snap('a.pdf', current: 3), label: h.topUndoLabel);
        expect(h.undoLabels, [kOpBold]);
        expect(h.redoLabels, [kOpText]);
        expect(h.topUndoLabel, kOpBold);

        /* the redo brings it back unchanged */
        h.redo();
        expect(h.undoLabels, [kOpBold, kOpText]);
        expect(h.redoLabels, isEmpty);

        /* a new walk kills the redo branch and its words */
        h.undo(_lot426snap('a.pdf', current: 3), label: h.topUndoLabel);
        h.push(_lot426snap('a.pdf', current: 9), label: kOpTextBox);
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
        await tester.pumpWidget(_lot426host(QatButtons(
          translator: tr,
          palette: editorPalette(false),
          actions: _lot426FakeActions(),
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
        await tester.pumpWidget(_lot426host(QatButtons(
          translator: tr,
          palette: editorPalette(false),
          actions: _lot426FakeActions(),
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

      /* ------------------------------------------------- the charte */

      test('the strip of the file tabs reads 29 px, its tabs 28', () {
        expect(kDocTabsHeight, 29);
        expect(kDocTabHeight, 28);
      });

      test('the tokens of the charte answer the values Olivier asked', () {
        expect(kBlack33, const Color(0x33000000));
        expect(kGray100, const Color(0xFFECEEF2));
        expect(kGray400, const Color(0xFF9CA3AF));
        /* the wash behind the pages, in both themes */
        expect(editorPalette(false).canvas, kBlack33);
        expect(editorPalette(true).canvas, kBlack33);
        /* lot 455: the frame of the pages answers the plain kGray500
           of the charte ( the shadow of the lot 426 walked out,
           Olivier asked the flat frame ) */
        expect(kGray500, const Color(0xFF6B7280));
        expect(kPageFrame, kGray500);
      });

      testWidgets('the status field wears the ground of the charte',
          (tester) async {
        await tester.pumpWidget(_lot426host(Center(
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
  });

  group('Lot 427', () {
    // original file: pdf_lot427_test.dart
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
        await tester.pumpWidget(_lot427host(Align(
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
        await tester.pumpWidget(_lot427host(Center(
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
        await tester.pumpWidget(_lot427host(Align(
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
                  actions: _lot427FakeActions(),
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
        history.base(_lot427snap('/a.pdf'));
        /* the closure of the screen: one step of the history per walk,
           the wording of the walk rides with it */
        store.onOp = () => history.push(_lot427snap('/a.pdf'), label: store.lastOp);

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
  });

  group('Lot 428', () {
    // original file: pdf_lot428_test.dart
    /* Lot 428: the four walks Olivier asked after the lot 427, plus the
       reason the history kept reading "Annuler".
       The tile of the rail drops on ONE plain click when it is the only
       page selected ( a Ctrl click was the only door of the old road ),
       the name of a document tab starts on the left edge of its seat and
       its cross ends on the right one, the words of every tab wear the
       SAME style ( the active tab changed its weight and the fit of the
       long names answered a hair smaller, so the name jumped from one tab
       to the other ) and paint the black of the charte, the keys of the
       tabs are Ctrl+PageUp and Ctrl+PageDown like Chrome and Excel (
       Shift+PageUp and Shift+PageDown left the strip ), and the PAGE
       walks of the rail land their wording on the history instead of the
       count of their rank.
       SPDX-License-Identifier: MIT. */

    const double kWindow = 500;
    String _pathOf(int i) => r'C:\docs\contrat-de-location-' '$i.pdf';
    /* the seat of a tab, whatever its name became on the screen */
    Finder _tabOf(int i) => find.byTooltip(_pathOf(i));
    /* the label of a tab, the shared module that fits the long names */
    Finder _labelOf(int i) =>
        find.descendant(of: _tabOf(i), matching: find.byType(FitText));
    Future<void> _pumpStrip(WidgetTester tester, int count,
        {int active = 0, bool dark = false}) async {
      final tr = Translator('fr');
      final docs = [
        for (var i = 1; i <= count; i++)
          DocTabData(_pathOf(i), 'contrat-de-location-$i.pdf'),
      ];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: kWindow,
            child: DocTabs(
              translator: tr,
              dark: dark,
              docs: docs,
              active: active,
              onSelect: (_) {},
              onClose: (_) {},
              onAdd: () {},
            ),
          ),
        ),
      ));
    }
    /* the rail of the tests, three pages on one row, laid out LOOSE ( a
       sized box under the tight constraints of a scaffold takes the whole
       window ) */
    Future<void> _pumpRail(
      WidgetTester tester, {
      required List<bool> selected,
      required List<int> toggles,
      required List<int> walks,
    }) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 700,
              height: 400,
              child: ThumbnailsPanel(
                dark: false,
                pageCount: 3,
                currentPage: 1,
                onPage: walks.add,
                thumbOf: (page) => Container(color: const Color(0xFFFF0000)),
                pageSelected: selected,
                onToggleSelect: toggles.add,
                tileNamespace: 'k',
              ),
            ),
          ),
        ),
      ));
      await tester.pump();
    }

      /* ------------------------------------------ the lone tile of the rail */

      testWidgets('a lone selected tile drops on one plain click',
          (tester) async {
        final toggles = <int>[];
        final walks = <int>[];
        await _pumpRail(tester,
            selected: const [false, true, false], toggles: toggles, walks: walks);
        /* the page 2 is the only page of the selection: a plain click on
           it answers the drop, never the walk of the stage */
        await tester.tap(find.text('2'));
        await tester.pump();
        expect(toggles, const [2]);
        expect(walks, isEmpty);
      });

      testWidgets('a span of two tiles keeps the plain click of the walk',
          (tester) async {
        final toggles = <int>[];
        final walks = <int>[];
        await _pumpRail(tester,
            selected: const [true, true, false], toggles: toggles, walks: walks);
        await tester.tap(find.text('1'));
        await tester.pump();
        /* two pages selected: the user means the stage, the click walks */
        expect(walks, const [1]);
        expect(toggles, isEmpty);
      });

      testWidgets('a tile the walk never selected keeps its plain click',
          (tester) async {
        final toggles = <int>[];
        final walks = <int>[];
        await _pumpRail(tester,
            selected: const [false, false, false], toggles: toggles, walks: walks);
        await tester.tap(find.text('3'));
        await tester.pump();
        expect(walks, const [3]);
        expect(toggles, isEmpty);
      });

      /* ------------------------------------------------ the seats of a tab */

      testWidgets('the name of a tab starts left, its cross ends right',
          (tester) async {
        await _pumpStrip(tester, 2);
        expect(tester.takeException(), isNull);
        /* the frame of the tab, the CustomPaint the strip draws it with:
           its rect owns the seat of the tab alone, the two pixels of the
           margin of the Container stay out */
        final tab = tester.getRect(find
            .descendant(of: _tabOf(1), matching: find.byType(CustomPaint))
            .first);
        final label = tester.getRect(_labelOf(1));
        final cross = tester.getRect(find.descendant(
            of: _tabOf(1), matching: find.byIcon(Icons.close)));

        /* lot 428: the name hugs the LEFT edge of the tab ( the eight
           pixels of the padding of the seat ) */
        expect(label.left - tab.left, closeTo(8, 1.5));
        /* the cross hugs the RIGHT edge, its own two pixels of padding
           and the eight of the seat keep it off the frame */
        expect(tab.right - cross.right, closeTo(10, 2));
        /* the order of the two seats: the name first, the cross last.
           The tab hugs its content ( the cap of 220 px never stretches a
           short name into the middle ) */
        expect(label.left, lessThan(cross.left));
        expect(tab.width, lessThanOrEqualTo(220));
      });

      testWidgets('every tab wears the same style, the black of the charte',
          (tester) async {
        await _pumpStrip(tester, 2, active: 0);
        final p = editorPalette(false);
        final active = tester.widget<FitText>(_labelOf(1)).style;
        final idle = tester.widget<FitText>(_labelOf(2)).style;
        /* lot 428: the active tab no longer changes the weight of its
           words: the fit of the long names answered a smaller size and
           the name jumped from one tab to the other */
        expect(active.fontSize, 11);
        expect(idle.fontSize, active.fontSize);
        expect(active.fontWeight, idle.fontWeight);
        expect(active.color, idle.color);
        expect(active.color, p.ink);
        expect(active.color, kBlack900);
      });

      /* ------------------------------------------------ the keys of the tabs */

      test('Ctrl+PageDown and Ctrl+PageUp walk the tabs, Shift+PageUp does not',
          () {
        int? step(LogicalKeyboardKey key, {bool ctrl = true, bool shift = false,
            int docs = 2}) =>
            tabStepForKey(key, ctrl: ctrl, shift: shift, docCount: docs);

        expect(step(LogicalKeyboardKey.pageDown), 1);
        expect(step(LogicalKeyboardKey.pageUp), -1);
        /* the old keys of the lot 423, the browsers keep them */
        expect(step(LogicalKeyboardKey.tab), 1);
        expect(step(LogicalKeyboardKey.tab, shift: true), -1);
        /* lot 428: Shift+PageUp and Shift+PageDown left the strip: the
           keys fall back to the pages of the stage */
        expect(step(LogicalKeyboardKey.pageUp, ctrl: false, shift: true),
            isNull);
        expect(step(LogicalKeyboardKey.pageDown, ctrl: false, shift: true),
            isNull);
        /* and a Ctrl+Shift+PageUp walks nothing either: the strip answers
           the two keys of the browsers with Ctrl ALONE, the shift of a
           selection never steals a tab */
        expect(step(LogicalKeyboardKey.pageUp, shift: true), isNull);
        expect(step(LogicalKeyboardKey.pageDown, shift: true), isNull);
        /* a plain PageUp, and a single open document, walk nothing */
        expect(step(LogicalKeyboardKey.pageDown, ctrl: false), isNull);
        expect(step(LogicalKeyboardKey.pageDown, docs: 1), isNull);
      });

      /* ------------------------------------------------ the history of a page */

      test('a page walk names its step in the chevron of the title bar', () {
        final history = DocHistory();
        history.base(const PageSnapshot(
          path: '/a.pdf',
          marks: [PdfMarkModel(type: PdfMarkType.rect, page: 1)],
          selection: [false],
          currentPage: 1,
          savedMarks: 0,
          modified: false,
          temp: false,
        ));
        for (final key in [kOpPageDelete, kOpPageRotate, kOpPageMove]) {
          history.push(const PageSnapshot(
            path: '/a.pdf',
            marks: [PdfMarkModel(type: PdfMarkType.rect, page: 1)],
            selection: [false],
            currentPage: 1,
            savedMarks: 0,
            modified: true,
            temp: false,
          ), label: key);
        }
        /* lot 428: the page walks land their WORD, the chevron never
           falls back to the count of its rank */
        expect(history.undoLabels,
            const [kOpPageDelete, kOpPageRotate, kOpPageMove]);
        for (final key in history.undoLabels) {
          expect(key, isNotEmpty);
          expect(translateIn('fr', key), isNot(key));
          expect(translateIn('fr', key), isNotEmpty);
        }
        expect(translateIn('fr', kOpPageDelete), 'Supprimer la page');
        expect(history.topUndoLabel, kOpPageMove);
        expect(history.undoCount, history.undoLabels.length + 1);
      });
  });

  group('Lot 430', () {
    // original file: pdf_lot430_test.dart
    /* Lot 430: the seven asks of Olivier after the lot 428, one test per
       walk: the frame of the search box centred in the title bar and the
       invite centred in that frame ( the words read as the invite of a
       field, the shared module of the long labels, no three dots ), the
       badge of the modified document right AFTER the name, the field of
       the status bar at 28 px with its digits centred both ways, the
       invite of the comment panel without its dots, and the ONE table of
       the chords ( model/editor_shortcuts.dart ) that carries the
       keyboard of the window, Ctrl on Windows and Cmd on the Mac.
       SPDX-License-Identifier: MIT. */

      /* ------------------------------------- the ONE table of the chords */

      test('no exact chord answers two commands', () {
        /* the loose chords ( the keys of the hand ) answer whatever the
           modifiers do, they are compared apart: two of them on the same
           key would be a real conflict */
        final exact = <String, EditorCommand>{};
        final loose = <int, EditorCommand>{};
        for (final entry in kEditorShortcuts.entries) {
          for (final c in entry.value) {
            if (c.loose) {
              expect(loose.containsKey(c.key.keyId), isFalse,
                  reason: '${c.key.debugName} answers both ${loose[c.key.keyId]}'
                      ' and ${entry.key}');
              loose[c.key.keyId] = entry.key;
              continue;
            }
            final sig = '${c.key.keyId}/${c.ctrl}/${c.shift}/${c.alt}';
            expect(exact.containsKey(sig), isFalse,
                reason: '$sig answers both ${exact[sig]} and ${entry.key}');
            exact[sig] = entry.key;
          }
        }
        /* the loose keys answer whatever the modifiers do, so the table
           reads its rows in order: the exact chords of the strip ( the
           Ctrl+PageUp of the tab walk ) sit BEFORE the loose page walk
           they share their key with, and the first answer wins */
        expect(
            kEditorShortcuts.keys.toList().indexOf(EditorCommand.prevTab) <
                kEditorShortcuts.keys.toList().indexOf(EditorCommand.prevPage),
            isTrue);
      });

      test('Ctrl on Windows, Cmd on the Mac, Ctrl still read there', () {
        expect(_q(LogicalKeyboardKey.keyF, ctrl: true), EditorCommand.find);
        expect(_q(LogicalKeyboardKey.keyF, meta: true, isMac: true),
            EditorCommand.find);
        /* the hand that came from the other system keeps its gesture */
        expect(_q(LogicalKeyboardKey.keyF, ctrl: true, isMac: true),
            EditorCommand.find);
        /* a chord never answers without its primary modifier */
        expect(_q(LogicalKeyboardKey.keyF), isNull);
        /* and a stray shift never answers the plain key */
        expect(_q(LogicalKeyboardKey.keyS, ctrl: true), EditorCommand.save);
        expect(_q(LogicalKeyboardKey.keyS, ctrl: true, shift: true),
            EditorCommand.saveAs);
        expect(_q(LogicalKeyboardKey.keyZ, ctrl: true, shift: true),
            EditorCommand.redo);
        expect(_q(LogicalKeyboardKey.keyO), isNull);
      });

      test('the tab walk keeps its keys, Ctrl+PageUp never steps a page', () {
        expect(_q(LogicalKeyboardKey.pageDown, ctrl: true), EditorCommand.nextTab);
        expect(_q(LogicalKeyboardKey.pageUp, ctrl: true), EditorCommand.prevTab);
        expect(_q(LogicalKeyboardKey.tab, ctrl: true), EditorCommand.nextTab);
        expect(_q(LogicalKeyboardKey.tab, ctrl: true, shift: true),
            EditorCommand.prevTab);
        /* the walk of the strip answers the step, the Shift+PageUp of the
           lot 428 still answers nothing at all */
        expect(
            tabStepForKey(LogicalKeyboardKey.pageDown,
                ctrl: true, shift: false, docCount: 3),
            1);
        expect(
            tabStepForKey(LogicalKeyboardKey.pageUp,
                ctrl: true, shift: false, docCount: 3),
            -1);
        expect(
            tabStepForKey(LogicalKeyboardKey.pageUp,
                ctrl: true, shift: true, docCount: 3),
            isNull);
        expect(
            tabStepForKey(LogicalKeyboardKey.pageDown,
                ctrl: true, shift: false, docCount: 1),
            isNull);
      });

      test('the words of a chord come from the chord itself', () {
        expect(chordLabel(EditorCommand.save), contains('Ctrl'));
        expect(chordLabel(EditorCommand.save, isMac: true), startsWith('Cmd'));
        expect(chordLabel(EditorCommand.saveAs), contains('Maj'));
        expect(chordLabel(EditorCommand.find, isMac: true), 'Cmd+F');
        expect(chordLabel(EditorCommand.find), 'Ctrl+F');
      });

      /* ------------------------------------------ the box of the search */

      testWidgets('the frame of the box is centred, the invite on its middle',
          (tester) async {
        await tester.pumpWidget(_lot430host(Align(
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
                  actions: _lot430FakeActions(),
                ),
              ),
            ]),
          ),
        )));
        final bar = tester.getRect(find.byKey(const ValueKey('bar')));
        final box = tester.getRect(find.byType(TitleSearchBox));
        expect(box.height, kTitleSearchHeight);
        /* the bar of 40 centres the frame: ( 40 - 24 ) / 2 = 8 px above
           and 8 below, the two seats of the air of the frame */
        expect((box.center.dy - bar.center.dy).abs(), lessThan(0.5));
        expect(box.top - bar.top, closeTo((40 - kTitleSearchHeight) / 2, 0.5));
        expect(bar.bottom - box.bottom,
            closeTo((40 - kTitleSearchHeight) / 2, 0.5));
        /* lot 441: the invite rides INSIDE the field, the decorator sits
           it on the very baseline of the words, and the line of the words
           keeps the middle of the frame ( the screenshot of Olivier read
           the words 5 px low ) */
        final words = tester.getRect(find.byType(EditableText));
        expect((words.center.dy - box.center.dy).abs(), lessThan(1.0));
        /* the invite NAMES the field, it never trails off: the SOURCE of
           the field is read, not the drawn line ( the font of the tests
           is wider than the font of the platform, the invite may wear its
           marker in a narrow box while the words of the user read whole ) */
        final label = translateIn('fr', 'pdf-tb-search');
        expect(label, 'Rechercher dans le document');
        expect(
            tester
                .widget<SearchBarTemplate>(find.byType(SearchBarTemplate))
                .hint,
            label);
      });

      /* ----------------------------------------------- the modified badge */

      testWidgets('the badge rides right after the name, not at the far right',
          (tester) async {
        await tester.pumpWidget(_lot430host(Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            key: const ValueKey('bar'),
            height: 40,
            width: 700,
            child: Row(children: [
              Expanded(
                child: DocNameBadge(
                  translator: Translator('fr'),
                  palette: editorPalette(false),
                  state: _lot430state(),
                ),
              ),
              const SizedBox(width: 200),
            ]),
          ),
        )));
        final bar = tester.getRect(find.byKey(const ValueKey('bar')));
        final name = tester.getRect(find.text('rapport.pdf'));
        final badge = tester.getRect(find.text(translateIn('fr', 'pdf-tb-modified')));
        /* 13 px from the name to its first letter: the 6 px of air of the
           cluster, the 1 px frame of the pastille ( lot 436 ) and its 6 px
           of padding ( the box of the badge starts at 6, its words at 13 ),
           whatever the room of the bar */
        expect(badge.left - name.right, closeTo(13, 0.6));
        /* the room the search box keeps in front of the name stays the
           last word of the cluster, the badge never crosses it */
        expect(bar.right - badge.right, greaterThan(kDocNameGap));
        expect(name.left - bar.left, closeTo(10, 0.6));
      });

      testWidgets('a saved document carries no badge', (tester) async {
        await tester.pumpWidget(_lot430host(Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            height: 40,
            width: 700,
            child: DocNameBadge(
              translator: Translator('fr'),
              palette: editorPalette(false),
              state: _lot430state(modified: false),
            ),
          ),
        )));
        expect(find.text(translateIn('fr', 'pdf-tb-modified')), findsNothing);
        expect(find.text('rapport.pdf'), findsOneWidget);
      });

      /* ------------------------------------------------ the status bar */

      testWidgets('the field of the status bar reads 28 px, its digits centred',
          (tester) async {
        await tester.pumpWidget(_lot430host(Center(
          child: SizedBox(
            key: const ValueKey('statusbar'),
            height: 45,
            width: 300,
            child: Center(
              child: StatusNumberField(
                palette: editorPalette(false),
                width: 34,
                value: '1',
                min: 1,
                max: 9,
                onApply: (_) {},
              ),
            ),
          ),
        )));
        expect(kStatusFieldH, 28);
        final bar = tester.getRect(find.byKey(const ValueKey('statusbar')));
        final frame = tester.getRect(find.byType(StatusNumberField));
        expect(frame.height, 28);
        /* the frame sits on the middle of the bar */
        expect((frame.center.dy - bar.center.dy).abs(), lessThan(0.5));
        /* the field spans the frame, the digits sit on its middle both
           ways ( the screenshot read them left of the frame, then high ) */
        final digits = tester.getRect(find.byType(EditableText));
        expect(digits.width, 32);
        expect((digits.center.dx - frame.center.dx).abs(), lessThan(0.01));
        expect((digits.center.dy - frame.center.dy).abs(), lessThan(0.01));
        expect(tester.widget<TextField>(find.byType(TextField)).textAlign,
            TextAlign.center);
      });

      /* ------------------------------------------ the comment search */

      testWidgets('the invite of the comment panel reads without the dots',
          (tester) async {
        await tester.pumpWidget(_lot430host(SizedBox(
          width: 320,
          height: 420,
          child: CommentsPanel(
            dark: false,
            translator: Translator('fr'),
            rows: const [],
            onOpen: (_, _) {},
          ),
        )));
        final label = translateIn('fr', 'pdf-v2-comments-search');
        expect(label, 'Rechercher dans les commentaires');
        /* lot 441: the invite rides inside the field, like the box of the
           search, and the SOURCE of the field names the search without the
           three dots ( the font of the tests is wider than the font of the
           platform, the drawn line may wear the marker ) */
        expect(
            tester
                .widget<SearchBarTemplate>(find.byType(SearchBarTemplate))
                .hint,
            label);
      });
  });

  group('Lot 436', () {
    // original file: pdf_lot436_test.dart
    /* Lot 436: the finitions of the chrome that Olivier asked for in one
       walk: the caret of the empty search box and the line of its words,
       the bottom titles of the categories of the ribbon, the pastille of
       the modified badge ( bold, framed in kRedPrimary, centred ), the
       digits of the status bar and the badges of the family.
       SPDX-License-Identifier: MIT. */

      /* --------------------------------------------- the search box */

      testWidgets('the box of the bar carries a caret before any letter',
          (tester) async {
        await tester.pumpWidget(_lot436host(Center(
          child: SizedBox(
            width: 240,
            child: TitleSearchBox(
              translator: Translator('fr'),
              palette: editorPalette(false),
              actions: _lot436FakeActions(),
            ),
          ),
        )));
        final field = tester.widget<TextField>(find.byType(TextField));
        /* lot 456: the box is the search bar of the conjugations now,
           the plain field of the verb search: no explicit caret ( the
           bar of the conjugations never set one and its caret blinks
           on the machine of Olivier ), no strut, no forced height,
           the line rides the natural metrics of its font */
        expect(field.cursorHeight, isNull);
        expect(field.strutStyle, isNull);
        expect(field.style?.height, isNull);
        /* the invite sits on the very line of the words */
        expect(field.decoration?.hintText, 'Rechercher dans le document');
      });

      testWidgets('the invite and the letters share the line of the frame',
          (tester) async {
        await tester.pumpWidget(_lot436host(Center(
          child: SizedBox(
            width: 600,
            child: TitleSearchBox(
              translator: Translator('fr'),
              palette: editorPalette(false),
              actions: _lot436FakeActions(),
            ),
          ),
        )));
        /* the invite left its three dots in lot 430, it never comes back */
        expect(find.text('Rechercher dans le document'), findsOneWidget);
        expect(find.text('Rechercher dans le document...'), findsNothing);
        /* the frame of 24 px keeps the words on its middle */
        final frame = tester.getRect(find.byType(TitleSearchBox));
        expect(frame.height, kTitleSearchHeight);
      });

      /* --------------------------------------------- the modified badge */

      testWidgets('the badge of the name is framed, bold and centred',
          (tester) async {
        await tester.pumpWidget(_lot436host(Center(
          child: SizedBox(
            width: 320,
            child: DocNameBadge(
              translator: Translator('fr'),
              palette: editorPalette(false),
              state: _lot436state(),
            ),
          ),
        )));
        final label = find.text('Modifié');
        expect(label, findsOneWidget);
        final text = tester.widget<Text>(label);
        /* the words read 10 px ( kFsMicro, the micro step of the charte )
           and semibold 600, on a line whose caps sit on the middle of the
           pastille */
        expect(text.style?.fontSize, kFsMicro);
        expect(text.style?.fontWeight, FontWeight.w600);
        /* Lot 607: the ink-centred line lands on the physical grid
           of the running window ( snappedInkHeight of
           core/pixel_snap.dart ), the bare factor walked before. */
        expect(text.style?.height,
            snappedInkHeight(kFsMicro, tester.view.devicePixelRatio));
        final box = tester
            .widgetList<Container>(find.descendant(
                of: find.byType(DocNameBadge), matching: find.byType(Container)))
            .firstWhere((c) =>
                c.decoration is BoxDecoration &&
                (c.decoration! as BoxDecoration).border != null);
        final row = tester.widget<Row>(find.descendant(
            of: find.byWidget(box), matching: find.byType(Row)));
        expect(row.crossAxisAlignment, CrossAxisAlignment.center);
        final deco = box.decoration! as BoxDecoration;
        expect((deco.border! as Border).top.color, kRedPrimary);
        expect((deco.border! as Border).top.width, 1);
        /* the pastille reads a height, not a stack of paddings */
        expect(tester.getSize(find.byWidget(box)).height, kDocBadgeHeight);
      });

      /* --------------------------------------------- the categories */

      Widget categoryOf(RibbonCategorySpec spec, Translator tr, bool last) =>
          RibbonCategoryWidget(
            category: spec,
            mode: RibbonCategoryMode.normal,
            last: last,
            translator: tr,
            palette: editorPalette(false),
            state: _lot436state(),
            actions: _lot436FakeActions(),
          );

      testWidgets('the titles of the categories sit at the bottom, centred',
          (tester) async {
        final tr = Translator('fr');
        final spec = homeTabSpec();
        await tester.pumpWidget(_lot436host(Center(
          child: SizedBox(
            height: kRibbonHeight,
            width: 900,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                categoryOf(spec.categories[0], tr, false),
                categoryOf(spec.categories[1], tr, false),
                categoryOf(spec.categories[2], tr, true),
              ],
            ),
          ),
        )));
        final first = tester.getRect(find.text(tr.t('pdf-group-clipboard')));
        final second = tester.getRect(find.text(tr.t('pdf-group-tools')));
        final third = tester.getRect(find.text(tr.t('pdf-group-annotate')));
        /* one line of titles for the whole strip, whatever the tools above
           them ( the old road stacked the title 3 px under the tools, so a
           tall group carried its title lower than a compact one ) */
        expect((first.bottom - second.bottom).abs(), lessThan(0.5));
        expect((first.bottom - third.bottom).abs(), lessThan(0.5));
        /* the titles sit at the BOTTOM of their group, and every title
           reads CENTRED on its group, so the row of titles answers one
           horizontal alignment ( Olivier read it as unaligned ) */
        final groups = find.byType(RibbonCategoryWidget);
        for (var i = 0; i < 3; i++) {
          final group = tester.getRect(groups.at(i));
          final label = [first, second, third][i];
          expect(label.center.dy, greaterThan(group.center.dy));
          expect(label.center.dx, closeTo(group.center.dx, 0.5));
        }
        expect(tester.widget<Text>(find.text(tr.t('pdf-group-clipboard'))).textAlign,
            TextAlign.center);
      });

      /* --------------------------------------------- the status bar */

      testWidgets('the digits of the page field read the line of the ink',
          (tester) async {
        await tester.pumpWidget(_lot436host(Center(
          child: StatusNumberField(
            palette: editorPalette(false),
            width: 34,
            value: '1',
            min: 1,
            max: 9,
            onApply: (_) {},
          ),
        )));
        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.textAlign, TextAlign.center);
        expect(field.style?.fontSize, kFsCaption);
        expect(field.style?.fontWeight, FontWeight.w600);
        /* lot 456: the bar of the conjugations forces no line height */
        expect(field.style?.height, isNull);
        /* the frame keeps its 28 px, the box of the words keeps its 32 */
        expect(tester.getSize(find.byType(StatusNumberField)).height,
            kStatusFieldH);
        expect(tester.getSize(find.byType(EditableText)).width, 32);
      });

      testWidgets('a badge of the bar reads bold, framed and centred',
          (tester) async {
        await tester.pumpWidget(_lot436host(Center(
          child: StatusBadge(
            icon: Icons.lock,
            label: 'Protégé',
            palette: editorPalette(false),
            tone: kRedPrimary,
            fill: editorPalette(false).accentSoft,
          ),
        )));
        final text = tester.widget<Text>(find.text('Protégé'));
        expect(text.style?.fontWeight, FontWeight.w600);
        /* Lot 607: the ink-centred line lands on the physical grid
           of the running window ( snappedInkHeight of
           core/pixel_snap.dart ), the bare factor walked before. */
        expect(text.style?.height,
            snappedInkHeight(kFsMicro, tester.view.devicePixelRatio));
        final box = tester
            .widgetList<Container>(find.descendant(
                of: find.byType(StatusBadge), matching: find.byType(Container)))
            .first;
        final deco = box.decoration! as BoxDecoration;
        expect((deco.border! as Border).top.color, kRedPrimary);
        expect(tester.getSize(find.byWidget(box)).height, kStatusBadgeH);
      });
  });

  group('Lot 437', () {
    // original file: pdf_lot437_test.dart
    /* Lot 437: the shared modules of the chrome and the last finitions
       Olivier asked for on the screenshots of Acrobat: the ONE badge of
       the app ( shared/ink_badge.dart: semibold 600, a 1 px frame in the
       tone of the family, the words centred on both axes, the compact M
       of a document tab ) and the ONE search field ( shared/search_bar.dart,
       the invite and the words on one line, the caret of the empty active
       box, the frame colour of the comments box ), the digits of the
       status bar centred on both axes by construction, the reply flow of
       the comments panel ( the Reply button hides while its composer
       reads five lines ), the centred initials of the avatars and the
       stronger bands of the stage shadow.
       SPDX-License-Identifier: MIT. */

      TestWidgetsFlutterBinding.ensureInitialized();

      /* ------------------------------------------- the shared badge */

      test('the compact word of a badge: the first letter when the script '
          'carries a case, a bullet otherwise', () {
        expect(badgeShortLabel('Modifié'), 'M');
        expect(badgeShortLabel('modified'), 'M');
        expect(badgeShortLabel('изменён'), 'И');
        expect(badgeShortLabel('Τροποποιημένο'), 'Τ');
        expect(badgeShortLabel('修改'), '•');
        expect(badgeShortLabel('معدّل'), '•');
        expect(badgeShortLabel(''), '•');
      });

      testWidgets('the shared badge: semibold, framed, centred on both axes',
          (tester) async {
        final p = editorPalette(false);
        await tester.pumpWidget(_lot437host(Center(
          child: InkBadge(
            label: 'Modifié',
            short: 'M',
            tone: kRedPrimary,
            fill: p.accentSoft,
            ink: p.accent,
          ),
        )));
        /* the compact word rides the pill, the tooltip keeps the sentence */
        expect(find.text('M'), findsOneWidget);
        expect(tester.widget<Tooltip>(find.byType(Tooltip)).message, 'Modifié');
        final text = tester.widget<Text>(find.text('M'));
        expect(text.style?.fontWeight, FontWeight.w600);
        expect(text.style?.fontWeight, kBadgeWeight);
        /* Lot 607: the ink-centred line lands on the physical grid
           of the running window ( snappedInkHeight of
           core/pixel_snap.dart ), the bare factor walked before. */
        expect(text.style?.height,
            snappedInkHeight(kFsMicro, tester.view.devicePixelRatio));
        expect(text.style?.fontSize, kFsMicro);
        final box = tester
            .widgetList<Container>(find.descendant(
                of: find.byType(InkBadge), matching: find.byType(Container)))
            .firstWhere((c) =>
                c.decoration is BoxDecoration &&
                (c.decoration! as BoxDecoration).border != null);
        final deco = box.decoration! as BoxDecoration;
        expect((deco.border! as Border).top.color, kRedPrimary);
        expect((deco.border! as Border).top.width, 1);
        final boxRect = tester.getRect(find.byWidget(box));
        expect(boxRect.height, 18);
        final row = tester.widget<Row>(find.descendant(
            of: find.byWidget(box), matching: find.byType(Row)));
        expect(row.crossAxisAlignment, CrossAxisAlignment.center);
        /* the words sit on the middle of the pill on both axes */
        final textRect = tester.getRect(find.text('M'));
        expect((textRect.center.dy - boxRect.center.dy).abs(), lessThan(0.5));
        expect((textRect.center.dx - boxRect.center.dx).abs(), lessThan(0.5));
      });

      testWidgets('the tab wears the compact M of the modified badge',
          (tester) async {
        final tr = Translator('fr');
        await tester.pumpWidget(_lot437host(DocTabs(
          translator: tr,
          dark: false,
          docs: const [DocTabData('/a.pdf', 'a.pdf', modified: true)],
          active: 0,
          onSelect: (_) {},
          onClose: (_) {},
          onAdd: () {},
        )));
        final badge = tester.widget<InkBadge>(find.descendant(
            of: find.byType(DocTabs), matching: find.byType(InkBadge)));
        expect(badge.short, 'M');
        expect(badge.label, tr.t('pdf-v2-badge-modified'));
        expect(badge.tone, kRedPrimary);
        expect(find.text('M'), findsOneWidget);
        expect(find.text(tr.t('pdf-v2-badge-modified')), findsNothing);
      });

      /* ---------------------------------------- the shared search field */

      testWidgets('the shared field: one line for the invite and the words, '
          'a caret for the empty box, the frame colour of the caller',
          (tester) async {
        final ctl = TextEditingController();
        final focus = FocusNode();
        var frameTaps = 0;
        const border = Color(0xFF6B7280);
        await tester.pumpWidget(_lot437host(Center(
          child: SizedBox(
            width: 600,
            child: SearchBarTemplate(
              controller: ctl,
              focusNode: focus,
              hint: 'Rechercher dans les commentaires',
              fill: Colors.white,
              border: border,
              ink: Colors.black,
              muted: Colors.grey,
              height: 24,
              width: double.infinity,
              radius: 7,
              padH: 8,
              fontSize: 10.5,
              icon: Icons.search,
              iconSize: 11,
              onTap: () => frameTaps++,
            ),
          ),
        )));
        /* the frame wears the colour the caller passes */
        final frame = tester
            .widgetList<Container>(find.descendant(
                of: find.byType(SearchBarTemplate),
                matching: find.byType(Container)))
            .firstWhere((c) =>
                c.decoration is BoxDecoration &&
                (c.decoration! as BoxDecoration).border != null);
        final deco = frame.decoration! as BoxDecoration;
        expect((deco.border! as Border).top.color, border);
        /* lot 441: the invite rides inside the field: the decorator sits
           the hint on the very baseline of the words, the two boxes read
           the same top and the same height */
        final hint = tester.getRect(find.text('Rechercher dans les commentaires'));
        final words = tester.getRect(find.byType(EditableText));
        expect((hint.top - words.top).abs(), lessThan(0.5));
        expect((hint.height - words.height).abs(), lessThan(0.5));
        final field = tester.widget<TextField>(find.byType(TextField));
        /* lot 456: the bar of the conjugations rides its natural
           line: no strut, no forced height, no explicit caret ( the
           words of the machine of Olivier read centred there since
           the first day ) */
        expect(field.strutStyle, isNull);
        expect(field.style?.height, isNull);
        expect(field.cursorHeight, isNull);
        /* a tap on the frame wakes the field: the caret blinks in an
           empty box */
        await tester.tapAt(
            tester.getTopLeft(find.byType(SearchBarTemplate)) +
                const Offset(3, 12));
        await tester.pump();
        expect(frameTaps, 1);
        expect(focus.hasFocus, isTrue);
        expect(ctl.text.isEmpty, isTrue);
      });

      testWidgets('the box of the bar walks the shared field, with the frame '
          'colour of the comments box', (tester) async {
        final tr = Translator('fr');
        final p = editorPalette(false);
        final focus = FocusNode();
        final actions = _lot437FakeActions();
        await tester.pumpWidget(_lot437host(Center(
          child: SizedBox(
            width: 600,
            child: TitleSearchBox(
              translator: tr,
              palette: p,
              actions: actions,
              focusNode: focus,
              width: 600,
            ),
          ),
        )));
        /* the frame of the bar reads the frame of the comments search box */
        final frame = tester
            .widgetList<Container>(find.descendant(
                of: find.byType(TitleSearchBox),
                matching: find.byType(Container)))
            .firstWhere((c) =>
                c.decoration is BoxDecoration &&
                (c.decoration! as BoxDecoration).border != null);
        final deco = frame.decoration! as BoxDecoration;
        expect((deco.border! as Border).top.color, threadButtonBorder(false, p));
        /* lot 441: the invite rides inside the field: the words centre in
           the frame, the hint shares their very baseline */
        final box = tester.getRect(find.byType(TitleSearchBox));
        expect(box.height, kTitleSearchHeight);
        final words = tester.getRect(find.byType(EditableText));
        expect((words.center.dy - box.center.dy).abs(), lessThan(0.5));
        final hint = tester.getRect(find.text('Rechercher dans le document'));
        expect((hint.top - words.top).abs(), lessThan(0.5));
        expect((hint.height - words.height).abs(), lessThan(0.5));
        final field = tester.widget<TextField>(find.byType(TextField));
        /* lot 456: the title search rides the bar of the conjugations
           too: no explicit caret, no strut, the natural line */
        expect(field.cursorHeight, isNull);
        expect(field.strutStyle, isNull);
        /* a tap on the frame wakes the search and the field itself */
        await tester.tapAt(
            tester.getTopLeft(find.byType(TitleSearchBox)) + const Offset(3, 12));
        await tester.pump();
        expect(actions.calls, contains('search'));
        expect(focus.hasFocus, isTrue);
      });

      /* --------------------------------------------- the status bar */

      testWidgets('the digits of the status field fill the inner box and sit '
          'on its middle, on both axes', (tester) async {
        await tester.pumpWidget(_lot437host(Center(
          child: StatusNumberField(
            palette: editorPalette(false),
            width: 34,
            value: '1',
            min: 1,
            max: 9,
            onApply: (_) {},
          ),
        )));
        final field = tester.getRect(find.byType(StatusNumberField));
        expect(field.width, 34);
        expect(field.height, kStatusFieldH);
        final words = tester.getRect(find.byType(EditableText));
        expect(words.width, closeTo(32, 0.5));
        expect((words.center.dx - field.center.dx).abs(), lessThan(0.5));
        expect((words.center.dy - field.center.dy).abs(), lessThan(0.5));
        final tf = tester.widget<TextField>(find.byType(TextField));
        /* lot 456: the digits ride the natural line of the bar too */
        expect(tf.strutStyle, isNull);
        expect(tf.style?.height, isNull);
      });

      /* ------------------------------------------- the comments panel */

      testWidgets('the panel: the shared search box, the centred filter '
          'labels, the reply flow, the centred avatar', (tester) async {
        final tr = Translator('fr');
        final p = editorPalette(false);
        final s = CommentThreadsStore(author: 'Olivier');
        final t = s.openOrCreate(
            markUid: 1,
            kind: PdfThreadKind.highlight,
            color: 0xffdc2626,
            page: 3,
            quote: 'trente (30) jours',
            now: DateTime(2026, 12, 15, 9, 40));
        s.sendRoot(t.id, 'Le client a déjà accepté trente jours.');
        final sent = <List<dynamic>>[];
        await tester.pumpWidget(_lot437host(CommentThreadsPanel(
          dark: false,
          translator: tr,
          threads: s.threads,
          selfAuthor: 'Olivier',
          hasDocument: true,
          actions: CommentPanelActions(
            onReply: (threadId, messageId, text) =>
                sent.add([threadId, messageId, text]),
          ),
        )));
        /* the search box of the panel IS the shared field, with the frame
           colour of the comments */
        final search =
            tester.widget<SearchBarTemplate>(find.byType(SearchBarTemplate));
        expect(search.border, threadButtonBorder(false, p));
        expect(search.hint, 'Rechercher dans les commentaires');
        /* the labels of the three filters sit on the middle of their
           frames ( Statut, Auteur, Page ) */
        final menus = find
            .byWidgetPredicate((w) => w is PopupMenuButton)
            .evaluate()
            .where((e) => find
                .descendant(
                    of: find.byWidget(e.widget),
                    matching: find.byIcon(Icons.keyboard_arrow_down_outlined))
                .evaluate()
                .isNotEmpty)
            .toList();
        expect(menus.length, 3);
        for (final e in menus) {
          final menuRect = tester.getRect(find.byWidget(e.widget));
          final label = find.descendant(
              of: find.byWidget(e.widget), matching: find.byType(Text));
          expect(label, findsOneWidget);
          final labelRect = tester.getRect(label);
          expect((labelRect.center.dy - menuRect.center.dy).abs(), lessThan(0.5),
              reason: 'the filter label is not centred in its frame');
        }
        /* the initials of the avatar sit on the middle of the circle */
        final avatar = find.descendant(
            of: find.byType(CommentThreadView),
            matching: find.byWidgetPredicate((w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration! as BoxDecoration).shape == BoxShape.circle));
        expect(avatar, findsOneWidget);
        final avatarRect = tester.getRect(avatar);
        expect(avatarRect.width, 21);
        final initials = tester.getRect(find.text('OL'));
        expect((initials.center.dy - avatarRect.center.dy).abs(), lessThan(0.5));
        expect((initials.center.dx - avatarRect.center.dx).abs(), lessThan(0.5));
        /* the reply flow: the Reply button hides while its composer is
           open, the composer reads a fixed height of five lines */
        expect(find.text(tr.t('pdf-thread-reply')), findsOneWidget);
        await tester.tap(find.text(tr.t('pdf-thread-reply')));
        await tester.pump();
        expect(find.text(tr.t('pdf-thread-reply')), findsNothing);
        final composer = find.byWidgetPredicate(
            (w) => w is SizedBox && w.height == kComposerLines * kComposerLineH + 10);
        expect(composer, findsOneWidget);
        expect(tester.getRect(composer).height, kComposerLines * kComposerLineH + 10);
        /* Enregistrer walks the words and brings the button back */
        await tester.enterText(
            find.widgetWithText(TextField, tr.t('pdf-thread-reply-hint')),
            'les mots de la reponse');
        await tester.tap(find.text(tr.t('pdf-thread-save')));
        await tester.pump();
        expect(sent, [
          [t.id, t.root.id, 'les mots de la reponse']
        ]);
        expect(find.text(tr.t('pdf-thread-reply')), findsOneWidget);
        /* Annuler brings it back too */
        await tester.tap(find.text(tr.t('pdf-thread-reply')));
        await tester.pump();
        expect(find.text(tr.t('pdf-thread-reply')), findsNothing);
        await tester.tap(find.text(tr.t('pdf-thread-cancel')));
        await tester.pump();
        expect(find.text(tr.t('pdf-thread-reply')), findsOneWidget);
        expect(sent.length, 1);
      });

      /* --------------------------------------------- the stage shadow */
      /* lot 455: the band of the stage walked out ( Olivier asked the
         uniform ground of the window ), the module and its test
         walked with it */
  });

  group('Lot 438', () {
    // original file: pdf_lot438_test.dart
    /* Lot 438: the two repairs of the ONE search field of the editor,
       both born on the real machine of Olivier. The words of the
       comments box lost their input at the FIRST letter: the invite
       kept the first slot of the stack, the words the second, and
       Flutter rebuilt the words from scratch when the invite walked
       out, the element, the connection and the caret died with it.
       The caret of the box of the title bar never showed: the focus
       hid the invite, the same swap ate the words. The suite walks the
       regression: the words keep their ELEMENT, their connection and
       their focus when the invite walks out, the second letter lands
       without a new tap, and the line of the words reads the
       ink-centred height of the charter.
       SPDX-License-Identifier: MIT. */

      TestWidgetsFlutterBinding.ensureInitialized();

      testWidgets('the words keep their element and their input when the '
          'invite walks out: the second letter lands without a new tap',
          (tester) async {
        final ctl = TextEditingController();
        final focus = FocusNode();
        await tester.pumpWidget(_lot438host(Center(
          child: SizedBox(
            width: 600,
            child: SearchBarTemplate(
              controller: ctl,
              focusNode: focus,
              hint: 'Rechercher dans les commentaires',
              fill: Colors.white,
              border: Colors.grey,
              ink: Colors.black,
              muted: Colors.grey,
              height: 24,
              width: double.infinity,
              radius: 7,
              padH: 8,
              fontSize: 10.5,
              icon: Icons.search,
              iconSize: 11,
            ),
          ),
        )));
        /* lot 456: the words ride the natural line of the bar of the
           conjugations, no strut, no forced height */
        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.style?.height, isNull);
        expect(field.strutStyle, isNull);
        /* the user taps the box itself ( the line is 11.8 px tall,
           a blind offset rides under it ), the caret wakes */
        await tester.tap(find.byType(TextField));
        await tester.pump();
        expect(focus.hasFocus, isTrue);
        final wordsBefore = tester.element(find.byType(EditableText));
        /* the FIRST letter walks the invite out: the words keep their
           element, their connection and their focus */
        await tester.enterText(find.byType(TextField), 'a');
        await tester.pump();
        /* lot 441: the invite walks out with the fade of the decorator */
        await tester.pump(const Duration(milliseconds: 500));
        expect(ctl.text, 'a');
        expect(find.text('Rechercher dans les commentaires'), findsNothing);
        expect(tester.element(find.byType(EditableText)), same(wordsBefore));
        expect(focus.hasFocus, isTrue);
        /* the SECOND letter lands without a new tap: the input stayed
           alive, the caret never died at the first letter */
        await tester.enterText(find.byType(TextField), 'ab');
        await tester.pump();
        expect(ctl.text, 'ab');
        expect(focus.hasFocus, isTrue);
      });

      testWidgets('the box of the bar: the caret survives the focus that '
          'hides the invite', (tester) async {
        final tr = Translator('fr');
        final ctl = TextEditingController();
        final focus = FocusNode();
        final actions = _lot438FakeActions();
        await tester.pumpWidget(_lot438host(Center(
          child: SizedBox(
            width: 600,
            child: TitleSearchBox(
              translator: tr,
              palette: editorPalette(false),
              actions: actions,
              controller: ctl,
              focusNode: focus,
              width: 600,
            ),
          ),
        )));
        final wordsBefore = tester.element(find.byType(EditableText));
        /* the tap of the frame wakes the search AND the field: the focus
           hides the invite ( hideHintOnFocus ), the words keep their
           element and their focus, the caret blinks alone in the empty
           box */
        await tester.tapAt(
            tester.getTopLeft(find.byType(TitleSearchBox)) + const Offset(3, 12));
        await tester.pump();
        expect(actions.calls, contains('search'));
        expect(find.text('Rechercher dans le document'), findsNothing);
        expect(focus.hasFocus, isTrue);
        expect(tester.element(find.byType(EditableText)), same(wordsBefore));
        /* the words land without a new tap */
        await tester.enterText(find.byType(TextField), 'abc');
        await tester.pump();
        expect(ctl.text, 'abc');
        expect(focus.hasFocus, isTrue);
      });
  });

  group('Lot 439', () {
    // original file: pdf_lot439_test.dart
    /* Lot 439: the measured ink-centring of the small fields. The suite
       walks the helper ( whole pixels, a sane bound, the probe of the
       empty field ) and the fields that read it: the shared search
       field translates its line by the measured answer of its own
       words, and the ink keeps the middle of the frame once the shift
       lands. Lot 440: the status field rides the bare line box of its
       style ( no strut, no shift ), the search field measures the way
       the invite does.
       Lot 441: the invite of the search field rides INSIDE the field
       ( InputDecoration.hintText ): the overlay of the measured shifts
       walks out, the decorator sits the hint on the very baseline of
       the words.
       SPDX-License-Identifier: MIT. */

      TestWidgetsFlutterBinding.ensureInitialized();

      /* lot 456: the probe of the ink walked out ( shared/ink_center.dart
         walked with the framed box it served ), the bar of the
         conjugations needs no measurement */

      testWidgets('the status field rides the bare line box, the digits '
          'keep the middle of the frame', (tester) async {
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: Center(
                    child: StatusNumberField(
                        palette: editorPalette(false),
                        width: 34,
                        value: '1',
                        min: 1,
                        max: 9,
                        onApply: (_) {})))));
        final field = tester.getRect(find.byType(StatusNumberField));
        final words = tester.getRect(find.byType(EditableText));
        /* lot 440: no strut, no measured shift: the line box centres in
           the frame, the digits sit on its middle by construction */
        expect((words.center.dy - field.center.dy).abs(), lessThan(0.5));
        expect((words.center.dx - field.center.dx).abs(), lessThan(0.5));
        final tf = tester.widget<TextField>(find.byType(TextField));
        /* lot 456: the digits ride the natural line of the bar too */
        expect(tf.strutStyle, isNull);
      });

      testWidgets('the invite of the search field rides inside the field, '
          'the words and it share one baseline', (tester) async {
        final ctl = TextEditingController();
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: Center(
                    child: SizedBox(
                        width: 600,
                        child: SearchBarTemplate(
                          controller: ctl,
                          hint: 'Rechercher dans les commentaires',
                          fill: Colors.white,
                          border: Colors.grey,
                          ink: Colors.black,
                          muted: Colors.grey,
                          height: 24,
                          fontSize: 10.5,
                          radius: 7,
                          padH: 8,
                          icon: Icons.search,
                          iconSize: 11))))));
        /* lot 441: the overlay of the measured shifts walks out, the
           invite lives in the decoration of the field itself */
        expect(
            find.descendant(
                of: find.byType(SearchBarTemplate),
                matching: find.byType(Transform)),
            findsNothing);
        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.decoration?.hintText, 'Rechercher dans les commentaires');
        /* the hint and the words share the very baseline of the field: the
           InputDecorator of the framework sits them together, and the
           baseline of an editable answers the very text painter of a
           paragraph ( the two boxes read the same top and the same
           height, their baselines are the same by construction ) */
        final hint = tester.getRect(find.text('Rechercher dans les commentaires'));
        final words = tester.getRect(find.byType(EditableText));
        expect((hint.top - words.top).abs(), lessThan(0.5));
        expect((hint.height - words.height).abs(), lessThan(0.5));
        /* the line box of the words keeps the middle of the frame */
        final frame = tester.getRect(find.byType(SearchBarTemplate));
        expect((words.center.dy - frame.center.dy).abs(), lessThan(0.5));
      });
  });

  group('Lot 440', () {
    // original file: pdf_lot440_test.dart
    /* Lot 440: the words ride the very path of the invite. Lot 441: the
       invite rides INSIDE the field ( InputDecoration.hintText ): the
       suite walks the two fields — the search field sits its words on
       the very baseline of its invite ( one renderer, no overlay, the
       element of the words survives the letters ), and the digits of
       the status field sit on the middle of their frame through the
       bare line box of their style.
       Lot 456: the framed boxes walk the search bar of the conjugations (
       ui/shared/search_bar.dart ): no strut, no measured shift, no
       forced height, the natural line of the font carries the words
       and the invite on one baseline.
       SPDX-License-Identifier: MIT. */

      TestWidgetsFlutterBinding.ensureInitialized();

      testWidgets('the words of the search field sit on the very baseline '
          'of the invite, whatever the letters', (tester) async {
        final ctl = TextEditingController();
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: Center(
                    child: SizedBox(
                        width: 600,
                        child: SearchBarTemplate(
                          controller: ctl,
                          hint: 'Rechercher dans les commentaires',
                          fill: Colors.white,
                          border: Colors.grey,
                          ink: Colors.black,
                          muted: Colors.grey,
                          height: 24,
                          fontSize: 10.5,
                          radius: 7,
                          padH: 8,
                          iconSize: 11))))));
        /* lot 441: the invite rides inside the field, no overlay parts
           the words from it; lot 456: the bar of the conjugations
           rides the natural line of its font, no strut, no forced
           height, no lift */
        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.strutStyle, isNull);
        expect(field.style?.height, isNull);
        expect(field.decoration?.hintText, 'Rechercher dans les commentaires');
        /* the invite and the words share the very baseline of the field:
           the InputDecorator of the framework sits them together, and the
           baseline of an editable answers the very text painter of a
           paragraph ( the two boxes read the same top and the same
           height, their baselines are the same by construction ) */
        final hint = tester.getRect(find.text('Rechercher dans les commentaires'));
        final seat = tester.getRect(find.byType(EditableText));
        expect((hint.top - seat.top).abs(), lessThan(0.5));
        expect((hint.height - seat.height).abs(), lessThan(0.5));
        /* the line box of the words centres in the frame */
        final frame = tester.getRect(find.byType(SearchBarTemplate));
        expect((seat.center.dy - frame.center.dy).abs(), lessThan(0.5));
        /* the first letters walk the invite out, the words keep their
           element and sit where the invite sat */
        final wordsBefore = tester.element(find.byType(EditableText));
        await tester.enterText(find.byType(TextField), 'Abg');
        await tester.pump();
        /* lot 441: the invite walks out with the fade of the decorator */
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.element(find.byType(EditableText)), same(wordsBefore));
        expect(find.text('Rechercher dans les commentaires'), findsNothing);
        final words = tester.getRect(find.byType(EditableText));
        expect((words.center.dy - seat.center.dy).abs(), lessThan(0.5));
      });

      testWidgets('the digits of the status field sit on the middle of '
          'their frame through the bare line box', (tester) async {
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: Center(
                    child: StatusNumberField(
                        palette: editorPalette(false),
                        width: 34,
                        value: '1',
                        min: 1,
                        max: 9,
                        onApply: (_) {})))));
        final field = tester.getRect(find.byType(StatusNumberField));
        final words = tester.getRect(find.byType(EditableText));
        expect((words.center.dx - field.center.dx).abs(), lessThan(0.5));
        expect((words.center.dy - field.center.dy).abs(), lessThan(0.5));
        final tf = tester.widget<TextField>(find.byType(TextField));
        /* lot 456: the digits ride the natural line of the bar too */
        expect(tf.strutStyle, isNull);
        expect(tf.style?.height, isNull);
      });
  });

  group('Lot 450', () {
    // original file: pdf_lot450_test.dart
    /* Lot 450: the hand tool rides the stage. The button of the hand
       arms the hand tool ( the old wire walked the select tool ), the
       drag of the mouse pans both axes under the hand or the middle
       button, the wheel glides through the shared smooth scroll
       instead of the native line jumps, Shift trades the axes, Ctrl +
       wheel zooms on the point under the pointer, and the touch keeps
       its native drag with its fling physics.
       SPDX-License-Identifier: MIT. */

    PdfViewer _stage(Translator tr,
        {int layout = 2,
        double zoom = 100,
        String tool = 'select',
        void Function(double)? onPinch}) =>
        PdfViewer(
          translator: tr,
          dark: false,
          layout: layout,
          zoomPercent: zoom,
          pageCount: 3,
          currentPage: 1,
          onPage: (_) {},
          pageOf: (page) => Container(color: Colors.grey),
          onOpen: () {},
          tool: tool,
          onPinchSettle: onPinch,
        );
    Future<void> _pump(WidgetTester tester, Widget child) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
      await tester.pumpAndSettle();
    }
    /* the offset of the scrollable of one axis of the stage */
    double _offset(WidgetTester tester, Axis axis) {
      for (final e in find.byType(Scrollable).evaluate()) {
        if (e is StatefulElement) {
          final st = e.state;
          if (st is ScrollableState && st.position.axis == axis) {
            return st.position.pixels;
          }
        }
      }
      throw StateError('the stage owns no scrollable on the $axis axis');
    }
    /* lot 465: the cran of the wheel reads the window ( the
       percent-based scrolling of the browsers ), the tests walk the
       same ratio the viewer reads */
    double _viewport(WidgetTester tester, Axis axis) {
      for (final e in find.byType(Scrollable).evaluate()) {
        if (e is StatefulElement) {
          final st = e.state;
          if (st is ScrollableState && st.position.axis == axis) {
            return st.position.viewportDimension;
          }
        }
      }
      throw StateError('the stage owns no scrollable on the $axis axis');
    }
    double _cran(WidgetTester tester, Axis axis, double delta) =>
        delta * _viewport(tester, axis) * kWheelNotchFrac / kWheelCranRefPx;

      test('the ctrl + wheel target walks one notch inside the bounds', () {
        expect(wheelZoomTarget(100, kWheelZoomStep), closeTo(110, 0.01));
        /* lot 609: the ceiling walks to 1000 % ( ADR 0017 ), the
           clamp pins its new bound */
        expect(wheelZoomTarget(1000, kWheelZoomStep), 1000);
        expect(wheelZoomTarget(25, 1.0 / kWheelZoomStep), 25);
        expect(wheelZoomTarget(100, 1.0 / kWheelZoomStep),
            closeTo(90.9, 0.01));
      });

      /* the continuous list seats the first page under the top padding:
         the reveal of the open walks the offset to 16 before every
         gesture, the tests read their travels from that seat */
      testWidgets('the hand drags the stage with the mouse', (tester) async {
        final tr = Translator('fr');
        await _pump(tester, _stage(tr, tool: 'hand'));
        final base = _offset(tester, Axis.vertical);
        final g = await tester.startGesture(
            tester.getCenter(find.byType(PdfViewer)),
            kind: PointerDeviceKind.mouse,
            buttons: kPrimaryButton);
        await tester.pump();
        await g.moveBy(const Offset(0, -150));
        await tester.pump();
        expect(_offset(tester, Axis.vertical), closeTo(base + 150, 0.5));
        await g.moveBy(const Offset(0, -90));
        await tester.pump();
        expect(_offset(tester, Axis.vertical), closeTo(base + 240, 0.5));
        await g.up();
        await tester.pump();
        /* the pan never animates, the stage stays where the hand left it */
        expect(_offset(tester, Axis.vertical), closeTo(base + 240, 0.5));
      });

      testWidgets('the middle button pans under every tool', (tester) async {
        final tr = Translator('fr');
        await _pump(tester, _stage(tr)); /* the select tool */
        final base = _offset(tester, Axis.vertical);
        final g = await tester.startGesture(
            tester.getCenter(find.byType(PdfViewer)),
            kind: PointerDeviceKind.mouse,
            buttons: kMiddleMouseButton);
        await tester.pump();
        await g.moveBy(const Offset(0, -100));
        await tester.pump();
        expect(_offset(tester, Axis.vertical), closeTo(base + 100, 0.5));
        await g.up();
        await tester.pump();
      });

      testWidgets('the plain tools never pan with the mouse', (tester) async {
        final tr = Translator('fr');
        await _pump(tester, _stage(tr)); /* the select tool */
        final base = _offset(tester, Axis.vertical);
        final g = await tester.startGesture(
            tester.getCenter(find.byType(PdfViewer)),
            kind: PointerDeviceKind.mouse,
            buttons: kPrimaryButton);
        await tester.pump();
        await g.moveBy(const Offset(0, -200));
        await tester.pump();
        expect(_offset(tester, Axis.vertical), base);
        await g.up();
        await tester.pump();
      });

      testWidgets('the touch keeps its native drag under the hand',
          (tester) async {
        final tr = Translator('fr');
        await _pump(tester, _stage(tr, tool: 'hand'));
        final base = _offset(tester, Axis.vertical);
        /* the drag of the test walks the slop of the touch first, the
           way a finger does: the native drag alone answers, the hand
           never doubles the travel */
        await tester.drag(find.byType(ListView), const Offset(0, -200));
        await tester.pumpAndSettle();
        final offset = _offset(tester, Axis.vertical);
        expect(offset, greaterThan(base + 150));
        expect(offset, lessThan(base + 260));
      });

      testWidgets('the wheel glides instead of jumping', (tester) async {
        final tr = Translator('fr');
        await _pump(tester, _stage(tr));
        final base = _offset(tester, Axis.vertical);
        /* lot 465: the cran reads the window, the 120 of the OS walks
           the ratio of the visible height of the stage */
        final cran = _cran(tester, Axis.vertical, 120);
        await tester.sendEventToBinding(PointerScrollEvent(
          position: tester.getCenter(find.byType(PdfViewer)),
          scrollDelta: const Offset(0, 120),
        ));
        await tester.pump();
        /* the glide runs, the offset has not landed yet */
        expect(_offset(tester, Axis.vertical), lessThan(base + cran));
        await tester.pumpAndSettle();
        expect(_offset(tester, Axis.vertical), closeTo(base + cran, 0.5));
      });

      testWidgets('shift trades the wheel to the horizontal axis',
          (tester) async {
        final tr = Translator('fr');
        await _pump(tester, _stage(tr, layout: 0, zoom: 400));
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        /* lot 465: the shift trades the axes before the window walks
           its own cran, the horizontal travel reads the ratio of the
           visible width */
        final cran = _cran(tester, Axis.horizontal, 100);
        await tester.sendEventToBinding(PointerScrollEvent(
          position: tester.getCenter(find.byType(PdfViewer)),
          scrollDelta: const Offset(0, 100),
        ));
        await tester.pumpAndSettle();
        expect(_offset(tester, Axis.horizontal), closeTo(cran, 0.5));
        expect(_offset(tester, Axis.vertical), 0);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      });

      testWidgets('ctrl + wheel zooms on the point under the pointer',
          (tester) async {
        final tr = Translator('fr');
        var zoom = 100.0;
        await _pump(
            tester,
            StatefulBuilder(
              builder: (context, setState) => _stage(tr,
                  zoom: zoom, onPinch: (p) => setState(() => zoom = p)),
            ));
        final base = _offset(tester, Axis.vertical);
        final topLeft = tester.getTopLeft(find.byType(PdfViewer));
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendEventToBinding(PointerScrollEvent(
          position: topLeft + const Offset(200, 150),
          scrollDelta: const Offset(0, -120),
        ));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(zoom, closeTo(110, 0.01));
        /* ( base + 150 ) * 1.1 - 150: the point under the pointer
           stayed put on screen */
        expect(_offset(tester, Axis.vertical),
            closeTo((base + 150) * 1.1 - 150, 0.5));
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      });

      test('the sources carry the wiring of the lot', () {
        String src(String p) =>
            File(p).readAsStringSync().replaceAll('\r\n', '\n');
        /* the hand button arms the hand tool, the old wire walked the
           select tool */
        final screen = _screenSource();
        final at = screen.indexOf("case 'b_hand':");
        expect(at, greaterThanOrEqualTo(0));
        expect(
            screen.substring(at, at + 200), contains("_setTool('hand');"));
        expect(
            screen.contains(
                "case 'b_hand':\n      case 'b_select':\n        _setTool('select');"),
            isFalse);
        expect(screen.contains('tool: s.tool.value,'), isTrue);
        /* the viewer: the pan of the hand and the middle button, the
           deep wheel listener of both layouts, the glide, the shift
           and the ctrl + wheel zoom */
        final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart') +
            src('lib/pdf_editor/ui/viewer/pdf_viewer_state.dart');
        expect(viewer.contains('kMiddleMouseButton'), isTrue);
        expect(viewer.contains('SystemMouseCursors.grabbing'), isTrue);
        expect(viewer.contains('pointerSignalResolver.register'), isTrue);
        /* lot 501: the viewer delegates the wheel to one axis controller. */
        expect(viewer.contains('WheelScrollAxis'), isTrue);
        expect(viewer.contains('Ticker('), isFalse);
        expect(viewer.contains('isShiftPressed'), isTrue);
        expect(viewer.contains('isControlPressed'), isTrue);
        expect(viewer.contains('wheelZoomTarget'), isTrue);
        expect(viewer.split('onPointerSignal: _onWheelSignal').length, 3);
        /* the marks layer defers its cursor to the hand of the viewer */
        final overlay = src('lib/pdf_editor/ui/viewer/marks_overlay_state.dart');
        expect(
            overlay.contains("widget.tool == 'hand' ? MouseCursor.defer"),
            isTrue);
        /* the hand reads its own label, the freehand is the pencil */
        final chip = src('lib/pdf_editor/ui/statusbar/tool_chip.dart');
        expect(chip.contains("'pdf-pages-tool-hand'"), isTrue);
        final home = src('lib/pdf_editor/ui/ribbon/home/home_buttons.dart');
        expect(home.contains("'pdf-pages-tool-hand'"), isTrue);
      });
  });

  group('Lot 451', () {
    // original file: pdf_lot451_test.dart
    /* Lot 451: the wheel glide is a critically damped spring ( the docs
       of the framework answer a wheel notch with an instant jump and
       every animateTo restarts its curve from the current position, so
       the old per-notch easeOut jerked on chained notches ): the
       notches accumulate into a moving target and the velocity carries
       across them. The continuous layout scrolls on both axes, a page
       wider than the window walks to the right instead of being clamped
       ( the clamp stretched the white box and left the bitmap at the
       top of it ). The rendered page fills its box and leaves the image
       cache when the zoom moves ( at 370 % one page decodes to ~40 MB ).
       The search field takes its natural line height, the Align centres
       it in the frame whatever the text scaler of the system.
       SPDX-License-Identifier: MIT. */

    PdfViewer _stage(Translator tr,
        {int layout = 2,
        double zoom = 100,
        String tool = 'select',
        void Function(double)? onPinch}) =>
        PdfViewer(
          translator: tr,
          dark: false,
          layout: layout,
          zoomPercent: zoom,
          pageCount: 3,
          currentPage: 1,
          onPage: (_) {},
          pageOf: (page) => Container(color: Colors.grey),
          onOpen: () {},
          tool: tool,
          onPinchSettle: onPinch,
        );
    Future<void> _pump(WidgetTester tester, Widget child) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
      await tester.pumpAndSettle();
    }
    /* the offset of the scrollable of one axis of the stage */
    double _offset(WidgetTester tester, Axis axis) {
      for (final e in find.byType(Scrollable).evaluate()) {
        if (e is StatefulElement) {
          final st = e.state;
          if (st is ScrollableState && st.position.axis == axis) {
            return st.position.pixels;
          }
        }
      }
      throw StateError('the stage owns no scrollable on the $axis axis');
    }
    /* lot 465: the cran of the wheel reads the window ( the
       percent-based scrolling of the browsers ), the tests walk the
       same ratio the viewer reads */
    double _viewport(WidgetTester tester, Axis axis) {
      for (final e in find.byType(Scrollable).evaluate()) {
        if (e is StatefulElement) {
          final st = e.state;
          if (st is ScrollableState && st.position.axis == axis) {
            return st.position.viewportDimension;
          }
        }
      }
      throw StateError('the stage owns no scrollable on the $axis axis');
    }
    double _cran(WidgetTester tester, Axis axis, double delta) =>
        delta * _viewport(tester, axis) * kWheelNotchFrac / kWheelCranRefPx;

      testWidgets('chained wheel notches glide to the accumulated target',
          (tester) async {
        final tr = Translator('fr');
        await _pump(tester, _stage(tr));
        final base = _offset(tester, Axis.vertical);
        final center = tester.getCenter(find.byType(PdfViewer));
        /* lot 465: the cran reads the window, the two notches of 60
           pour their rescaled crans into the same moving target */
        final total = 2 * _cran(tester, Axis.vertical, 60);
        await tester.sendEventToBinding(PointerScrollEvent(
          position: center,
          scrollDelta: const Offset(0, 60),
        ));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.sendEventToBinding(PointerScrollEvent(
          position: center,
          scrollDelta: const Offset(0, 60),
        ));
        await tester.pump();
        /* the glide runs, the offset has not landed yet */
        expect(_offset(tester, Axis.vertical), lessThan(base + total));
        await tester.pumpAndSettle();
        expect(_offset(tester, Axis.vertical), closeTo(base + total, 0.5));
      });

      testWidgets('the continuous list scrolls horizontally at high zoom',
          (tester) async {
        final tr = Translator('fr');
        /* layout 2 at 400 %: the page is 2856 px wide, the window 800,
           the list owns a horizontal scroll zone now ( the old road
           clamped every tile to the width of the window ) */
        await _pump(tester, _stage(tr, layout: 2, zoom: 400));
        final base = _offset(tester, Axis.vertical);
        /* lot 465: the cran reads the window, the 150 of the OS walks
           the ratio of the visible width of the list */
        final cran = _cran(tester, Axis.horizontal, 150);
        await tester.sendEventToBinding(PointerScrollEvent(
          position: tester.getCenter(find.byType(PdfViewer)),
          scrollDelta: const Offset(150, 0),
        ));
        await tester.pumpAndSettle();
        expect(_offset(tester, Axis.horizontal), closeTo(cran, 0.5));
        expect(_offset(tester, Axis.vertical), base);
      });

      test('the sources carry the wiring of the lot', () {
        String src(String p) =>
            File(p).readAsStringSync().replaceAll('\r\n', '\n');

        /* the viewer: the flywheel of the wheel ( lot 456 ), the deep
           wheel listener of both layouts, the horizontal scroll of the
           continuous layout */
        final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart') +
            src('lib/pdf_editor/ui/viewer/pdf_viewer_state.dart');
        final wheel = src('lib/pdf_editor/ui/viewer/wheel_scroll.dart');
        expect(wheel.contains('class WheelScrollAxis'), isTrue);
        expect(wheel.contains('wheelTarget'), isTrue);
        expect(viewer.contains('kWheelSpringK'), isFalse);
        expect(viewer.contains('Ticker('), isFalse);
        expect(viewer.contains('pointerSignalResolver.register'), isTrue);
        expect(viewer.split('onPointerSignal: _onWheelSignal').length, 3);
        /* both the two page layout and the continuous one scroll
           horizontally now */
        expect(viewer.split('scrollDirection: Axis.horizontal').length, 3);
        expect(viewer.contains('kWheelAnim'), isFalse);

        /* the screen: the rendered page fills its box, keyed on the
           scale of the zoom */
        final screen = _screenSource();
        expect(screen.contains('Positioned.fill(child: rendered)'), isTrue);
        expect(screen.contains("ValueKey('\${d.path}|\$page|\$scale')"),
            isTrue);

        /* the rendered page leaves the image cache when the zoom moves */
        final page = src('lib/pdf_editor/ui/viewer/rendered_page.dart');
        expect(page.contains('imageCache.evict'), isTrue);

        /* lot 456: the search bar of the conjugations carries the field
           now ( search_field.dart walked out ): no fixed unscaled line
           box any more */
        final field = src('lib/pdf_editor/ui/shared/search_bar.dart');
        expect(field.contains('height: lineBox'), isFalse);

        /* the app caps its image cache under the framework default */
        final main = src('lib/main.dart');
        expect(main.contains('imageCache.maximumSizeBytes'), isTrue);

        /* the CI answers the branch of the lot */
        final ci = src('.github/workflows/ci.yml');
        expect(ci.contains("'lot-*'"), isTrue);
      });
  });

  group('Lot 452', () {
    // original file: pdf_lot452_test.dart
    /* Lot 452: the debug runs tell what the viewer does, one timestamped
       line in design-debug.log next to the executable ( the house design
       log of the lot 244, the release never writes ): every notch of the
       wheel with the moving target of the spring, the landing of the
       glide, every zoom change, the render asks of the worker with their
       bytes, the evictions of the image cache with the budget left. The
       tests walk the wiring of the logs in the sources.
       SPDX-License-Identifier: MIT. */

      test('the sources carry the debug logs of the lot', () {
        String src(String p) =>
            File(p).readAsStringSync().replaceAll('\r\n', '\n');

        /* the viewer: the notch lines, the settle line, the zoom changes
           and the ctrl + wheel all ride the design log */
        final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart') +
            src('lib/pdf_editor/ui/viewer/pdf_viewer_state.dart');
        expect(viewer.contains('pdf_view_log.dart'), isTrue);
        expect(viewer.contains('viewer wheel notch'), isTrue);
        expect(viewer.contains('viewer wheel settle'), isTrue);
        expect(viewer.contains('viewer wheel ctrl+zoom'), isTrue);
        expect(viewer.contains('viewer wheel jump'), isTrue);
        expect(viewer.contains('viewer zoom '), isTrue);
        expect(viewer.contains('WheelScrollAxis'), isTrue);

        /* the rendered page: the render asks, the bytes of the answers,
           the evictions with the budget of the image cache */
        final page = src('lib/pdf_editor/ui/viewer/rendered_page.dart');
        expect(page.contains('render ask '), isTrue);
        expect(page.contains('render done '), isTrue);
        expect(page.contains('render evict '), isTrue);
        expect(page.contains('currentSizeBytes'), isTrue);

        /* the app logs its image cache cap at startup */
        final main = src('lib/main.dart');
        expect(main.contains('design_log.dart'), isTrue);
        expect(main.contains('image cache capped at'), isTrue);

        /* the CI answers the branch of the lot */
        final ci = src('.github/workflows/ci.yml');
        expect(ci.contains("'lot-*'"), isTrue);
      });
  });

  group('Lot 453', () {
    // original file: pdf_lot453_test.dart
    /* Lot 453: the fields of the editor ride the shared framed box ( the
       dimensions, the radius, the colors, the icon or not, the hint
       that leaves when the field is active ), and the wheel glide is
       cut in slices of at most 1/120 s with a first tick of dt zero,
       so a long frame glides instead of snapping ( the residual jerk
       of the first notch of a new gesture ).
       Lot 456: the framed box is the search bar of the conjugations
       now ( the copy of the verb search, ui/shared/search_bar.dart ),
       and the wheel glide is a flywheel: the speed decays by the
       exact exponential, the slice never overshoots.
       SPDX-License-Identifier: MIT. */

      testWidgets('the words sit on the middle of the frame', (tester) async {
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: Center(
                    child: SearchBarTemplate(
          controller: TextEditingController(),
          hint: 'Chercher',
          fill: Colors.white,
          border: Colors.grey,
          ink: Colors.black,
          muted: Colors.grey,
          height: 40,
          width: 200,
        )))));
        final box = tester.getRect(find.byType(SearchBarTemplate));
        final words = tester.getRect(find.byType(EditableText));
        /* the row of the bar centres the line, whatever the line box */
        expect(words.center.dy, closeTo(box.center.dy, 0.5));
        /* left aligned by default */
        expect(tester.widget<TextField>(find.byType(TextField)).textAlign,
            TextAlign.left);
      });

      testWidgets('the invite leaves when the field is active', (tester) async {
        final c = TextEditingController();
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: Center(
                    child: SearchBarTemplate(
          controller: c,
          hint: 'Chercher',
          fill: Colors.white,
          border: Colors.grey,
          ink: Colors.black,
          muted: Colors.grey,
          height: 28,
          width: 200,
          hideHintOnFocus: true,
        )))));
        expect(find.text('Chercher'), findsOneWidget);
        /* the field takes the focus: the invite walks out, the caret
           alone stays */
        await tester.tap(find.byType(TextField));
        await tester.pump();
        expect(find.text('Chercher'), findsNothing);
      });

      test('the sources carry the shared bar and the flywheel', () {
        String src(String p) =>
            File(p).readAsStringSync().replaceAll('\r\n', '\n');

        /* lot 456: the bar of the conjugations copied in the editor, the
           geometry, the colors, the invite inside the field; the old
           framed box and the measured ink walked out */
        final bar = src('lib/pdf_editor/ui/shared/search_bar.dart');
        expect(bar.contains('class SearchBarTemplate'), isTrue);
        expect(bar.contains('radius'), isTrue);
        expect(bar.contains('focusBorder'), isTrue);
        expect(bar.contains('hintText'), isTrue);
        expect(bar.contains('inkCenterShift'), isFalse);
        expect(bar.contains('strutStyle'), isFalse);
        expect(File('lib/shared/box_field.dart').existsSync(), isFalse,
            reason: 'the old framed box still sits in the tree');
        expect(File('lib/pdf_editor/ui/shared/search_field.dart').existsSync(),
            isFalse,
            reason: 'the old search field still sits in the tree');

        /* the numeric field rides the bar too ( digits only, centred ) */
        final number = src('lib/pdf_editor/ui/statusbar/number_field.dart');
        expect(number.contains('SearchBarTemplate('), isTrue);
        expect(number.contains('digitsOnly'), isTrue);

        /* lot 501: the animation duration lives in the wheel controller. */
        final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart') +
            src('lib/pdf_editor/ui/viewer/pdf_viewer_state.dart');
        final wheel = src('lib/pdf_editor/ui/viewer/wheel_scroll.dart');
        expect(wheel.contains('kWheelAnimationDuration'), isTrue);
        expect(viewer.contains('Ticker('), isFalse);

        /* the CI answers the branch of the lot */
        final ci = src('.github/workflows/ci.yml');
        expect(ci.contains("'lot-*'"), isTrue);
      });
  });

  group('Lot 454', () {
    // original file: pdf_lot454_test.dart
    /* Lot 454: the stage wears the window itself ( the grey wash of
       the canvas walks out, the pages sit on the blue of the window
       directly ), a page narrower than the window reads at its centre
       and the vertical scrollbar rides the right edge of the window (
       it rode the right edge of the page column before ), the
       continuous list keeps its tiles warm two pages beyond the
       window ( the bitmap of the next page renders and decodes while
       it still sits off screen, the hitch of the last notches of
       every glide walks out ), the wheel spring reads its elapsed in
       microseconds and settles under looser bounds, and the shared
       BoxField lifts the ink of its words the whole pixels the real
       font of the machine left it low ( the measured probe of
       ink_center.dart, the story of the lots 436-440 ).
       SPDX-License-Identifier: MIT. */

    PdfViewer _stage(Translator tr, {int layout = 2, double zoom = 100}) =>
        PdfViewer(
          translator: tr,
          dark: false,
          layout: layout,
          zoomPercent: zoom,
          pageCount: 3,
          currentPage: 1,
          onPage: (_) {},
          pageOf: (page) => SizedBox(key: ValueKey('page$page')),
          onOpen: () {},
        );
    Future<void> _pump(WidgetTester tester, Widget child) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
      await tester.pumpAndSettle();
    }

      testWidgets('a page narrower than the window reads at its centre',
          (tester) async {
        final tr = Translator('fr');
        /* the A4 page at 100 % asks 714: the page sits at the middle
           of the STAGE ( the old road pinned it to the left edge of
           the scroll ), whatever the width the test bench answers.
           Lot 644: the kGray500 frame takes one physical pixel on each side,
           the logical content width follows the test view DPR */
        await _pump(tester, _stage(tr));
        final stage = tester.getRect(find.byType(PdfViewer));
        final page = tester.getRect(find.byKey(const ValueKey('page1')));
        final border = hairlineOf(tester.view.devicePixelRatio);
        expect(page.width, closeTo(714 - 2 * border, 0.5));
        expect(page.center.dx, closeTo(stage.center.dx, 0.5),
            reason: 'stage=$stage page=$page');
        /* the column answers at least the width of the stage: the
           vertical scrollbar rides its right edge, not the right
           edge of the page column */
        /* two scrollbars answer the list: the horizontal seat at the
           window and the vertical one hugging the list. The LAST of
           the ancestors walks the depth first: the vertical scrollbar,
           the one that rides the right edge of the window */
        final bar = tester.getRect(find
            .ancestor(
                of: find.byType(ListView), matching: find.byType(Scrollbar))
            .last);
        expect(bar.right, closeTo(stage.right, 0.5),
            reason: 'stage=$stage bar=$bar');
      });

      testWidgets('the single page reads at the centre of the screen too',
          (tester) async {
        final tr = Translator('fr');
        await _pump(tester, _stage(tr, layout: 0));
        final stage = tester.getRect(find.byType(PdfViewer));
        final page = tester.getRect(find.byKey(const ValueKey('page1')));
        /* the seats of the page read symmetric ( 8 on each edge ),
           the page lands on the exact middle of the stage */
        expect(page.center.dx, closeTo(stage.center.dx, 0.5),
            reason: 'stage=$stage page=$page');
      });

      testWidgets('the continuous list keeps its tiles warm ahead',
          (tester) async {
        final tr = Translator('fr');
        await _pump(tester, _stage(tr));
        /* about two pages beyond the window: the render ask and the
           decode of the next page land while it still sits off
           screen */
        expect(tester.widget<ListView>(find.byType(ListView)).cacheExtent,
            kPageCacheExtent);
      });

      test('the sources carry the wiring of the lot', () {
        String src(String p) =>
            File(p).readAsStringSync().replaceAll('\r\n', '\n');

        final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart') +
            src('lib/pdf_editor/ui/viewer/pdf_viewer_state.dart');
        /* the grey wash of the canvas walked out, the pages sit on
           the window itself */
        expect(viewer.contains('p.canvas'), isFalse);
        /* the column answers at least the window, the page centres,
           the scrollbar rides the window edge */
        expect(viewer.contains('LayoutBuilder'), isTrue);
        expect(viewer.contains('width: contentW'), isTrue);
        /* the tiles stay warm two pages beyond the window */
        expect(viewer.contains('kPageCacheExtent'), isTrue);
        expect(viewer.contains('cacheExtent: kPageCacheExtent'), isTrue);
        /* lot 501: the viewer owns no spring ticker. */
        expect(viewer.contains('WheelScrollAxis'), isTrue);
        expect(viewer.contains('Ticker('), isFalse);

        /* lot 456: the measured ink of the box walked out, the boxes
           ride the search bar of the conjugations now */
        expect(File('lib/shared/box_field.dart').existsSync(), isFalse,
            reason: 'the old framed box still sits in the tree');
        expect(File('lib/shared/ink_center.dart').existsSync(), isFalse,
            reason: 'the ink probe still sits in the tree');
        final bar = src('lib/pdf_editor/ui/shared/search_bar.dart');
        expect(bar.contains('class SearchBarTemplate'), isTrue);

        /* the CI answers the branch of the lot */
        final ci = src('.github/workflows/ci.yml');
        expect(ci.contains("'lot-*'"), isTrue);
      });
  });

  group('Lot 455', () {
    // original file: pdf_lot455_test.dart
    /* Lot 455: the ground of the stage stays a FLAT solid ( the two
       hairline washes of the lot 436 walked out, the file
       stage_shadow.dart itself ), the pages of the screen and the
       thumbnails of the rail trade their shadows for a plain frame
       of the kGray500 of the charte ( #6B7280 ), the wheel glide
       rides its OWN seat and rebases when the outside world moves
       the stage ( the back-notch of a glide mid-flight walks out ),
       the page report walks only after a real travel, and the
       framed box of the editor carried the strut recipe of the lot
       439 for one lot.
       Lot 456: the boxes ride the search bar of the conjugations
       ( the copy of the verb search ) and the wheel glide is a
       FLYWHEEL: the strut and the measured ink walked out, the
       speed decays by the exact exponential.
       SPDX-License-Identifier: MIT. */

    PdfViewer _stage(Translator tr, {int layout = 2}) => PdfViewer(
          translator: tr,
          dark: false,
          layout: layout,
          zoomPercent: 100,
          pageCount: 3,
          currentPage: 1,
          onPage: (_) {},
          pageOf: (page) => SizedBox(key: ValueKey('page$page')),
          onOpen: () {},
        );
    Future<void> _pump(WidgetTester tester, Widget child) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
      await tester.pumpAndSettle();
    }
    BoxDecoration _frameOf(WidgetTester tester, Key pageKey) {
      /* the nearest Container above the page content wears the frame */
      final frame = find
          .ancestor(of: find.byKey(pageKey), matching: find.byType(Container))
          .first;
      return tester.widget<Container>(frame).decoration! as BoxDecoration;
    }

      testWidgets('the continuous page wears the flat frame, no shadow',
          (tester) async {
        final tr = Translator('fr');
        await _pump(tester, _stage(tr));
        final deco = _frameOf(tester, const ValueKey('page1'));
        final border = hairlineOf(tester.view.devicePixelRatio);
        /* lot 455: the shadow walked out, a plain one-physical-pixel frame
           of the kGray500 of the charte walks in */
        expect(deco.boxShadow, isNull);
        expect(deco.border!.top.color, kGray500);
        expect(deco.border!.top.width, border);
      });

      testWidgets('the single page wears the same flat frame', (tester) async {
        final tr = Translator('fr');
        await _pump(tester, _stage(tr, layout: 0));
        final deco = _frameOf(tester, const ValueKey('page1'));
        final border = hairlineOf(tester.view.devicePixelRatio);
        expect(deco.boxShadow, isNull);
        expect(deco.border!.top.color, kGray500);
        expect(deco.border!.top.width, border);
      });

      testWidgets('the box of the editor is the bar of the conjugations',
          (tester) async {
        /* lot 456: the framed box walked out, the copy of the search
           bar of the conjugations walks in: a plain TextField on the
           natural line of its font, no strut, no forced height, no
           transform, the row of the bar centres the line */
        final controller = TextEditingController();
        await _pump(
          tester,
          Center(
            child: SizedBox(
              width: 220,
              child: SearchBarTemplate(
                controller: controller,
                hint: 'page du document',
                fill: Colors.white,
                border: kGray500,
                ink: Colors.black,
                muted: Colors.grey,
                height: 28,
              ),
            ),
          ),
        );
        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.strutStyle, isNull,
            reason: 'the bar of the conjugations carries no strut');
        expect(field.style?.height, isNull,
            reason: 'the line rides the natural metrics of its font');
        expect(
            find.descendant(
                of: find.byType(SearchBarTemplate),
                matching: find.byType(Transform)),
            findsNothing,
            reason: 'no lift walks in any more');
        final box = tester.getRect(find.byType(SearchBarTemplate));
        final words = tester.getRect(find.byType(EditableText));
        expect(words.center.dy, closeTo(box.center.dy, 0.5));
      });

      test('the sources carry the wiring of the lot', () {
        String src(String p) =>
            File(p).readAsStringSync().replaceAll('\r\n', '\n');

        final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart') +
            src('lib/pdf_editor/ui/viewer/pdf_viewer_state.dart');
        /* lot 501: the wheel controller replaces the flywheel. */
        expect(viewer.contains('WheelScrollAxis'), isTrue);
        expect(viewer.contains('kWheelSpringK'), isFalse);
        /* the page report walks only after a real travel */
        expect(viewer.contains('kReportStep = 8.0'), isTrue);
        /* the flat frame of the charte walks in, the shadow walks out */
        expect(viewer.contains('kPageFrame'), isTrue);
        expect(viewer.contains('kPageShadow'), isFalse);

        /* the ground of the stage stays flat: the bands walked out */
        final shell = src('lib/pdf_editor/ui/shell/pdf_editor_shell.dart');
        expect(shell.contains('StageShadow'), isFalse);
        expect(File('lib/pdf_editor/ui/shell/stage_shadow.dart').existsSync(),
            isFalse,
            reason: 'the file of the bands still sits in the tree');

        /* the thumbnails of the rail wear the same frame */
        final thumbs = src('lib/pdf_editor/ui/rail/thumbnails_panel.dart');
        expect(thumbs.contains('on ? p.accent : kGray500'), isTrue);

        /* lot 456: the box walked out, the bar of the conjugations
           walks in ( no strut, no measured ink ) */
        expect(File('lib/shared/box_field.dart').existsSync(), isFalse,
            reason: 'the old framed box still sits in the tree');
        final bar = src('lib/pdf_editor/ui/shared/search_bar.dart');
        expect(bar.contains('class SearchBarTemplate'), isTrue);
        expect(bar.contains('strutStyle'), isFalse);
        expect(bar.contains('inkCenterShift'), isFalse);
        expect(bar.contains('Transform.translate'), isFalse);

        /* the CI answers the branch of the lot */
        final ci = src('.github/workflows/ci.yml');
        expect(ci.contains("'lot-*'"), isTrue);
      });
  });

  group('Lot 456', () {
    // original file: pdf_lot456_test.dart
    /* Lot 456: two walks of one ask. The framed boxes of the editor read
       their words low since the lot 436 ( three lots of measured ink
       never healed them ): the shared module walks out, the search bar
       of the CONJUGATIONS walks in ( the copy of the verb search,
       ui/shared/search_bar.dart, word for word, no strut, no measured
       shift, no transform ), and the boxes of the editor call it. And
       the wheel of the stage never glided: the spring of the 454 chased
       the seat of every notch, the stage pulsed a crank at a time; a
       FLYWHEEL carries the speed now, every notch pours its dy in the
       wheel, the speed decays by the exact exponential: one notch walks
       its whole dy, a burst walks the sum of its notches.
       SPDX-License-Identifier: MIT. */

      Widget host(Widget child) => MaterialApp(home: Scaffold(body: child));

      testWidgets('the boxes of the editor call the bar of the conjugations',
          (tester) async {
        /* the box of the title bar */
        await tester.pumpWidget(host(TitleSearchBox(
          translator: Translator('fr'),
          palette: editorPalette(false),
          actions: _lot456FakeActions(),
        )));
        final title = find.descendant(
            of: find.byType(TitleSearchBox),
            matching: find.byType(SearchBarTemplate));
        expect(title, findsOneWidget);
        expect(tester.widget<SearchBarTemplate>(title).hint,
            'Rechercher dans le document');

        /* the search of the comments panel */
        await tester.pumpWidget(host(SizedBox(
          width: 320,
          height: 420,
          child: CommentsPanel(
            dark: false,
            translator: Translator('fr'),
            rows: const [],
            onOpen: (_, _) {},
          ),
        )));
        final comments = find.byType(SearchBarTemplate);
        expect(comments, findsOneWidget);
        expect(tester.widget<SearchBarTemplate>(comments).hint,
            'Rechercher dans les commentaires');

        /* the numeric field of the status bar: the digits keyboard, the
           words centred, the line natural */
        await tester.pumpWidget(host(StatusNumberField(
          palette: editorPalette(false),
          width: 34,
          value: '1',
          min: 1,
          max: 9,
          onApply: (_) {},
        )));
        expect(
            find.descendant(
                of: find.byType(StatusNumberField),
                matching: find.byType(SearchBarTemplate)),
            findsOneWidget);
        final tf = tester.widget<TextField>(find.byType(TextField));
        expect(tf.keyboardType, TextInputType.number);
        expect(tf.textAlign, TextAlign.center);
        expect(tf.strutStyle, isNull);
      });

      test('the sources carry the bar of the conjugations and the flywheel',
          () {
        String src(String p) =>
            File(p).readAsStringSync().replaceAll('\r\n', '\n');

        /* the bar: the recipe of the conjugations, no ink machinery */
        final bar = src('lib/pdf_editor/ui/shared/search_bar.dart');
        expect(bar.contains('class SearchBarTemplate'), isTrue);
        expect(bar.contains('hintText'), isTrue);
        expect(bar.contains('strutStyle'), isFalse);
        expect(bar.contains('inkCenterShift'), isFalse);
        expect(bar.contains('Transform.translate'), isFalse);

        /* the modules of the measured ink walked out of the tree */
        expect(File('lib/shared/box_field.dart').existsSync(), isFalse,
            reason: 'the old framed box still sits in the tree');
        expect(File('lib/pdf_editor/ui/shared/search_field.dart').existsSync(),
            isFalse,
            reason: 'the old search field still sits in the tree');
        expect(File('lib/shared/ink_center.dart').existsSync(), isFalse,
            reason: 'the measured ink still sits in the tree');

        /* every box of the editor calls the bar */
        final title =
            src('lib/pdf_editor/ui/titlebar/title_search_box.dart');
        expect(title.contains('SearchBarTemplate('), isTrue);
        final comments = src('lib/pdf_editor/ui/rail/comments_panel.dart');
        expect(comments.split('SearchBarTemplate(').length, 3);
        final number = src('lib/pdf_editor/ui/statusbar/number_field.dart');
        expect(number.contains('SearchBarTemplate('), isTrue);
        expect(number.contains('digitsOnly'), isTrue);

        /* the viewer: the wheel controller, no spring or rebase. */
        final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart') +
            src('lib/pdf_editor/ui/viewer/pdf_viewer_state.dart');
        expect(viewer.contains('WheelScrollAxis'), isTrue);
        expect(viewer.contains('wheelGlideStep'), isFalse);
        expect(viewer.contains('kWheelSpringK'), isFalse);

        /* the CI answers the branch of the lot */
        final ci = src('.github/workflows/ci.yml');
        expect(ci.contains("'lot-*'"), isTrue);
      });
  });

  group('Lot 457', () {
    // original file: pdf_lot457_test.dart
    /* Lot 457: the digits of the two number boxes sit their INK on the
       middle of their frame. The recipe of the conjugations centres the
       LINE BOX of the font, the bearings of its glyphs leave the ink a
       pixel or two left of the middle ( the tail of the "7" of the page
       box, the " %" of the zoom box read the widest right gap on the
       machine of Olivier ): the field measures the horizontal ink of
       its own words the way the vertical probe of the 439 did and hands
       its whole-pixel answer to the bar, the padding of the bar moves
       the centring domain of the line, the frame never moves. And the
       wheel sits SEALED above the stage: the tile listeners answered
       nothing over the margins and the gutters of their tiles, a cran
       that fell under the cursor there reached the scrollable itself
       and the native line jump threw the stage a whole 100 px at once
       ( the log read the rebase of a full cran at every page change ),
       the rebase that followed killed the speed of the flywheel
       mid-burst while its landing target kept walking a gap no dead
       speed ever closed ( the log read settle ticks=56817 ). The
       listeners walk OPAQUE now, the rebase abandons its target: every
       cran reaches the flywheel, the decay of the speed alone carries
       the stage, the glide reads the logarithmic tail Olivier asked.
       Lot 459: the measured seat of the digits walks back out (
       Olivier asks the geometry of the 456 back, see
       the Lot 459 group of test/pdf_lots_test.dart ), the field never measures the ink of its
       words again. The SEALED WHEEL of this lot stays: the listeners
       walk OPAQUE above the stage, the rebase abandons its landing
       target, the flywheel keeps its glide.
       SPDX-License-Identifier: MIT. */

    PdfViewer _stage(Translator tr, {int layout = 2}) => PdfViewer(
          translator: tr,
          dark: false,
          layout: layout,
          zoomPercent: 100,
          pageCount: 3,
          currentPage: 1,
          onPage: (_) {},
          pageOf: (page) => SizedBox(key: ValueKey('page$page')),
          onOpen: () {},
        );
    Future<void> _pump(WidgetTester tester, Widget child) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
      await tester.pumpAndSettle();
    }

      TestWidgetsFlutterBinding.ensureInitialized();

      testWidgets('the wheel listeners answer opaque over their whole seat',
          (tester) async {
        final tr = Translator('fr');
        void expectOpaque() {
          /* Lot 457: the Scrollable of the FRAMEWORK rides its own
             Listener ( onPointerSignal, its default behavior )
             ABOVE the viewport of the stage: the scrollable owns
             that one. The walk here asks the DEEPEST wheel listener
             of every seat alone: the one the resolver hears first
             answers opaque, its whole tile stays sealed, the cran
             never falls under the page to the native jump */
          final listeners = tester.elementList(find.byWidgetPredicate(
                  (w) => w is Listener && w.onPointerSignal != null))
              .toList();
          expect(listeners, isNotEmpty);
          bool covers(Element above, Element el) {
            var found = false;
            above.visitChildren((child) {
              if (child == el) {
                found = true;
              } else {
                found = covers(child, el) || found;
              }
            });
            return found;
          }

          for (final el in listeners) {
            /* the listener of the FRAMEWORK Scrollable sits ABOVE
               the cran listeners of the stage: skip every wheel
               listener that covers another one, the walk asks the
               DEEPEST of every seat, the one the resolver hears
               first */
            final covered =
                listeners.any((other) => other != el && covers(el, other));
            if (covered) continue;
            expect((el.widget as Listener).behavior, HitTestBehavior.opaque,
                reason: 'a wheel listener of the stage reads transparent');
          }
        }

        /* the continuous layout: the listener of every tile carries the
           margin under its page and the gutters beside it */
        await _pump(tester, _stage(tr));
        expectOpaque();
        /* the single layout: the listener wraps the padding of the
           spread too */
        await _pump(tester, _stage(tr, layout: 0));
        expectOpaque();
      });

      test('the sources carry the wiring of the lot', () {
        String src(String p) =>
            File(p).readAsStringSync().replaceAll('\r\n', '\n');

        /* the viewer: the sealed wheel covers the list padding too. */
        final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart') +
            src('lib/pdf_editor/ui/viewer/pdf_viewer_state.dart');
        expect(viewer.contains('behavior: HitTestBehavior.opaque'), isTrue);
        expect(viewer.split('onPointerSignal: _onWheelSignal').length, 3);
        expect(viewer.contains('padding: EdgeInsets.zero'), isTrue);
        expect(viewer.contains('WheelScrollAxis'), isTrue);
        expect(viewer.contains('kWheelSpringK'), isFalse);
        expect(viewer.contains('kReportStep = 8.0'), isTrue);
        expect(viewer.contains('kPageFrame'), isTrue);

        /* lot 459: the measured lift of the digits walks back out, the
           bar of the conjugations rides its recipe alone */
        final bar = src('lib/pdf_editor/ui/shared/search_bar.dart');
        expect(bar.contains('class SearchBarTemplate'), isTrue);
        expect(bar.contains('wordShift'), isFalse,
            reason: 'the measured lift of the 457 still rides the bar');
        expect(bar.contains('strutStyle'), isFalse);
        expect(bar.contains('Transform.translate'), isFalse);
        expect(bar.contains('inkCenterShift'), isFalse);

        /* lot 459: the number field never measures the ink of its
           words, the digits ride the natural line of their font */
        final number = src('lib/pdf_editor/ui/statusbar/number_field.dart');
        expect(number.contains('statusWordShift'), isFalse,
            reason: 'the ink probe of the 457 still sits in the field');
        expect(number.contains('wordShift:'), isFalse,
            reason: 'the field still hands its measured answer to the bar');
        expect(number.contains('SearchBarTemplate('), isTrue);
        expect(number.contains('digitsOnly'), isTrue);
        expect(File('lib/shared/ink_center.dart').existsSync(), isFalse,
            reason: 'the shared module of the measured ink walked back in');

        /* the CI answers the branch of the lot */
        final ci = src('.github/workflows/ci.yml');
        expect(ci.contains("'lot-*'"), isTrue);
      });
  });

  group('Lot 458', () {
    // original file: pdf_lot458_test.dart
    /* Lot 458: the loupe of the invited fields sits on the same air
       each side. The bar read its geometry alone, the gap after the
       icon kept the fixed 12 of the first day while the air of its
       left read padH ( 8 on the title bar and on the panel of the
       comments ): the loupe sat 4 px closer to its left. The gap
       reads padH itself now, the geometry of the bar carries it.
       And the measured seat of the digits follows the typing: the
       build of the 457 read the words once, a keystroke kept the
       seat of its predecessor for the frames the parent never
       rebuilt ( the digits of one, two, three places never sit the
       same ), the field listens to its controller and retells its
       bar at every change of its words.
       Lot 459: both walks walk back out ( Olivier asks the geometry
       of the 456 back, see the Lot 459 group of test/pdf_lots_test.dart ): the loupe keeps
       the fixed 12 of the first day after its icon, the field never
       listens to the words of its controller.
       SPDX-License-Identifier: MIT. */

      TestWidgetsFlutterBinding.ensureInitialized();

      testWidgets(
          'the invited field keeps the fixed seat of the 456 after its loupe',
          (tester) async {
        const padH = 8.0;
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: Center(
                    child: SearchBarTemplate(
                        controller: TextEditingController(),
                        fill: kGray100,
                        border: kGray400,
                        ink: kBlack900,
                        muted: kGray400,
                        hint: 'Rechercher',
                        icon: Icons.search,
                        iconSize: 11,
                        height: kStatusFieldH,
                        radius: 4,
                        padH: padH)))));
        await tester.pumpAndSettle();
        final container =
            tester.widget<AnimatedContainer>(find.byType(AnimatedContainer));
        final pad = container.padding as EdgeInsets;
        /* the air of the left of the loupe, the air of the words at
           the right of the frame */
        expect(pad.left, padH);
        expect(pad.right, padH);
        /* lot 459: the air AFTER the loupe walks back to the fixed 12
           of the 456, the geometry Olivier asks back ( the 458 read
           the padH of the left of the loupe, 4 px tighter ) */
        final row = container.child as Row;
        expect(row.children.first, isA<Icon>());
        final gap = row.children[1] as SizedBox;
        expect(gap.width, 12);
        expect(row.children[2], isA<Expanded>());
      });

      testWidgets('the number field rides the controller of its caller',
          (tester) async {
        final own = TextEditingController(text: '100 %');
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: Center(
                    child: StatusNumberField(
                        palette: editorPalette(false),
                        width: 46,
                        value: '100 %',
                        min: 10,
                        max: 800,
                        controller: own,
                        onApply: (_) {})))));
        await tester.pump();
        SearchBarTemplate barOf() => tester.widget<SearchBarTemplate>(
            find.descendant(
                of: find.byType(StatusNumberField),
                matching: find.byType(SearchBarTemplate)));
        expect(barOf().controller, same(own));

        /* lot 459: the words ride the controller itself, the bar reads
           the very node the caller hands ( the ear of the 458 walked
           out with the measured seat, see the Lot 459 group of test/pdf_lots_test.dart ) */
        await tester.enterText(find.byType(TextField), '200');
        await tester.pump();
        expect(barOf().controller.text, '200');

        /* the caller walks its words under another controller ( the
           zoom rides the node of its panel ) */
        final other = TextEditingController(text: '100 %');
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: Center(
                    child: StatusNumberField(
                        palette: editorPalette(false),
                        width: 46,
                        value: '100 %',
                        min: 10,
                        max: 800,
                        controller: other,
                        onApply: (_) {})))));
        await tester.pump();
        expect(barOf().controller, same(other));
        expect(barOf().controller.text, '100 %');
      });

      test('the sources carry the wiring of the lot', () {
        String src(String p) =>
            File(p).readAsStringSync().replaceAll('\r\n', '\n');

        /* lot 459: the air after the loupe walks back to the fixed 12
           of the 456, the recipe of the conjugations stays untouched */
        final bar = src('lib/pdf_editor/ui/shared/search_bar.dart');
        expect(bar.contains('const SizedBox(width: 12)'), isTrue);
        expect(bar.contains('SizedBox(width: widget.padH)'), isFalse,
            reason: 'the air of the 458 still rides the bar');
        expect(bar.contains('class SearchBarTemplate'), isTrue);
        expect(bar.contains('strutStyle'), isFalse);
        expect(bar.contains('Transform.translate'), isFalse);
        expect(bar.contains('inkCenterShift'), isFalse);

        /* lot 459: the field never listens to the words of its
           controller, the build alone tells the bar */
        final number = src('lib/pdf_editor/ui/statusbar/number_field.dart');
        expect(number.contains('_controller.addListener(_onWords)'), isFalse,
            reason: 'the ear of the 458 still listens');
        expect(number.contains('_controller.removeListener(_onWords)'), isFalse);
        expect(number.contains('void _onWords()'), isFalse);

        /* the CI answers the branch of the lot */
        final ci = src('.github/workflows/ci.yml');
        expect(ci.contains("'lot-*'"), isTrue);
      });
  });

  group('Lot 459', () {
    // original file: pdf_lot459_test.dart
    /* Lot 459: the boxes of the editor walk back to the seat of the
       456. The measured lift of the digits of the 457 sat the INK on
       the middle of the frame and the 458 read the air after the
       loupe from the padH of its left, but Olivier asks the geometry
       of the 456 back: the digits ride the natural centred line of
       their font, the loupe keeps the fixed air of the first day (
       12 after its icon ), the bar of the conjugations keeps its
       recipe untouched. The wheel of the stage never moves in this
       lot: the sealed flywheel of the 456-457 keeps its glide.
       SPDX-License-Identifier: MIT. */

      TestWidgetsFlutterBinding.ensureInitialized();

      testWidgets('the boxes ride the seat of the 456 again', (tester) async {
        /* the invited field: the loupe keeps the fixed air of the first
           day after its icon, the padH stays the air of its left */
        const padH = 8.0;
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: Center(
                    child: SearchBarTemplate(
                        controller: TextEditingController(),
                        fill: kGray100,
                        border: kGray400,
                        ink: kBlack900,
                        muted: kGray400,
                        hint: 'Rechercher',
                        icon: Icons.search,
                        iconSize: 11,
                        height: kStatusFieldH,
                        radius: 4,
                        padH: padH)))));
        await tester.pumpAndSettle();
        final container =
            tester.widget<AnimatedContainer>(find.byType(AnimatedContainer));
        final pad = container.padding as EdgeInsets;
        expect(pad.left, padH);
        expect(pad.right, padH);
        final row = container.child as Row;
        expect(row.children.first, isA<Icon>());
        final gap = row.children[1] as SizedBox;
        expect(gap.width, 12);
        expect(row.children[2], isA<Expanded>());

        /* the numeric field of the status bar: the digits on the
           natural centred line of their font, the words never lift */
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: Center(
                    child: StatusNumberField(
                        palette: editorPalette(false),
                        width: 34,
                        value: '27',
                        min: 1,
                        max: 72,
                        onApply: (_) {})))));
        await tester.pumpAndSettle();
        final bar = tester.widget<SearchBarTemplate>(find.descendant(
            of: find.byType(StatusNumberField),
            matching: find.byType(SearchBarTemplate)));
        expect(bar.textAlign, TextAlign.center);
        expect(bar.padH, 0);
        expect(bar.icon, isNull);
        expect(bar.hint, isNull);
      });

      test('the sources carry the seat of the 456 and the sealed wheel', () {
        String src(String p) =>
            File(p).readAsStringSync().replaceAll('\r\n', '\n');

        /* the bar: the fixed air after the loupe, the recipe of the
           conjugations, no measured machinery */
        final bar = src('lib/pdf_editor/ui/shared/search_bar.dart');
        expect(bar.contains('const SizedBox(width: 12)'), isTrue);
        expect(bar.contains('SizedBox(width: widget.padH)'), isFalse,
            reason: 'the air of the 458 still rides the bar');
        expect(bar.contains('wordShift'), isFalse,
            reason: 'the measured lift of the 457 still rides the bar');
        expect(bar.contains('class SearchBarTemplate'), isTrue);
        expect(bar.contains('strutStyle'), isFalse);
        expect(bar.contains('Transform.translate'), isFalse);
        expect(bar.contains('inkCenterShift'), isFalse);

        /* the number field: no ink probe, no ear on the words */
        final number = src('lib/pdf_editor/ui/statusbar/number_field.dart');
        expect(number.contains('statusWordShift'), isFalse,
            reason: 'the ink probe of the 457 still sits in the field');
        expect(number.contains('wordShift:'), isFalse,
            reason: 'the field still hands its measured answer to the bar');
        expect(number.contains('SearchBarTemplate('), isTrue);
        expect(number.contains('digitsOnly'), isTrue);

        /* the wheel of the stage never moves in this lot */
        final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart') +
            src('lib/pdf_editor/ui/viewer/pdf_viewer_state.dart');
        expect(viewer.contains('WheelScrollAxis'), isTrue);
        expect(viewer.split('onPointerSignal: _onWheelSignal').length, 3);
        expect(viewer.contains('behavior: HitTestBehavior.opaque'), isTrue);

        /* the CI answers the branch of the lot */
        final ci = src('.github/workflows/ci.yml');
        expect(ci.contains("'lot-*'"), isTrue);
      });
  });

  group('Lot 465', () {
    // original file: pdf_lot465_test.dart
    /* Lot 465 contract, carried by lot 501: a wheel notch reads the
       viewport, the impulse target is retargetable and the viewer owns no
       velocity integrator or ticker. The pure contract tests live in
       the Lot 501 group of test/pdf_lots_test.dart. SPDX-License-Identifier: MIT. */

      test('the sources carry the wiring of the lot', () {
        String src(String p) =>
            File(p).readAsStringSync().replaceAll('\r\n', '\n');

        final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart') +
            src('lib/pdf_editor/ui/viewer/pdf_viewer_state.dart');
        final wheel = src('lib/pdf_editor/ui/viewer/wheel_scroll.dart');
        expect(wheel.contains('kWheelNotchFrac = 0.10'), isTrue);
        expect(wheel.contains('kWheelCranRefPx = 100.0'), isTrue);
        expect(wheel.contains('wheelTarget'), isTrue);
        expect(wheel.contains('kWheelAnimationDuration'), isTrue);
        expect(viewer.contains('viewportDimension'), isTrue);
        expect(viewer.contains('Ticker('), isFalse);
        expect(viewer.contains('wheelGlideStep'), isFalse);
        /* the sealed wheel of the 457 never moves */
        expect(viewer.split('onPointerSignal: _onWheelSignal').length, 3);
        expect(viewer.contains('behavior: HitTestBehavior.opaque'), isTrue);
        expect(viewer.contains('kReportStep = 8.0'), isTrue);

        /* the CI answers the branch of the lot */
        final ci = src('.github/workflows/ci.yml');
        expect(ci.contains("'lot-*'"), isTrue);
        expect(ci.contains("'lot-*'"), isTrue);
      });
  });

  group('Lot 501', () {
    // original file: pdf_lot501_test.dart
    /* Lot 501: option A of the wheel test branch. One short Flutter
       animation per axis, an accumulated impulse target and temporary
       native/direct/animated comparison modes. SPDX-License-Identifier: MIT. */

    PdfViewer _stage(Translator tr, {WheelScrollMode mode = WheelScrollMode.impulse}) =>
        PdfViewer(
          translator: tr,
          dark: false,
          layout: 2,
          zoomPercent: 100,
          pageCount: 3,
          currentPage: 1,
          onPage: (_) {},
          pageOf: (page) => Container(color: Colors.grey),
          onOpen: () {},
          wheelMode: mode,
        );
    double _verticalOffset(WidgetTester tester) {
      for (final e in find.byType(Scrollable).evaluate()) {
        if (e is StatefulElement) {
          final st = e.state;
          if (st is ScrollableState && st.position.axis == Axis.vertical) {
            return st.position.pixels;
          }
        }
      }
      throw StateError('no vertical scrollable');
    }
    double _viewport(WidgetTester tester) {
      for (final e in find.byType(Scrollable).evaluate()) {
        if (e is StatefulElement) {
          final st = e.state;
          if (st is ScrollableState && st.position.axis == Axis.vertical) {
            return st.position.viewportDimension;
          }
        }
      }
      throw StateError('no vertical scrollable');
    }

      test('the impulse target accumulates and stays inside the extents', () {
        expect(wheelTarget(100, null, 50, 0, 1000, accumulate: true), 150);
        expect(wheelTarget(120, 150, 50, 0, 1000, accumulate: true), 200);
        expect(wheelTarget(120, 150, 50, 0, 1000, accumulate: false), 170);
        expect(wheelTarget(990, null, 50, 0, 1000, accumulate: true), 1000);
        expect(wheelTarget(10, null, -50, 0, 1000, accumulate: true), 0);
      });

      test('the impulse step follows a moving target without a curve restart', () {
        final first = wheelScrollStep(0, 100, 1 / 60);
        final second = wheelScrollStep(first, 160, 1 / 60);
        expect(first, greaterThan(0));
        expect(first, lessThan(100));
        expect(second, greaterThan(first));
        expect(second, lessThan(160));
        expect(wheelScrollStep(second, second, 1 / 60), second);
        expect(wheelScrollStep(0, 100, 0), 0);
        expect(wheelScrollStep(99.8, 100, 1 / 60), 100);
      });

      test('the mouse notch reads the viewport and shift trades the axis', () {
        final plain = wheelScrollDelta(
          const Offset(0, 100),
          viewportWidth: 800,
          viewportHeight: 600,
        );
        expect(plain.dx, 0);
        expect(plain.dy, closeTo(60, 0.001));

        final shifted = wheelScrollDelta(
          const Offset(0, 100),
          viewportWidth: 800,
          viewportHeight: 600,
          shiftPressed: true,
        );
        expect(shifted.dx, closeTo(80, 0.001));
        expect(shifted.dy, 0);

        final trackpad = wheelScrollDelta(
          const Offset(0, 100),
          viewportWidth: 800,
          viewportHeight: 600,
          kind: PointerDeviceKind.trackpad,
        );
        expect(trackpad, const Offset(0, 100));
      });

      testWidgets('the direct mode jumps to the scaled notch', (tester) async {
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(body: _stage(Translator('fr'), mode: WheelScrollMode.direct))));
        await tester.pumpAndSettle();
        final base = _verticalOffset(tester);
        final cran = 120 * _viewport(tester) * kWheelNotchFrac / kWheelCranRefPx;
        await tester.sendEventToBinding(PointerScrollEvent(
          position: tester.getCenter(find.byType(PdfViewer)),
          scrollDelta: const Offset(0, 120),
        ));
        await tester.pump();
        expect(_verticalOffset(tester), closeTo(base + cran, 0.5));
      });

      testWidgets('the impulse mode lands on the accumulated target',
          (tester) async {
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(body: _stage(Translator('fr')))));
        await tester.pumpAndSettle();
        final base = _verticalOffset(tester);
        final center = tester.getCenter(find.byType(PdfViewer));
        final cran = 60 * _viewport(tester) * kWheelNotchFrac / kWheelCranRefPx;
        await tester.sendEventToBinding(PointerScrollEvent(
          position: center,
          scrollDelta: const Offset(0, 60),
        ));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.sendEventToBinding(PointerScrollEvent(
          position: center,
          scrollDelta: const Offset(0, 60),
        ));
        await tester.pumpAndSettle();
        expect(_verticalOffset(tester), closeTo(base + 2 * cran, 0.5));
      });

      test('the impulse lands inside its advertised duration', () {
        const target = 113.8;
        const frame = 1 / 60;
        var position = 0.0;
        var elapsed = 0.0;
        while (position != target && elapsed < 0.2) {
          position = wheelScrollStep(position, target, frame);
          elapsed += frame;
        }
        expect(position, target);
        expect(elapsed * 1000,
            lessThanOrEqualTo(kWheelAnimationDuration.inMilliseconds));
      });

      test('the temporary selector and the CI branch are wired', () {
        String src(String p) =>
            File(p).readAsStringSync().replaceAll('\r\n', '\n');
        final status = src('lib/pdf_editor/ui/statusbar/pdf_statusbar.dart');
        final screen = _screenSource();
        final ci = src('.github/workflows/ci.yml');
        expect(status.contains('PopupMenuButton<WheelScrollMode>'), isTrue);
        expect(status.contains("Molette: \${mode.label}"), isTrue);
        expect(screen.contains('wheelMode: _wheelMode'), isTrue);
        expect(screen.contains('WheelScrollMode _wheelMode = WheelScrollMode.impulse'),
            isTrue);
        final wheel = src('lib/pdf_editor/ui/viewer/wheel_scroll.dart');
        expect(wheel.contains('position.beginActivity(created)'), isTrue);
        expect(wheel.contains('activity.retarget(target)'), isTrue);
        expect(wheel.contains('shouldIgnorePointer => false'), isTrue);
        expect(wheel.contains('.animateTo('), isFalse);
        expect(ci.contains("'lot-*'"), isTrue);
      });
  });

  group('Lot 525', () {
    // original file: pdf_lot525_test.dart
    /* Lot 525: the native XMP update, the /Decode guard of the direct
       road and the bare render of the realign. The save keeps the
       metadata honest: the words the readers that prefer the XMP flow
       display ( Acrobat first ) answer the same producer and the same
       moment as /Info, through the native core the rule of Olivier
       owns ( every treatment of the PDF files lives in C++ ). The gate
       of the direct DCT road walks the native policy core too ( the
       /Decode array of an inverted scan never answers a negative
       slice ), the render of the realign asks the bare page ( the live
       annotations of the replaced pages never cook twice ) and the
       source pins keep the wiring in one place.
       SPDX-License-Identifier: MIT. */

    const String _saved = "D:20261220150405+01'00'";
    const String _iso = '2026-12-20T15:04:05+01:00';
    /// One synthetic XMP flow: the description declares the namespaces
    /// the core owns and carries the three fields, every piece may
    /// miss.
    String _description({
      bool withModify = true,
      bool withMetadata = true,
      bool withProducer = true,
      bool withXmpNs = true,
      bool withPdfNs = true,
    }) {
      final b = StringBuffer('<rdf:RDF '
          'xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">\n'
          '<rdf:Description rdf:about=""');
      if (withXmpNs) b.write(' xmlns:xmp="http://ns.adobe.com/xap/1.0/"');
      if (withPdfNs) b.write(' xmlns:pdf="http://ns.adobe.com/pdf/1.3/"');
      b.write('>\n');
      if (withModify) b.write('<xmp:ModifyDate>1111</xmp:ModifyDate>\n');
      if (withMetadata) b.write('<xmp:MetadataDate>1111</xmp:MetadataDate>\n');
      if (withProducer) b.write('<pdf:Producer>Old Tool</pdf:Producer>\n');
      b.write('</rdf:Description>\n</rdf:RDF>');
      return b.toString();
    }
    Uint8List _flow(String s) => Uint8List.fromList(utf8.encode(s));
    /// A minimal JPEG marker sequence with a SOF0 header, the same
    /// synthetic frame the lot 523 walks.
    Uint8List _jpeg(int width, int height, {int components = 3}) =>
        Uint8List.fromList(<int>[
          0xff, 0xd8,
          0xff, 0xc0, 0x00, 0x11, 0x08,
          (height >> 8) & 0xff, height & 0xff,
          (width >> 8) & 0xff, width & 0xff,
          components,
          0x01, 0x11, 0x00,
          0x02, 0x11, 0x00,
          0x03, 0x11, 0x00,
          0xff, 0xd9,
        ]);
    /// One scanned page whose single full-page image may carry the
    /// /Decode table of the inverted scans, the plain DCT span of the
    /// lot 523 answers the inspection.
    Uint8List _scanPagePdf({bool decode = false, bool arrayFilter = false}) {
      final jpeg = _jpeg(4, 2);
      final filter = arrayFilter ? '/Filter [/DCTDecode]' : '/Filter /DCTDecode';
      final decodeWords = decode ? '/Decode [1 0 1 0 1 0] ' : '';
      final out = BytesBuilder();
      void ascii(String value) => out.add(latin1.encode(value));
      final offsets = <int, int>{};
      void object(int number, String dictionary, [Uint8List? data]) {
        offsets[number] = out.length;
        ascii('$number 0 obj\n');
        if (data == null) {
          ascii('$dictionary\nendobj\n');
        } else {
          ascii('$dictionary\nstream\n');
          out.add(data);
          ascii('\nendstream\nendobj\n');
        }
      }
      ascii('%PDF-1.4\n');
      object(1, '<< /Type /Catalog /Pages 2 0 R >>');
      object(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>');
      object(3, '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] '
          '/Resources << /XObject << /Im1 5 0 R >> >> /Contents 4 0 R >>');
      const content = 'q\n200 0 0 100 0 0 cm\n/Im1 Do\nQ\n';
      object(4, '<< /Length ${latin1.encode(content).length} >>',
          Uint8List.fromList(latin1.encode(content)));
      object(5, '<< /Type /XObject /Subtype /Image /Width 4 /Height 2 '
          '/ColorSpace /DeviceRGB /BitsPerComponent 8 $decodeWords$filter '
          '/Length ${jpeg.length} >>', jpeg);
      final xrefAt = out.length;
      ascii('xref\n0 6\n0000000000 65535 f \n');
      for (var number = 1; number <= 5; number++) {
        ascii('${offsets[number]!.toString().padLeft(10, '0')} 00000 n \n');
      }
      ascii('trailer << /Size 6 /Root 1 0 R >>\n');
      ascii('startxref\n$xrefAt\n%%EOF\n');
      return out.toBytes();
    }
    /// One tiny PDF whose catalog owns a /Metadata stream: the XMP flow
    /// carries the words of a stale producer, plain or flate.
    Uint8List _xmpPdf({bool flate = false}) {
      const xmp = '<?xpacket begin="" id="W5M0MpCehiHzreSzNTczkc9d"?>\n'
          '<x:xmpmeta xmlns:x="adobe:ns:meta/">\n'
          '<rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">\n'
          '<rdf:Description rdf:about="" '
          'xmlns:xmp="http://ns.adobe.com/xap/1.0/" '
          'xmlns:pdf="http://ns.adobe.com/pdf/1.3/">\n'
          '<xmp:ModifyDate>2023-06-01T09:00:00+02:00</xmp:ModifyDate>\n'
          '<xmp:MetadataDate>2023-06-01T09:00:00+02:00</xmp:MetadataDate>\n'
          '<pdf:Producer>Stale Producer 9.0</pdf:Producer>\n'
          '</rdf:Description>\n'
          '</rdf:RDF>\n'
          '</x:xmpmeta>\n'
          '<?xpacket end="w"?>\n';
      final flow = flate
          ? Uint8List.fromList(ZLibCodec(level: 9).encode(utf8.encode(xmp)))
          : Uint8List.fromList(utf8.encode(xmp));
      final filter = flate ? '/Filter /FlateDecode ' : '';
      final out = BytesBuilder();
      void ascii(String value) => out.add(latin1.encode(value));
      final offsets = <int, int>{};
      void object(int number, String dictionary, [Uint8List? data]) {
        offsets[number] = out.length;
        ascii('$number 0 obj\n');
        if (data == null) {
          ascii('$dictionary\nendobj\n');
        } else {
          ascii('$dictionary\nstream\n');
          out.add(data);
          ascii('\nendstream\nendobj\n');
        }
      }
      ascii('%PDF-1.4\n');
      object(1, '<< /Type /Catalog /Pages 2 0 R /Metadata 5 0 R >>');
      object(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>');
      object(3, '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] >>');
      object(4, '<< /Producer (Stale Producer 9.0) >>');
      object(5,
          '<< /Type /Metadata /Subtype /XML $filter/Length ${flow.length} >>',
          flow);
      final xrefAt = out.length;
      ascii('xref\n0 6\n0000000000 65535 f \n');
      for (var number = 1; number <= 5; number++) {
        ascii('${offsets[number]!.toString().padLeft(10, '0')} 00000 n \n');
      }
      ascii('trailer << /Size 6 /Root 1 0 R /Info 4 0 R >>\n');
      ascii('startxref\n$xrefAt\n%%EOF\n');
      return out.toBytes();
    }
    /// The same tiny PDF without any XMP: the bytes of always.
    Uint8List _plainPdf() {
      final out = BytesBuilder();
      void ascii(String value) => out.add(latin1.encode(value));
      final offsets = <int>[];
      final objs = <String>[
        '<< /Type /Catalog /Pages 2 0 R >>',
        '<< /Type /Pages /Kids [ 3 0 R ] /Count 1 >>',
        '<< /Type /Page /Parent 2 0 R /MediaBox [ 0 0 612 792 ] >>',
      ];
      ascii('%PDF-1.4\n');
      for (final o in objs) {
        offsets.add(out.length);
        ascii('${offsets.length} 0 obj $o endobj\n');
      }
      final xrefAt = out.length;
      ascii('xref\n0 4\n0000000000 65535 f \n');
      for (final o in offsets) {
        ascii('${o.toString().padLeft(10, '0')} 00000 n \n');
      }
      ascii('trailer << /Size 4 /Root 1 0 R >>\n');
      ascii('startxref\n$xrefAt\n%%EOF\n');
      return out.toBytes();
    }

      test('the twin updates the three fields of the honesty', () {
        final out =
            pdfXmpUpdateTwin(_flow(_description()), producer: kSaveProducer,
                modifyDate: _iso);
        expect(out, isNotNull);
        final s = utf8.decode(out!);
        expect(s, contains('<xmp:ModifyDate>$_iso</xmp:ModifyDate>'));
        expect(s, contains('<xmp:MetadataDate>$_iso</xmp:MetadataDate>'));
        expect(s, contains('<pdf:Producer>$kSaveProducer</pdf:Producer>'));
        expect(s.contains('1111'), isFalse);
        expect(s.contains('Old Tool'), isFalse);
      });

      test('the missing fields walk in behind their description', () {
        final out = pdfXmpUpdateTwin(
            _flow(_description(
                withModify: false, withMetadata: false, withProducer: false)),
            producer: kSaveProducer,
            modifyDate: _iso);
        expect(out, isNotNull);
        final s = utf8.decode(out!);
        expect(s, contains('<xmp:ModifyDate>$_iso</xmp:ModifyDate>'));
        expect(s, contains('<xmp:MetadataDate>$_iso</xmp:MetadataDate>'));
        expect(s, contains('<pdf:Producer>$kSaveProducer</pdf:Producer>'));
      });

      test('a namespace nobody declares leaves its field alone', () {
        final out = pdfXmpUpdateTwin(
            _flow(_description(
                withModify: false, withMetadata: false, withProducer: false,
                withPdfNs: false)),
            producer: kSaveProducer,
            modifyDate: _iso);
        expect(out, isNotNull);
        final s = utf8.decode(out!);
        expect(s, contains('<xmp:ModifyDate>$_iso</xmp:ModifyDate>'));
        expect(s, contains('<xmp:MetadataDate>$_iso</xmp:MetadataDate>'));
        expect(s.contains('<pdf:Producer>'), isFalse);
      });

      test('a flow without the namespaces answers null, nothing walks', () {
        final flow = _flow('<rdf:RDF '
            'xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">\n'
            '<rdf:Description rdf:about="" '
            'xmlns:dc="http://purl.org/dc/elements/1.1/">\n'
            '<dc:title>KeepMe</dc:title>\n</rdf:Description>\n</rdf:RDF>');
        expect(pdfXmpUpdateTwin(flow, producer: kSaveProducer, modifyDate: _iso),
            isNull);
      });

      test('the producer escapes its entities on the way in', () {
        final out = pdfXmpUpdateTwin(_flow(_description()),
            producer: 'A&B<C>', modifyDate: _iso);
        expect(out, isNotNull);
        expect(utf8.decode(out!),
            contains('<pdf:Producer>A&amp;B&lt;C&gt;</pdf:Producer>'));
      });

      test('an open element without its close never walks twice', () {
        final flow = _flow('<rdf:RDF '
            'xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">\n'
            '<rdf:Description rdf:about="" '
            'xmlns:xmp="http://ns.adobe.com/xap/1.0/">\n'
            '<xmp:ModifyDate>1111\n</rdf:Description>\n</rdf:RDF>');
        final out =
            pdfXmpUpdateTwin(flow, producer: kSaveProducer, modifyDate: _iso);
        expect(out, isNotNull);
        final s = utf8.decode(out!);
        expect(s, contains('<xmp:MetadataDate>$_iso</xmp:MetadataDate>'));
        expect(s, contains('<xmp:ModifyDate>1111'));
        expect(s.contains('<xmp:ModifyDate>$_iso'), isFalse);
      });

      test('the contract walks the fixtures on both roads', () {
        /* pdfXmpUpdate rides the native core when the symbol resolves
           ( the PDFX_LIB of the CI ) and the twin otherwise, the loop
           proves the two roads answer the same bytes on every fixture,
           so the fallback never changes a word. */
        final fixtures = <Uint8List>[
          _flow(_description()),
          _flow(_description(withModify: false, withMetadata: false)),
          _flow(_description(withProducer: false, withPdfNs: false)),
          _flow(_description(withXmpNs: false, withPdfNs: false)),
          _flow('<rdf:RDF '
              'xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">\n'
              '<rdf:Description rdf:about="" '
              'xmlns:dc="http://purl.org/dc/elements/1.1/">\n'
              '<dc:title>KeepMe</dc:title>\n</rdf:Description>\n</rdf:RDF>'),
          Uint8List(0),
        ];
        for (final flow in fixtures) {
          for (final producer in ['', kSaveProducer, 'A&B<C>']) {
            for (final date in ['', _iso]) {
              final native = pdfXmpUpdate(flow,
                  producer: producer, modifyDate: date);
              final twin = pdfXmpUpdateTwin(flow,
                  producer: producer, modifyDate: date);
              if (native == null || twin == null) {
                expect(native, isNull, reason: 'the roads disagree on null');
                expect(twin, isNull, reason: 'the roads disagree on null');
              } else {
                expect(utf8.decode(native), utf8.decode(twin),
                    reason: 'the roads disagree on the bytes');
              }
            }
          }
        }
      });

      test('the pdf date answers its iso twin', () {
        expect(xmpIsoDateOfPdfDate(_saved), _iso);
        expect(xmpIsoDateOfPdfDate('D:20261220150405Z'),
            '2026-12-20T15:04:05Z');
        expect(xmpIsoDateOfPdfDate("D:20261220150405+01'00'"),
            '2026-12-20T15:04:05+01:00');
        expect(xmpIsoDateOfPdfDate('20261220150405'), '2026-12-20T15:04:05Z');
        expect(xmpIsoDateOfPdfDate('D:202612'), isNull);
        expect(xmpIsoDateOfPdfDate('wild'), isNull);
      });

      test('the realign contract: the native gate and the twin agree', () {
        /* realignDirectRoadEligible rides the native policy core when
           the export resolves ( the PDFP_LIB of the CI ) and the pure
           gate of the lot 523 otherwise, the grid proves the two roads
           answer the same word on every shape, decode table included. */
        final sizes = <List<int>>[
          [2480, 3507],
          [4, 2],
          [4000, 4000],
          [1024, 0],
          [0, 768],
        ];
        final pages = <List<double>>[
          [595.0, 842.0],
          [200.0, 100.0],
          [400.0, 400.0],
          [0.0, 842.0],
        ];
        for (final img in sizes) {
          for (final page in pages) {
            for (final hasDecode in [false, true]) {
              final road = realignDirectRoadEligible(
                  imageHasDecode: hasDecode,
                  imageWidth: img[0],
                  imageHeight: img[1],
                  pageWidthPt: page[0],
                  pageHeightPt: page[1]);
              final twin = !hasDecode &&
                  ocrRealignDirectEligible(img[0], img[1], page[0], page[1]);
              expect(road, twin,
                  reason: 'the roads disagree on ${img[0]}x${img[1]} '
                      'on ${page[0]}x${page[1]} decode=$hasDecode');
              if (hasDecode) expect(road, isFalse);
            }
          }
        }
      });

      test('the inspection reports the /Decode table of the image', () {
        final plain = inspectPdfRealignPages(_scanPagePdf(), const <int>[1])
            .single;
        expect(plain.ok, isTrue);
        expect(plain.imageHasDecode, isFalse);
        expect(plain.jpegOffset, greaterThan(0));
        /* the small scan reads like its page: the direct road answers */
        expect(
            realignDirectRoadEligible(
                imageHasDecode: plain.imageHasDecode,
                imageWidth: plain.imageWidth,
                imageHeight: plain.imageHeight,
                pageWidthPt: plain.widthPt,
                pageHeightPt: plain.heightPt),
            isTrue);
        final inverted = inspectPdfRealignPages(
            _scanPagePdf(decode: true), const <int>[1]).single;
        expect(inverted.ok, isTrue);
        /* the span answers even with the table: the gate refuses it */
        expect(inverted.imageHasDecode, isTrue);
        expect(inverted.jpegOffset, greaterThan(0));
        expect(
            realignDirectRoadEligible(
                imageHasDecode: inverted.imageHasDecode,
                imageWidth: inverted.imageWidth,
                imageHeight: inverted.imageHeight,
                pageWidthPt: inverted.widthPt,
                pageHeightPt: inverted.heightPt),
            isFalse);
        final array = inspectPdfRealignPages(
            _scanPagePdf(arrayFilter: true), const <int>[1]).single;
        expect(array.ok, isTrue);
        expect(array.imageHasDecode, isFalse);
        expect(array.jpegOffset, 0);
      });

      test('the save keeps the xmp flow honest, plain or flate', () {
        for (final flate in [false, true]) {
          final src = _xmpPdf(flate: flate);
          final out = stampSaveInfo(src, _saved);
          /* the info keeps its honesty */
          final info = readInfoDict(out);
          expect(info!['Producer'], kSaveProducer);
          expect(info['ModDate'], _saved);
          final text = latin1.decode(out);
          /* the update rides three rows: the info, the new metadata
             stream, the catalog copy that points at it */
          expect(text, contains('xref\n6 3\n'));
          expect(text, contains('/Root 8 0 R'));
          expect(text, contains('/Info 6 0 R'));
          expect(text, contains('/Metadata 7 0 R'));
          /* the new metadata stream answers the words of the save */
          final objAt = text.indexOf('7 0 obj');
          expect(objAt, greaterThan(0));
          final streamAt = text.indexOf('stream\n', objAt);
          final endAt = text.indexOf('\nendstream', streamAt);
          final packed = out.sublist(streamAt + 'stream\n'.length, endAt);
          final flow = utf8.decode(ZLibCodec().decode(packed));
          expect(flow, contains('<pdf:Producer>$kSaveProducer</pdf:Producer>'));
          expect(flow, contains('<xmp:ModifyDate>$_iso</xmp:ModifyDate>'));
          expect(flow, contains('<xmp:MetadataDate>$_iso</xmp:MetadataDate>'));
          expect(flow.contains('Stale Producer 9.0'), isFalse);
          /* the original bytes never move: the info of the fixture and
             its old flow stay, the update adds no stale word ( the
             flate of the fixture keeps its old flow compressed, only
             the plain words of the info answer the count ) */
          expect('Stale Producer 9.0'.allMatches(text).length, flate ? 1 : 2);
          /* the second save walks the chain: the catalog of the update
             answers and its metadata updates again */
          const second = "D:20261221090000+01'00'";
          final again = stampSaveInfo(out, second);
          final text2 = latin1.decode(again);
          expect(text2, contains('xref\n9 3\n'));
          expect(text2, contains('/Root 11 0 R'));
          final objAt2 = text2.indexOf('10 0 obj');
          expect(objAt2, greaterThan(0));
          final streamAt2 = text2.indexOf('stream\n', objAt2);
          final endAt2 = text2.indexOf('\nendstream', streamAt2);
          final packed2 =
              again.sublist(streamAt2 + 'stream\n'.length, endAt2);
          final flow2 = utf8.decode(ZLibCodec().decode(packed2));
          expect(flow2,
              contains('<xmp:ModifyDate>2026-12-21T09:00:00+01:00'
                  '</xmp:ModifyDate>'));
          expect(flow2, contains('<pdf:Producer>$kSaveProducer</pdf:Producer>'));
        }
      });

      test('a file without xmp answers the bytes of always', () {
        final out = stampSaveInfo(_plainPdf(), _saved);
        final info = readInfoDict(out);
        expect(info!['Producer'], kSaveProducer);
        expect(info['ModDate'], _saved);
        final text = latin1.decode(out);
        expect(text, contains('xref\n4 1\n'));
        expect(text, contains('/Root 1 0 R'));
        expect(text, contains('/Info 4 0 R'));
        expect(text.contains('/Type /Metadata'), isFalse);
      });

      test('the sources pin the native walk and the wiring', () {
        final header = File('native/pdf_xmp/pdf_xmp.h').readAsStringSync();
        expect(header, contains('PDFX_EXPORT int pdfx_update_metadata('));
        expect(header, contains('PDFX_ERR_CAPACITY = -2'));
        final core = File('native/pdf_xmp/pdf_xmp.cpp').readAsStringSync();
        expect(core,
            contains('int replaceInner(std::string* s, const char* open,'));
        final policy = File('native/pdf_policy/pdf_policy.h').readAsStringSync();
        expect(policy,
            contains('PDFP_EXPORT int pdfp_realign_direct_eligible('));
        final policyCore =
            File('native/pdf_policy/pdf_policy.cpp').readAsStringSync();
        expect(policyCore, contains('hasDecodeArray != 0'));
        final dart = File('lib/pdf_format/pdf_xmp.dart').readAsStringSync();
        expect(dart, contains('typedef _UpdateD = int Function('));
        final plan =
            File('lib/pdf_editor/ocr/ocr_realign_plan.dart').readAsStringSync();
        expect(plan, contains('bool realignDirectRoadEligible('));
        expect(plan,
            contains("lib.lookupFunction<_EligC, _EligD>("));
        expect(plan, contains("'pdfp_realign_direct_eligible'"));
        final screen = _screenSource();
        expect(screen,
            contains('show kRealignJpegQuality, realignDirectRoadEligible;'));
        final screenOcr =
            File('lib/pdf_editor/screen_ocr.dart').readAsStringSync();
        expect(screenOcr, contains('annotations: false'));
        expect(screenOcr,
            contains("imageHasDecode: raw['imageHasDecode'] == true,"));
        final stamper =
            File('lib/pdf_format/pdf_stamper.dart').readAsStringSync();
        final stamperRealign = File(
            'lib/pdf_format/pdf_stamper_realign.dart').readAsStringSync();
        final stamperSave =
            File('lib/pdf_format/pdf_stamper_save.dart').readAsStringSync();
        expect(stamperRealign,
            contains("imageHasDecode = image.dict['Decode'] != null;"));
        /* the flow the reader hands over is already decoded: the flate
           of the filter never cooks twice */
        expect(stamperSave, contains('final flow = meta.data;'));
        expect(stamper,
            contains("import 'package:lestang_outils/pdf_format/pdf_xmp.dart'"));
        final ci = File('.github/workflows/ci.yml').readAsStringSync();
        /* the lot 534 moved the path to GITHUB_ENV, the compiles and
           the tests answer separate steps */
        expect(ci, contains(r'"PDFX_LIB=$RUNNER_TEMP/libpdfx.so" >> "$GITHUB_ENV"'));
        expect(ci, contains('native/pdf_xmp/pdf_xmp_smoke.cpp'));
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('311-646'));
        final win = File('windows/runner/CMakeLists.txt').readAsStringSync();
        expect(win,
            contains(r'"${CMAKE_SOURCE_DIR}/../native/pdf_xmp/pdf_xmp.cpp"'));
        final linux = File('linux/runner/CMakeLists.txt').readAsStringSync();
        expect(linux,
            contains(r'"${CMAKE_SOURCE_DIR}/../native/pdf_xmp/pdf_xmp.cpp"'));
      });
  });
}
