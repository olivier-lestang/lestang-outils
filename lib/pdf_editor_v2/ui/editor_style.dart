/* Lot 294: the palette of the whole editor window, read from the
   HTML mockup: the accent red #D21339 of the editor role, the
   hover wash #FDEEF1, the strip and chrome surfaces. Every chrome
   of the editor reads it ( ribbon, title bar, document tabs,
   status bar, rail, viewer, backstage ), not only the ribbon,
   hence this file at the root of the ui/ layer ( the lot 330
   walks it there ). Light and dark
   values both, the mockup wore them. Sizes of the interface text
   come from lib/core/style.dart, the ribbon geometry lives in
   editor_style.dart.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/style.dart';

/// The accent red of the PDF editor ( lot 294 ): the seed of the
/// editor window theme AND the accent of its light palette,
/// one constant for both.
const int kEditorAccentSeed = 0xFFD21339;

/// The one size of the icons of the status bar ( lot 295 ): the
/// whole row wears the same glyph size.
const double kStatusIcon = 14.0;

/// The one text style of the status bar ( lot 295 ): same font,
/// same size, same colour on the whole row, the clusters read it.
TextStyle statusText(EditorPalette p) => ts(kFsMicro, color: p.text2);

/// The colors of the editor window in one brightness.
class EditorPalette {
  const EditorPalette({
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
EditorPalette editorPalette(bool dark) => dark
    ? const EditorPalette(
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
    : const EditorPalette(
        accent: Color(kEditorAccentSeed),
        accentHover: Color(0xFFA9102E),
        accentSoft: Color(0xFFFDEEF2),
        accentBorder: Color(0xFFF2CCD5),
        text: Color(0xFF24292F),
        text2: Color(0xFF374151),
        muted: Color(0xFF6B7280),
        border: Color(0xFFE3E6EB),
        borderStrong: Color(0xFFD4D8DE),
        chrome: Color(0xFFFFFFFF),
        /* lot 295: the strip bands ( ribbon tab strip, document
           tabs, status bar ) walk a step down from the near-white
           #F5F6F8, the hover follows to stay readable on them */
        strip: Color(0xFFECEEF2),
        hover: Color(0xFFE2E6EC),
        canvas: Color(0xFF525659),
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
