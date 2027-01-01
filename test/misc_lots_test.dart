/* Lot 580: the misc lot suites of the lots walk one file. Every
   original suite keeps its header, its lot group and its pins
   verbatim below; the consolidation never rewrites an
   assertion, it only packs the suites ( a colliding private
   class walks the prefix of its lot ). The ceiling pin of
   the living comment walks here too (1 pins of 311-646).
   SPDX-License-Identifier: MIT. */
import 'dart:io';
import 'dart:typed_data' show Uint8List;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/image_edge.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/os_sandbox/src/macos_worker_client.dart';
import 'package:lestang_outils/render_worker/pdf_render_client.dart'
    show nativeTileDpiOf, nativeTileScaleOk, nativeTileRouteFits,
        nativeTileBitmapOk, nativeReadStructureOf, nativeReadTextOf, nativeSearchOf,
        nativeDocInfoOf, nativeSignaturesOf, nativeBgraTileOk;
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart'
    show PageTextRaw, SearchHit;
import 'package:lestang_outils/features/pdf_signature/pdf_signature.dart'
    show PdfSignatureInfo;
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_permissions.dart' show EditorPermissions;
import 'package:lestang_outils/pdf_editor/model/save_policy.dart' show savePolicyOf, savePolicyTwin;
import 'package:lestang_outils/pdf_editor/ui/ribbon/pdf_ribbon.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_model.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_tab_strip.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/search_bar.dart' show SearchBarTemplate;
import 'package:lestang_outils/pdf_editor/ui/titlebar/bar_separator.dart';
import 'package:lestang_outils/pdf_editor/ui/titlebar/doc_name_badge.dart';
import 'package:lestang_outils/pdf_editor/ui/titlebar/pdf_titlebar.dart';
import 'package:lestang_outils/pdf_editor/ui/titlebar/qat_buttons.dart';
import 'package:lestang_outils/pdf_editor/ui/titlebar/title_search_box.dart';
import 'package:lestang_outils/shared/mock_slider.dart';
import 'package:lestang_outils/shared/mock_spinner.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

