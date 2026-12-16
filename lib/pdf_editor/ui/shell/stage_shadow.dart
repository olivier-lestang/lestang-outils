/* Lot 436: the two drops that seat the stage between the chrome: one
   band under the strip of the document tabs, one band above the bar
   of the status. Olivier asked for the sheet to read as a plane that
   slides UNDER the chrome ( Word, Acrobat and the mockup all do it ):
   the band walks away from its edge, the hairline on the edge nails
   the separation, and the whole thing ignores the pointer so a page
   keeps its clicks and its scroll up to the last pixel.
   The band covers the STAGE only, never the rail: the caller lays it
   in the column of the page area ( see pdf_editor_shell.dart ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';

/// The height of a band: short enough to read as a shadow, long
/// enough to fade without a visible step ( 10 px on the mockup ).
const double kStageShadowHeight = 10.0;

/// The strength of the hairline on the edge of the band, and of the
/// wash that fades away from it. Lot 437: the first wash read too
/// faint on a white page ( 0.13 ), the bands now read at a glance.
const double _kEdgeAlphaLight = 0.38;
const double _kEdgeAlphaDark = 0.55;
const double _kWashAlphaLight = 0.26;
const double _kWashAlphaDark = 0.42;

/// One shadow band of the stage, [top] reads UNDER the document tabs
/// ( the wash falls downward ), false reads ABOVE the status bar
/// ( the wash rises upward ). [dark] follows the theme: a black wash
/// on the light chrome, a deeper one on the dark chrome where a
/// light black would vanish.
class StageShadow extends StatelessWidget {
  const StageShadow({super.key, required this.top, required this.dark});

  final bool top;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final edge = Colors.black
        .withValues(alpha: dark ? _kEdgeAlphaDark : _kEdgeAlphaLight);
    final wash = Colors.black
        .withValues(alpha: dark ? _kWashAlphaDark : _kWashAlphaLight);
    final fade = wash.withValues(alpha: 0);
    /* the hairline sits on the edge the shadow comes FROM, the wash
       runs from that same edge toward the page */
    final begin = top ? Alignment.topCenter : Alignment.bottomCenter;
    final end = top ? Alignment.bottomCenter : Alignment.topCenter;
    final line = SizedBox(
      height: 1,
      child: ColoredBox(color: edge),
    );
    final gradient = Expanded(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: begin,
            end: end,
            colors: [wash, fade],
          ),
        ),
      ),
    );
    return IgnorePointer(
      child: SizedBox(
        height: kStageShadowHeight,
        child: Column(
          children: top ? [line, gradient] : [gradient, line],
        ),
      ),
    );
  }
}
