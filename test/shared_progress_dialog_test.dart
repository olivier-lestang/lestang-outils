/* Lot 491: the shared progress box chooses its indicator from the
   presence of a real rate and exposes Cancel only on request. */
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/shared/dialogs/progress_dialog.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

void main() {
  testWidgets('cancel is optional and a real rate walks the linear bar',
      (tester) async {
    final progress = ValueNotifier<double>(0.45);
    var cancellations = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SharedProgressDialog(
            translator: Translator('fr'),
            palette: editorPalette(false),
            title: 'Démarrage',
            message: 'Chargement',
            progress: progress,
            onCancel: () => cancellations++,
            color: kRedPrimary,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('45 %'), findsOneWidget);
    expect(find.text('Annuler'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pump();
    expect(cancellations, 1);

    progress.value = 0.5;
    await tester.pump();
    expect(find.text('50 %'), findsOneWidget);
  });
}
