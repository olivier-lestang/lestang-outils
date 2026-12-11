/* Lot 365: the tests of the language dropdown of the editor
   backstage. The groups follow the site map ( noyau.js ), every
   interface language sits in exactly one group, the native names
   cover the seventeen. The grouped items walk the buildLanguageItems
   function: the test reads them without opening the menu of the
   SDK, the overlay scrolls to the selected item and its viewport
   drops the items outside its cache ( the headers can leave the
   widget finder ), the SDK covers its own overlay.
   Lot 366: the rows sit at the size of the label without weight,
   the headers at the same size in bold on the strip band.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart' show kFsBodyStrong;
import 'package:lestang_outils/pdf_editor_v2/ui/dialogs/language_menu.dart';
import 'package:lestang_outils/pdf_editor_v2/ui/editor_style.dart';

void main() {
  test('the groups follow the site map', () {
    final groups = languageGroups();
    expect(groups.length, 2);
    expect(groups.first.labelKey, 'lang-group-europe');
    expect(groups.first.codes.length, 14);
    expect(groups.last.labelKey, 'lang-group-asia');
    expect(groups.last.codes, ['zh-Hans', 'zh-Hant', 'ja']);
  });

  test('every interface language sits in exactly one group', () {
    final codes = languageGroups().expand((g) => g.codes).toList()..sort();
    final expected = [...uiLanguages]..sort();
    expect(codes, expected);
  });

  test('the native names cover the seventeen', () {
    expect(languageNativeNames.keys.toSet(), uiLanguages.toSet());
    expect(languageNativeNames['fr'], 'Français');
    expect(languageNativeNames['zh-Hant'], '繁體中文');
    expect(languageNativeNames['ja'], '日本語');
  });

  test('the items of the dropdown read the site map', () {
    final t = Translator('fr');
    final p = editorPalette(false);
    final items = buildLanguageItems(t, p);
    expect(items.length, 19);
    // The group headers sit before their languages, disabled; the
    // band of every header walks the LanguageHeader widget, its
    // two roads read the test of their own below.
    expect(items[0].enabled, isFalse);
    final header = items[0].child as LanguageHeader;
    expect(header.text, 'Langues européennes');
    expect(items[15].enabled, isFalse);
    expect((items[15].child as LanguageHeader).text, 'Langues asiatiques');
    // The language rows carry their code, the seventeen once, in
    // the order of the site map.
    final codes = [
      for (final item in items)
        if (item.value != null) item.value!,
    ];
    expect(codes.length, 17);
    expect(codes.first, 'fr');
    expect(codes[13], 'el');
    expect(codes.sublist(14), ['zh-Hans', 'zh-Hant', 'ja']);
    // The rows wear the native names at the size of the label, no
    // weight ( the bold of the old road walked out ).
    expect((items[1].child as Text).data, 'Français');
    expect((items[1].child as Text).style!.fontSize, kFsBodyStrong);
    expect((items[1].child as Text).style!.fontWeight, isNot(FontWeight.w700));
    expect((items[18].child as Text).data, '日本語');
  });

  /* lot 366: the two roads of the header band. The bounded road (
     the opened menu ) spans the whole row edge to edge on the
     strip grey; the unbounded road ( the hidden stack of the
     closed button, the SDK measures every item to show the
     selected row alone ) reads the plain words, the band and its
     padding never show there, the button keeps the height of its
     rows. */
  testWidgets('the header band spans its row, the hidden road stays flat',
      (tester) async {
    final p = editorPalette(false);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 200,
            height: 48,
            child: LanguageHeader(
                palette: p, text: 'Langues européennes'),
          ),
        ),
      ),
    ));
    final band = find.byKey(const ValueKey('lang-header-band'));
    expect(band, findsOneWidget);
    expect(tester.getSize(band).width, 200);
    final container = tester.widget<Container>(band);
    expect(container.color, p.strip);
    expect(container.padding,
        const EdgeInsets.symmetric(horizontal: 12, vertical: 8));
    final label = tester.widget<Text>(find.text('Langues européennes'));
    expect(label.style!.fontSize, kFsBodyStrong);
    expect(label.style!.fontWeight, FontWeight.w700);
    expect(label.style!.color, p.text);

    /* the unbounded road: a Row hands its children an unbounded
       width, the same seat the hidden stack of the button owns */
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            LanguageHeader(palette: p, text: 'Langues européennes'),
          ]),
        ),
      ),
    ));
    expect(find.byKey(const ValueKey('lang-header-band')), findsNothing);
    expect(find.text('Langues européennes'), findsOneWidget);
  });

  testWidgets('the button carries the grouped items and the change',
      (tester) async {
    final t = Translator('fr');
    var picked = '';
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: LanguageDropdown(
          translator: t,
          current: 'fr',
          onChanged: (lang) => picked = lang,
        ),
      ),
    ));
    // The button shows the native name of the current language.
    expect(find.text('Français'), findsOneWidget);
    // The button carries the nineteen items of the site map, the
    // current value, and the callback of the caller. The menu
    // overlay itself walks the SDK, its own tests cover the road.
    final button = tester
        .widget<DropdownButton<String>>(find.byType(DropdownButton<String>));
    expect(button.value, 'fr');
    expect(button.items!.length, 19);
    button.onChanged!('nl');
    expect(picked, 'nl');
  });
}
