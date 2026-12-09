/* Lot 290: the search and outline panels of the v2 editor: the
   outline walks its rows and answers a tap with the page, the
   search panel runs the query through the screen callback and
   lists the hits.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart';
import 'package:lestang_outils/pdf_editor_v2/ui/rail/bookmarks_panel.dart';
import 'package:lestang_outils/pdf_editor_v2/ui/rail/comment_row.dart';
import 'package:lestang_outils/pdf_editor_v2/ui/rail/comments_panel.dart';
import 'package:lestang_outils/pdf_editor_v2/ui/viewer/search_panel.dart';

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

  /* lot 320: the comment search folds the accents away, the CJK
     matches as it stands */
  test('the comment rows answer the folded query', () {
    const row = PdfCommentRow(
      page: 3,
      mark: 1,
      tool: 'Machine à écrire',
      author: 'Olivier',
      text: 'Café ?',
      color: 0xffdc2626,
    );
    expect(commentRowMatches(row, ''), isTrue);
    expect(commentRowMatches(row, '   '), isTrue);
    expect(commentRowMatches(row, 'CAFE'), isTrue);
    expect(commentRowMatches(row, 'oliv'), isTrue);
    expect(commentRowMatches(row, 'e\u0301cri'), isTrue);
    expect(commentRowMatches(row, 'zzz'), isFalse);
    const cjk = PdfCommentRow(
      page: 1,
      mark: 0,
      tool: '',
      author: '',
      text: '你好',
      color: 0,
    );
    expect(commentRowMatches(cjk, '你'), isTrue);
    expect(commentRowMatches(cjk, '你好'), isTrue);
  });

  testWidgets('CommentsPanel filters the rows and opens the mark',
      (tester) async {
    final opened = <int>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CommentsPanel(
          dark: false,
          translator: Translator('fr'),
          rows: const [
            PdfCommentRow(
              page: 2,
              mark: 0,
              tool: 'Machine à écrire',
              author: 'Olivier',
              text: 'Café ?',
              color: 0xffdc2626,
            ),
            PdfCommentRow(
              page: 5,
              mark: 1,
              tool: 'Surlignage',
              author: '',
              text: 'Secret',
              color: 0xff2563eb,
            ),
          ],
          onOpen: (page, mark) => opened..add(page)..add(mark),
        ),
      ),
    ));
    expect(find.text('Café ?'), findsOneWidget);
    expect(find.text('Secret'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'cafe');
    await tester.pump();
    expect(find.text('Secret'), findsNothing);
    expect(find.text('Café ?'), findsOneWidget);
    await tester.tap(find.text('Café ?'));
    expect(opened, [2, 0]);
  });

  testWidgets('CommentsPanel speaks its two empty states',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CommentsPanel(
          dark: false,
          translator: Translator('fr'),
          rows: const [],
          onOpen: (_, _) {},
        ),
      ),
    ));
    expect(find.text('Aucun commentaire'), findsOneWidget);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CommentsPanel(
          dark: false,
          translator: Translator('fr'),
          rows: const [
            PdfCommentRow(
              page: 1,
              mark: 0,
              tool: '',
              author: '',
              text: 'Seul',
              color: 0,
            ),
          ],
          onOpen: (_, _) {},
        ),
      ),
    ));
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(
      find.text('Aucun commentaire ne correspond'),
      findsOneWidget,
    );
  });
}
