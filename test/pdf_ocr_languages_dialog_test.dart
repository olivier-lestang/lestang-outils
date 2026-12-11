/* Lot 349: the dialog of the languages of the recognition. The
   pure tables answer every pack ( its label, the language keys
   of its headline codes ), the list sorts in the display
   language, the widget walks the base pack then the pack of
   the tap and the row mirrors under RTL ( the croquis of the
   10/12 ). Pure Dart and one widget, no engine.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_assets.dart';
import 'package:lestang_outils/pdf_editor_v2/ui/dialogs/ocr_languages_dialog.dart';

void main() {
  test('every pinned pack answers its names and its label', () {
    expect(ocrBaseLangKeys, hasLength(50));
    expect(ocrBaseLangKeys.toSet(), hasLength(50));
    for (final p in ocrPacks) {
      expect(ocrPackLabelKeyOf, contains(p.id));
      for (final c in p.langs) {
        expect(ocrPackLangKeyOf, contains(c));
      }
    }
  });

  test('the list sorts in the display language', () {
    String t(String key) => key == 'lang-welsh'
        ? 'zz of welsh'
        : key == 'lang-afrikaans'
            ? 'aa of afrikaans'
            : key;
    expect(ocrDialogNames(['welsh', 'afrikaans'], t),
        ['aa of afrikaans', 'zz of welsh']);
  });

  testWidgets(
      'the dialog walks the base pack then the pack of the tap',
      (tester) async {
    await tester.pumpWidget(
        MaterialApp(home: OcrLanguagesDialog(translator: (k) => k)));
    /* the base pack owns the strip: its fifty names show, the
       korean pack waits among the buttons */
    expect(find.text('pdf-ocr-pack-base'), findsOneWidget);
    expect(find.text('lang-afrikaans'), findsOneWidget);
    expect(find.text('lang-korean'), findsOneWidget);
    /* the row reads LTR: the base pack sits left of the packs */
    final base = tester.getTopLeft(find.text('pdf-ocr-pack-base'));
    final korean = tester.getTopLeft(find.text('lang-korean'));
    expect(base.dx < korean.dx, isTrue);
    /* the tap of a pack answers its own languages */
    await tester.tap(find.text('lang-korean'));
    await tester.pump();
    expect(find.text('lang-korean'), findsWidgets);
    expect(find.text('lang-afrikaans'), findsNothing);
  });

  testWidgets('the row mirrors under rtl', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Directionality(
            textDirection: TextDirection.rtl,
            child: OcrLanguagesDialog(translator: (k) => k))));
    /* the mirror of the croquis: the base pack sits RIGHT of
       the installed packs in the rtl reading */
    final base = tester.getTopLeft(find.text('pdf-ocr-pack-base'));
    final korean = tester.getTopLeft(find.text('lang-korean'));
    expect(base.dx > korean.dx, isTrue);
  });

  test('ocrPackNamed answers the pinned pack of its id', () {
    expect(ocrPackNamed('korean')?.id, 'korean');
    expect(ocrPackNamed('cyrillic')?.langs, contains('ru'));
    expect(ocrPackNamed('nope'), isNull);
  });

  testWidgets('the dialog seats on the pack of the session',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: OcrLanguagesDialog(
            translator: (k) => k, initialPackId: 'korean')));
    /* the korean pack owns the strip: its names show, the fifty
       languages of the socle wait for their own button */
    expect(find.text('lang-korean'), findsWidgets);
    expect(find.text('lang-afrikaans'), findsNothing);
  });

  testWidgets('the pick rides onPackChanged', (tester) async {
    final picks = <String?>[];
    await tester.pumpWidget(MaterialApp(
        home: OcrLanguagesDialog(
            translator: (k) => k, onPackChanged: picks.add)));
    /* the tap of the socle answers a null pick */
    await tester.tap(find.text('pdf-ocr-pack-base'));
    await tester.pump();
    expect(picks, [null]);
    /* the tap of a pack answers its id, the pool of the caller
       dies on it ( the lot 350 ) */
    await tester.tap(find.text('lang-greek'));
    await tester.pump();
    expect(picks, [null, 'greek']);
  });
}
