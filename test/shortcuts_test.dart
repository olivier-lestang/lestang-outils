import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/features/outils/shortcuts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('the tiles survive a frame without a bounded height', _unbounded);
}

/* The grid of the tiles landed inside an unbounded height once the
   window of Windows showed its first frames through the native core
   ( Lot 124 ): the expand mode of the Stack then forced an infinite
   height on the column and the layout crashed. The ListView of this
   test reproduces the same unbounded constraint, the loose Stack must
   keep the tiles standing. */
Future<void> _unbounded(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({
    'raccourcis': ['Example example.com', 'Wikipedia wikipedia.org'],
  });
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: ListView(children: [ShortcutsScreen(Translator('fr'))]),
    ),
  ));
  await tester.pumpAndSettle();
  expect(find.text('Example'), findsOneWidget);
  expect(find.text('Wikipedia'), findsOneWidget);
  expect(find.text('Ajouter'), findsOneWidget);
}
