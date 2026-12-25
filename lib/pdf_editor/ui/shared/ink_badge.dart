/* Lot 437: the ONE badge module of the editor. Every pill that
   carries a short state of something ( the modified flag of a tab,
   the modified chip of the title bar, the protected / read only /
   signed / certified pills of the status bar, the status pill of a
   comment, the badges of the dictionaries ) reads the same
   geometry:
     - a FIXED height, the words centred in it on both axes by one
       Row whose cross axis is centred;
     - the words in semibold 600 and a line of kInkCenteredHeight,
       so the ink of the letters sits on the centre of the pill, not
       the empty descender space of the em box of the font;
     - a 1 px frame in the tone of the family.
   [short] shows another word than [label] when the caller asks for
   the compact form of a tab ( the M of Modifie ), [label] stays the
   full sentence of the tooltip.
    */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/pixel_snap.dart';
import 'package:lestang_outils/core/style.dart';

/// The weight of the words of every badge of the app.
const FontWeight kBadgeWeight = FontWeight.w600;

/// The word a compact badge shows: the first letter of [label] when
/// its script carries a case ( the Latin, Greek and Cyrillic scripts
/// do: Modifie gives M, izmenyon gives I, Tropopoi gives T ), a
/// bullet otherwise. The scripts without a case ( CJK, Arabic,
/// Hebrew, Thai, Devanagari ) never show their first character: one
/// CJK character out of a word reads as another word, so the badge
/// falls back to the neutral bullet, and the tooltip keeps the whole
/// sentence.
String badgeShortLabel(String label) {
  if (label.isEmpty) return '•';
  final first = String.fromCharCode(label.runes.first);
  final up = first.toUpperCase();
  /* a script without a case never changes under upper or lower ( the
     CJK, Arabic, Hebrew, Thai, Devanagari ): one character of them
     reads as another word, so the badge falls back to the bullet */
  if (up == first && first.toLowerCase() == first) return '•';
  return String.fromCharCode(up.runes.first);
}

/// One badge of the editor: a pill of a fixed height, a 1 px frame in
/// [tone], the words in semibold centred on both axes.
class InkBadge extends StatelessWidget {
  const InkBadge({
    super.key,
    required this.label,
    required this.tone,
    this.short,
    this.icon,
    this.iconSize = 12,
    this.fill,
    this.ink,
    this.height = 18,
    this.fontSize = kFsMicro,
    this.padH = 6,
    this.radius = 4,
    this.weight = kBadgeWeight,
    this.tooltip,
    this.onTap,
  });

  /// The full sentence of the badge, the tooltip reads it.
  final String label;

  /// The tone of the frame, and the default ink of the words.
  final Color tone;

  /// The word shown when it differs from [label] ( the M of a tab ).
  final String? short;

  final IconData? icon;
  final double iconSize;

  /// The fill of the pill when it differs from a wash of [tone].
  final Color? fill;
  final Color? ink;

  final double height;
  final double fontSize;
  final double padH;
  final double radius;
  final FontWeight weight;

  final String? tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final body = Container(
      /* Lot 607: the pill box snaps to the physical grid so its 1 px
         frame paints the same thickness on all four sides. */
      height: snapPx(height, dprOf(context)),
      padding: EdgeInsets.symmetric(horizontal: padH),
      decoration: BoxDecoration(
        color: fill ?? tone.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: tone),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: iconSize, color: ink ?? tone),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              short ?? label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              /* Lot 607: the ink-centred line lands on the physical
                 grid ( snappedInkHeight of core/pixel_snap.dart ),
                 the badge words stop straddling two rows. */
              style: ts(fontSize, weight: weight, color: ink ?? tone)
                  .copyWith(
                      height:
                          snappedInkHeight(fontSize, dprOf(context))),
            ),
          ),
        ],
      ),
    );
    final pill = onTap == null
        ? body
        : InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(radius),
            child: body,
          );
    final tip = tooltip ?? label;
    return tip.isEmpty ? pill : Tooltip(message: tip, child: pill);
  }
}