PdfEditorViewState _lot424Ribbonstate() => const PdfEditorViewState(
      busy: false,
      hasDocument: true,
      documentPath: '/tmp/rapport-283.pdf',
      pageCount: 3,
      selectedCount: 0,
      marksCount: 0,
      recentPaths: ['/tmp/rapport-283.pdf'],
      canMakeDefault: false,
      searchOpen: false,
      outlineOpen: false,
      railOpen: false,
      viewMode: 0,
      formatVisible: false,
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
Widget _lot424Ribbonhost(Widget child) => MaterialApp(home: Scaffold(body: child));

class _lot424RibbonFakeActions implements PdfEditorActions {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

PdfEditorViewState _lot424Titlebarstate({String name = 'rapport-283.pdf', bool modified = false}) =>
    PdfEditorViewState(
      busy: false,
      hasDocument: true,
      documentPath: '/tmp/$name',
      pageCount: 3,
      selectedCount: 0,
      marksCount: 0,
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
Widget _lot424Titlebarhost(Widget child) => MaterialApp(home: Scaffold(body: child));

class _lot424TitlebarFakeActions implements PdfEditorActions {
  final calls = <String>[];

  @override
  void undoMark() => calls.add('undo');

  @override
  void redoMark() => calls.add('redo');

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

PdfEditorViewState _lot425Chromestate({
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
Widget _lot425Chromehost(Widget child) => MaterialApp(home: Scaffold(body: child));
Future<void> _wide(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1600, 600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _lot425ChromeFakeActions implements PdfEditorActions {
  final calls = <String>[];

  @override
  void undoMark() => calls.add('undo');

  @override
  void redoMark() => calls.add('redo');

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

String _renderClientSource() => [
      'pdf_render_client.dart',
      'pdf_render_shard.dart',
      'pdf_render_facade.dart',
      'pdf_render_reads.dart',
      'pdf_render_tile_queue.dart',
    ]
        .map((name) => File('lib/render_worker/$name').readAsStringSync())
        .join();

String _osSandboxSource() {
  var source = File('windows/runner/os_sandbox.cpp').readAsStringSync();
  const fragments = ['core', 'spawn'];
  for (final fragment in fragments) {
    source = source.replaceFirstMapped(
      '#include "os_sandbox/$fragment.inc"\n',
      (_) => File('windows/runner/os_sandbox/$fragment.inc').readAsStringSync(),
    );
  }
  return source;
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
  group('Lot 423 ribbon strip', () {
    // original file: pdf_ribbon_strip_lot423_test.dart
    /* Lot 550: the double click reads an injected clock, so this test no
       longer depends on the real time of a loaded macOS runner.
       Lot 423: the row of the ribbon tabs folds the strip on a double
       click, the Deplier button of the right end brings it back and
       only shows while the strip is folded. The row reads Affichage
       after the rename, Protéger right after it.
       SPDX-License-Identifier: MIT. */

    Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

      testWidgets('a double click folds the strip, Deplier brings it back',
          (tester) async {
        tester.view.physicalSize = const Size(1400, 600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final tr = Translator('fr');
        var open = true;
        var fakeNow = DateTime.utc(2026);

        await tester.pumpWidget(_host(StatefulBuilder(
          builder: (context, setLocal) => RibbonTabStrip(
            translator: tr,
            palette: editorPalette(false),
            tab: PdfRibbonTab.home,
            formatVisible: false,
            fileOpen: false,
            onSelectTab: (_) {},
            onOpenFile: () {},
            collapsed: !open,
            onToggle: () => setLocal(() => open = !open),
            now: () => fakeNow,
          ),
        )));

        /* the strip is open, the Deplier button owns no seat */
        expect(find.text(tr.t('pdf-ribbon-expand')), findsNothing);

        /* the double click of a tab folds the strip */
        await tester.tap(find.text(tr.t('home')));
        fakeNow = fakeNow.add(const Duration(milliseconds: 60));
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tap(find.text(tr.t('home')));
        await tester.pumpAndSettle();
        expect(open, isFalse);
        expect(find.text(tr.t('pdf-ribbon-expand')), findsOneWidget);

        /* the button of the right end brings the strip back, then it
           leaves the row */
        await tester.tap(find.text(tr.t('pdf-ribbon-expand')));
        await tester.pumpAndSettle();
        expect(open, isTrue);
        expect(find.text(tr.t('pdf-ribbon-expand')), findsNothing);
      });

      testWidgets('the row reads Affichage then Protéger', (tester) async {
        tester.view.physicalSize = const Size(1400, 600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final tr = Translator('fr');

        await tester.pumpWidget(_host(RibbonTabStrip(
          translator: tr,
          palette: editorPalette(false),
          tab: PdfRibbonTab.view,
          formatVisible: false,
          fileOpen: false,
          onSelectTab: (_) {},
          onOpenFile: () {},
        )));

        expect(find.text(tr.t('pdf-tab-protect')), findsOneWidget);
        final view = tester.getTopLeft(find.text(tr.t('pdf-tab-view'))).dx;
        final protect = tester.getTopLeft(find.text(tr.t('pdf-tab-protect'))).dx;
        final organize = tester.getTopLeft(find.text(tr.t('pdf-tab-organize'))).dx;
        /* lot 423: the Protect tab walks right after View ( renamed
           Affichage ), before the Organize tab */
        expect(view < protect, isTrue);
        expect(protect < organize, isTrue);
      });
  });

  group('Lot 423 shared controls', () {
    // original file: shared_controls_lot423_test.dart
    /* Lot 423: the two gabarits of the editor. The slider reads the
       mockup ( 104 px wide, steps of five between 25 and 400 ), the
       loading wheel turns an arc of the accent, and no Material
       indicator answers the walks of the window any more.
       SPDX-License-Identifier: MIT. */

    Widget _host(Widget child) =>
        MaterialApp(home: Scaffold(body: Center(child: child)));

      testWidgets('the slider of the mockup reads 104 px, steps of five',
          (tester) async {
        final calls = <double>[];
        await tester.pumpWidget(_host(MockSlider(
          value: 100,
          min: 25,
          max: 400,
          divisions: 75,
          accent: const Color(0xFFD21339),
          onChanged: calls.add,
        )));

        expect(tester.getSize(find.byType(MockSlider)), const Size(104, 24));
        final slider = tester.widget<Slider>(find.byType(Slider));
        expect(slider.min, 25);
        expect(slider.max, 400);
        expect(slider.divisions, 75);

        /* a walk of the pointer answers the caller by steps of five */
        await tester.drag(find.byType(Slider), const Offset(30, 0));
        await tester.pump();
        expect(calls, isNotEmpty);
        /* the grid of 5 carries the rounding noise of the divisions, so
           the walk is measured against the nearest step, not by a modulo */
        for (final v in calls) {
          final step = ((v - 25) / 5).round() * 5 + 25;
          expect(step, closeTo(v, 1e-6));
        }
      });

      testWidgets('the wheel of the mockup turns an arc of the accent',
          (tester) async {
        await tester.pumpWidget(
            _host(const MockSpinner(size: 24, color: Color(0xFFD21339))));

        expect(tester.getSize(find.byType(MockSpinner)), const Size(24, 24));
        /* the Material indicator left the walks of the editor */
        expect(find.byType(CircularProgressIndicator), findsNothing);

        /* the turn never settles, a busy sign has no rest */
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(MockSpinner), findsOneWidget);

        /* the unmount stops the turn, no ticker outlives the test */
        await tester.pumpWidget(_host(const SizedBox()));
      });
  });

  group('Lot 424 ribbon', () {
    // original file: pdf_ribbon_lot424_test.dart
    /* Lot 424: the Expand button rides the middle of the tabs and lost its
       chevron, and a ribbon that came for one visit folds at its next
       click, the gesture of Word.
       SPDX-License-Identifier: MIT. */

      testWidgets('the Expand button rides the tabs and carries no chevron',
          (tester) async {
        final tr = Translator('fr');
        tester.view.physicalSize = const Size(1200, 400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_lot424Ribbonhost(RibbonTabStrip(
          translator: tr,
          palette: editorPalette(false),
          tab: PdfRibbonTab.home,
          formatVisible: false,
          fileOpen: false,
          onSelectTab: (_) {},
          onOpenFile: () {},
          collapsed: true,
          onToggle: () {},
        )));

        final label = find.text(tr.t('pdf-ribbon-expand'));
        expect(label, findsOneWidget);
        /* lot 424: the word alone, the chevron left the button */
        expect(find.byIcon(Icons.expand_more), findsNothing);

        /* the middle of the button sits on the middle of the tabs, not on
           the floor of the strip */
        final seat = tester.getCenter(label);
        final tab = tester.getCenter(find.text(tr.t('home')));
        expect((seat.dy - tab.dy).abs(), lessThan(1.5));

        /* and it keeps the height of the Reply button of the threads */
        final frame = tester.getSize(
            find.ancestor(of: label, matching: find.byType(Container)).first);
        expect(frame.height, kRibbonExpandHeight);
      });

      testWidgets('a ribbon that came for one visit folds at its next click',
          (tester) async {
        final tr = Translator('fr');
        var folded = 0;

        await tester.pumpWidget(_lot424Ribbonhost(PdfRibbon(
          translator: tr,
          dark: false,
          state: _lot424Ribbonstate(),
          actions: _lot424RibbonFakeActions(),
          tab: PdfRibbonTab.home,
          onSelectTab: (_) {},
          onOpenFile: () {},
          fileOpen: false,
          transient: true,
          onFold: () => folded++,
        )));

        expect(find.text(tr.t('pdf-group-clipboard')), findsOneWidget);
        await tester.tap(find.text(tr.t('pdf-group-clipboard')));
        await tester.pump();
        expect(folded, 1);
      });

      testWidgets('a pinned ribbon ignores the click of its body',
          (tester) async {
        final tr = Translator('fr');
        var folded = 0;

        await tester.pumpWidget(_lot424Ribbonhost(PdfRibbon(
          translator: tr,
          dark: false,
          state: _lot424Ribbonstate(),
          actions: _lot424RibbonFakeActions(),
          tab: PdfRibbonTab.home,
          onSelectTab: (_) {},
          onOpenFile: () {},
          fileOpen: false,
          onFold: () => folded++,
        )));

        await tester.tap(find.text(tr.t('pdf-group-clipboard')));
        await tester.pump();
        expect(folded, 0);
      });
  });

  group('Lot 424 titlebar', () {
    // original file: pdf_titlebar_lot424_test.dart
    /* Lot 424: the quick access buttons read 45 px, the history sits right
       of the print and the disabled buttons answer the hover like the
       others; the name of the document runs until 45 px before the search
       box.
       SPDX-License-Identifier: MIT. */

      const icons = [
        Icons.folder_open_outlined,
        Icons.save_outlined,
        Icons.print_outlined,
        Icons.undo,
        Icons.redo,
      ];

      testWidgets('the quick access buttons read 45 px of width', (tester) async {
        final tr = Translator('fr');
        await tester.pumpWidget(_lot424Titlebarhost(QatButtons(
          translator: tr,
          palette: editorPalette(false),
          actions: _lot424TitlebarFakeActions(),
          canUndo: true,
          canRedo: true,
        )));

        for (final icon in icons) {
          final seat = tester.getSize(find.byType(QatButton).at(icons.indexOf(icon)));
          expect(seat.width, kQatButtonWidth);
          expect(seat.height, kQatButtonHeight);
          expect(find.byIcon(icon), findsOneWidget);
        }
      });

      testWidgets('the history sits right of the print', (tester) async {
        final tr = Translator('fr');
        await tester.pumpWidget(_lot424Titlebarhost(QatButtons(
          translator: tr,
          palette: editorPalette(false),
          actions: _lot424TitlebarFakeActions(),
          canUndo: true,
          canRedo: true,
        )));

        double x(IconData icon) => tester.getCenter(find.byIcon(icon)).dx;
        expect(x(Icons.folder_open_outlined), lessThan(x(Icons.save_outlined)));
        expect(x(Icons.save_outlined), lessThan(x(Icons.print_outlined)));
        expect(x(Icons.print_outlined), lessThan(x(Icons.undo)));
        expect(x(Icons.undo), lessThan(x(Icons.redo)));
      });

      testWidgets('a disabled button answers the hover like the others',
          (tester) async {
        final tr = Translator('fr');
        final palette = editorPalette(false);
        await tester.pumpWidget(_lot424Titlebarhost(QatButtons(
          translator: tr,
          palette: palette,
          actions: _lot424TitlebarFakeActions(),
          /* lot 424: no history, the pair sleeps */
          canUndo: false,
          canRedo: false,
        )));

        Finder seat(IconData icon) => find
            .ancestor(of: find.byIcon(icon), matching: find.byType(DecoratedBox))
            .first;

        BoxDecoration deco(IconData icon) =>
            tester.widget<DecoratedBox>(seat(icon)).decoration as BoxDecoration;

        expect(deco(Icons.undo).color, Colors.transparent);

        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);
        await mouse.moveTo(tester.getCenter(find.byIcon(Icons.undo)));
        await tester.pumpAndSettle();
        expect(deco(Icons.undo).color, palette.hover);

        /* the pointer leaves, the wash leaves */
        await mouse.moveTo(const Offset(1, 1));
        await tester.pumpAndSettle();
        expect(deco(Icons.undo).color, Colors.transparent);
      });

      testWidgets('the name of the document stops 45 px before the search',
          (tester) async {
        final tr = Translator('fr');
        await tester.pumpWidget(_lot424Titlebarhost(SizedBox(
          width: 300,
          child: DocNameBadge(
            translator: tr,
            palette: editorPalette(false),
            state: _lot424Titlebarstate(name: 'un-nom-de-document-vraiment-tres-long.pdf'),
          ),
        )));

        final text = tester.getRect(find.byType(Text));
        /* lot 424: the 45 px the search box keeps, and the room the name
           really used */
        expect(text.right, lessThanOrEqualTo(300 - kDocNameGap + 0.5));
        expect(text.width, greaterThan(200));
      });
  });

  group('Lot 425 chrome', () {
    // original file: pdf_chrome_lot425_test.dart
    /* Lot 425: the title bar loses the words of the app, the groups of
       its row wear a separator ( after the logo, between the print and
       the history, before the name of the document ), the search box
       sits on the middle of the bar and its words on the middle of the
       box, and the chevron of the history opens the steps of its stack.
       The tabs of the ribbon wear their words in 600, the red seat of
       the charte with white words when they are active and the black
       ink when they are not.
       SPDX-License-Identifier: MIT. */

      testWidgets('the bar wears its three separators and no app name',
          (tester) async {
        final tr = Translator('fr');
        await _wide(tester);
        await tester.pumpWidget(_lot425Chromehost(PdfTitleBar(
          translator: tr,
          dark: false,
          state: _lot425Chromestate(),
          actions: _lot425ChromeFakeActions(),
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
        await tester.pumpWidget(_lot425Chromehost(PdfTitleBar(
          translator: tr,
          dark: false,
          state: _lot425Chromestate(),
          actions: _lot425ChromeFakeActions(),
        )));

        final bar = tester.getRect(find.byType(PdfTitleBar));
        final box = tester.getRect(find.byType(TitleSearchBox));
        expect((box.center.dy - bar.center.dy).abs(), lessThan(0.5));

        /* lot 425: the words of the field on the middle of the box. Lot 441:
           the invite rides INSIDE the field ( InputDecoration.hintText ),
           the decorator sits it on the very baseline of the words: the
           invite renders under the box, the line of the words keeps the
           middle of the frame */
        final search = tester.widget<SearchBarTemplate>(find.descendant(
            of: find.byType(TitleSearchBox),
            matching: find.byType(SearchBarTemplate)));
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
        await tester.pumpWidget(_lot425Chromehost(QatButtons(
          translator: tr,
          palette: editorPalette(false),
          actions: _lot425ChromeFakeActions(),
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
        await tester.pumpWidget(_lot425Chromehost(QatButtons(
          translator: tr,
          palette: editorPalette(false),
          actions: _lot425ChromeFakeActions(),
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
        await tester.pumpWidget(_lot425Chromehost(RibbonTabStrip(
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
  });

  group('Lot 498 os sandbox', () {
    // original file: os_sandbox_lot498_test.dart
    /* Lot 498: source contracts for the Windows-only sandbox boundary.
       The portable quoting vectors and the Windows CommandLineToArgvW round
       trip are dynamic proofs in win_command_line_smoke.cpp. ACLs, AppContainer
       and handle ownership still require the Windows runner; these source
       checks do not pretend to execute them on Linux.
       SPDX-License-Identifier: MIT. */

      final native = _osSandboxSource();
      final quoting = File('windows/runner/win_command_line.h').readAsStringSync();
      final smoke =
          File('windows/runner/win_command_line_smoke.cpp').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final docs = File('docs/ffi-robustesse.md').readAsStringSync();
      final client =
          _renderClientSource();
      final bundle =
          File('lib/core/os_sandbox/src/sandbox_bundle.dart').readAsStringSync();

      final spawnAt = native.indexOf('DWORD Spawn(');
      final spawnEnd = native.indexOf('// Locks a directory', spawnAt);
      final spawn = spawnAt >= 0 && spawnEnd > spawnAt
          ? native.substring(spawnAt, spawnEnd)
          : '';

      test('the UTF conversions allocate what Windows writes', () {
        expect(native, contains('s.data(), bytes, nullptr, 0'));
        expect(native, contains("std::wstring w(static_cast<size_t>(n), L'\\0');"));
        expect(native, contains('w.data(), wide, nullptr, 0, nullptr, nullptr'));
        expect(native, contains("std::string s(static_cast<size_t>(n), '\\0');"));
        expect(native, contains('MB_ERR_INVALID_CHARS'));
        expect(native, contains('WC_ERR_INVALID_CHARS'));
        expect(native, isNot(contains('w.c_str(), -1, w.data(), n)')));
      });

      test('the job handle has one owner on every spawn refusal', () {
        expect(spawn, contains('HANDLE job = MakeJob(ocr, memoryMb);'));
        expect(spawn, contains('ScopedHandle jobGuard(job);'));
        expect(spawn, contains('jobGuard.release();'));
        expect(spawn, isNot(contains('CloseHandle(job)')));
        expect(spawn.indexOf('ScopedHandle jobGuard(job);'),
            greaterThan(spawn.indexOf('if (job == nullptr)')));
        expect(native, contains('ScopedHandle(const ScopedHandle &) = delete;'));
      });

      test('the command line uses the checked Windows quoting', () {
        expect(spawn, contains('os_sandbox::QuoteWindowsArg(exePath)'));
        expect(spawn, contains('os_sandbox::QuoteWindowsArg(a)'));
        expect(spawn, contains('TryToWide(a, &wide)'));
        expect(spawn, contains('ScopedHandle processGuard(pi.hProcess)'));
        expect(spawn, contains('ScopedAttributeList attrsGuard(attrs)'));
        expect(spawn, contains('processGuard.release()'));
        expect(spawn, contains('cmd.size() >= 32767'));
        expect(quoting, contains('out.append(backslashes * 2 + 1'));
        expect(quoting, contains('out.append(backslashes * 2, L'));
        expect(smoke, contains('CommandLineToArgvW'));
        expect(smoke, contains('QuoteWindowsArg(L"abc\\\\")'));
        expect(ci, contains('win_command_line_smoke'));
      });

      test('native paths stay under the canonical container root', () {
        expect(native, contains('bool CanonicalContainerPath('));
        expect(native, contains('std::filesystem::canonical'));
        expect(native, contains('_wcsnicmp'));
        expect(spawn, contains('CanonicalContainerPathUtf8(exe, &exePath)'));
        expect(spawn, contains('CanonicalContainerPathUtf8(workDir, &workPath)'));
        expect(native.split('CanonicalContainerPathUtf8(path, &canonical)').length - 1, 4,
            reason: 'hardenDir, dirAcl, the SDDL evidence and the native probe share the same boundary');
        expect(client, contains("createTemp('lestang-render-')"));
        expect(bundle, contains('Future<String?> containerBundleExe()'));
      });

      test('the documentation keeps the dynamic and residual limits explicit', () {
        expect(docs, contains('Lot 498'));
        expect(docs, contains('CommandLineToArgvW'));
        expect(docs, contains('course'));
        expect(docs, contains('ACL'));
      });
  });

  group('Lot 500 image dimensions', () {
    // original file: image_dimensions_lot500_test.dart

      void le32(List<int> b, int at, int value) {
        b[at] = value & 0xff;
        b[at + 1] = (value >> 8) & 0xff;
        b[at + 2] = (value >> 16) & 0xff;
        b[at + 3] = (value >> 24) & 0xff;
      }

      test('PNG and JPEG headers expose width and height', () {
        final png = List<int>.filled(24, 0)
          ..[0] = 0x89
          ..[1] = 0x50
          ..[2] = 0x4e
          ..[3] = 0x47
          ..[4] = 0x0d
          ..[5] = 0x0a
          ..[6] = 0x1a
          ..[7] = 0x0a
          ..[16] = 0
          ..[17] = 0
          ..[18] = 0
          ..[19] = 4
          ..[20] = 0
          ..[21] = 0
          ..[22] = 0
          ..[23] = 3;
        final pngSize = imageDimensionsOf(png);
        expect(pngSize?.width, 4);
        expect(pngSize?.height, 3);

        final jpeg = <int>[
          0xff, 0xd8,
          0xff, 0xe0, 0x00, 0x04, 0x00, 0x00,
          0xff, 0xc0, 0x00, 0x07, 0x08, 0x00, 0x02, 0x00, 0x03,
        ];
        final jpegSize = imageDimensionsOf(jpeg);
        expect(jpegSize?.width, 3);
        expect(jpegSize?.height, 2);
      });

      test('WebP VP8X header exposes width and height', () {
        final webp = List<int>.filled(30, 0)
          ..[0] = 0x52
          ..[1] = 0x49
          ..[2] = 0x46
          ..[3] = 0x46
          ..[8] = 0x57
          ..[9] = 0x45
          ..[10] = 0x42
          ..[11] = 0x50
          ..[12] = 0x56
          ..[13] = 0x50
          ..[14] = 0x38
          ..[15] = 0x58
          ..[24] = 3
          ..[27] = 2;
        final size = imageDimensionsOf(webp);
        expect(size?.width, 4);
        expect(size?.height, 3);
      });

      test('BMP accepts bottom-up and top-down positive canvases', () {
        final bottomUp = List<int>.filled(26, 0)
          ..[0] = 0x42
          ..[1] = 0x4d;
        le32(bottomUp, 14, 40);
        le32(bottomUp, 18, 5);
        le32(bottomUp, 22, 6);
        final a = imageDimensionsOf(bottomUp);
        expect(a?.width, 5);
        expect(a?.height, 6);

        final topDown = List<int>.from(bottomUp);
        le32(topDown, 22, -6);
        final b = imageDimensionsOf(topDown);
        expect(b?.width, 5);
        expect(b?.height, 6);
      });

      test('truncated or inconsistent headers are refused', () {
        expect(imageDimensionsOf(const [0xff, 0xd8, 0xff]), isNull);
        expect(imageDimensionsOf(const [0x42, 0x4d]), isNull);
        final png = List<int>.filled(24, 0);
        expect(imageDimensionsOf(png), isNull);
      });
  });

  group('Lot 524 policy', () {
    // original file: pdf_policy_lot524_test.dart
    /* The tests of the native save policy ( lot 524 ): the pure twin
       pins the clauses of the lots 348, 355, 371 and 472, the
       contract walks the whole input space and proves the native
       core and the Dart twin answer the same table when the symbols
       resolve ( the CI hands PDFP_LIB, the machine of the user
       answers the twin and the loop stays green on both sides ), and
       the source pins keep the native table, the honest eols of the
       lot 524 and the wiring of the CI in one place.
       SPDX-License-Identifier: MIT. */

    /* The permissions of one scenario: the policy reads the docMdp and
       the two bits of /P it owns, the rest answers true. */
    EditorPermissions _perm(
        {int docMdp = 0, bool canModify = true, bool canAnnotate = true}) {
      return EditorPermissions(
          canPrint: true,
          canModify: canModify,
          canCopy: true,
          canAnnotate: canAnnotate,
          canFillForms: true,
          canExtract: true,
          canAssemble: true,
          canHqPrint: true,
          owner: false,
          docMdp: docMdp);
    }

      test('a free document answers the complete rewrite', () {
        final a = savePolicyOf(
            perm: _perm(),
            sigStatus: 'none',
            certified: false,
            protected: false,
            contentChanged: true,
            marksChanged: true);
        expect(a.allowed, true);
        expect(a.incremental, false);
        expect(a.refusalKey, isNull);
        expect(a.protectedRefusal, false);
      });

      test('docMdp 1 refuses every change, annotations included', () {
        final a = savePolicyOf(
            perm: _perm(docMdp: 1),
            sigStatus: 'none',
            certified: false,
            protected: false,
            contentChanged: false,
            marksChanged: true);
        expect(a.allowed, false);
        expect(a.refusalKey, 'pdf-crypt-p-modify');
        expect(a.protectedRefusal, false);
      });

      test('the /P refuses the content it locks', () {
        final a = savePolicyOf(
            perm: _perm(canModify: false),
            sigStatus: 'none',
            certified: false,
            protected: false,
            contentChanged: true,
            marksChanged: false);
        expect(a.allowed, false);
        expect(a.refusalKey, 'pdf-crypt-p-modify');
      });

      test('the /P refuses the marks it locks', () {
        final a = savePolicyOf(
            perm: _perm(canAnnotate: false),
            sigStatus: 'none',
            certified: false,
            protected: false,
            contentChanged: false,
            marksChanged: true);
        expect(a.allowed, false);
        expect(a.refusalKey, 'pdf-crypt-p-annot');
      });

      test('docMdp 2 accepts the marks and refuses the content', () {
        final marks = savePolicyOf(
            perm: _perm(docMdp: 2, canModify: false, canAnnotate: true),
            sigStatus: 'none',
            certified: false,
            protected: false,
            contentChanged: false,
            marksChanged: true);
        expect(marks.allowed, true);
        expect(marks.incremental, false);
        final content = savePolicyOf(
            perm: _perm(docMdp: 2, canModify: false, canAnnotate: true),
            sigStatus: 'none',
            certified: false,
            protected: false,
            contentChanged: true,
            marksChanged: false);
        expect(content.allowed, false);
        expect(content.refusalKey, 'pdf-crypt-p-modify');
      });

      test('a protected file answers the honest no, changed or not', () {
        for (final changed in [false, true]) {
          final a = savePolicyOf(
              perm: _perm(),
              sigStatus: 'none',
              certified: false,
              protected: true,
              contentChanged: changed,
              marksChanged: false);
          expect(a.allowed, false);
          expect(a.protectedRefusal, true);
          expect(a.refusalKey, isNull);
        }
      });

      test('the permissions answer before the encryption', () {
        final a = savePolicyOf(
            perm: _perm(canModify: false),
            sigStatus: 'none',
            certified: false,
            protected: true,
            contentChanged: true,
            marksChanged: false);
        expect(a.allowed, false);
        expect(a.refusalKey, 'pdf-crypt-p-modify');
        expect(a.protectedRefusal, false);
      });

      test('a signed or certified file only accepts the incremental save', () {
        for (final sig in ['valid', 'partial']) {
          final a = savePolicyOf(
              perm: _perm(),
              sigStatus: sig,
              certified: false,
              protected: false,
              contentChanged: true,
              marksChanged: true);
          expect(a.allowed, true);
          expect(a.incremental, true);
        }
        final certifiedAnswer = savePolicyOf(
            perm: _perm(),
            sigStatus: 'none',
            certified: true,
            protected: false,
            contentChanged: true,
            marksChanged: true);
        expect(certifiedAnswer.allowed, true);
        expect(certifiedAnswer.incremental, true);
      });

      test('the contract walks the whole input space', () {
        /* savePolicyOf rides the native core when the symbols resolve
           ( the PDFP_LIB of the CI ) and the twin otherwise, the loop
           proves the two tables answer the same words on every
           input, so the fallback never changes a decision. */
        const sigWords = ['none', 'valid', 'partial'];
        var walked = 0;
        for (final sig in sigWords) {
          for (var certified = 0; certified < 2; certified++) {
            for (var protected = 0; protected < 2; protected++) {
              for (final docMdp in [0, 1, 2]) {
                for (var canModify = 0; canModify < 2; canModify++) {
                  for (var canAnnotate = 0; canAnnotate < 2; canAnnotate++) {
                    for (var content = 0; content < 2; content++) {
                      for (var marks = 0; marks < 2; marks++) {
                        final perm = _perm(
                            docMdp: docMdp,
                            canModify: canModify == 1,
                            canAnnotate: canAnnotate == 1);
                        final native = savePolicyOf(
                            perm: perm,
                            sigStatus: sig,
                            certified: certified == 1,
                            protected: protected == 1,
                            contentChanged: content == 1,
                            marksChanged: marks == 1);
                        final twin = savePolicyTwin(
                            perm: perm,
                            sigStatus: sig,
                            certified: certified == 1,
                            protected: protected == 1,
                            contentChanged: content == 1,
                            marksChanged: marks == 1);
                        expect(native.allowed, twin.allowed,
                            reason: 'allowed disagrees on sig=$sig docMdp='
                                '$docMdp content=$content marks=$marks');
                        expect(native.incremental, twin.incremental,
                            reason: 'incremental disagrees on sig=$sig');
                        expect(native.refusalKey, twin.refusalKey);
                        expect(native.protectedRefusal, twin.protectedRefusal);
                        walked++;
                      }
                    }
                  }
                }
              }
            }
          }
        }
        expect(walked, 576);
      });

      test('the sources pin the native table and the wiring', () {
        final gitattr = File('.gitattributes').readAsStringSync();
        expect(gitattr, contains('*.dart text eol=lf'));
        expect(gitattr, contains('lib/pdf_editor/screen_ocr.dart -text'));
        expect(gitattr, contains('assets/ocr/*.yml -text'));
        final header = File('native/pdf_policy/pdf_policy.h').readAsStringSync();
        expect(
            header,
            contains(
                'PDFP_EXPORT int pdfp_save_policy(int sigStatus, int certified,'));
        expect(header, contains('PDFP_REFUSED = -1'));
        final core = File('native/pdf_policy/pdf_policy.cpp').readAsStringSync();
        expect(core, contains('if (encrypted != 0) return PDFP_REASON_ENCRYPTED;'));
        expect(
            core, contains('if (sigStatus != PDFP_SIG_NONE || certified != 0)'));
        final dart = File('lib/pdf_editor/model/save_policy.dart').readAsStringSync();
        expect(dart,
            contains('typedef _PolicyD = int Function(int, int, int, int, int, int, int, int);'));
        final ci = File('.github/workflows/ci.yml').readAsStringSync();
        /* the lot 534 moved the paths to GITHUB_ENV, the export
           of a step died with the step */
        expect(ci, contains(r'"PDFP_LIB=$RUNNER_TEMP/libpdfp.so" >> "$GITHUB_ENV"'));
        expect(ci, contains('native/pdf_policy/pdf_policy_smoke.cpp'));
        final win = File('windows/runner/CMakeLists.txt').readAsStringSync();
        expect(win,
            contains(r'"${CMAKE_SOURCE_DIR}/../native/pdf_policy/pdf_policy.cpp"'));
        final linux = File('linux/runner/CMakeLists.txt').readAsStringSync();
        expect(linux,
            contains(r'"${CMAKE_SOURCE_DIR}/../native/pdf_policy/pdf_policy.cpp"'));
        final screen = _screenSource();
        expect(screen, contains('show savePolicyOf;'));
        expect(screen, contains('final incremental = policy.incremental;'));
      });
  });

  group('Lot 591', () {
    /* Lot 591: the macOS XPC services separate document and network
       workers, supervise the process tree without RLIMIT_NPROC, and
       keep production jobs fail closed until physical validation. */
    final project = File('macos/Runner.xcodeproj/project.pbxproj').readAsStringSync();
    final documents = File('macos/DocumentsXPC/DocumentsXPC.entitlements').readAsStringSync();
    final network = File('macos/NetworkXPC/NetworkXPC.entitlements').readAsStringSync();
    final helper = File('macos/Helper/Helper.entitlements').readAsStringSync();
    final service = File('macos/XPCCommon/XPCWorkerService.swift').readAsStringSync();
    final supervisor = File('macos/XPCCommon/ProcessTreeSupervisor.swift').readAsStringSync();
    final bridging = File('macos/XPCCommon/XPCCommon-Bridging-Header.h').readAsStringSync();
    final bookmark = File('macos/XPCCommon/PowerBoxBookmark.swift').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();

    test('lot 591 embeds two signed XPC services', () {
      expect(project, contains('com.apple.product-type.xpc-service'));
      expect(project, contains('DocumentsXPC.xpc'));
      expect(project, contains('NetworkXPC.xpc'));
      expect(project, contains('dstSubfolderSpec = 16'));
      expect(project, contains(r'$(CONTENTS_FOLDER_PATH)/XPCServices'));
      expect(project, contains('CodeSignOnCopy'));
    });

    test('network and document entitlements stay separated', () {
      expect(documents, contains('com.apple.security.app-sandbox'));
      expect(documents, contains('com.apple.security.files.bookmarks.document-scope'));
      expect(documents, isNot(contains('network.client')));
      expect(documents, isNot(contains('network.server')));
      expect(network, contains('com.apple.security.network.client'));
      expect(network, isNot(contains('network.server')));
      expect(network, isNot(contains('bookmarks.document-scope')));
      expect(helper, contains('com.apple.security.app-sandbox'));
      expect(helper, contains('com.apple.security.inherit'));
      expect(helper, isNot(contains('network.client')));
      expect(helper, isNot(contains('bookmarks.document-scope')));
    });

    test('production jobs remain fail closed and process limits use no RLIMIT_NPROC', () {
      expect(service, contains('sandbox_backend_unavailable'));
      expect(service, isNot(contains('RLIMIT_NPROC')));
      expect(supervisor, contains('makeProcessSource'));
      expect(supervisor, contains('.fork'));
      expect(supervisor, contains('SIGKILL'));
      expect(supervisor, isNot(contains('RLIMIT_NPROC')));
      expect(bridging, contains('proc_listchildpids'));
      expect(bridging, contains('proc_pidinfo'));
    });

    test('PowerBox uses explicit security scoped access', () {
      expect(bookmark, contains('createPersistentBookmarkData'));
      expect(bookmark, contains('.withSecurityScope'));
      expect(bookmark, contains('.securityScopeAllowOnlyReadAccess'));
      expect(bookmark, contains('withResolvedPersistentURL'));
      expect(bookmark, contains('.withoutImplicitStartAccessing'));
      expect(bookmark, contains('startAccessingSecurityScopedResource'));
      expect(bookmark, contains('stopAccessingSecurityScopedResource'));
    });

    test('CI validates the XPC bundle on macOS', () {
      expect(ci, contains('311-646'));
      expect(ci, contains('tools/ci/test_macos_xpc.sh'));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
    });
  });

  group('Lot 597', () {
    /* Lot 597: the native macOS worker channel keeps Dart thin and
       fail-closed. The request never carries an executable path or a
       bookmark, the success reads only through the structured channel
       answer of the supervised job, and every refusal or malformed
       answer stays a refusal. */
    final channel = File(
            'lib/core/os_sandbox/src/macos_worker_client.dart')
        .readAsStringSync();

    test('the request carries the thin channel contract', () {
      const request =
          MacosWorkerRenderRequest(path: '/tmp/document.pdf', page: 2, dpi: 200);
      final map = request.toMap();
      expect(map['path'], '/tmp/document.pdf');
      expect(map['page'], 2);
      expect(map['dpi'], 200);
      expect(map.containsKey('workerPath'), isFalse);
      expect(map.containsKey('bookmark'), isFalse);
    });

    test('the exact scale rides only a raw crop', () {
      const request = MacosWorkerRenderRequest(
        path: '/tmp/document.pdf',
        scale: 1.25,
        crop: <double>[0, 0, 10, 10],
      );
      expect(request.toMap()['scale'], 1.25);
      expect(request.toMap()['crop'], <double>[0, 0, 10, 10]);
      expect(
        () => MacosWorkerRenderRequest(
            path: '/tmp/document.pdf', scale: 1.25),
        throwsAssertionError,
      );
    });

    test('a structured channel success decodes without a Dart fallback', () {
      final result = MacosWorkerRenderResult.fromMap(<dynamic, dynamic>{
        'ok': true,
        'backend': 'macos_app_sandbox',
        'outputWidthPx': 1240,
        'outputHeightPx': 1754,
        'bitmapBytes': <int>[66, 77],
      });
      expect(result.ok, isTrue);
      expect(result.widthPx, 1240);
      expect(result.heightPx, 1754);
      expect(result.bytes, isNotNull);
    });

    test('refusals and malformed answers never read as success', () {
      final refusal = MacosWorkerRenderResult.fromMap(<dynamic, dynamic>{
        'ok': false,
        'errorCode': 'render_failed',
        'message': 'the document is not a loadable PDF',
      });
      expect(refusal.ok, isFalse);
      expect(refusal.errorCode, 'render_failed');

      final malformed =
          MacosWorkerRenderResult.fromMap(<dynamic, dynamic>{});
      expect(malformed.ok, isFalse);
      expect(malformed.bytes, isNull);
    });

    test('the Dart client stays the thin fail-closed door', () {
      expect(channel, contains("MethodChannel('macos_worker')"));
      expect(channel, contains('macos_worker_unavailable'));
      expect(channel, contains('MissingPluginException'));
      expect(channel, isNot(contains('Process.start')));
    });
  });

  group('Lot 598', () {
    /* Lot 598: the tile route of the editor rides the native channel on
       macOS. The pure helpers of the facade stay testable without a
       platform: the dpi of a tile ask walks the scale ( lot 610
       flattened the budget factor away, ADR 0018 ), the route serves
       the full upright page alone, and the bitmap of the channel
       answers its header before anything reads it. */
    final facade =
        _renderClientSource();

    test('the dpi of a native tile ask walks the scale alone', () {
      expect(nativeTileDpiOf(1.0), 72);
      expect(nativeTileDpiOf(2.0), 144);
      /* the accepted range of the service clamps the ask */
      expect(nativeTileDpiOf(0.05), 10);
      expect(nativeTileDpiOf(40.0), 1200);
    });

    test('the exact crop scale keeps its fractional bounds', () {
      expect(nativeTileScaleOk(0.01), isTrue);
      expect(nativeTileScaleOk(1.6833333333), isTrue);
      expect(nativeTileScaleOk(100.0), isTrue);
      expect(nativeTileScaleOk(0.001), isFalse);
      expect(nativeTileScaleOk(100.1), isFalse);
      expect(nativeTileScaleOk(double.nan), isFalse);
      expect(nativeTileScaleOk(double.infinity), isFalse);
    });

    test('the native route serves the full upright page alone', () {
      expect(
          nativeTileRouteFits(rotation: 0, invert: false, crop: null),
          isTrue);
      expect(
          nativeTileRouteFits(rotation: 1, invert: false, crop: null),
          isFalse);
      expect(
          nativeTileRouteFits(rotation: 0, invert: true, crop: null),
          isFalse);
      /* lot 609: the crop of the visible area rides the native door
         now ( ADR 0017 ), the rotation and the inversion stay the
         two shapes the door refuses */
      expect(
          nativeTileRouteFits(
              rotation: 0, invert: false, crop: [1.0, 2.0, 3.0, 4.0]),
          isTrue);
    });

    test('the bitmap of the channel answers its header', () {
      /* the plain 24-bit bitmap of the render core: header 54 bytes,
         width and height little-endian at 18 and 22, the payload pads
         every row to four bytes */
      Uint8List bmpOf(int w, int h, int payload) {
        final b = Uint8List(54 + payload);
        b[0] = 0x42;
        b[1] = 0x4D;
        void put32(int offset, int value) {
          b[offset] = value & 0xFF;
          b[offset + 1] = (value >> 8) & 0xFF;
          b[offset + 2] = (value >> 16) & 0xFF;
          b[offset + 3] = (value >> 24) & 0xFF;
        }
        put32(18, w);
        put32(22, h);
        return b;
      }

      final one = bmpOf(2, 2, 16);
      expect(nativeTileBitmapOk(one, 2, 2), isTrue);
      /* a name that is not a bitmap never passes */
      expect(nativeTileBitmapOk(bmpOf(2, 2, 16)..[1] = 0x43, 2, 2), isFalse);
      /* the header names the dimensions of the answer alone */
      expect(nativeTileBitmapOk(one, 2, 3), isFalse);
      /* a truncated payload never reaches the tile cache */
      expect(
          nativeTileBitmapOk(Uint8List.sublistView(one, 0, 59), 2, 2),
          isFalse);
      /* the row padding of the format walks the size check */
      final padded = bmpOf(3, 1, 12);
      expect(nativeTileBitmapOk(padded, 3, 1), isTrue);
    });

    test('the request carries the annotations flag of the tile ask', () {
      const bare =
          MacosWorkerRenderRequest(path: '/tmp/document.pdf', page: 3);
      expect(bare.annotations, isFalse);
      expect(bare.toMap()['annotations'], isFalse);
      const withAnnots = MacosWorkerRenderRequest(
          path: '/tmp/document.pdf', page: 3, dpi: 200, annotations: true);
      expect(withAnnots.toMap()['annotations'], isTrue);
    });

    test('the facade keeps the channel door and the honest refusal', () {
      expect(facade, contains('macos_worker_client.dart'));
      expect(facade, contains('renderPdfPage(MacosWorkerRenderRequest('));
      expect(facade, contains('native tile refused'));
      /* lot 599 walks the pin: the stored secret rides the channel ask,
         the confined pool no longer renders any tile on macOS */
      expect(facade, contains('password: _passwords[path]'));
    });
  });

  group('Lot 599', () {
    /* Lot 599: the opening secret of a password-open document rides the
       thin request of the channel when the document asked for one, and
       the facade hands the stored secret to every native tile ask of
       macOS. The pool keeps the reads, the tiles of the locked documents
       leave it. */
    final facade =
        _renderClientSource();

    test('the request carries the secret only when the document asks', () {
      const bare = MacosWorkerRenderRequest(path: '/tmp/document.pdf');
      expect(bare.password, isNull);
      expect(bare.toMap().containsKey('password'), isFalse);
      const locked = MacosWorkerRenderRequest(
          path: '/tmp/document.pdf', password: 'secret');
      expect(locked.password, 'secret');
      expect(locked.toMap()['password'], 'secret');
      /* the thin contract keeps its shape without the secret */
      expect(locked.toMap().containsKey('workerPath'), isFalse);
      expect(locked.toMap().containsKey('bookmark'), isFalse);
    });

    test('the facade hands the stored secret to the native tile', () {
      expect(facade, contains('password: _passwords[path]'));
      expect(facade, contains('renderPdfPage(MacosWorkerRenderRequest('));
      expect(facade, isNot(contains('_passwords.containsKey(path)')));
    });
  });

  group('Lot 600', () {
    /* Lot 600: the structure reads (outline and links) leave the pool and
       ride the macos_worker channel through the new read role. The facade
       shape-checks the answer, a mismatch or a hostile shape is an honest
       refusal, never a guessed structure. */

    test('the shape check accepts only the exact answer of the ask', () {
      const outline = <String, dynamic>{
        'ok': true,
        'kind': 'outline',
        'outline': <dynamic>[<String, dynamic>{'title': 'First chapter'}],
      };
      expect(
          nativeReadStructureOf(outline, 'outline'),
          isA<List<dynamic>>()
              .having((l) => l.length, 'length', 1)
              .having((l) => (l[0] as Map)['title'], 'title', 'First chapter'));
      /* a kind mismatch with the ask is a refusal */
      expect(nativeReadStructureOf(outline, 'links'), isNull);
      /* ok false, ok absent or a non-bool ok never reads as success */
      expect(
          nativeReadStructureOf(
              <String, dynamic>{'ok': false, 'kind': 'outline', 'outline': <dynamic>[]},
              'outline'),
          isNull);
      expect(
          nativeReadStructureOf(<String, dynamic>{
            'kind': 'outline',
            'outline': <dynamic>[]
          }, 'outline'),
          isNull);
      expect(
          nativeReadStructureOf(<String, dynamic>{
            'ok': 1,
            'kind': 'outline',
            'outline': <dynamic>[]
          }, 'outline'),
          isNull);
      /* the structure itself must be a list, anything else is a refusal */
      expect(
          nativeReadStructureOf(<String, dynamic>{
            'ok': true,
            'kind': 'outline',
            'outline': <String, dynamic>{'title': 'hostile'}
          }, 'outline'),
          isNull);
      expect(
          nativeReadStructureOf(<String, dynamic>{
            'ok': true,
            'kind': 'links',
            'links': <String, dynamic>{'url': 'hostile'}
          }, 'links'),
          isNull);
    });

    test('the read request stays thin and carries the secret only on ask',
        () {
      const bare = MacosWorkerReadRequest(path: '/tmp/document.pdf', kind: 'outline');
      expect(bare.password, isNull);
      expect(bare.toMap().containsKey('password'), isFalse);
      expect(bare.toMap()['kind'], 'outline');
      const locked =
          MacosWorkerReadRequest(path: '/tmp/document.pdf', kind: 'links', password: 'secret');
      expect(locked.toMap()['password'], 'secret');
      /* the thin contract keeps its shape */
      expect(locked.toMap().containsKey('workerPath'), isFalse);
      expect(locked.toMap().containsKey('bookmark'), isFalse);
    });

    test('the read result parses the answer and refuses hostile shapes', () {
      final read = MacosWorkerReadResult.fromMap(<dynamic, String>{
        'ok': 'true',
        'kind': 'outline',
        'outline': '[hostile]',
      });
      expect(read.ok, isFalse, reason: 'a string ok never reads as success');
      expect(read.kind, 'outline');
      expect(read.structure, '[hostile]');
      final answered = MacosWorkerReadResult.fromMap(<dynamic, dynamic>{
        'ok': true,
        'kind': 'links',
        'links': <dynamic>[
          <String, dynamic>{'url': 'https://example.com/lestang'}
        ],
        'errorCode': 'none',
        'message': 'the supervised job read the links',
      });
      expect(answered.ok, isTrue);
      expect(answered.kind, 'links');
      expect(answered.errorCode, 'none');
      expect(answered.message, 'the supervised job read the links');
      expect(answered.structure, isA<List<dynamic>>());
      /* hostile field shapes fall back to the honest empty defaults */
      final hostile = MacosWorkerReadResult.fromMap(<dynamic, dynamic>{
        'ok': 'yes',
        'errorCode': 4,
        'message': <dynamic>['no'],
        'kind': 12,
      });
      expect(hostile.ok, isFalse);
      expect(hostile.errorCode, '');
      expect(hostile.message, '');
      expect(hostile.kind, '');
      expect(hostile.structure, isNull);
      /* the constant default result stays a refusal */
      expect(const MacosWorkerReadResult().ok, isFalse);
    });
  });

  group('Lot 601', () {
    /* Lot 601: the page text leaves the pool and rides the macos_worker
       channel with the page of the ask. The facade shape-checks the
       text answer, a mismatch or a hostile shape is an honest refusal,
       never a guessed text. */

    test('the text shape check accepts only the exact answer', () {
      const text = <String, dynamic>{
        'ok': true,
        'kind': 'text',
        'text': 'Lestang probe text',
        'rects': <dynamic>[
          <dynamic>[100.0, 700.0, 112.0, 724.0],
          <dynamic>[112.0, 700.0, 124.0, 724.0],
        ],
      };
      final read = nativeReadTextOf(text);
      expect(read, isA<PageTextRaw>());
      expect(read!.text, 'Lestang probe text');
      expect(
          read.rects,
          isA<List<List<double>>>()
              .having((r) => r.length, 'length', 2)
              .having((r) => r[0], 'first rect',
                  [100.0, 700.0, 112.0, 724.0]));
      /* a kind mismatch, a structure kind or a wrong kind is a refusal */
      expect(nativeReadTextOf(<String, dynamic>{
        'ok': true,
        'kind': 'outline',
        'text': 'Lestang probe text',
        'rects': <dynamic>[],
      }), isNull);
      /* ok false, ok absent or a non-bool ok never reads as success */
      expect(nativeReadTextOf(<String, dynamic>{
        'ok': false,
        'kind': 'text',
        'text': '',
        'rects': <dynamic>[],
      }), isNull);
      expect(nativeReadTextOf(<String, dynamic>{
        'kind': 'text',
        'text': '',
        'rects': <dynamic>[],
      }), isNull);
      expect(nativeReadTextOf(<String, dynamic>{
        'ok': 1,
        'kind': 'text',
        'text': '',
        'rects': <dynamic>[],
      }), isNull);
      /* the text must be a string and the rects a list, anything else
         is a refusal */
      expect(nativeReadTextOf(<String, dynamic>{
        'ok': true,
        'kind': 'text',
        'text': <dynamic>['hostile'],
        'rects': <dynamic>[],
      }), isNull);
      expect(nativeReadTextOf(<String, dynamic>{
        'ok': true,
        'kind': 'text',
        'text': 'Lestang probe text',
        'rects': <String, dynamic>{'hostile': 1},
      }), isNull);
    });

    test('the read request stays thin and carries the page only on ask',
        () {
      const bare =
          MacosWorkerReadRequest(path: '/tmp/document.pdf', kind: 'outline');
      expect(bare.page, isNull);
      expect(bare.toMap().containsKey('page'), isFalse);
      const paged = MacosWorkerReadRequest(
          path: '/tmp/document.pdf', kind: 'text', page: 3);
      expect(paged.toMap()['page'], 3);
      /* the thin contract keeps its shape */
      expect(paged.toMap().containsKey('workerPath'), isFalse);
      expect(paged.toMap().containsKey('bookmark'), isFalse);
    });

    test('the read result parses the rects of the text kind', () {
      final read = MacosWorkerReadResult.fromMap(<dynamic, dynamic>{
        'ok': true,
        'kind': 'text',
        'text': 'Lestang probe text',
        'rects': <dynamic>[
          <dynamic>[100.0, 700.0, 112.0, 724.0],
          <dynamic>[112.0, 700.0, 124.0, 724.0],
        ],
        'errorCode': 'none',
        'message': 'the supervised job read the page text',
      });
      expect(read.ok, isTrue);
      expect(read.kind, 'text');
      expect(read.errorCode, 'none');
      expect(read.message, 'the supervised job read the page text');
      expect(read.structure, isA<List<dynamic>>());
    });
  });

  group('Lot 602', () {
    /* Lot 602: the search leaves the pool and rides the macos_worker
       channel with the query of the ask. The facade shape-checks the
       search answer, a mismatch or a hostile shape is an honest
       refusal, never a guessed hit list. */

    test('the search shape check accepts only the exact answer', () {
      const answer = <String, dynamic>{
        'ok': true,
        'kind': 'search',
        'hits': <dynamic>[
          <String, dynamic>{
            'page': 1,
            'start': 0,
            'len': 7,
            'rects': <dynamic>[
              <dynamic>[100.0, 700.0, 240.0, 724.0],
            ],
          },
          <String, dynamic>{
            'page': 1,
            'start': 30,
            'len': 7,
            'rects': <dynamic>[
              <dynamic>[100.0, 650.0, 240.0, 674.0],
            ],
          },
        ],
      };
      final hits = nativeSearchOf(answer);
      expect(hits, isA<List<SearchHit>>());
      expect(hits!.length, 2);
      expect(hits[0].page, 1);
      expect(hits[0].start, 0);
      expect(hits[0].length, 7);
      expect(hits[1].start, 30);
      expect(
          hits[0].rects,
          isA<List<List<double>>>()
              .having((r) => r.length, 'length', 1)
              .having((r) => r[0], 'first rect',
                  [100.0, 700.0, 240.0, 724.0]));
      /* a kind mismatch or a structure kind is a refusal */
      expect(nativeSearchOf(<String, dynamic>{
        'ok': true,
        'kind': 'text',
        'hits': <dynamic>[],
      }), isNull);
      /* ok false, ok absent or a non-bool ok never reads as success */
      expect(nativeSearchOf(<String, dynamic>{
        'ok': false,
        'kind': 'search',
        'hits': <dynamic>[],
      }), isNull);
      expect(nativeSearchOf(<String, dynamic>{
        'kind': 'search',
        'hits': <dynamic>[],
      }), isNull);
      expect(nativeSearchOf(<String, dynamic>{
        'ok': 1,
        'kind': 'search',
        'hits': <dynamic>[],
      }), isNull);
      /* the hits must be a list, anything else is a refusal */
      expect(nativeSearchOf(<String, dynamic>{
        'ok': true,
        'kind': 'search',
        'hits': <String, dynamic>{'hostile': 1},
      }), isNull);
      /* a hostile hit walks the domain parse, the honest answer keeps
         only the hits that parse */
      expect(nativeSearchOf(<String, dynamic>{
        'ok': true,
        'kind': 'search',
        'hits': <dynamic>[
          <String, dynamic>{
            'page': 1,
            'start': 0,
            'len': 7,
            'rects': <dynamic>[],
          },
          <String, dynamic>{'page': 'hostile'},
        ],
      })!.length, 1);
    });

    test('the read request stays thin and carries the query only on ask',
        () {
      const bare =
          MacosWorkerReadRequest(path: '/tmp/document.pdf', kind: 'outline');
      expect(bare.query, isNull);
      expect(bare.toMap().containsKey('query'), isFalse);
      const searched = MacosWorkerReadRequest(
          path: '/tmp/document.pdf', kind: 'search', query: 'Lestang');
      expect(searched.toMap()['query'], 'Lestang');
      /* the thin contract keeps its shape */
      expect(searched.toMap().containsKey('workerPath'), isFalse);
      expect(searched.toMap().containsKey('bookmark'), isFalse);
      expect(searched.toMap().containsKey('page'), isFalse);
    });

    test('the read result parses the hits of the search kind', () {
      final read = MacosWorkerReadResult.fromMap(<dynamic, dynamic>{
        'ok': true,
        'kind': 'search',
        'hits': <dynamic>[
          <String, dynamic>{
            'page': 1,
            'start': 0,
            'len': 7,
            'rects': <dynamic>[
              <dynamic>[100.0, 700.0, 240.0, 724.0],
            ],
          },
        ],
        'errorCode': 'none',
        'message': 'the supervised job read the search hits',
      });
      expect(read.ok, isTrue);
      expect(read.kind, 'search');
      expect(read.errorCode, 'none');
      expect(read.message, 'the supervised job read the search hits');
      expect(read.structure, isA<List<dynamic>>());
      expect((read.structure as List<dynamic>).length, 1);
    });
  });

  group('Lot 603', () {
    /* Lot 603: the trust scan leaves the pool and rides the
       macos_worker channel with the docinfo kind. The facade
       shape-checks the scan answer, a mismatch or a hostile
       shape is an honest refusal, never a guessed scan. */

    test('the trust scan shape check accepts only the exact answer', () {
      const answer = <String, dynamic>{
        'ok': true,
        'kind': 'docinfo',
        'info': <String, dynamic>{
          'title': 'Lestang probe',
          'producer': 'Lestang worker',
          'encrypted': false,
          'pageCount': 1,
        },
      };
      final info = nativeDocInfoOf(answer);
      expect(info, isA<Map<String, dynamic>>());
      expect(info!['title'], 'Lestang probe');
      expect(info['producer'], 'Lestang worker');
      expect(info['encrypted'], isFalse);
      expect(info['pageCount'], 1);
      /* a kind mismatch or a read kind is a refusal */
      expect(
          nativeDocInfoOf(<String, dynamic>{
            'ok': true,
            'kind': 'text',
            'info': <String, dynamic>{'title': 'Lestang probe'},
          }),
          isNull);
      /* ok false, ok absent or a non-bool ok never reads as success */
      expect(
          nativeDocInfoOf(<String, dynamic>{
            'ok': false,
            'kind': 'docinfo',
            'info': <String, dynamic>{},
          }),
          isNull);
      expect(
          nativeDocInfoOf(<String, dynamic>{
            'kind': 'docinfo',
            'info': <String, dynamic>{},
          }),
          isNull);
      expect(
          nativeDocInfoOf(<String, dynamic>{
            'ok': 1,
            'kind': 'docinfo',
            'info': <String, dynamic>{},
          }),
          isNull);
      /* the info must be a map, anything else is a refusal */
      expect(
          nativeDocInfoOf(<String, dynamic>{
            'ok': true,
            'kind': 'docinfo',
            'info': 'hostile',
          }),
          isNull);
      expect(
          nativeDocInfoOf(<String, dynamic>{
            'ok': true,
            'kind': 'docinfo',
          }),
          isNull);
    });

    test('the read request stays thin and carries no page and no query '
        'on the docinfo ask', () {
      const bare =
          MacosWorkerReadRequest(path: '/tmp/document.pdf', kind: 'docinfo');
      expect(bare.page, isNull);
      expect(bare.query, isNull);
      expect(bare.toMap().containsKey('page'), isFalse);
      expect(bare.toMap().containsKey('query'), isFalse);
      /* the thin contract keeps its shape */
      expect(bare.toMap().containsKey('workerPath'), isFalse);
      expect(bare.toMap().containsKey('bookmark'), isFalse);
      expect(bare.toMap()['kind'], 'docinfo');
    });

    test('the read result parses the info of the docinfo kind', () {
      final read = MacosWorkerReadResult.fromMap(<dynamic, dynamic>{
        'ok': true,
        'kind': 'docinfo',
        'info': <String, dynamic>{
          'title': 'Lestang probe',
          'producer': 'Lestang worker',
          'encrypted': false,
          'pageCount': 1,
        },
        'errorCode': 'none',
        'message': 'the supervised job read the trust scan',
      });
      expect(read.ok, isTrue);
      expect(read.kind, 'docinfo');
      expect(read.errorCode, 'none');
      expect(read.message, 'the supervised job read the trust scan');
      expect(read.info, isA<Map<String, dynamic>>());
      expect(read.info!['title'], 'Lestang probe');
      /* a hostile info shape stays null */
      final hostile = MacosWorkerReadResult.fromMap(<dynamic, dynamic>{
        'ok': true,
        'kind': 'docinfo',
        'info': 'hostile',
      });
      expect(hostile.info, isNull);
    });
  });

  group('Lot 605', () {
    /* Lot 605: the signatures leave the pool and ride the
       macos_worker channel with the signatures kind and its trusted
       fingerprints. The facade shape-checks the verdict list, a
       mismatch or a hostile shape is an honest refusal, never a
       guessed verdict. */

    test('the signatures shape check accepts only the exact answer', () {
      const answer = <String, dynamic>{
        'ok': true,
        'kind': 'signatures',
        'signatures': <dynamic>[
          <String, dynamic>{
            'valid': true,
            'reason': 'ok',
            'signer': 'CN=Lestang Probe Leaf',
            'issuer': 'CN=Lestang Root',
            'notBefore': '2026-01-01T00:00:00.000Z',
            'notAfter': '2049-01-01T00:00:00.000Z',
            'signedAt': '2026-12-25T00:00:00.000Z',
            'certFingerprint': '1db92f840b03dfe9c609a8cdbe61faa0c85731f8a27efd0670db83b383bfcbad',
            'trusted': true,
          },
        ],
      };
      final list = nativeSignaturesOf(answer);
      expect(list, isA<List<PdfSignatureInfo>?>());
      expect(list!.length, 1);
      expect(list.first.valid, isTrue);
      expect(list.first.reason, 'ok');
      expect(list.first.signer, 'CN=Lestang Probe Leaf');
      expect(list.first.trusted, isTrue);
      /* a kind mismatch or a read kind is a refusal */
      expect(
          nativeSignaturesOf(<String, dynamic>{
            'ok': true,
            'kind': 'docinfo',
            'signatures': <dynamic>[],
          }),
          isNull);
      /* ok false, ok absent or a non-bool ok never reads as success */
      expect(
          nativeSignaturesOf(<String, dynamic>{
            'ok': false,
            'kind': 'signatures',
            'signatures': <dynamic>[],
          }),
          isNull);
      expect(
          nativeSignaturesOf(<String, dynamic>{
            'kind': 'signatures',
            'signatures': <dynamic>[],
          }),
          isNull);
      expect(
          nativeSignaturesOf(<String, dynamic>{
            'ok': 1,
            'kind': 'signatures',
            'signatures': <dynamic>[],
          }),
          isNull);
      /* the verdicts must be a list, anything else is a refusal */
      expect(
          nativeSignaturesOf(<String, dynamic>{
            'ok': true,
            'kind': 'signatures',
            'signatures': 'hostile',
          }),
          isNull);
      expect(
          nativeSignaturesOf(<String, dynamic>{
            'ok': true,
            'kind': 'signatures',
          }),
          isNull);
    });

    test('the read request stays thin and carries the trusted list of '
        'the signatures ask', () {
      const bare =
          MacosWorkerReadRequest(path: '/tmp/document.pdf', kind: 'signatures');
      expect(bare.page, isNull);
      expect(bare.query, isNull);
      expect(bare.trusted, isNull);
      expect(bare.toMap().containsKey('page'), isFalse);
      expect(bare.toMap().containsKey('query'), isFalse);
      expect(bare.toMap().containsKey('trusted'), isFalse);
      /* the thin contract keeps its shape */
      expect(bare.toMap().containsKey('workerPath'), isFalse);
      expect(bare.toMap().containsKey('bookmark'), isFalse);
      expect(bare.toMap()['kind'], 'signatures');
      const trusted = MacosWorkerReadRequest(
          path: '/tmp/document.pdf',
          kind: 'signatures',
          trusted: <String>['198a4fa1ff5d80c36862291f4be0fbc527c1fa02a449e9d032213553eb93ebde']);
      expect(trusted.trusted!.length, 1);
      expect(trusted.toMap()['trusted'], <String>['198a4fa1ff5d80c36862291f4be0fbc527c1fa02a449e9d032213553eb93ebde']);
      expect(trusted.toMap().containsKey('workerPath'), isFalse);
      expect(trusted.toMap().containsKey('bookmark'), isFalse);
    });

    test('the read result parses the signatures of the signatures kind', () {
      final read = MacosWorkerReadResult.fromMap(<dynamic, dynamic>{
        'ok': true,
        'kind': 'signatures',
        'signatures': <dynamic>[
          <String, dynamic>{
            'valid': true,
            'reason': 'ok',
            'signer': 'CN=Lestang Probe Leaf',
            'issuer': 'CN=Lestang Root',
            'notBefore': '2026-01-01T00:00:00.000Z',
            'notAfter': '2049-01-01T00:00:00.000Z',
            'signedAt': '2026-12-25T00:00:00.000Z',
            'certFingerprint': '1db92f840b03dfe9c609a8cdbe61faa0c85731f8a27efd0670db83b383bfcbad',
            'trusted': true,
          },
        ],
        'errorCode': 'none',
        'message': 'the supervised job read the signatures',
      });
      expect(read.ok, isTrue);
      expect(read.kind, 'signatures');
      expect(read.errorCode, 'none');
      expect(read.message, 'the supervised job read the signatures');
      expect(read.signatures, isA<List>());
      /* a hostile signatures shape stays null */
      final hostile = MacosWorkerReadResult.fromMap(<dynamic, dynamic>{
        'ok': true,
        'kind': 'signatures',
        'signatures': 'hostile',
      });
      expect(hostile.signatures, isNull);
    });
  });

  /* Lot 645: the native producer owns BGRA order, alpha and top-down
     orientation. Dart validates the descriptor without transforming a
     byte, and refuses truncated, padded or mislabeled payloads. */
  group('the native BGRA contract refuses every mismatch ( lot 645 )', () {
    test('an exact packed top-down payload is accepted unchanged', () {
      final bytes = Uint8List.fromList([
        10, 20, 30, 255, 40, 50, 60, 255,
        70, 80, 90, 255, 100, 110, 120, 255,
      ]);
      expect(
          nativeBgraTileOk(bytes, 2, 2, 8, 'bgra8888', 'top-down'),
          isTrue);
      expect(bytes, [
        10, 20, 30, 255, 40, 50, 60, 255,
        70, 80, 90, 255, 100, 110, 120, 255,
      ]);
    });

    test('truncated, trailing, padded and mislabeled payloads are refused', () {
      final bytes = Uint8List(16);
      expect(nativeBgraTileOk(Uint8List(15), 2, 2, 8,
          'bgra8888', 'top-down'), isFalse);
      expect(nativeBgraTileOk(Uint8List(17), 2, 2, 8,
          'bgra8888', 'top-down'), isFalse);
      expect(nativeBgraTileOk(bytes, 2, 2, 12, 'bgra8888', 'top-down'),
          isFalse);
      expect(nativeBgraTileOk(bytes, 2, 2, 8, 'rgba8888', 'top-down'),
          isFalse);
      expect(nativeBgraTileOk(bytes, 2, 2, 8, 'bgra8888', 'bottom-up'),
          isFalse);
      expect(nativeBgraTileOk(bytes, 0, 2, 0, 'bgra8888', 'top-down'),
          isFalse);
    });

    test('the channel metadata decodes beside the payload', () {
      final result = MacosWorkerRenderResult.fromMap(<dynamic, dynamic>{
        'ok': true,
        'outputWidthPx': 2,
        'outputHeightPx': 2,
        'outputStrideBytes': 8,
        'outputPixelFormat': 'bgra8888',
        'outputOrientation': 'top-down',
        'bitmapBytes': Uint8List(16),
      });
      expect(result.widthPx, 2);
      expect(result.heightPx, 2);
      expect(result.strideBytes, 8);
      expect(result.pixelFormat, 'bgra8888');
      expect(result.orientation, 'top-down');
      expect(result.bytes?.length, 16);
    });
  });

}
