/* Lot 490: the startup barrier reads the one client flight, wears
   the red ring of the HTML mockup and never offers a cancellation or
   a made-up percentage. Lot 491: the same gate serves busy walks.
   SPDX-License-Identifier: MIT. */

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/ui/dialogs/client_start_gate.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

void main() {
  testWidgets('the startup gate blocks, wears the mockup red and lands',
      (tester) async {
    final completer = Completer<String?>();
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ClientStartGate<String>(
            future: completer.future,
            translator: Translator('fr'),
            dark: false,
            child: GestureDetector(
              onTap: () => taps++,
              child: const ColoredBox(
                color: Colors.white,
                child: Center(child: Text('Éditeur')),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Démarrage'), findsOneWidget);
    expect(find.text('Chargement du moteur...'), findsOneWidget);
    expect(find.text('Annuler'), findsNothing);
    expect(find.textContaining('%'), findsNothing);

    final indicator = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator));
    expect(indicator.value, isNull);
    expect(indicator.color, kRedPrimary);
    expect(indicator.backgroundColor, editorPalette(false).border);
    final barrier = tester.widget<ModalBarrier>(find.descendant(
      of: find.byType(ClientStartGate<String>),
      matching: find.byType(ModalBarrier),
    ));
    expect(barrier.dismissible, isFalse);

    await tester.tapAt(const Offset(4, 4));
    await tester.pump();
    expect(taps, 0);
    expect(find.byType(AlertDialog), findsOneWidget);

    completer.complete('prêt');
    await tester.pump();
    await tester.pump();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Éditeur'), findsOneWidget);
  });

  testWidgets('a busy walk uses the dialog and clears with its flag',
      (tester) async {
    Widget host(bool busy) => MaterialApp(
          home: Scaffold(
            body: ClientStartGate<String>(
              future: null,
              busy: busy,
              busyTitle: 'Travail en cours...',
              translator: Translator('fr'),
              dark: false,
              child: const Center(child: Text('Éditeur')),
            ),
          ),
        );

    await tester.pumpWidget(host(true));
    await tester.pump();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Travail en cours...'), findsOneWidget);
    expect(find.text('Annuler'), findsNothing);
    expect(find.textContaining('%'), findsNothing);

    await tester.pumpWidget(host(false));
    await tester.pump();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('a busy walk can host its measured dialog', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ClientStartGate<String>(
            future: null,
            busy: true,
            busyDialog: const AlertDialog(
              content: Text('Progression mesurée'),
            ),
            translator: Translator('fr'),
            dark: false,
            child: const Center(child: Text('Éditeur')),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Progression mesurée'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    final barrier = tester.widget<ModalBarrier>(find.descendant(
      of: find.byType(ClientStartGate<String>),
      matching: find.byType(ModalBarrier),
    ));
    expect(barrier.dismissible, isFalse);
  });
}
