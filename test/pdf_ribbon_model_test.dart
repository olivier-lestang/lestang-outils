/* Lot 283: the pure model of the ribbon walks without a Flutter
   binding: the layout order, the unique button ids, the glossary
   keys, the compaction of the categories and the dispatch of the
   taps ( which action, when a button sleeps ).
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_dispatch.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_layout.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_model.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_tab_strip.dart';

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

PdfEditorViewState _state({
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

void main() {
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
    expect(ribbonEnabled('b_undo', _state(busy: true)), isFalse);
    expect(ribbonEnabled('b_select', _state(busy: true)), isFalse);
    expect(ribbonEnabled('b_select', _state(hasDocument: false)), isFalse);
    expect(ribbonEnabled('b_realign', _state()), isTrue);
    expect(ribbonEnabled('b_realign', _state(busy: true)), isFalse);
    expect(ribbonEnabled('b_realign', _state(hasDocument: false)), isFalse);
    /* lot 318: the undo pair reads the real stacks of the state,
       the count of the marks never wakes it */
    expect(ribbonEnabled('b_undo', _state(canUndo: false)), isFalse);
    expect(ribbonEnabled('b_redo', _state(canRedo: false)), isFalse);
    expect(ribbonEnabled('b_undo', _state(marksCount: 0)), isTrue);
    expect(ribbonEnabled('b_redo', _state()), isTrue);
    /* lot 302: the clipboard buttons answer whatever the active
       tool ( the select tool too ), they only ask a document */
    expect(ribbonEnabled('b_cut', _state(formatVisible: false)), isTrue);
    /* lot 347: the Format commands of the selected mark sleep
       without a selection, the kind of the selection gates them */
    expect(ribbonEnabled('b_setDefault', _state(formatSelKind: 'none')),
        isFalse);
    expect(ribbonEnabled('b_setDefault', _state(formatSelKind: 'object')),
        isTrue);
    expect(ribbonEnabled('b_setDefault', _state(formatSelKind: 'text')),
        isTrue);
    expect(ribbonEnabled('b_objRotate', _state(formatSelKind: 'text')),
        isFalse);
    expect(ribbonEnabled('b_objRotate', _state(formatSelKind: 'object')),
        isTrue);
    expect(ribbonEnabled('b_objRotateL', _state(formatSelKind: 'text')),
        isFalse);
    expect(ribbonEnabled('b_objRotateL', _state(formatSelKind: 'object')),
        isTrue);
    expect(ribbonEnabled('b_bold', _state(formatSelKind: 'object')), isFalse);
    expect(ribbonEnabled('b_bold', _state(formatSelKind: 'text')), isTrue);
    expect(
        ribbonEnabled('b_alignL', _state(formatSelKind: 'none')), isFalse);
    expect(
        ribbonEnabled('b_borderColor', _state(formatSelKind: 'text')),
        isFalse);
    expect(ribbonEnabled('b_borderColor', _state(formatSelKind: 'object')),
        isTrue);
    expect(ribbonEnabled('b_copy', _state(formatVisible: false)), isTrue);
    expect(ribbonEnabled('b_paste', _state(formatVisible: false)), isTrue);
    expect(ribbonEnabled('b_copy', _state(hasDocument: false)), isFalse);
    expect(ribbonEnabled('b_themeDark', _state(hasDocument: false)), isTrue);
    expect(ribbonEnabled('b_undo', _state()), isTrue);
  });

  /* lot 334: every button rides the single runCommand door, the
     screen owns the command table */
  test('every button rides the single runCommand door ( lot 334 )',
      () {
    final a = _FakeActions();
    final s = _state();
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
    final a = _FakeActions();
    expect(ribbonHandler('b_undo',
            a, _state(marksCount: 0, canUndo: false)),
        isNull);
    expect(ribbonHandler('b_select', a, _state(busy: true)), isNull);
    expect(a.calls, isEmpty);
  });
}
