/* Lot 511: the thumbnail context menu of the exact realignment undo.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/thumbnails_panel.dart';

void main() {
  testWidgets('right click restores the selected realigned pages',
      (tester) async {
    List<int>? undone;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 420,
            height: 650,
            child: ThumbnailsPanel(
              dark: false,
              pageCount: 3,
              currentPage: 1,
              onPage: (_) {},
              pageSelected: const [true, true, false],
              onUndoRealign: (pages) => undone = pages,
              canUndoRealign: (page) => page != 3,
              undoRealignLabel: 'Annuler le réalignement',
            ),
          ),
        ),
      ),
    );
    await tester.sendRightClick(find.text('1'));
    await tester.pumpAndSettle();
    expect(find.text('Annuler le réalignement'), findsOneWidget);
    await tester.tap(find.text('Annuler le réalignement'));
    await tester.pumpAndSettle();
    expect(undone, [1, 2]);
  });

  testWidgets('a page without a snapshot has no undo command',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 420,
            height: 650,
            child: ThumbnailsPanel(
              dark: false,
              pageCount: 1,
              currentPage: 1,
              onPage: (_) {},
              onUndoRealign: (_) {},
              canUndoRealign: (_) => false,
              undoRealignLabel: 'Annuler le réalignement',
            ),
          ),
        ),
      ),
    );
    await tester.sendRightClick(find.text('1'));
    await tester.pumpAndSettle();
    expect(find.text('Annuler le réalignement'), findsNothing);
  });
}
