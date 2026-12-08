/* Lot 290: the search and outline panels of the v2 editor: the
   outline walks its rows and answers a tap with the page, the
   search panel runs the query through the screen callback and
   lists the hits.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart';
import 'package:lestang_outils/pdf_editor_v2/rail/bookmarks_panel.dart';
import 'package:lestang_outils/pdf_editor_v2/viewer/search_panel.dart';

void main() {
  testWidgets('BookmarksPanel lists the rows, a tap answers the page',
      (tester) async {
    var went = -1;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: BookmarksPanel(
          dark: false,
          translator: Translator('fr'),
          rows: const [
            [0, 'Chapitre 1', 1],
            [1, 'Section A', 3],
          ],
          onGo: (p) => went = p,
        ),
      ),
    ));
    expect(find.text('Chapitre 1'), findsOneWidget);
    expect(find.text('Section A'), findsOneWidget);
    await tester.tap(find.text('Section A'));
    expect(went, 3);
  });

  testWidgets('SearchPanel runs the query and lists the hits',
      (tester) async {
    var went = -1;
    const hits = <SearchHit>[
      SearchHit(2, 10, 4, []),
    ];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SearchPanel(
          dark: false,
          translator: Translator('fr'),
          onSearch: (q) async => q == 'mot' ? hits : const [],
          onGo: (p) => went = p,
          onClose: () {},
        ),
      ),
    ));
    await tester.enterText(find.byType(TextField), 'mot');
    await tester.pump();
    await tester.pump();
    expect(find.text('p. 2'), findsOneWidget);
    await tester.tap(find.text('p. 2'));
    expect(went, 2);
  });
}
