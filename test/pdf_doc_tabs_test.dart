/* Lot 415: the strip of document tabs scrolls, it never overflows.
   Lot 416: the + that opens a document follows the last tab, and it
   stays inside the window when the tabs pass the right edge.
   Lot 417: the strip brings the ACTIVE tab into the field.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/ui/doctabs/doc_tabs.dart';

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
}
