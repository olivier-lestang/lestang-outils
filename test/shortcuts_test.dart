import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/favicon.dart';
import 'package:lestang_outils/core/fit_text.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/features/tools/shortcuts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('the tiles survive a frame without a bounded height', _unbounded);
  testWidgets('the alphabet sorts the view, the storage keeps its order',
      _alphabet);
  testWidgets('the list view spells the domain under the name', _listView);
  testWidgets('a tile that shifts reloads the favicon of its new site',
      _faviconFollows);
}

/* The fake favicon store of the deterministic tests: the path of a
   shortcut reads its host, no network, the assertions on the Image
   of the tiles stay stable. */
class _FakeFavicons extends Favicons {
  @override
  Future<String?> pathOf(String url) async =>
      '${Uri.tryParse(url)?.host ?? ''}.png';
}

Future<void> _pump(WidgetTester tester, Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: ListView(children: [
        ShortcutsScreen(Translator('fr'), icons: _FakeFavicons())
      ]),
    ),
  ));
  await tester.pumpAndSettle();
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
  /* the label of a tile wears FitText ( lot 154 ): the finder reads
     the widget, not the drawn text — a name that shrinks or takes
     the ellipsis under the wide font of the tests still counts */
  expect(
      find.byWidgetPredicate((w) => w is FitText && w.text == 'Wikipedia'),
      findsOneWidget);
  expect(find.text('Ajouter'), findsOneWidget);
}

/* The sort of lot 154: the alphabet reorders the view, the records
   stay in their arrival order on the disk ( date d'ajout comes
   back ). The fake favicons keep the tiles away from the network. */
Future<void> _alphabet(WidgetTester tester) async {
  await _pump(tester, {
    'raccourcis': [
      'Cerise\thttps://cerise.com',
      'Abricot\thttps://abricot.com',
      'Banane\thttps://banane.com',
    ],
    'raccourcis-tri': 'alpha',
  });
  expect(find.text('Trier'), findsOneWidget);
  expect(find.text('Ordre alphabétique'), findsOneWidget);
  final a = tester.getTopLeft(find.text('Abricot')).dx;
  final b = tester.getTopLeft(find.text('Banane')).dx;
  final c = tester.getTopLeft(find.text('Cerise')).dx;
  expect(a, lessThan(b));
  expect(b, lessThan(c));
}

/* The list view of lot 154: the rows spell the domain under the
   name of the shortcut. */
Future<void> _listView(WidgetTester tester) async {
  await _pump(tester, {
    'raccourcis': ['Le Monde\thttps://www.lemonde.fr'],
    'raccourcis-vue': 'liste',
  });
  expect(find.text('Affichage'), findsOneWidget);
  expect(find.text('Liste'), findsOneWidget);
  expect(find.text('Le Monde'), findsOneWidget);
  expect(find.text('www.lemonde.fr'), findsOneWidget);
}

/* A deletion shifts the grid without the keys of the tiles: the
   state of a badge used to keep the favicon of the site that just
   left, the tile that inherits its place now reloads the icon of
   its own address ( lot 154 ). */
Future<void> _faviconFollows(WidgetTester tester) async {
  await _pump(tester, {
    'raccourcis': [
      'Alpha\thttps://alpha.example.com',
      'Bravo\thttps://bravo.example.com',
    ],
  });
  await tester.tap(find.text('Supprimer'));
  await tester.pumpAndSettle();
  /* the delete mode burns, one tap eats the first tile */
  await tester.tap(find.text('Alpha'));
  await tester.pumpAndSettle();
  expect(find.text('Alpha'), findsNothing);
  expect(find.text('Bravo'), findsOneWidget);
  /* the remaining badge wears the favicon of its own site, not the
     one of the deleted neighbour */
  expect(
      find.byWidgetPredicate((w) =>
          w is Image &&
          w.image is FileImage &&
          (w.image as FileImage).file.path == 'bravo.example.com.png'),
      findsOneWidget);
  expect(
      find.byWidgetPredicate((w) =>
          w is Image &&
          w.image is FileImage &&
          (w.image as FileImage).file.path == 'alpha.example.com.png'),
      findsNothing);
}
