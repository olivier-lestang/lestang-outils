/* The numbers of the whole application, one shared module: the font
   of the web site for every digit, hour and temperature, whatever
   the display language, and the writing convention of that language
   ( the separator of the thousands ). The web reads
   font-family: "Segoe UI", system-ui, -apple-system, sans-serif
   ( styles.css ): the Latin font of the app is Segoe UI, the same
   as the site; the Chinese screens read the companions of the web
   stack: Microsoft YaHei on Windows, PingFang on Apple, Noto Sans
   on Linux, the simplified and the traditional share the stack (
   YaHei covers both scripts, PingFang SC and Noto Sans SC answer
   the simplified, PingFang TC / Noto Sans TC the traditional ).
   The fallback walks the list and the first family carrying the
   glyph answers it: a Latin letter reads Segoe UI first, a hanzi
   skips it and wakes YaHei, PingFang or Noto. On Apple Segoe UI
   does not exist and Flutter falls back on the system font, SF Pro:
   the site asks the same thing with -apple-system and the app
   needs no special case. SF Pro would also embed with a licence to
   check, the system font of Apple answers for free and it is what
   the terminals show anyway.
   The digits themselves: the eight interface languages ( fr, en,
   es, pt, it, de, zh-Hans, zh-Hant ) all read the Arabic numerals
   0-9, the western shapes of the site. No language of the app
   writes its numbers in another script today; a ninth language
   that would ( the eastern Arabic ٠١٢ of Arabic, the ०१२ of
   Devanagari ) extends formatInt below: the digits map of that
   language replaces the western ones inside the same function and
   every screen follows, the module stays the only place that
   knows how a number is written.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

import 'package:lestang_outils/core/l10n.dart' show groupedNumber;

/// The font of the digits and of the Latin text, the site stack.
const String kLatinFont = 'Segoe UI';

/// The families the fallback walks, the CJK companions first: a
/// hanzi skips Segoe UI and answers YaHei, PingFang or Noto, the
/// traditional like the simplified.
const List<String> kFontFallback = <String>[
  'Microsoft YaHei', 'Microsoft YaHei UI',
  'PingFang SC', 'Hiragino Sans GB', 'Noto Sans SC', 'Noto Sans CJK SC',
  'PingFang TC', 'Noto Sans TC', 'Noto Sans CJK TC',
  'DejaVu Sans',
];

/// The text style of a number, an hour or a temperature: the font of
/// the site whatever the display language, the weight, the size and
/// the colour of the caller. The optional argument replaces the
/// family itself for the rare places that need another writing ( a
/// monospace table for example ), the fallback keeps the Chinese
/// companions so a mixed line stays readable.
TextStyle numeralStyle(
        {double? fontSize,
        FontWeight? fontWeight,
        Color? color,
        String? fontFamily}) =>
    TextStyle(
      fontFamily: fontFamily ?? kLatinFont,
      fontFamilyFallback: kFontFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
    );

/// A whole number in the writing convention of [language]: the
/// separator of the thousands when grouped stays true, the plain
/// digits when the number is a year ( formatInt(1878, 'fr') reads
/// 1878, formatInt(57895, 'fr', grouped: false) the same ), a
/// negative number keeps its minus ahead of the group.
String formatInt(int n, String language, {bool grouped = true}) =>
    grouped ? groupedNumber(n, language) : n.toString();

/// A temperature rounded to the degree, the degree sign welded to
/// the number, the unit behind when the screen shows it: the columns
/// of the caller align the strings on the right for the 000° layout
/// without printing the useless zeros ( 5° reads 5°, never 005° ).
String formatTemp(double c, {String unit = ''}) =>
    '${c.round().toString()}°$unit';

/// The clock of the site, HH:MM on two digits whatever the language:
/// every hour of the app reads the same writing, the wall clocks of
/// the world map like the sunrise of the weather.
String formatClock(int hour, int minute) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(hour)}:${two(minute)}';
}
