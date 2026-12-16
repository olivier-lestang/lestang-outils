/* Lot 415: the strip of document tabs scrolls, it never overflows.
   Lot 416: the + that opens a document follows the last tab, and it
   stays inside the window when the tabs pass the right edge.
   Lot 417: the strip brings the ACTIVE tab into the field.
   Lot 424: the frame of a tab follows the WHOLE tab, its four edges
   and its four sides, it never sits inside the padding.
   Lot 426: the strip measures 28 px, the row of the browsers, and
   its tabs 27 ( the last pixel of the strip is its own bottom
   line ).
   Lot 427: Olivier asked the pixel back, the strip reads 29 and
   its tabs 28, the last row still the border of the strip.
   Lot 425: every tab wears the kGray500
   frame alone ( the active one too ), none wears a line along its
   bottom and they all stand on the bottom border of the strip.
   The name of a tab walks the shared module of the long labels now
   ( lib/shared/fit_text.dart ), so a narrow tab keeps its name a hair
   smaller or loses its last letters: the tests never read those
   letters, they walk the tab itself ( its tooltip answers the whole
   path ) and the frame it paints.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/ui/doctabs/doc_tabs.dart';
import 'package:lestang_outils/shared/fit_text.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

const double kWindow = 500;

String _pathOf(int i) => r'C:\docs\contrat-de-location-' '$i.pdf';

/* lot 425: the seat of a tab, whatever its name became on the screen */
Finder _tabOf(int i) => find.byTooltip(_pathOf(i));

/* the frame of a tab, the CustomPaint the strip draws it with */
Finder _frameOf(int i) => find
    .descendant(of: _tabOf(i), matching: find.byType(CustomPaint))
    .first;

/* the label of a tab, the shared module that fits the long names */
Finder _labelOf(int i) =>
    find.descendant(of: _tabOf(i), matching: find.byType(FitText));

Future<void> _pumpStrip(WidgetTester tester, int count,
    {int active = 0}) async {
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
          dark: true,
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

void main() {
  testWidgets('a strip of ten tabs scrolls and never overflows',
      (tester) async {
    await _pumpStrip(tester, 10);
    /* the tape of an overflowing Row is an exception of the layout, not
       a pixel: the pump alone says whether the strip held */
    expect(tester.takeException(), isNull);
    final scrollable = find.descendant(
        of: find.byType(DocTabs), matching: find.byType(Scrollable));
    expect(scrollable, findsOneWidget);
    final pos = tester.state<ScrollableState>(scrollable).position;
    expect(pos.maxScrollExtent, greaterThan(0));
    /* lot 416: the + never leaves the window */
    expect(tester.getRect(find.byIcon(Icons.add)).right,
        lessThanOrEqualTo(kWindow));
    await tester.drag(find.byType(DocTabs), const Offset(-2000, 0));
    await tester.pumpAndSettle();
    expect(pos.pixels, greaterThan(0));
    /* lot 425: the last tab answers its seat, its name lost its last
       letters on the way */
    expect(_tabOf(10), findsOneWidget);
  });

  testWidgets('the strip brings the active tab into the field',
      (tester) async {
    /* ten documents, the last one active: it opens past the right edge */
    await _pumpStrip(tester, 10, active: 9);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final scrollable = find.descendant(
        of: find.byType(DocTabs), matching: find.byType(Scrollable));
    final pos = tester.state<ScrollableState>(scrollable).position;
    expect(pos.pixels, greaterThan(0));
    final strip = tester.getRect(scrollable);
    final tab = tester.getRect(_tabOf(10));
    expect(tab.left, greaterThanOrEqualTo(strip.left - 1));
    expect(tab.right, lessThanOrEqualTo(strip.right + 1));
  });

  testWidgets('the + sits right after the last tab while the strip fits',
      (tester) async {
    await _pumpStrip(tester, 2);
    expect(tester.takeException(), isNull);
    final scrollable = find.descendant(
        of: find.byType(DocTabs), matching: find.byType(Scrollable));
    final pos = tester.state<ScrollableState>(scrollable).position;
    expect(pos.maxScrollExtent, 0);
    final strip = tester.getRect(scrollable);
    final add = tester.getRect(find.byIcon(Icons.add));
    /* the + follows the strip instead of sitting against the right edge:
       the five pixels between the two are the padding of the InkWell of
       the button, the run of the CI read 455 for a strip ending at 450 */
    expect(add.left, closeTo(strip.right, 8));
    /* and it wears its padding: 450 + 5 + 15 = 470 out of 500, where
       a button pinned to the right edge would read 494 */
    expect(add.right, lessThan(kWindow - 20));
  });

  testWidgets('the frame of a tab follows the whole tab', (tester) async {
    await _pumpStrip(tester, 2);
    expect(tester.takeException(), isNull);

    final frame = tester.getRect(_frameOf(1));
    final strip = tester.getRect(find.byType(DocTabs));
    final label = tester.getRect(_labelOf(1));

    /* lot 424: the tab fills the strip from its top edge, the frame
       reads the height of the tab and no inset eats its sides */
    expect(frame.height, kDocTabHeight);
    expect(frame.top, strip.top);
    expect(frame.left, closeTo(strip.left + 6, 0.5));
    expect(frame.width - label.width, greaterThan(14));
  });

  testWidgets('the strip measures 29 and its tabs stand on its floor',
      (tester) async {
    await _pumpStrip(tester, 2);
    expect(tester.takeException(), isNull);
    final strip = tester.getRect(find.byType(DocTabs));
    expect(strip.height, kDocTabsHeight);
    expect(kDocTabsHeight, 29);
    expect(kDocTabHeight, 28);

    final frame = tester.getRect(_frameOf(1));
    /* lot 425: the tab reaches the bottom border of the strip, its
       own bottom edge is the top of that one pixel line */
    expect(frame.top, strip.top);
    expect(frame.bottom, closeTo(strip.bottom - 1, 0.5));
  });

  testWidgets('every tab wears the kGray500 frame, none a bottom line',
      (tester) async {
    await _pumpStrip(tester, 2, active: 0);
    expect(tester.takeException(), isNull);

    Color frameOf(int i) {
      final paint = tester.widget<CustomPaint>(_frameOf(i)).painter;
      return (paint as dynamic).color as Color;
    }

    /* lot 425: the active tab wears the very same frame as the
       others, its seat and its weight alone tell it */
    expect(frameOf(1), kGray500);
    expect(frameOf(2), kGray500);

    /* the bar of the bottom, the red line of the active tab, left the
       tab: the strip keeps the only line of the two */
    expect(
        find.descendant(
            of: find.byType(DocTabs),
            matching: find.byWidgetPredicate((w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).color ==
                    editorPalette(true).accent)),
        findsNothing);
  });
}
