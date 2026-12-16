/* Lot 436: one badge of the editor, the pill that carries a short
   state of the document ( protected, read only, freed, signed,
   certified ) and, since the lot 436, the modified flag of the title
   bar reads the same geometry. Olivier asked for ONE rule for every
   badge of the family:
     - the pill has a FIXED height and reads its content with one
       Row whose cross axis is centred, so the icon and the words
       answer the same vertical centre whatever the font of the day
       ( the old road let the padding and the leading of the text
       decide, the words rode a hair above the middle );
     - the words read BOLD ( w700 ) and carry height: 1 with the
       textHeightBehavior of the glyph box, so the ink of the line,
       not the em box of the font, sits on the centre;
     - the pill wears a 1 px frame in the tone of its family, the
       kRedPrimary for the red family of the document state.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// The height of a badge of the status bar.
const double kStatusBadgeH = 18.0;

/// The gap between two badges, and between the size of the file and
/// the first badge.
const double kStatusBadgeGap = 10.0;

/// The amber tone of the family of a partial coverage ( a signature
/// that covers only a part of the document ): the fill of the pill
/// and the frame that closes it.
const Color kAmberFill = Color(0xFFFFF3CD);
const Color kAmberInk = Color(0xFFB8860B);

/// One pill of the status bar: an icon, its words, a tone. [onTap]
/// turns the pill into a button, [tooltip] carries the sentence of
/// the pointer.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.icon,
    required this.label,
    required this.palette,
    required this.tone,
    this.fill,
    this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final String label;
  final Palette palette;

  /// The tone of the frame, and the default tone of the fill.
  final Color tone;

  /// The fill of the pill when it differs from a wash of [tone].
  final Color? fill;

  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final body = Container(
      height: kStatusBadgeH,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        color: fill ?? tone.withValues(alpha: 0.10),
        border: Border.all(color: tone),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: kStatusIcon, color: palette.text2),
          const SizedBox(width: 4),
          /* the words read bold and their line carries the height that
             puts the CAPS on the middle of the pill: the centre of the
             pill is the centre of the letters, never the centre of the
             empty descender space of the em box */
          Text(
            label,
            style: statusText(palette).copyWith(
              fontWeight: FontWeight.w700,
              height: kInkCenteredHeight,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) {
      return tooltip == null ? body : Tooltip(message: tooltip!, child: body);
    }
    final button = InkWell(
      onTap: onTap,
      hoverColor: palette.hover,
      highlightColor: palette.accent,
      splashColor: Colors.transparent,
      borderRadius: BorderRadius.circular(4),
      child: body,
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}
