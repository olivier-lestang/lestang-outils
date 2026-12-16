/* Lot 439: the measured ink-centring of the small fields of the app.
   The arithmetic of kInkCenteredHeight never matched the real machine
   of Olivier: whatever the engine, the Latin font and the leading of
   the platform do with a forced strut, the words of every field read
   LOW on his machine, and the geometry tests of the repo walk the
   test font, never the font of the user. The helper stops guessing:
   it lays the words out under the very style and strut of the field,
   measures the INK the engine really answers ( the tight boxes of
   the glyphs, never the line box the seats centre ), and answers the
   whole-pixel shift that puts the ink on the middle of the seat. A
   seat that already centres answers zero ( the sub-pixel offsets
   never move, the glyphs never blur ), a seat that reads low answers
   the lift. The first measure of each configuration prints its
   numbers in the debug console ( DIAG ): the machine of the user
   tells the truth the tests cannot reach.
   SPDX-License-Identifier: MIT. */

import 'dart:ui' show BoxHeightStyle;

import 'package:flutter/material.dart';

/// The probe of an empty field: the words the user will read there (
/// the digits of the status bar, the letters of the search ), a glyph
/// without a descender, the caret rides the line it answers.
const String kInkProbe = '1';

/// The configurations already told to the debug console ( one DIAG
/// line per configuration and run ).
final Set<String> _told = {};

/// The whole-pixel vertical shift that puts the INK of [text] on the
/// middle of its line box, measured under [style] and [strut] the way
/// the engine really lays the words out. A positive answer shifts the
/// line DOWN ( the ink read high ), a negative answer lifts it ( the
/// ink read low, the case of the machine of Olivier ), zero answers
/// a seat that already centres.
double inkCenterShift(String text, TextStyle style, StrutStyle? strut) {
  final words = text.isEmpty ? kInkProbe : text;
  final painter = TextPainter(
    text: TextSpan(text: words, style: style),
    textDirection: TextDirection.ltr,
    strutStyle: strut,
  )..layout();
  final lines = painter.computeLineMetrics();
  final boxes = painter.getBoxesForRange(0, words.length,
      boxHeightStyle: BoxHeightStyle.tight);
  var raw = 0.0;
  if (lines.isNotEmpty && boxes.isNotEmpty) {
    var top = boxes.first.top;
    var bottom = boxes.first.bottom;
    for (final b in boxes) {
      if (b.top < top) top = b.top;
      if (b.bottom > bottom) bottom = b.bottom;
    }
    raw = lines.first.height / 2 - (top + bottom) / 2;
  }
  if (kDebugMode) {
    final key = '${style.fontSize}|${style.height}|${strut != null}';
    if (_told.add(key)) {
      debugPrint('DIAG ink fs=${style.fontSize} h=${style.height} '
          'strut=${strut != null} text="$words" '
          'line=${lines.isEmpty ? 0 : lines.first.height.toStringAsFixed(2)} '
          'a=${lines.isEmpty ? 0 : lines.first.ascent.toStringAsFixed(2)} '
          'd=${lines.isEmpty ? 0 : lines.first.descent.toStringAsFixed(2)} '
          'shift=${raw.toStringAsFixed(2)}');
    }
  }
  painter.dispose();
  /* sub-pixel: the seat already centres, the glyphs never blur */
  if (raw.abs() < 0.5) return 0;
  /* whole logical pixels: the shift stays crisp on the screen of the
     user ( his scale reads 100 % ) */
  return raw.roundToDouble();
}
