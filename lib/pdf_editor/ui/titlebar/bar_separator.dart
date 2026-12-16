/* Lot 425: the vertical separator of the title bar, the tb-sep of
   the mockup: one pixel of the border colour, 20 px high, centred
   on the bar. It splits the groups of the bar the way every large
   editor does ( the file commands, then the history, then the name
   of the document ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'qat_style.dart';

/// The vertical line between two groups of the title bar.
class TitleBarSeparator extends StatelessWidget {
  const TitleBarSeparator({super.key, required this.palette});

  final Palette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: kQatSeparatorHeight,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      color: palette.border,
    );
  }
}
