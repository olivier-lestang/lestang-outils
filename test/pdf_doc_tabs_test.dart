/* Lot 415: the strip of document tabs scrolls, it never overflows.
   A Row of tabs wider than the window painted the yellow and black
   tape of a RenderFlex overflow over the workspace as soon as the
   sixth document opened, and the tabs past the right edge could not
   be reached at all.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/ui/doctabs/doc_tabs.dart';

void main() {
  /* lot 415: ten documents in a narrow window. Before the lot the Row
     of the strip overflowed ( the tape ) and the tenth tab sat past
     the edge with no way to reach it. */
  testWidgets('a strip of ten tabs scrolls and never overflows',
      (tester) async {
    final tr = Translator('fr');
    final docs = [
      for (var i = 1; i <= 10; i++)
        DocTabData(r'C:\docs\contrat-de-location-' '$i.pdf',
            'contrat-de-location-$i.pdf'),
    ];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 500,
          child: DocTabs(
            translator: tr,
            dark: true,
            docs: docs,
            active: 0,
            onSelect: (_) {},
            onClose: (_) {},
            onAdd: () {},
          ),
        ),
      ),
    ));
    /* the tape of an overflowing Row is an exception of the layout, not
       a pixel: the pump alone says whether the strip held */
    expect(tester.takeException(), isNull);
    final scrollable = find.descendant(
        of: find.byType(DocTabs), matching: find.byType(Scrollable));
    expect(scrollable, findsOneWidget);
    final pos = tester.state<ScrollableState>(scrollable).position;
    expect(pos.maxScrollExtent, greaterThan(0));
    /* the wheel and the drag walk the strip: the tenth tab is reachable */
    await tester.drag(find.byType(DocTabs), const Offset(-2000, 0));
    await tester.pumpAndSettle();
    expect(pos.pixels, greaterThan(0));
    expect(find.text('contrat-de-location-10.pdf'), findsOneWidget);
  });
}
