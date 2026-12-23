/* Lot 582: the pdf_ribbon family walks one file. Every original
   file keeps its header, its tests and its assertions
   verbatim below; its top-level declarations walk the
   top level of this file ( the lesson of the lot 581: a
   const demoted to a local of a closure reddens the
   analyze ), a colliding name walks the prefix of the
   original lot of its file. The ceiling pin of the
   living comment walks here too (3 sources, 311-582).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/pdf_editor.dart';
import 'dart:convert';
import 'dart:io';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_dispatch.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_layout.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_model.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_tab_strip.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_permissions.dart';

// original file: pdf_ribbon_test.dart ( declarations hoisted, lot 582 )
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
  bool formatVisible = false,
  String formatSelKind = 'none',
  int marksCount = 2,
  bool canUndo = true,
  bool canRedo = true,
}) =>
    PdfEditorViewState(
      busy: false,
      hasDocument: true,
      documentPath: '/tmp/rapport-283.pdf',
      pageCount: 3,
      selectedCount: 0,
      marksCount: marksCount,
      canUndo: canUndo,
      canRedo: canRedo,
      recentPaths: const ['/tmp/rapport-283.pdf'],
      canMakeDefault: false,
      searchOpen: false,
      outlineOpen: false,
      railOpen: false,
      viewMode: 0,
      formatVisible: formatVisible,
      formatSelKind: formatSelKind,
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

Widget _host(Widget child) =>
    MaterialApp(home: Scaffold(body: child));

Future<void> _wide(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1600, 600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

// original file: pdf_ribbon_model_test.dart ( declarations hoisted, lot 582 )
class _lot283FakeActions implements PdfEditorActions {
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

PdfEditorViewState _lot283state({
  bool busy = false,
  bool hasDocument = true,
  int marksCount = 2,
  bool formatVisible = true,
  String formatSelKind = 'none',
  bool canUndo = true,
  bool canRedo = true,
}) =>
    PdfEditorViewState(
      busy: busy,
      hasDocument: hasDocument,
      documentPath: '/tmp/rapport-283.pdf',
      pageCount: 3,
      selectedCount: 0,
      marksCount: marksCount,
      canUndo: canUndo,
      canRedo: canRedo,
      recentPaths: const ['/tmp/rapport-283.pdf'],
      canMakeDefault: false,
      searchOpen: false,
      outlineOpen: false,
      railOpen: false,
      viewMode: 0,
      formatVisible: formatVisible,
      formatSelKind: formatSelKind,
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

RibbonButtonSpec _big(String id) =>
    RibbonButtonSpec(id: id, icon: 'cursor', labelKey: 'cancel');

Set<String> _frGlossary() {
  final known = <String>{};
  for (final p in [
    'lib/core/l10n/fr.arb',
    'lib/pdf_editor/l10n/fr.arb',
  ]) {
    final g = jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;
    known.addAll(g.keys.where((k) => !k.startsWith('@')));
  }
  return known;
}

// original file: pdf_ribbon_permissions_test.dart ( declarations hoisted, lot 582 )
/// The folder of the ribbon in the sources, found from the current
/// directory: flutter test runs from the package root, a tool may run
/// from elsewhere, and the walk keeps the contract reachable either
/// way ( a test that cannot read the sources must say it, not pass ).
Directory? ribbonSourceDir() {
  var d = Directory.current;
  for (var i = 0; i < 6; i++) {
    final c = Directory('${d.path}/lib/pdf_editor/ui/ribbon');
    if (c.existsSync()) return c;
    final parent = d.parent;
    if (parent.path == d.path) break;
    d = parent;
  }
  return null;
}

/// The command ids the ribbon of the sources carries.
Set<String> ribbonCommandIds() {
  final root = ribbonSourceDir();
  if (root == null) {
    throw StateError(
        'the ribbon folder is not reachable from ${Directory.current.path}');
  }
  final ids = <String>{};
  final re = RegExp("'b_[A-Za-z0-9_]+'");
  for (final e in root.listSync(recursive: true)) {
    if (e is! File || !e.path.endsWith('.dart')) continue;
    for (final m in re.allMatches(e.readAsStringSync())) {
      final s = m.group(0)!;
      ids.add(s.substring(1, s.length - 1));
    }
  }
  return ids;
}

void main() {
  group('pdf ribbon', () {
    // original file: pdf_ribbon_test.dart
    /* Lot 283: the ribbon of the mockup converted to Flutter: the tabs
       read translated, File opens the backstage, Format shows only
       while the state says so, the strip wires the commands the
       editor owns and routes the others to runCommand.
       SPDX-License-Identifier: MIT. */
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

      expect(find.text(tr.t('pdf-tab-file')), findsOneWidget);
      expect(find.text(tr.t('home')), findsOneWidget);
      expect(find.text(tr.t('pdf-tab-insert')), findsOneWidget);
      expect(find.text(tr.t('pdf-tab-comment')), findsOneWidget);
      expect(find.text(tr.t('pdf-tab-view')), findsOneWidget);
      expect(find.text(tr.t('pdf-tab-organize')), findsOneWidget);
      expect(find.text(tr.t('pdf-tab-convert')), findsOneWidget);
      /* Format sleeps while the state hides it */
      expect(find.text(tr.t('pdf-tab-format')), findsNothing);

      await tester.tap(find.text(tr.t('pdf-tab-file')));
      await tester.pump();

      expect(opened, isTrue);
    });

    testWidgets('Format shows when the state says so, a tab tap is reported',
        (tester) async {
      /* lot 423: the row reads Affichage and Protéger now, nine tabs at
         the test font overflow the 800 px of the default window and the
         tap of Organiser fell out of the viewport: the walk widens it */
      await _wide(tester);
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
      expect(find.text(tr.t('pdf-tab-format')), findsOneWidget);

      await tester.tap(find.text(tr.t('pdf-tab-organize')));
      await tester.pump();

      expect(picked, PdfRibbonTab.organize);
    });

    testWidgets('the Format categories follow the kind of the selection',
        (tester) async {
      final tr = Translator('fr');
      final a = _FakeActions();
      await _wide(tester);
      await tester.pumpWidget(_host(PdfRibbon(
        translator: tr,
        dark: false,
        state: _state(formatVisible: true, formatSelKind: 'text'),
        actions: a,
        tab: PdfRibbonTab.format,
        onSelectTab: (v) {},
        onOpenFile: () {},
        fileOpen: false,
      )));
      /* lot 347: a text answers Police, Paragraphe, Alignement, the
         Par défaut category walks FIRST in LTR, the search pair of
         the plain strip walks away */
      expect(find.text(tr.t('pdf-group-defaults')), findsOneWidget);
      expect(find.text(tr.t('pdf-group-font')), findsOneWidget);
      expect(find.text(tr.t('pdf-group-paragraph')), findsOneWidget);
      expect(find.text(tr.t('pdf-group-align')), findsOneWidget);
      expect(find.text(tr.t('pdf-group-search')), findsNothing);
      await tester.pumpWidget(_host(PdfRibbon(
        translator: tr,
        dark: false,
        state: _state(formatVisible: true, formatSelKind: 'object'),
        actions: a,
        tab: PdfRibbonTab.format,
        onSelectTab: (v) {},
        onOpenFile: () {},
        fileOpen: false,
      )));
      /* a shape answers Objet, the text categories walk away */
      expect(find.text(tr.t('pdf-group-object')), findsOneWidget);
      expect(find.text(tr.t('pdf-group-font')), findsNothing);
      expect(find.text(tr.t('pdf-group-paragraph')), findsNothing);
      expect(find.text(tr.t('pdf-group-align')), findsNothing);
    });

    testWidgets('the Home strip rides the single runCommand door',
        (tester) async {
      final tr = Translator('fr');
      final a = _FakeActions();
      await _wide(tester);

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

      /* lot 334: the clipboard rides the door, the command table of the
         screen answers it. Lot 424: the undo pair left this tab, the
         title bar alone carries the history now */
      await tester.tap(find.text(tr.t('pdf-ribbon-cut')));
      await tester.pump();
      expect(a.calls, contains('runCommand:b_cut'));

      /* rotate left travels the same single door */
      await tester.tap(find.text(tr.t('pdf-ribbon-rotate-left')));
      await tester.pump();
      expect(a.calls, contains('runCommand:b_rotateL'));
    });

    testWidgets('a button sleeps while its command needs marks',
        (tester) async {
      final tr = Translator('fr');
      final a = _FakeActions();
      await _wide(tester);

      await tester.pumpWidget(_host(PdfRibbon(
        translator: tr,
        dark: false,
        state: _state(marksCount: 0, formatVisible: false),
        actions: a,
        tab: PdfRibbonTab.home,
        onSelectTab: (_) {},
        onOpenFile: () {},
        fileOpen: false,
      )));

      /* lot 424: the history pair left the tab for the title bar, the
         comments of the selection sleep while the format zone stays
         shut, the tap answers nothing */
      await tester.tap(find.text(tr.t('pdf-ribbon-select-comments')));
      await tester.pump();
      expect(a.calls, isNot(contains('runCommand:b_selectComments')));

      /* the same button answers once the zone shows */
      await tester.pumpWidget(_host(PdfRibbon(
        translator: tr,
        dark: false,
        state: _state(formatVisible: true),
        actions: a,
        tab: PdfRibbonTab.home,
        onSelectTab: (_) {},
        onOpenFile: () {},
        fileOpen: false,
      )));
      await tester.pump();

      await tester.tap(find.text(tr.t('pdf-ribbon-select-comments')));
      await tester.pump();
      expect(a.calls, contains('runCommand:b_selectComments'));
    });

    testWidgets('the Convert strip wears the exports', (tester) async {
      final tr = Translator('fr');
      final a = _FakeActions();
      await _wide(tester);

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

      expect(find.text(tr.t('pdf-ribbon-convert-jpeg')), findsOneWidget);
      expect(find.text(tr.t('pdf-ribbon-reduce-size')), findsOneWidget);
      expect(find.text(tr.t('pdf-ribbon-realign')), findsOneWidget);
      /* lot 349: the languages of the recognition join the strip */
      expect(find.text(tr.t('pdf-ribbon-ocr-languages')), findsOneWidget);

      await tester.tap(find.text(tr.t('pdf-ribbon-convert-jpeg')));
      await tester.pump();
      expect(a.calls, contains('runCommand:b_toJpg'));

      await tester.tap(find.text(tr.t('pdf-ribbon-reduce-size')));
      await tester.pump();
      expect(a.calls, contains('runCommand:b_compress'));

      await tester.tap(find.text(tr.t('pdf-ribbon-realign')));
      await tester.pump();
      expect(a.calls, contains('runCommand:b_realign'));

      /* lot 349: the tap of the languages walks its own door */
      await tester.tap(find.text(tr.t('pdf-ribbon-ocr-languages')));
      await tester.pump();
      expect(a.calls, contains('runCommand:b_ocrLangs'));
    });
  });

  group('pdf ribbon model', () {
    // original file: pdf_ribbon_model_test.dart
    /* Lot 283: the pure model of the ribbon walks without a Flutter
       binding: the layout order, the unique button ids, the glossary
       keys, the compaction of the categories and the dispatch of the
       taps ( which action, when a button sleeps ).
       SPDX-License-Identifier: MIT. */
    test('the layout lists the tabs in the display order', () {
      final layout = ribbonLayout('none');
      expect(layout.map((s) => s.tab).toList(), PdfRibbonTab.values.toList());
      for (final spec in layout) {
        expect(spec.categories, isNotEmpty);
      }
    });

    test('the button ids are unique inside their tab', () {
      for (final spec in ribbonLayout('none')) {
        final ids = spec.categories
            .expand((c) => c.buttons)
            .map((b) => b.id)
            .toList();
        expect(ids.toSet().length, ids.length,
            reason: 'duplicate button id in ${spec.tab.name}');
      }
    });

    test('every label key of the model exists in the french glossary', () {
      final known = _frGlossary();
      final keys = <String>{
        for (final t in PdfRibbonTab.values) t.labelKey,
        /* lot 347: the three kinds of the Format tab walk in, the
           labels of the object, the font, the paragraph and the
           align categories answer too */
        for (final kind in const ['none', 'object', 'text'])
          for (final spec in ribbonLayout(kind))
            for (final c in spec.categories) ...[
              if (c.labelKey != null) c.labelKey!,
              for (final b in c.buttons) b.labelKey,
            ],
      };
      final missing = keys.where((k) => !known.contains(k)).toList()..sort();
      expect(missing, isEmpty, reason: 'label keys absent: $missing');
    });

    test('the Format tab follows the kind of the selection ( lot 347 )', () {
      /* without a selection the strip keeps the pair of the lot 283 */
      final none = tabSpecOf(PdfRibbonTab.format, 'none');
      expect(none.categories.map((c) => c.labelKey).toList(),
          ['pdf-group-defaults', 'pdf-group-search']);
      /* a shape answers Objet, the Par défaut category walks FIRST
         in LTR, the ask of Olivier primes the mockup here */
      final object = tabSpecOf(PdfRibbonTab.format, 'object');
      expect(object.categories.map((c) => c.labelKey).toList(),
          ['pdf-group-defaults', 'pdf-group-object']);
      expect(
          object.categories[1].buttons.map((b) => b.id).toList(),
          ['b_borderColor', 'b_fillColor', 'b_objRotateL', 'b_objRotate',
              'b_opacity']);
      expect(object.categories[0].priority, 2);
      expect(object.categories[1].priority, 1);
      /* a text answers Police, Paragraphe, Alignement, the Par
         défaut category still walks first */
      final text = tabSpecOf(PdfRibbonTab.format, 'text');
      expect(text.categories.map((c) => c.labelKey).toList(), [
        'pdf-group-defaults',
        'pdf-group-font',
        'pdf-group-paragraph',
        'pdf-group-align',
      ]);
      expect(text.categories[1].buttons.map((b) => b.id).toList(),
          ['b_bold', 'b_italic']);
      expect(text.categories[2].buttons.map((b) => b.id).toList(),
          ['b_lineSpacing', 'b_opacity']);
      expect(text.categories[3].buttons.map((b) => b.id).toList(),
          ['b_alignL', 'b_alignC', 'b_alignR']);
    });

    test('a wide window keeps every category normal', () {
      for (final spec in ribbonLayout('none')) {
        final modes = computeCategoryModes(10000, spec.categories);
        expect(modes, everyElement(RibbonCategoryMode.normal));
      }
    });

    test('the narrowest window degrades everything to menu', () {
      for (final spec in ribbonLayout('none')) {
        final modes = computeCategoryModes(0, spec.categories);
        expect(modes, everyElement(RibbonCategoryMode.menu));
      }
    });

    test('the highest priority category degrades first', () {
      final low =
          RibbonCategorySpec(priority: 1, buttons: [_big('a'), _big('b')]);
      final high =
          RibbonCategorySpec(priority: 9, buttons: [_big('c'), _big('d')]);
      const normal = 21 + 2 * 72; // pad plus two big buttons
      final modes = computeCategoryModes(normal * 2 - 1, [low, high]);
      expect(modes, [RibbonCategoryMode.normal, RibbonCategoryMode.compact]);
    });

    test('the modes shrink monotonously with the width', () {
      final cats = [
        RibbonCategorySpec(priority: 5, buttons: [_big('a'), _big('b')]),
        RibbonCategorySpec(priority: 9, buttons: [_big('c'), _big('d')]),
        RibbonCategorySpec(priority: 1, buttons: [_big('e')]),
      ];
      var previous = List<RibbonCategoryMode>.filled(
          cats.length, RibbonCategoryMode.menu);
      for (var w = 0.0; w <= 1200; w += 50) {
        final modes = computeCategoryModes(w, cats);
        for (var i = 0; i < cats.length; i++) {
          expect(modes[i].index, lessThanOrEqualTo(previous[i].index),
              reason: 'width $w: category $i degraded while widening');
        }
        previous = modes;
      }
    });

    test('the width order is normal, menu, compact, compact2', () {
      final c = RibbonCategorySpec(
          priority: 1, buttons: [_big('a'), _big('b'), _big('c'), _big('d')]);
      final normal = categoryWidth(c, RibbonCategoryMode.normal);
      final compact = categoryWidth(c, RibbonCategoryMode.compact);
      final compact2 = categoryWidth(c, RibbonCategoryMode.compact2);
      final menu = categoryWidth(c, RibbonCategoryMode.menu);
      expect(normal, greaterThan(menu));
      expect(menu, greaterThan(compact));
      expect(compact, greaterThan(compact2));
    });

    test('the active tool maps to its mockup button', () {
      expect(toolButtonOf('select'), 'b_select');
      expect(toolButtonOf('freehand'), 'b_pencil');
      expect(toolButtonOf('redact'), 'b_markRedact');
      expect(toolButtonOf('unknown'), isNull);
    });

    test('a busy or documentless state sleeps the right buttons', () {
      expect(ribbonEnabled('b_undo', _lot283state(busy: true)), isFalse);
      expect(ribbonEnabled('b_select', _lot283state(busy: true)), isFalse);
      expect(ribbonEnabled('b_select', _lot283state(hasDocument: false)), isFalse);
      expect(ribbonEnabled('b_realign', _lot283state()), isTrue);
      expect(ribbonEnabled('b_realign', _lot283state(busy: true)), isFalse);
      expect(ribbonEnabled('b_realign', _lot283state(hasDocument: false)), isFalse);
      /* lot 318: the undo pair reads the real stacks of the state,
         the count of the marks never wakes it */
      expect(ribbonEnabled('b_undo', _lot283state(canUndo: false)), isFalse);
      expect(ribbonEnabled('b_redo', _lot283state(canRedo: false)), isFalse);
      expect(ribbonEnabled('b_undo', _lot283state(marksCount: 0)), isTrue);
      expect(ribbonEnabled('b_redo', _lot283state()), isTrue);
      /* lot 302: the clipboard buttons answer whatever the active
         tool ( the select tool too ), they only ask a document */
      expect(ribbonEnabled('b_cut', _lot283state(formatVisible: false)), isTrue);
      /* lot 347: the Format commands of the selected mark sleep
         without a selection, the kind of the selection gates them */
      expect(ribbonEnabled('b_setDefault', _lot283state(formatSelKind: 'none')),
          isFalse);
      expect(ribbonEnabled('b_setDefault', _lot283state(formatSelKind: 'object')),
          isTrue);
      expect(ribbonEnabled('b_setDefault', _lot283state(formatSelKind: 'text')),
          isTrue);
      expect(ribbonEnabled('b_objRotate', _lot283state(formatSelKind: 'text')),
          isFalse);
      expect(ribbonEnabled('b_objRotate', _lot283state(formatSelKind: 'object')),
          isTrue);
      expect(ribbonEnabled('b_objRotateL', _lot283state(formatSelKind: 'text')),
          isFalse);
      expect(ribbonEnabled('b_objRotateL', _lot283state(formatSelKind: 'object')),
          isTrue);
      expect(ribbonEnabled('b_bold', _lot283state(formatSelKind: 'object')), isFalse);
      expect(ribbonEnabled('b_bold', _lot283state(formatSelKind: 'text')), isTrue);
      expect(
          ribbonEnabled('b_alignL', _lot283state(formatSelKind: 'none')), isFalse);
      expect(
          ribbonEnabled('b_borderColor', _lot283state(formatSelKind: 'text')),
          isFalse);
      expect(ribbonEnabled('b_borderColor', _lot283state(formatSelKind: 'object')),
          isTrue);
      expect(ribbonEnabled('b_copy', _lot283state(formatVisible: false)), isTrue);
      expect(ribbonEnabled('b_paste', _lot283state(formatVisible: false)), isTrue);
      expect(ribbonEnabled('b_copy', _lot283state(hasDocument: false)), isFalse);
      expect(ribbonEnabled('b_themeDark', _lot283state(hasDocument: false)), isTrue);
      expect(ribbonEnabled('b_undo', _lot283state()), isTrue);
    });

    /* lot 334: every button rides the single runCommand door, the
       screen owns the command table */
    test('every button rides the single runCommand door ( lot 334 )',
        () {
      final a = _lot283FakeActions();
      final s = _lot283state();
      ribbonHandler('b_undo', a, s)!();
      ribbonHandler('b_find', a, s)!();
      ribbonHandler('b_blankPage', a, s)!();
      ribbonHandler('b_rotateL', a, s)!();
      ribbonHandler('b_realign', a, s)!();
      ribbonHandler('b_themeDark', a, s)!();
      expect(a.calls, [
        'runCommand:b_undo',
        'runCommand:b_find',
        'runCommand:b_blankPage',
        'runCommand:b_rotateL',
        'runCommand:b_realign',
        'runCommand:b_themeDark',
      ]);
    });

    test('a sleeping button owns no handler', () {
      final a = _lot283FakeActions();
      expect(ribbonHandler('b_undo',
              a, _lot283state(marksCount: 0, canUndo: false)),
          isNull);
      expect(ribbonHandler('b_select', a, _lot283state(busy: true)), isNull);
      expect(a.calls, isEmpty);
    });
  });

  group('pdf ribbon permissions', () {
    // original file: pdf_ribbon_permissions_test.dart
    /* Lot 473: no command of the ribbon escapes the permissions. The
       model of the lot 472 stays permissive for a command it does not
       know, which is the right stance for a READER ( it must never
       refuse a button it did not think about ) and the wrong one for
       an AUDIT ( a new tool then rides the permissions unasked, and
       the protection dialog did exactly that ). This test walks the
       sources of the ribbon and refuses a command that is in no list.
       SPDX-License-Identifier: MIT. */

    late final Set<String> ids = ribbonCommandIds();
    final known = <String>{
      ...kFreeRibbonCommands,
      for (final g in kPermissionCommandGroups) ...g,
    };

    test('the ribbon of the sources answers its commands ( lot 473 )',
        () {
      expect(ids.length, greaterThan(60));
      expect(ids, contains('b_password'));
    });

    test('every command is classified or named free ( lot 473 )', () {
      final unknown = ids.difference(known).toList()..sort();
      expect(unknown, isEmpty,
          reason: 'a command that is in no list rides the permissions '
              'unasked: classify it, or name it in kFreeRibbonCommands '
              'with the reason it changes nothing');
    });

    test('realign needs modification permission ( lot 510 )', () {
      const permissions = EditorPermissions(
        canPrint: false,
        canModify: false,
        canCopy: false,
        canAnnotate: false,
        canFillForms: false,
        canExtract: false,
        canAssemble: false,
        canHqPrint: false,
        owner: false,
        docMdp: 1,
      );
      expect(permissionRefusalKeyOf(permissions, 'b_ocr'),
          'pdf-crypt-p-modify');
      expect(permissionRefusalKeyOf(permissions, 'b_realign'),
          'pdf-crypt-p-modify');
    });

    test('no command is claimed by two groups ( lot 473 )', () {
      final groups = [...kPermissionCommandGroups, kFreeRibbonCommands];
      final seen = <String, int>{};
      for (var i = 0; i < groups.length; i++) {
        for (final c in groups[i]) {
          expect(seen[c], isNull,
              reason: '$c rides the group ${seen[c]} and the group $i: '
                  'the first match wins, the second never answers');
          seen[c] = i;
        }
      }
    });

    test('a listed command still exists in the ribbon ( lot 473 )', () {
      final stale = known.difference(ids).toList()..sort();
      expect(stale, isEmpty,
          reason: 'a listed command the ribbon no longer carries never '
              'answers: it leaves the lists with its button');
    });
  });
}
