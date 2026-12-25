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
   glyph answers it: a Latin letter reads the named family first,
   a hanzi skips it and wakes YaHei, PingFang or Noto. Lot 607
   walks the family per platform the way the site asks it with
   system-ui: Segoe UI on Windows where the family exists, the
   null family everywhere else so the ENGINE falls back on the
   system font ( SF Pro on Apple, the font of the distribution on
   Linux ). The old comment believed a missing Segoe UI fell
   back on SF Pro by itself: wrong, the CJK-first fallback list
   answered the LATIN glyphs of PingFang ( macOS ) and Noto
   Sans CJK ( Linux ) before the system default ever had its
   turn; a null family is the only request that reaches it.
   SF Pro would also embed with a licence to check, the system
   font of Apple answers for free and it is what the terminals
   show anyway.
   The digits themselves: the seventeen interface languages all read
   the Arabic numerals 0-9, the western shapes of the site. No
   language of the app writes its numbers in another script today;
   a new language
   that would ( the eastern Arabic ٠١٢ of Arabic, the ०१२ of
   Devanagari ) extends formatInt below: the digits map of that
   language replaces the western ones inside the same function and
   every screen follows, the module stays the only place that
   knows how a number is written.
    */
import 'dart:io' show Platform;

import 'package:flutter/material.dart';

import 'package:lestang_outils/core/l10n.dart' show groupedNumber;

/* Lot 607: the Latin family walks the platform. Segoe UI where the
   family exists ( Windows ), the null family everywhere else so the
   engine reaches its own system default ( SF Pro on macOS, the
   font of the distribution on Linux ); a fixed name on those
   platforms would let the CJK-first fallback list answer the LATIN
   glyphs of PingFang or Noto before the system font. The site asks
   the same thing with font-family: "Segoe UI", system-ui. */
String? get kLatinFont => Platform.isWindows ? 'Segoe UI' : null;

/// The families the fallback walks, the CJK companions first: a
/// hanzi skips the Latin family and answers YaHei, PingFang or Noto,
/// the traditional like the simplified.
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
