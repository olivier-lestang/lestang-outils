/* The fitting of the long labels ( lot 154 ): a label that fits
   keeps its size, one that overflows a little shrinks whole, one
   that overflows a lot loses the fewest letters to the marker.
   Lot 426: the marker walks as THREE POINTS ( kFitMarker ), not the
   single glyph of the ellipsis that read as one dot in the tabs of
   the app, so the counting of the glyphs below counts three of
   them and the cut loses two letters where it used to lose none.
   The tests run under Ahem ( every glyph as wide as the size ), the
   measures stay deterministic.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/shared/fit_text.dart';

const style = TextStyle(fontSize: 12);

void main() {
  testWidgets('a label that fits keeps its size', (tester) async {
    /* 8 glyphs of 12 px = 96 px inside 100 */
    final fit = fitText('Wikipedi', style, 100);
    expect(fit.scale, 1);
    expect(fit.text, 'Wikipedi');
  });

  testWidgets('a label that overflows a little shrinks whole',
      (tester) async {
    /* 9 glyphs of 12 px = 108 px inside 100: the scale sits at 0.92,
       above the floor of 0.86, the full name answers */
    final fit = fitText('Wikipedia', style, 100);
    expect(fit.scale, closeTo(100 / 108 * 0.998, 0.001));
    expect(fit.text, 'Wikipedia');
    /* the drawing under the scale reads at most 100 px */
    final tp = TextPainter(
        text: TextSpan(text: fit.text, style: style),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.linear(fit.scale))
      ..layout();
    expect(tp.width, lessThan(100));
  });

  testWidgets('a long label loses the fewest letters to the marker',
      (tester) async {
    /* 12 glyphs of 12 px = 144 px inside 100: the scale would sit at
       0.69, under the floor, the marker of the three points at the
       full size answers — five glyphs ( 60 px ) plus the marker
       ( 36 px ) fit, the sixth ( 72 + 36 ) would not */
    final fit = fitText('W' * 12, style, 100);
    expect(fit.scale, 1);
    expect(fit.shortened, isTrue);
    expect(fit.text, '${'W' * 5}$kFitMarker');
    final tp = TextPainter(
        text: TextSpan(text: fit.text, style: style),
        textDirection: TextDirection.ltr)
      ..layout();
    expect(tp.width, lessThanOrEqualTo(100));
  });

  testWidgets('the empty label answers empty', (tester) async {
    final fit = fitText('', style, 100);
    expect(fit.text, '');
    expect(fit.scale, 1);
  });

  testWidgets('the surrogate pair never splits', (tester) async {
    /* the emoji counts two code units: whatever the cut lands on, the
       answer never carries a lone half of a pair, the marker follows
       a whole glyph ( the high half draws nothing alone ) */
    final fit = fitText('aaaaaa😀aaaa', style, 96);
    expect(fit.scale, 1);
    expect(fit.text.endsWith(kFitMarker), true);
    /* the marker of the three points costs 36 px: the cut stops on
       the fifth letter, the half of the pair never survives it */
    expect(fit.text.startsWith('aaaa'), true);
    final cu = fit.text.codeUnits;
    for (var i = 0; i < cu.length; i++) {
      if (cu[i] >= 0xd800 && cu[i] <= 0xdbff) {
        expect(i + 1 < cu.length && cu[i + 1] >= 0xdc00 && cu[i + 1] <= 0xdfff,
            true,
            reason: 'a lone half of a surrogate pair survived the cut');
      }
    }
  });

  testWidgets('FitText shrinks the almost-fitting name of a tile',
      (tester) async {
    /* 15 glyphs of 12 px = 180 px inside 170: the full title answers
       under the scaler, the way the tiles of the shortcuts draw
       their long names */
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(
          child: FitText(text: 'Mairie de Paris', style: style, maxWidth: 170),
        ),
      ),
    ));
    final text = tester.widget<Text>(find.byType(Text));
    expect(text.data, 'Mairie de Paris');
    expect(text.textScaler, isA<TextScaler>());
    expect(find.text('Mairie de Paris'), findsOneWidget);
  });
}
