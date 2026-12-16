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

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/marks_store.dart'
    show kOpPageDelete, kOpPageMove, kOpPageRotate;
import 'package:lestang_outils/pdf_editor/model/page_undo_stack.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart'
    show PdfMarkModel, PdfMarkType;
import 'package:lestang_outils/pdf_editor/ui/doctabs/doc_tabs.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/thumbnails_panel.dart'
    show ThumbnailsPanel;
import 'package:lestang_outils/shared/fit_text.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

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

void main() {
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
      marks: const [PdfMarkModel(type: PdfMarkType.rect, page: 1)],
      selection: const [false],
      currentPage: 1,
      savedMarks: 0,
      modified: false,
      temp: false,
    ));
    for (final key in [kOpPageDelete, kOpPageRotate, kOpPageMove]) {
      history.push(const PageSnapshot(
        path: '/a.pdf',
        marks: const [PdfMarkModel(type: PdfMarkType.rect, page: 1)],
        selection: const [false],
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
}
