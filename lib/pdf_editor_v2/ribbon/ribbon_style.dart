/* Lot 283: the palette and the sizes of the ribbon, read from the
   HTML mockup of the editor: the accent red #D21339 of the editor
   role, the hover wash #FDEEF1, the strip and chrome surfaces,
   the 100 px ribbon, the 36 px tab strip. Light and dark values
   both, the mockup wore them. Sizes of the interface text come
   from lib/core/style.dart, only the painted geometry lives here.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';

/// The colors of the ribbon in one brightness.
class RibbonPalette {
  const RibbonPalette({
    required this.accent,
    required this.accentHover,
    required this.accentSoft,
    required this.accentBorder,
    required this.text,
    required this.text2,
    required this.muted,
    required this.border,
    required this.borderStrong,
    required this.chrome,
    required this.strip,
    required this.hover,
    required this.canvas,
  });

  final Color accent;
  final Color accentHover;
  final Color accentSoft; // selected wash
  final Color accentBorder; // hover border
  final Color text;
  final Color text2;
  final Color muted;
  final Color border;
  final Color borderStrong;
  final Color chrome; // ribbon and title bar surface
  final Color strip; // tab strip surface
  final Color hover;
  final Color canvas; // workspace behind the document
}

/// The palette of the mockup, light then dark.
RibbonPalette ribbonPalette(bool dark) => dark
    ? const RibbonPalette(
        accent: Color(0xFFFF6B8A),
        accentHover: Color(0xFFFF6B8A),
        accentSoft: Color(0xFF4A2833),
        accentBorder: Color(0xFF6D4050),
        text: Color(0xFFDFE4EA),
        text2: Color(0xFFCFD6DE),
        muted: Color(0xFF97A1AD),
        border: Color(0xFF3A4350),
        borderStrong: Color(0xFF2C3440),
        chrome: Color(0xFF232A34),
        strip: Color(0xFF1B2129),
        hover: Color(0xFF2D3743),
        canvas: Color(0xFF525659),
      )
    : const RibbonPalette(
        accent: Color(0xFFD21339),
        accentHover: Color(0xFFA9102E),
        accentSoft: Color(0xFFFDEEF2),
        accentBorder: Color(0xFFF2CCD5),
        text: Color(0xFF24292F),
        text2: Color(0xFF374151),
        muted: Color(0xFF6B7280),
        border: Color(0xFFE3E6EB),
        borderStrong: Color(0xFFD4D8DE),
        chrome: Color(0xFFFFFFFF),
        strip: Color(0xFFF5F6F8),
        hover: Color(0xFFE9EDF2),
        canvas: Color(0xFF525659),
      );

/// The height of the ribbon strip ( the mockup: 100 px ).
const double kRibbonHeight = 100.0;

/// The height of the tab strip above it ( the mockup: 36 px ).
const double kRibbonTabStripHeight = 36.0;

/// The height of the full-height hover block of a normal button.
const double kRibbonButtonHoverHeight = 74.0;

/// The width of a big button.
const double kRibbonBigButtonWidth = 72.0;

/// The square icon zone of a big button ( lot 294 ): fixed on both
/// axes, aligned at the top of the button, the icon centered in it,
/// so the first label line of every button sits on the same row.
const double kRibbonIconZone = 30.0;

/// The width of the chevron half of a split button.
const double kRibbonChevronWidth = 22.0;

/// The icon size of a big button ( 16 in compact modes ).
const double kRibbonIconSize = 20.0;
const double kRibbonIconSizeCompact = 18.0;
const double kRibbonIconSizeCompact2 = 13.0;
