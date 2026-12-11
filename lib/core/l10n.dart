/* Interface glossary: seventeen languages, the system one is followed.
   The seventeen glossaries live in lib/core/l10n_gen/, one generated
   file per language: they come from the ARB files ( lib/core/l10n/
   for the app, lib/pdf_editor_v2/l10n/ for the PDF editor, the
   source of truth of the translations ), tools/arb_to_l10n.py
   regenerates them; the scaffold of this file is hand-written.
   SPDX-License-Identifier: MIT. */
import 'dart:ui' as ui;

import 'l10n_gen/cs.dart';
import 'l10n_gen/da.dart';
import 'l10n_gen/de.dart';
import 'l10n_gen/el.dart';
import 'l10n_gen/en.dart';
import 'l10n_gen/es.dart';
import 'l10n_gen/fi.dart';
import 'l10n_gen/fr.dart';
import 'l10n_gen/it.dart';
import 'l10n_gen/ja.dart';
import 'l10n_gen/nb.dart';
import 'l10n_gen/nl.dart';
import 'l10n_gen/pl.dart';
import 'l10n_gen/pt.dart';
import 'l10n_gen/sv.dart';
import 'l10n_gen/zh_hans.dart';
import 'l10n_gen/zh_hant.dart';

/// The seventeen interface languages of the glossary.
const uiLanguages = [
  'fr', 'en', 'es', 'pt', 'it', 'de', 'nl', 'da', 'nb', 'sv',
  'fi', 'pl', 'cs', 'el', 'zh-Hans', 'zh-Hant', 'ja'
];

/// The language of the system: the written Chinese follows the script
/// of the system, traditional for Taiwan, Hong Kong and Macau,
/// simplified elsewhere; an unknown language falls back to English
/// ( lot 215: the systematic fallback of the whole app walks English
/// first, the native resources of Windows carry the same default ).
String systemLanguage() {
  final l = ui.PlatformDispatcher.instance.locale;
  if (l.languageCode == 'zh') {
    return l.scriptCode == 'Hant' ||
            l.countryCode == 'TW' ||
            l.countryCode == 'HK' ||
            l.countryCode == 'MO'
        ? 'zh-Hant'
        : 'zh-Hans';
  }
  return uiLanguages.contains(l.languageCode) ? l.languageCode : 'en';
}

/// The translation of one key in one language: the screens carry a
/// [Translator] ( injected by the root [AppScope], never a global ),
/// the pure function answers the places without a widget tree.
/// Any key missing from a glossary falls back to English, then to
/// the key itself ( lot 215 ).
String translateIn(String language, String key) =>
    _glossaries[language]?[key] ?? _glossaries['en']![key] ?? key;

/// The thousands separator of a display language, the convention of
/// the reader: a comma for English and Chinese, a point for German,
/// Spanish, Italian, Dutch, Danish and Greek, an unbreakable space
/// for the others.
String thousandsSeparator(String language) {
  switch (language) {
    case 'en':
    case 'zh-Hans':
    case 'zh-Hant':
      return ',';
    case 'de':
    case 'es':
    case 'it':
    case 'nl':
    case 'da':
    case 'el':
      return '.';
    default:
      return '\u00a0';
  }
}

/// A whole number grouped by thousands, the reading of the given
/// display language.
String groupedNumber(int n, String language) {
  final digits = n.abs().toString();
  final sep = thousandsSeparator(language);
  final b = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) b.write(sep);
    b.write(digits[i]);
  }
  return n < 0 ? '-$b' : b.toString();
}

/// The population of a city rounded to the nearest thousand, like the
/// web ( 57 795 reads 58 000, 12 783 reads 13 000 ): the crowds stay
/// legible, the small towns of the base keep their thousand.
String populationLabel(int n, String language) =>
    translateIn(language, 'inhabitants')
        .replaceFirst('{n}', groupedNumber((n / 1000).round() * 1000, language));

/* Any key missing from a glossary falls back to English ( lot 215 ). */
final Map<String, Map<String, String>> _glossaries = {
  'fr': l10nGenFr,
  'en': l10nGenEn,
  'es': l10nGenEs,
  'pt': l10nGenPt,
  'it': l10nGenIt,
  'de': l10nGenDe,
  'nl': l10nGenNl,
  'da': l10nGenDa,
  'nb': l10nGenNb,
  'sv': l10nGenSv,
  'fi': l10nGenFi,
  'pl': l10nGenPl,
  'cs': l10nGenCs,
  'el': l10nGenEl,
  'zh-Hans': l10nGenZhHans,
  'zh-Hant': l10nGenZhHant,
  'ja': l10nGenJa,
};

/// The translator of one display language, injected from the root
/// down to every screen: the screens call it like a function,
/// `translator('key')`, no global language exists anymore.
class Translator {
  /// The display language this translator answers in.
  final String language;
  /// Builds the translator of [language].
  Translator(this.language);
  /// The label of [key] in this language, English then the key itself
  /// as fallbacks ( lot 215 ).
  String t(String key) => translateIn(language, key);

  /* the translator is used like a function : translator ( 'key' ) */
  String call(String key) => t(key);
}
