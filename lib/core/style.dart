/* The graphic charter of the application ( lot 144 ): one
   typographic scale for every screen, the UI text reads its size
   here instead of scattering magic numbers. The painted canvases
   ( maps, icons, PDF, hanzi glyphs ) keep their own sizes, they are
   drawings, not interface text.
   The scale, ten steps of the site: micro 10, caption 11, label 12,
   body 13, body strong 14, subheading 16, heading 18, title 20,
   screen title 22, display 26.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

/// The typographic scale of the whole application ( lot 145 ): one size per role, from the status bar to the display logo, so every screen reads the same.
const double kFsMicro = 10.0; // status bar, micro labels
const double kFsCaption = 11.0; // panel group headers, tooltips
const double kFsLabel = 12.0; // buttons, chips, tile labels
const double kFsBody = 13.0; // running text
const double kFsBodyStrong = 14.0; // settings rows, lists
const double kFsSubhead = 16.0; // subtitles, search field
const double kFsHeading = 18.0; // section headings
const double kFsTitle = 20.0; // card titles
const double kFsScreenTitle = 22.0; // screen title
const double kFsDisplay = 26.0; // big display ( logo text, glyphs )

/* one style in one call: ts(kFsBody, weight: FontWeight.w600) */
/// One text style in one call: `ts(kFsBody, weight: FontWeight.w600)`.
TextStyle ts(double size,
        {FontWeight? weight, Color? color, double? letterSpacing}) =>
    TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing);
