/* Lot 367: the palette tokens of the two windows of the app. The
   neutral surfaces ( chrome, strip, hover, border, text, canvas )
   are shared by both roles and walk paletteBase below; each role
   paints its own accent family on them: the red of the PDF editor
   ( kEditorAccentSeed, lot 294 ) in palette_editor.dart, the blue of
   the tools ( kToolsAccentSeed, the middle of the gradient of
   its logo ) in palette_tools.dart. The dialog template tokens (
   the barrier wash, the corners, the box width and gaps ) live here
   too, the theme of main.dart and the helpers of views/dialogs read
   them. Sizes of the interface text come from lib/core/style.dart.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';

import 'package:lestang_outils/core/style.dart';

/// The accent red of the PDF editor window ( lot 294 ): the seed of
/// its window theme AND the accent of its light palette, one
/// constant for both.
const int kEditorAccentSeed = 0xFFD21339;

/// The accent blue of the tools window: the seed of its window
/// theme, the middle of the gradient of its logo.
const int kToolsAccentSeed = 0xFF3B82F6;

/// The one size of the icons of the status bar ( lot 295 ): the
/// whole row wears the same glyph size.
const double kStatusIcon = 14.0;

/// The one text style of the status bar ( lot 295 ): same font,
/// same size, same colour on the whole row, the clusters read it.
TextStyle statusText(Palette p) => ts(kFsMicro, color: p.text2);

/// The colors of one window in one brightness: the neutral
/// surfaces from paletteBase, the accent family of the role.
class Palette {
  const Palette({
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
    required this.ink,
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

  /// Lot 425: the ink of the RUNNING words of the ribbon ( the
  /// labels of the categories and of the buttons that answer ).
  /// The charte writes kBlack900 #000000 on the light chrome, the
  /// same black would vanish on the dark one, where the ink walks
  /// the near-white of the text family. A button that sleeps keeps
  /// the muted tone, never this ink.
  final Color ink;
}

/// The neutral surfaces of both windows in one brightness ( read
/// from the HTML mockup ), the accent family walks the role.
/// [canvas] overrides the wash behind the pages of a window ( lot
/// 426: the PDF editor walks the translucent black of the charte,
/// the tools window keeps the plain grey of its screens ).
Palette paletteBase(
  bool dark, {
  required Color accent,
  required Color accentHover,
  required Color accentSoft,
  required Color accentBorder,
  Color? canvas,
}) =>
    dark
        ? Palette(
            accent: accent,
            accentHover: accentHover,
            accentSoft: accentSoft,
            accentBorder: accentBorder,
            text: const Color(0xFFDFE4EA),
            text2: const Color(0xFFCFD6DE),
            muted: const Color(0xFF97A1AD),
            border: const Color(0xFF3A4350),
            borderStrong: const Color(0xFF2C3440),
            chrome: const Color(0xFF232A34),
            strip: const Color(0xFF1B2129),
            hover: const Color(0xFF2D3743),
            canvas: canvas ?? const Color(0xFF525659),
            ink: const Color(0xFFDFE4EA),
          )
        : Palette(
            accent: accent,
            accentHover: accentHover,
            accentSoft: accentSoft,
            accentBorder: accentBorder,
            text: const Color(0xFF24292F),
            text2: const Color(0xFF374151),
            muted: const Color(0xFF6B7280),
            border: const Color(0xFFE3E6EB),
            borderStrong: const Color(0xFFD4D8DE),
            chrome: const Color(0xFFFFFFFF),
            /* lot 295: the strip bands ( ribbon tab strip, document
               tabs, status bar ) walk a step down from the near-white
               #F5F6F8, the hover follows to stay readable on them */
            strip: const Color(0xFFECEEF2),
            hover: const Color(0xFFE2E6EC),
            canvas: canvas ?? const Color(0xFF525659),
            /* lot 425: the kBlack900 of the charte */
            ink: const Color(0xFF000000),
          );

/* Lot 365: the tokens of the dialog template, the HTML mockup of the
   dialog boxes walked to Dart. The barrier wash ( the rgba(15,18,22,
   .45) of the mockup ), the ten pixel corners, the width of the
   wide boxes, and the two gaps of the box: twelve pixels between the
   title and the message, sixteen between the message and the
   buttons. The theme of main.dart and the dialog helpers read them. */
const Color kDialogBarrier = Color(0x730F1616);
const double kDialogRadius = 10.0;
const double kDialogWidth = 400.0;
const double kDialogGapTitle = 12.0;
const double kDialogGapActions = 16.0;
