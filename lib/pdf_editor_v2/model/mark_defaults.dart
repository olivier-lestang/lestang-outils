/* Lot 347: the frozen criteria of the Définir par défaut of the
   Format tab. The button reads the selected mark ( its colour,
   the size of its words, its dash ) and the NEXT marks are born
   with them: a text answers the colour and the size, a shape
   answers the colour and the dash. The encode walks the
   preferences the same road as the recents, a blank or a rotten
   string answers the plain defaults.
   SPDX-License-Identifier: MIT. */

import 'package:lestang_outils/pdf_editor_v2/model/pdf_marks.dart';

/// The preference key of the frozen mark criteria.
const String kMarkDefaultsPrefKey = 'pdf-mark-defaults';

/// The frozen criteria the next marks wear at their birth.
class MarkDefaults {
  const MarkDefaults({
    this.color = 0xffdc2626,
    this.fontSize = 14,
    this.dashed = false,
  });

  /// The 0xRRGGBB colour of the next marks.
  final int color;

  /// The point size of the words of the next text boxes.
  final double fontSize;

  /// True when the next shapes draw a dashed stroke.
  final bool dashed;

  /// The criteria of [m] ( the freeze of the selected mark ).
  factory MarkDefaults.ofMark(PdfMarkModel m) => MarkDefaults(
        color: m.color,
        fontSize: m.fontSize,
        dashed: m.dashed,
      );
}

/// The criteria walk the preferences as " colour | size | dash ".
String markDefaultsEncode(MarkDefaults d) =>
    '${d.color}|${d.fontSize}|${d.dashed}';

/// The read of the preferences: a blank string, a rotten shape or
/// a number that does not parse answers the plain defaults, the
/// freeze of a past session never breaks the birth of a mark.
MarkDefaults markDefaultsDecode(String raw) {
  final parts = raw.split('|');
  if (parts.length != 3) return const MarkDefaults();
  final color = int.tryParse(parts[0]);
  final size = double.tryParse(parts[1]);
  if (color == null || size == null) return const MarkDefaults();
  return MarkDefaults(
      color: color, fontSize: size, dashed: parts[2] == 'true');
}
