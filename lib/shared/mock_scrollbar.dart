/* Lot 425: the scrollbar of the gabarit, the one template every
   floating list of the editor reads ( the dropdown of the history
   today, the popups of the ribbon tomorrow ). The mockup draws it
   on the CSS side, in .panel-body: a thumb of 5 visible pixels,
   rgba(0,0,0,.25) in light and #3A4350 in dark, a TRANSPARENT
   track, and a 4 px band of the panel colour between the thumb and
   the edge of the box ( background-clip: padding-box ), so the
   thumb never touches, never covers and never CUTS the frame of
   the box it rides. Olivier saw the native bar of Flutter run over
   the two borders of the popup, this template is the answer: the
   thumb floats in its own margin, the frame stays whole.
   The bar is a RawScrollbar, never the themed Scrollbar: the
   platform theme of the window would put its own thickness and its
   own track back on every desktop.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';

/// Lot 425: the visible width of the thumb of the gabarit.
const double kMockScrollThickness = 8;

/// Lot 425: the band of the surface kept between the thumb and the
/// frame of the box ( the 4 px border of the mockup ): the thumb
/// floats, the frame stays whole.
const double kMockScrollMargin = 3;

/// Lot 425: the thumb of the gabarit, the rgba(0,0,0,.25) of the
/// mockup in light, its #3A4350 in dark.
Color mockScrollThumb(bool dark) =>
    dark ? const Color(0xFF3A4350) : const Color(0x40000000);

/// The scrollbar template of the gabarit: a thin floating thumb, no
/// track, the frame of the box never cut.
class MockScrollbar extends StatelessWidget {
  const MockScrollbar({
    super.key,
    required this.controller,
    required this.dark,
    required this.child,
    this.thickness = kMockScrollThickness,
    this.margin = kMockScrollMargin,
  });

  /// The controller of the scrollable the bar rides.
  final ScrollController controller;

  final bool dark;
  final Widget child;
  final double thickness;

  /// The band kept between the thumb and the frame of the box.
  final double margin;

  @override
  Widget build(BuildContext context) {
    return RawScrollbar(
      controller: controller,
      /* the thumb answers the pointer, it never hides itself: a
         dropdown shows its bar while it is open */
      thumbVisibility: true,
      trackVisibility: false,
      thickness: thickness,
      radius: Radius.circular(thickness / 2),
      crossAxisMargin: margin,
      mainAxisMargin: margin,
      thumbColor: mockScrollThumb(dark),
      child: child,
    );
  }
}
