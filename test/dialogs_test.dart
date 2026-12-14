/* Lot 365: the widget tests of the dialog helpers. Every box of the
   template walks its road: the OK answers, the cancel answers false
   or null, the field stays grey while empty, the choices answer
   their flags, the list filters live, the progress answers false on
   cancel, the sheet and the toast fire their callbacks.
   Lot 366: the confirm box sits without a message and wears the
   cancel verb of the caller ( the gone file box of the recents ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/shared/dialogs/dialogs.dart';
import 'package:lestang_outils/pdf_editor/ui/dialogs/editor_boxes.dart'
    show showPdfEditorComment, showPdfEditorPassword;
import 'package:lestang_outils/shared/dialogs/progress.dart';
import 'package:lestang_outils/shared/dialogs/surfaces.dart';

/// The answer of the dialog under test.
class _Holder<T> {
  T? value;
}

/// Pumps a window with one button, the button opens the dialog of
/// [open], the dialog writes its answer into the holder when it
/// closes. The test interacts with the box, then reads the holder.
Future<_Holder<T>> _boot<T>(
    WidgetTester tester, Future<T> Function(BuildContext) open,
    {String seed = 'go'}) async {
  final holder = _Holder<T>();
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => FilledButton(
          onPressed: () async {
            holder.value = await open(context);
          },
          child: Text(seed),
        ),
      ),
    ),
  ));
  await tester.tap(find.text(seed));
  await tester.pumpAndSettle();
  return holder;
}

void main() {
  final t = Translator('fr');

  testWidgets('the message box closes on OK', (tester) async {
    await _boot<void>(tester, (context) => showSharedMessage(
          context,
          t,
          title: 'Enregistrement',
          message: 'Document enregistre.',
        ));
    expect(find.text('Enregistrement'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Enregistrement'), findsNothing);
  });

  testWidgets('the confirm box answers true, false and null',
      (tester) async {
    final confirmed = await _boot<bool?>(tester, (context) =>
        showSharedConfirm(context, t,
            title: 'Enregistrer ?',
            message: 'Le document porte des modifications.',
            confirm: 'Enregistrer'));
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(confirmed.value, isTrue);

    final cancelled = await _boot<bool?>(tester, (context) =>
        showSharedConfirm(context, t,
            title: 'Enregistrer ?',
            message: 'Le document porte des modifications.',
            confirm: 'Enregistrer'));
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(cancelled.value, isFalse);

    final escaped = await _boot<bool?>(tester, (context) =>
        showSharedConfirm(context, t,
            title: 'Enregistrer ?',
            message: 'Le document porte des modifications.',
            confirm: 'Enregistrer'));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(escaped.value, isNull);
  });

  testWidgets('the confirm box sits without a message and reads its own cancel verb', (tester) async {
    /* lot 366: the gone file box of the recents: the title says it
       all, the cancel button wears the verb of the caller */
    final closed = await _boot<bool?>(tester, (context) =>
        showSharedConfirm(context, t,
            title: 'Ce fichier n\'existe plus',
            confirm: 'Supprimer',
            cancel: 'Fermer'));
    await tester.tap(find.text('Fermer'));
    await tester.pumpAndSettle();
    expect(closed.value, isFalse);

    final removed = await _boot<bool?>(tester, (context) =>
        showSharedConfirm(context, t,
            title: 'Ce fichier n\'existe plus',
            confirm: 'Supprimer',
            cancel: 'Fermer'));
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(removed.value, isTrue);
  });

  testWidgets('the three button box answers the index of the row',
      (tester) async {
    final refused = await _boot<int?>(tester, (context) =>
        showSharedConfirm3(context, t,
            title: 'Fermer le document',
            message: 'Le document porte des modifications.',
            labels: ['Ne pas enregistrer', 'Annuler', 'Enregistrer']));
    await tester.tap(find.text('Ne pas enregistrer'));
    await tester.pumpAndSettle();
    expect(refused.value, 0);

    final saved = await _boot<int?>(tester, (context) =>
        showSharedConfirm3(context, t,
            title: 'Fermer le document',
            message: 'Le document porte des modifications.',
            labels: ['Ne pas enregistrer', 'Annuler', 'Enregistrer']));
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(saved.value, 2);
  });

  testWidgets('the input box keeps OK grey while the field is empty',
      (tester) async {
    final holder = await _boot<String?>(tester, (context) =>
        showSharedInput(context, t,
            title: 'Renommer', label: 'Nom du fichier'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Renommer'), findsOneWidget);
    expect(holder.value, isNull);

    await tester.enterText(find.byType(TextField), 'notes.txt');
    await tester.pump();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(holder.value, 'notes.txt');
  });

  /* lot 383: the password box of the template, the obscured field
     answers its word, the action stays grey while the field sleeps
     empty and the error line of the retry reads above the note.
     Lot 386: the open verb of the croquis wears the action and the
     eye walks the mask away, the word stays in its seat */
  testWidgets('the password box answers the word and its error line',
      (tester) async {
    final holder = await _boot<String?>(tester, (context) =>
        showPdfEditorPassword(context, t,
            title: 'Mot de passe du document',
            error: 'Mot de passe incorrect, essayez encore',
            note: 'Le mot de passe reste en mémoire.'));
    expect(find.text('Mot de passe incorrect, essayez encore'),
        findsOneWidget);
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    expect(find.text('Mot de passe du document'), findsOneWidget);
    expect(holder.value, isNull);

    /* lot 386: the eye walks the mask away and back, the field
       keeps its word in its seat */
    await tester.tap(find.byIcon(Icons.visibility));
    await tester.pump();
    expect(
        tester.widget<TextField>(find.byType(TextField)).obscureText,
        isFalse);
    await tester.tap(find.byIcon(Icons.visibility_off));
    await tester.pump();
    expect(
        tester.widget<TextField>(find.byType(TextField)).obscureText,
        isTrue);

    await tester.enterText(find.byType(TextField), 'owner456');
    await tester.pump();
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    expect(holder.value, 'owner456');
  });

  /* lot 384: the comment box of the template, the pointer line of
     the object reads above the words and the OK answers the
     trimmed words */
  testWidgets('the comment box answers the trimmed words',
      (tester) async {
    final holder = await _boot<String?>(tester, (context) =>
        showPdfEditorComment(context, t,
            title: 'Commentaire',
            info: 'Auteur - 13/12/2026',
            initial: '  une note  ',
            hint: 'Vos mots ici'));
    expect(find.text('Auteur - 13/12/2026'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(holder.value, 'une note');
  });

  /* lot 384: the refusal box of the open sits without a message,
     the title and the OK read alone */
  testWidgets('the message box closes on OK without a message',
      (tester) async {
    await _boot<void>(tester, (context) => showSharedMessage(
          context,
          t,
          title: "Le fichier refuse de s'ouvrir.",
        ));
    expect(find.text("Le fichier refuse de s'ouvrir."), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text("Le fichier refuse de s'ouvrir."), findsNothing);
  });

  testWidgets('the choice box answers the selected index',
      (tester) async {
    final holder = await _boot<int?>(tester, (context) =>
        showSharedChoices(context, t,
            title: "Qualité d'export",
            options: ['Basse', 'Moyenne', 'Haute'],
            selected: 1));
    expect(find.text('Moyenne'), findsOneWidget);
    await tester.tap(find.text('Haute'));
    await tester.pump();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(holder.value, 2);
  });

  testWidgets('the checks box walks the select-all switch and the counter',
      (tester) async {
    final flags = [false, true, false];
    final holder = await _boot<List<bool>?>(tester, (context) =>
        showSharedChecks(context, t,
            title: 'Pages à extraire',
            options: ['Page 1', 'Page 2', 'Page 3'],
            checked: flags));
    expect(find.text('1 / 3'), findsOneWidget);
    await tester.tap(find.text('Tout sélectionner'));
    await tester.pump();
    expect(find.text('3 / 3'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(holder.value, everyElement(isTrue));
    expect(flags, everyElement(isTrue));
  });

  testWidgets('the search box filters live and answers the row',
      (tester) async {
    final entries = ['Facture 124.pdf', 'Notes.txt', 'Rapport annuel.pdf'];
    final holder = await _boot<String?>(tester, (context) =>
        showSharedSearch(context, t,
            title: 'Ouvrir un document', entries: entries));
    expect(find.text('Notes.txt'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'fact');
    await tester.pump();
    expect(find.text('Facture 124.pdf'), findsOneWidget);
    expect(find.text('Notes.txt'), findsNothing);
    await tester.tap(find.text('Facture 124.pdf'));
    await tester.pumpAndSettle();
    expect(holder.value, 'Facture 124.pdf');
  });

  testWidgets('the progress box reads the percent and answers false',
      (tester) async {
    final notifier = ValueNotifier<double>(0.45);
    addTearDown(notifier.dispose);
    final holder = await _boot<bool?>(tester, (context) =>
        showSharedProgress(context, t,
            title: 'Export',
            message: 'Export en cours...',
            progress: notifier));
    expect(find.text('45 %'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(holder.value, isFalse);
  });

  testWidgets('the sheet fires the danger action and keeps the Cancel row',
      (tester) async {
    var fired = false;
    await _boot<void>(tester, (context) => showSharedSheet(
          context,
          t,
          actions: [
            const SharedSheetAction(
                label: 'Ouvrir', icon: Icons.open_in_new),
            SharedSheetAction(
                label: 'Supprimer',
                icon: Icons.delete_outline,
                danger: true,
                onAction: () => fired = true),
          ],
        ));
    expect(find.text('Annuler'), findsOneWidget);
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(fired, isTrue);
  });

  testWidgets('the toast fires its action', (tester) async {
    var undone = false;
    await _boot<void>(tester, (context) async {
      showSharedSnack(
        context,
        message: 'Document enregistre.',
        actionLabel: 'Annuler',
        onAction: () => undone = true,
      );
    });
    expect(find.text('Document enregistre.'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(undone, isTrue);
  });
}
