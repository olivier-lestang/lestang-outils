/* The tile templates of lot 211: the hover of the site lands on the
   app, the surface turns to glass the way of the web, the Add door
   wears its dashed outline. */
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/shared/dashed_border.dart';
import 'package:lestang_outils/shared/glass_card.dart';
import 'package:lestang_outils/shared/shortcut_tile.dart';

void main() {
  testWidgets('the hover of a tile turns its surface to glass',
      _hoverGlass);
  testWidgets('the tiles rest on a transparent ground', _restClear);
  testWidgets('the Add door wears the dashed outline of the site',
      _addDashed);
  testWidgets('the hover of the Add door brightens its dashes',
      _addHover);
}

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(
    theme: ThemeData(brightness: Brightness.dark),
    home: Scaffold(body: Center(child: child)),
  ));
  await tester.pumpAndSettle();
}

/* the mouse of the tests wakes the hover of the tile */
Future<void> _hover(WidgetTester tester, Finder finder) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.addPointer(location: Offset.zero);
  addTearDown(gesture.removePointer);
  await gesture.moveTo(tester.getCenter(finder));
  await tester.pumpAndSettle();
}

/* A tile under the mouse paints the glass of the site: the fill of
   the dark theme, the frame of the web. */
Future<void> _hoverGlass(WidgetTester tester) async {
  await _pump(
      tester,
      ShortcutTile(
        label: 'Example',
        host: 'www.example.com',
        url: 'https://www.example.com',
        tooltip: 'Options',
        onTap: () {},
        onMenu: () {},
      ));
  await _hover(tester, find.byType(ShortcutTile));
  final glass = find.byWidgetPredicate((w) =>
      w is AnimatedContainer && w.decoration is BoxDecoration);
  expect(glass, findsOneWidget);
  final box = tester.widget<AnimatedContainer>(glass);
  expect((box.decoration as BoxDecoration).color, glassFill(true));
  /* Lot 607: the tile border walks a whole logical pixel of the
     grid, the 1.5 filet that straddled two rows left. */
  expect((box.decoration as BoxDecoration).border,
      Border.all(color: glassBorder(true), width: 1));
}

/* The tiles stay transparent at rest: the grey backing of the old
   port is gone, the block behind them carries the glass alone. */
Future<void> _restClear(WidgetTester tester) async {
  await _pump(
      tester,
      ShortcutTile(
        label: 'Example',
        host: 'www.example.com',
        url: 'https://www.example.com',
        tooltip: 'Options',
        onTap: () {},
        onMenu: () {},
      ));
  final box = tester.widget<AnimatedContainer>(find.byWidgetPredicate(
      (w) => w is AnimatedContainer && w.decoration is BoxDecoration));
  expect((box.decoration as BoxDecoration).color, Colors.transparent);
}

/* The Add door of the grid wears the dashed border of the site, the
   wide plus of the web stays on it. */
Future<void> _addDashed(WidgetTester tester) async {
  var opened = false;
  await _pump(
      tester, AddTile(label: 'Ajouter', onTap: () => opened = true));
  expect(find.byType(DashedBorder), findsOneWidget);
  expect(find.text('＋'), findsOneWidget);
  expect(find.text('Ajouter'), findsOneWidget);
  await tester.tap(find.byType(AddTile));
  await tester.pumpAndSettle();
  expect(opened, isTrue);
}

/* The hover of the Add door brightens the dashes of the site, from
   35 % of the ink to 70 %. */
Future<void> _addHover(WidgetTester tester) async {
  await _pump(
      tester, AddTile(label: 'Ajouter', onTap: () {}));
  final rest =
      tester.widget<DashedBorder>(find.byType(DashedBorder)).color;
  expect(rest, const Color(0x59ffffff));
  await _hover(tester, find.byType(AddTile));
  final awake =
      tester.widget<DashedBorder>(find.byType(DashedBorder)).color;
  expect(awake, const Color(0xb3ffffff));
}
