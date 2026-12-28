/* Lot 580: the PDF lot suites of the lots walk one file. Every
   original suite keeps its header, its lot group and its pins
   verbatim below; the consolidation never rewrites an
   assertion, it only packs the suites ( a colliding private
   class walks the prefix of its lot ). The ceiling pin of
   the living comment walks here too (1 pins of 311-614).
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
