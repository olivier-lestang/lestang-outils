/* Lot 319: the close confirm of a modified tab: the decision is a
   pure function of the flag and the marks, the dialog names the
   document and answers its two buttons, the barrier keeps the tab
   when the user walks away.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_v2/ui/dialogs/close_confirm.dart';

void main() {
  test('the unsaved truth reads the flag and the marks', () {
    expect(docHasUnsavedChanges(marksCount: 3, savedMarks: 3), isFalse);
    expect(docHasUnsavedChanges(marksCount: 3, savedMarks: 2), isTrue);
    expect(
      docHasUnsavedChanges(
        modified: true,
        marksCount: 3,
        savedMarks: 3,
      ),
      isTrue,
    );
  });

  testWidgets('the confirm names the doc and closes on the button',
      (tester) async {
    late Future<bool> asked;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (c) => Center(
            child: FilledButton(
              onPressed: () {
                asked = showCloseConfirm(c, Translator('en'), 'Doc.pdf');
              },
              child: const Text('ask'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('ask'));
    await tester.pumpAndSettle();
    expect(find.text('Close this tab?'), findsOneWidget);
    expect(find.text('"Doc.pdf" has unsaved changes.'), findsOneWidget);
    await tester.tap(find.text('Close without saving'));
    await tester.pumpAndSettle();
    expect(await asked, isTrue);
  });

  testWidgets('the cancel keeps the tab open', (tester) async {
    late Future<bool> asked;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (c) => Center(
            child: FilledButton(
              onPressed: () {
                asked = showCloseConfirm(c, Translator('en'), 'Doc.pdf');
              },
              child: const Text('ask'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('ask'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await asked, isFalse);
    expect(find.text('Close this tab?'), findsNothing);
  });
}
