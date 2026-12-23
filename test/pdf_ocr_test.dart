/* Lot 582: the pdf_ocr family walks one file. Every original
   file keeps its header, its tests and its assertions
   verbatim below; its top-level declarations walk the
   top level of this file ( the lesson of the lot 581: a
   const demoted to a local of a closure reddens the
   analyze ), a colliding name walks the prefix of the
   original lot of its file. The ceiling pin of the
   living comment walks here too (2 sources, 311-582).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_assets.dart';
import 'package:lestang_outils/pdf_editor/ui/dialogs/ocr_languages_dialog.dart';
import 'dart:convert';
import 'dart:io';
import 'package:lestang_outils/pdf_editor/ocr/ocr_ort.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart';

void main() {
  group('pdf ocr languages dialog', () {
    // original file: pdf_ocr_languages_dialog_test.dart
    /* Lot 386: the model choice of the recognition, the croquis of
       the 12/14. The pure tables answer every pack ( its label, its
       complete language list ), the open seats the language of the
       user, the glossaries of the seventeen languages read the new
       names, the run action sleeps half a second, the columns never
       mirror under rtl and the Enter key runs the recognition.
       Pure Dart and one widget, no engine.
       SPDX-License-Identifier: MIT. */

    test('every pinned pack answers its label and its languages', () {
      expect(ocrBaseLangKeys, hasLength(50));
      expect(ocrBaseLangKeys.toSet(), hasLength(50));
      for (final p in ocrPacks) {
        expect(ocrPackLabelKeyOf, contains(p.id));
        final langs = ocrPackLangKeysOf[p.id]!;
        expect(langs, isNotEmpty);
        expect(langs.toSet(), hasLength(langs.length));
        /* the single language families wear their name alone, the
           script families print their languages complete */
        if (const ['korean', 'greek', 'thai', 'tamil', 'telugu']
            .contains(p.id)) {
          expect(langs, hasLength(1));
        } else {
          expect(langs.length, greaterThan(1));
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

    test('the open seats the pack of the language of the user', () {
      /* the french user seats the socle, its fifty read him */
      expect(ocrAutoPick('fr', ocrPacks), -1);
      /* the greek user seats the greek pack, the socle reads none
         of him */
      expect(ocrAutoPick('el', ocrPacks),
          ocrPacks.indexWhere((p) => p.id == 'greek'));
      /* an unknown language seats nothing */
      expect(ocrAutoPick('xx', ocrPacks), isNull);
      /* every interface language seats a model */
      for (final lang in uiLanguages) {
        expect(ocrAutoPick(lang, ocrPacks), isNotNull,
            reason: '$lang seats no model');
      }
    });

    test('the glossaries read the languages of the packs', () {
      /* every language key of the dialog walks the seventeen
         glossaries, a missing name would print its raw key */
      for (final lang in uiLanguages) {
        final t = Translator(lang);
        for (final k in ocrBaseLangKeys) {
          expect(t.t('lang-$k'), isNot('lang-$k'),
              reason: '$lang misses lang-$k');
        }
        for (final langs in ocrPackLangKeysOf.values) {
          for (final k in langs) {
            expect(t.t('lang-$k'), isNot('lang-$k'),
                reason: '$lang misses lang-$k');
          }
        }
        expect(t.t('pdf-ocr-model-title'), isNot('pdf-ocr-model-title'));
        expect(t.t('pdf-ocr-model-base'), isNot('pdf-ocr-model-base'));
        expect(t.t('pdf-ocr-model-families'), isNot('pdf-ocr-model-families'));
        expect(t.t('pdf-ocr-run'), isNot('pdf-ocr-run'));
        expect(t.t('pdf-ocr-script-arabic'), isNot('pdf-ocr-script-arabic'));
        expect(t.t('pdf-pass-protected'), isNot('pdf-pass-protected'));
      }
    });

    testWidgets('the open seats the socle of the french user',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: OcrLanguagesDialog(translator: Translator('fr'))));
      expect(find.text("Choisissez votre modèle d'OCR"), findsOneWidget);
      /* the fifty names show, the name of the user sits on top */
      expect(find.text('Français'), findsOneWidget);
      expect(find.text('Afrikaans'), findsOneWidget);
      /* the family buttons print their languages complete, the
         arabic family wears its script, never its language. The
         test font paints every glyph a square, the cyrillic block
         fills the frame above: the arabic seat travels into view
         before it answers ( the scrollable of the families sits
         second of the two ) */
      final arabic =
          find.textContaining('Écriture arabe', findRichText: true);
      await tester.scrollUntilVisible(
        arabic,
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pump();
      expect(arabic, findsOneWidget);
      /* the run button sleeps while the ring sleeps */
      var run = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(run.onPressed, isNull);
      await tester.pump(const Duration(milliseconds: 500));
      run = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(run.onPressed, isNotNull);
    });

    testWidgets(
        'a second tap walks the pick out, the engine keeps its truth',
        (tester) async {
      final picks = <String?>[];
      await tester.pumpWidget(MaterialApp(
          home: OcrLanguagesDialog(
              translator: Translator('fr'), onPackChanged: picks.add)));
      await tester.pump(const Duration(milliseconds: 600));
      /* the tap of the arabic family seats its pick, the pool of
         the caller dies on it ( the lot 350 ): the test font walks
         tall, the seat travels into view before the tap */
      final arabic =
          find.textContaining('Écriture arabe', findRichText: true);
      await tester.scrollUntilVisible(
        arabic,
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pump();
      await tester.tap(arabic);
      await tester.pump();
      expect(picks, ['arabic']);
      /* the second tap walks the pick out: nothing rides to the
         engine and the run button sleeps */
      await tester.tap(arabic);
      await tester.pump();
      expect(picks, ['arabic']);
      expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull);
      /* the tap of a family seats its pick again */
      await tester.tap(arabic);
      await tester.pump();
      expect(picks, ['arabic', 'arabic']);
    });

    testWidgets('the columns never mirror under rtl', (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Directionality(
              textDirection: TextDirection.rtl,
              child: OcrLanguagesDialog(translator: Translator('fr')))));
      /* the croquis of the 12/14: the socle sits physically left
         of the families, the rtl reading never mirrors them */
      final base =
          tester.getTopLeft(find.text('Modèle automatique de 50 langues'));
      final fam =
          tester.getTopLeft(find.text("Modèle par famille d'écriture"));
      expect(base.dx < fam.dx, isTrue);
    });

    testWidgets('the Enter key runs the recognition', (tester) async {
      bool? run;
      await tester.pumpWidget(MaterialApp(
          home: Builder(
              builder: (context) => TextButton(
                  onPressed: () async {
                    run = await showDialog<bool>(
                      context: context,
                      builder: (dialog) => OcrLanguagesDialog(
                          translator: Translator('fr')),
                    );
                  },
                  child: const Text('open')))));
      await tester.tap(find.text('open'));
      await tester.pump();
      /* the run button sleeps: the Enter key answers nothing */
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(run, isNull);
      /* half a second later the ring and the red wake, the Enter
         key runs the recognition */
      await tester.pump(const Duration(milliseconds: 500));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(run, isTrue);
    });

    test('ocrPackNamed answers the pinned pack of its id', () {
      expect(ocrPackNamed('korean')?.id, 'korean');
      expect(ocrPackNamed('cyrillic')?.langs, contains('ru'));
      expect(ocrPackNamed('nope'), isNull);
    });
  });

  group('pdf ocr walk', () {
    // original file: pdf_ocr_walk_test.dart
    /* Lot 392: the tests of the verdict of one walk of the OCR. The
       screen answered one message for three stories: no page
       rendered ( the models never asked ), no word read, or words
       the confidence cut dropped. The report of the two documents
       that answered "Aucun texte n'a été reconnu" without a single
       recognition is the reason of the verdict. Pure code, the CI
       walks it. SPDX-License-Identifier: MIT. */
    test('a page carrying its text ends the walk on the text', () {
      final end = ocrWalkEnd(
          pages: 3,
          rendered: 3,
          wordsFound: 120,
          wordsKept: 118,
          pagesWithText: 2);
      expect(end, OcrWalkEnd.text);
      expect(ocrEndKey(end), isNull);
    });

    test('a walk that rendered no page says it did not complete', () {
      final end = ocrWalkEnd(
          pages: 2,
          rendered: 0,
          wordsFound: 0,
          wordsKept: 0,
          pagesWithText: 0);
      expect(end, OcrWalkEnd.neverAsked);
      expect(ocrEndKey(end), 'pdf-ocr-failed');
    });

    test('a walk without a page answers the refusal of the ask', () {
      expect(
          ocrWalkEnd(
              pages: 0,
              rendered: 0,
              wordsFound: 0,
              wordsKept: 0,
              pagesWithText: 0),
          OcrWalkEnd.neverAsked);
    });

    test('pages the models walked without a word answer no text', () {
      final end = ocrWalkEnd(
          pages: 1,
          rendered: 1,
          wordsFound: 0,
          wordsKept: 0,
          pagesWithText: 0);
      expect(end, OcrWalkEnd.nothing);
      expect(ocrEndKey(end), 'pdf-ocr-none');
    });

    test('words under the confidence floor leave the walk doubtful', () {
      final end = ocrWalkEnd(
          pages: 1,
          rendered: 1,
          wordsFound: 400,
          wordsKept: 0,
          pagesWithText: 0);
      expect(end, OcrWalkEnd.doubtful);
      expect(ocrEndKey(end), 'pdf-ocr-failed');
    });

    test('the two keys of the verdict live in the glossary', () {
      final g = jsonDecode(
              File('lib/pdf_editor/l10n/fr.arb').readAsStringSync())
          as Map<String, dynamic>;
      for (final k in ['pdf-ocr-failed', 'pdf-ocr-none']) {
        expect(g.containsKey(k), isTrue,
            reason: 'the glossary misses the key $k');
      }
    });

    test('a walk without a tile selection reads the current page', () {
      expect(ocrPagesToWalk(List<bool>.filled(4, false), 3), [3]);
    });

    test('a walk reads the tiles the user selected', () {
      expect(ocrPagesToWalk(const [true, false, true, false], 2), [1, 3]);
    });

    test('a walk of a document without a selection reads a page', () {
      expect(ocrPagesToWalk(const [], 1), [1]);
      expect(ocrPagesToWalk(const [], 0), [1]);
    });

    test('every candidate of the onnxruntime answers the library file', () {
      final sep = Platform.pathSeparator;
      final file = ortLibraryName().split(sep).last;
      final paths = ortLibraryCandidates();
      expect(paths, isNotEmpty);
      for (final p in paths) {
        expect(p.endsWith(file), isTrue, reason: p);
      }
      /* the folder of the exe walks first, the pin of the CI follows */
      final exeDir = Platform.resolvedExecutable.split(sep).toList()
        ..removeLast();
      expect(paths.first, startsWith(exeDir.join(sep)));
    });
  });
}
