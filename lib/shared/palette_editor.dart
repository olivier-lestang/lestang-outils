/* Lot 367: the palette of the PDF editor window, the red role. The
   neutral surfaces walk paletteBase, the accent family walks the
   editor seed ( kEditorAccentSeed ): the flat red of the mockup in
   light, a lighter red in dark so the accent keeps its contrast on
   the dark chrome. Every chrome of the editor reads this palette
   ( ribbon, title bar, document tabs, status bar, rail, viewer,
   backstage ), hence the export of palette.dart: one import gives
   the Palette class and this factory.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';

import 'palette.dart';

export 'palette.dart';

/// Lot 423: the kGray500 of the charte ( #6B7280 ), the frame of
/// the file tabs and of the small buttons of the ribbon strip.
const Color kGray500 = Color(0xFF6B7280);

/// The palette of the editor window, light then dark.
Palette editorPalette(bool dark) => dark
    ? paletteBase(
        true,
        accent: const Color(0xFFFF6B8A),
        accentHover: const Color(0xFFFF6B8A),
        accentSoft: const Color(0xFF4A2833),
        accentBorder: const Color(0xFF6D4050),
      )
    : paletteBase(
        false,
        accent: const Color(kEditorAccentSeed),
        accentHover: const Color(0xFFA9102E),
        accentSoft: const Color(0xFFFDEEF2),
        accentBorder: const Color(0xFFF2CCD5),
      );
