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

/// Lot 425: the kRedPrimary of the charte ( #D21339 ), the fill of
/// the active tab of the ribbon.
const Color kRedPrimary = Color(kEditorAccentSeed);

/// Lot 425: the kBlack900 of the charte ( #000000 ), the ink of the
/// running words of the ribbon.
const Color kBlack900 = Color(0xFF000000);

/// Lot 425: the kGray0 of the charte ( #FFFFFF ), the words of the
/// active tab of the ribbon.
const Color kGray0 = Color(0xFFFFFFFF);

/// Lot 426: the kBlack33 of the charte ( 0x33000000 ), the wash
/// behind the pages of the stage. A translucent black, not a grey:
/// the canvas takes the tone of the surface under it, the sheet of
/// the page reads above whatever the theme paints there.
const Color kBlack33 = Color(0x33000000);

/// Lot 426: the kGray100 of the charte ( #ECEEF2 ), the ground of
/// the fields of the status bar.
const Color kGray100 = Color(0xFFECEEF2);

/// Lot 426: the kGray400 of the charte ( #9CA3AF ), the frame of
/// those fields.
const Color kGray400 = Color(0xFF9CA3AF);

/// The palette of the editor window, light then dark.
Palette editorPalette(bool dark) => dark
    ? paletteBase(
        true,
        accent: const Color(0xFFFF6B8A),
        accentHover: const Color(0xFFFF6B8A),
        accentSoft: const Color(0xFF4A2833),
        accentBorder: const Color(0xFF6D4050),
        /* lot 426: the wash behind the pages */
        canvas: kBlack33,
      )
    : paletteBase(
        false,
        accent: const Color(kEditorAccentSeed),
        accentHover: const Color(0xFFA9102E),
        accentSoft: const Color(0xFFFDEEF2),
        accentBorder: const Color(0xFFF2CCD5),
        /* lot 426: the wash behind the pages */
        canvas: kBlack33,
      );
