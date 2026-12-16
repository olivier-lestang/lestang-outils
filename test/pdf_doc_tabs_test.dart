/* Lot 415: the strip of document tabs scrolls, it never overflows.
   Lot 416: the + that opens a document follows the last tab, and it
   stays inside the window when the tabs pass the right edge.
   Lot 417: the strip brings the ACTIVE tab into the field.
   Lot 424: the frame of a tab follows the WHOLE tab, its four edges
   and its four sides, it never sits inside the padding.
   Lot 425: the strip measures 34 px, every tab wears the kGray500
   frame alone ( the active one too ), none wears a line along its
   bottom and they all stand on the bottom border of the strip.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/ui/doctabs/doc_tabs.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

const double kWindow = 500;

Future<void> _pumpStrip(WidgetTester tester, int count,
    {int active = 0}) async {
  final tr = Translator('fr');
  final docs = [
    for (var i = 1; i <= count; i++)
      DocTabData(r'C:\docs\contrat-de-location-' '$i.pdf',
          'contrat-de-location-$i.pdf'),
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
    expect(find.text('contrat-de-location-10.pdf'), findsOneWidget);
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
    final name = tester.getRect(find.text('contrat-de-location-10.pdf'));
    expect(name.left, greaterThanOrEqualTo(strip.left - 1));
    expect(name.right, lessThanOrEqualTo(strip.right + 1));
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

    final name = find.text('contrat-de-location-1.pdf');
    final frame = tester.getRect(
        find.ancestor(of: name, matching: find.byType(CustomPaint)).first);
    final strip = tester.getRect(find.byType(DocTabs));

    /* lot 424: the tab fills the strip from its top edge, the frame
       reads the height of the tab and no inset eats its sides */
    expect(frame.height, kDocTabHeight);
    expect(frame.top, strip.top);
    expect(frame.left, closeTo(strip.left + 6, 0.5));
    final text = tester.getRect(name);
    expect(frame.width - text.width, greaterThan(14));
  });

  testWidgets('the strip measures 34 and its tabs stand on its floor',
      (tester) async {
    await _pumpStrip(tester, 2);
    expect(tester.takeException(), isNull);
    final strip = tester.getRect(find.byType(DocTabs));
    expect(strip.height, kDocTabsHeight);
    expect(kDocTabsHeight, 34);

    final name = find.text('contrat-de-location-1.pdf');
    final frame = tester.getRect(
        find.ancestor(of: name, matching: find.byType(CustomPaint)).first);
    /* lot 425: the tab reaches the bottom border of the strip, its
       own bottom edge is the top of that one pixel line */
    expect(frame.top, strip.top);
    expect(frame.bottom, closeTo(strip.bottom - 1, 0.5));
  });

  testWidgets('every tab wears the kGray500 frame, none a bottom line',
      (tester) async {
    await _pumpStrip(tester, 2, active: 0);
    expect(tester.takeException(), isNull);

    Color frameOf(String label) {
      final paint = tester
          .widget<CustomPaint>(find
              .ancestor(of: find.text(label), matching: find.byType(CustomPaint))
              .first)
          .painter;
      return (paint as dynamic).color as Color;
    }

    /* lot 425: the active tab wears the very same frame as the
       others, its seat and its weight alone tell it */
    expect(frameOf('contrat-de-location-1.pdf'), kGray500);
    expect(frameOf('contrat-de-location-2.pdf'), kGray500);

    /* the accent bar of the bottom left with the red frame */
    final accent = editorPalette(true).accent;
    expect(
        find.byWidgetPredicate(
            (w) => w is Container && w.color == accent),
        findsNothing);
  });
}
