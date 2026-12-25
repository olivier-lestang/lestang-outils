/* Lot 425: the vertical separator of the title bar, the tb-sep of
   the mockup: one pixel of the border colour, 20 px high, centred
   on the bar. It splits the groups of the bar the way every large
   editor does ( the file commands, then the history, then the name
   of the document ).
    */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/pixel_snap.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'qat_style.dart';

/// The vertical line between two groups of the title bar.
class TitleBarSeparator extends StatelessWidget {
  const TitleBarSeparator({super.key, required this.palette});

  final Palette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      /* lot 607: the filet walks the nearest whole physical rows
         ( core/pixel_snap.dart ), one at 100 and 200 %, one or two
         at the fractional ratios, never a blurred half of a row */
      width: snapPx(1, dprOf(context)),
      height: kQatSeparatorHeight,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      color: palette.border,
    );
  }
}
