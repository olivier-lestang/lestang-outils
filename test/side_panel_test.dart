/* Lot 171: the side panel moved to templates. BalancedLabel wraps
   the short names of the buttons: a text that fits reads on one
   line, two lines balance their widths the way text-wrap: balance
   does on the web, a text too long drops its last words and ends
   on a period, never on the ellipsis of the platform. The group
   keeps a lone button on the left column of the two-button layout
   and the centred layout hugs its button instead of spanning the
   panel. These tests pin that wrapping and that geometry.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/core/side_panel.dart';
import 'package:lestang_outils/core/style.dart' show kFsMicro;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a short text reads on a single line', _singleLine);
  test('two lines balance their widths', _balanced);
  test('a long text ends on a period, never on an ellipsis', _period);
  test('a lone word cuts on its characters', _loneWord);
  testWidgets('the two-button layout keeps a lone button on the left',
      _loneKeepsLeft);
  testWidgets('the centred layout hugs its button', _huggedButton);
}

const _style = TextStyle(fontSize: kFsMicro);

List<String> _lines(String text,
        {double maxWidth = 60, int maxLines = 2}) =>
    BalancedLabel.lines(text, maxWidth, maxLines, _style, TextScaler.noScaling);

void _singleLine() {
  expect(_lines('QR'), ['QR']);
  /* the width of the box grows: a text that fits stays on one line
     even under a two-line budget */
  expect(_lines('Chinois', maxWidth: 80), ['Chinois']);
}

void _balanced() {
  /* the greedy wrap would read Compress. alone on its line, the
     balance splits so the two lines read at even widths */
  final two = _lines('Compresseur PDF', maxWidth: 60);
  expect(two.length, 2);
  final widths = two
      .map((line) => _paint(line, _style))
      .map((painter) => painter.width)
      .toList();
  expect(widths.every((w) => w <= 60), isTrue);
  /* the wider balanced line never runs wider than the greedy one */
  final greedy = _paint('Compresseur', _style).width;
  expect(widths.reduce((a, b) => a > b ? a : b), lessThanOrEqualTo(greedy));
}

void _period() {
  /* a text too long for its budget drops its last words and the
     last line ends on a period */
  final cut = _lines('Réorganisateur de pages', maxWidth: 45, maxLines: 1);
  expect(cut.length, 1);
  expect(cut.last.endsWith('.'), isTrue);
  expect(cut.last.contains('…'), isFalse);
}

void _loneWord() {
  /* a single word wider than the box cuts on its characters, the
     stub ends on a period */
  final cut = _lines('Réorganisateur', maxWidth: 45, maxLines: 1);
  expect(cut, hasLength(1));
  expect(cut.single.endsWith('.'), isTrue);
  expect(_paint(cut.single, _style).width, lessThanOrEqualTo(45));
}

TextPainter _paint(String text, TextStyle style) {
  final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr);
  painter.layout();
  return painter;
}

Widget _button(String label) => SideButtonTemplate(
    selected: false,
    icon: const Icon(Icons.home_outlined),
    label: label,
    tooltip: label,
    onTap: () {});

Future<void> _loneKeepsLeft(WidgetTester tester) async {
  /* three languages: the first row walks two by two, the lone
     Roumaine keeps the left column, the column of the Polonaise */
  await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: SideGroupTemplate(
              title: 'Conjugaison',
              layout: SideLayout.two,
              children: [
                _button('Polonaise'),
                _button('Italienne'),
                _button('Roumaine')
              ]))));
  final polish = tester.getCenter(find.text('Polonaise'));
  final romanian = tester.getCenter(find.text('Roumaine'));
  expect(romanian.dx, polish.dx);
}

Future<void> _huggedButton(WidgetTester tester) async {
  /* the centred layout hugs its button: the tap zone of the ink
     never spans the width of the panel */
  await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: SizedBox(
              width: 320,
              child: SideGroupTemplate(
                  title: 'Accueil',
                  layout: SideLayout.one,
                  children: [_button('Météo')])))));
  final ink = tester.getSize(find.byType(InkWell));
  expect(ink.width, lessThan(320));
}
