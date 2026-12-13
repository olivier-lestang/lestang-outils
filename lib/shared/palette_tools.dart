/* Lot 367: the palette of the tools window, the blue role. The
   neutral surfaces walk paletteBase, the accent family walks the
   tools seed ( kToolsAccentSeed ): the blue of the logo gradient
   ( 2563eb / 3b82f6 / 60a5fa ) in light, the lighter 60a5fa in dark
   so the accent keeps its contrast on the dark chrome. The theme
   of main.dart reads this palette for the tools window, the dialog
   template slots included.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';

import 'palette.dart';

export 'palette.dart';

/// The palette of the tools window, light then dark.
Palette toolsPalette(bool dark) => dark
    ? paletteBase(
        true,
        accent: const Color(0xFF60A5FA),
        accentHover: const Color(0xFF60A5FA),
        accentSoft: const Color(0xFF1E3A5F),
        accentBorder: const Color(0xFF3D5A80),
      )
    : paletteBase(
        false,
        accent: const Color(kToolsAccentSeed),
        accentHover: const Color(0xFF2563EB),
        accentSoft: const Color(0xFFEFF6FF),
        accentBorder: const Color(0xFFBFDBFE),
      );
