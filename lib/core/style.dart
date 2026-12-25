/* The graphic charter of the application ( lot 144 ): one
   typographic scale for every screen, the UI text reads its size
   here instead of scattering magic numbers. The painted canvases
   ( maps, icons, PDF, hanzi glyphs ) keep their own sizes, they are
   drawings, not interface text.
   The scale, ten steps of the site: micro 10, caption 11, label 12,
   body 13, body strong 15, subheading 16, heading 19, title 20,
   screen title 22, display 28.
    */
import 'package:flutter/material.dart';

import 'package:lestang_outils/core/pixel_snap.dart'
    show snapPx, dprOf;

/// The typographic scale of the whole application ( lot 145 ): one size per role, from the status bar to the display logo, so every screen reads the same.
const double kFsMicro = 10.0; // status bar, micro labels
const double kFsCaption = 11.0; // panel group headers, tooltips
const double kFsLabel = 12.0; // buttons, chips, tile labels
const double kFsBody = 13.0; // running text
const double kFsBodyStrong = 15.0; // settings rows, lists
const double kFsSubhead = 16.0; // subtitles, search field
const double kFsHeading = 19.0; // section headings
const double kFsTitle = 20.0; // card titles
const double kFsScreenTitle = 22.0; // screen title
const double kFsDisplay = 28.0; // big display ( logo text, glyphs )

/// Lot 436: the line height that sits the CAPS ( and the digits ) of a
/// single line on the exact middle of its box. A line box is ( ascent
/// + descent ) tall, but a digit only inks from the baseline up to the
/// cap height: the descender space below the baseline stays empty, so a
/// line centred on its em box reads about one pixel LOW ( 0.6 px at
/// 10 px with Segoe UI, the Latin font of the app ). With this factor
/// the ascent a digit uses ( 0.811 of the line ) minus half a cap
/// ( 0.35 em ) lands on the middle of the box, so every field, pill
/// and badge of the app centres its INK, not only a box. Read it with
/// the default TextHeightBehavior: the flags that drop the first
/// ascent would undo the arithmetic.
/// Lot 607: the constant stays here, the SNAP walks the shared module
/// - the callers read snappedInkHeight( fontSize, dprOf( context ) )
/// of core/pixel_snap.dart so the line box lands on the physical grid
/// ( a bare 1.125 line of an 11 px field paints between two rows );
/// this file and the module are the only two places the factor lives.
const double kInkCenteredHeight = 1.125;

/// The fallback families of the text that carries the content of
/// the user ( lot 219 ): the metadata of a PDF walks in every
/// script of the world ( a manual of Shanghai answers its title
/// in hanzi, the default family of the platform owns no glyph for
/// them and the panel showed one tofu box per character ). The
/// engine walks the list and picks the first family that owns the
/// glyph, an absent family answers nothing and the walk goes on:
/// the hanzi of Windows ( Microsoft YaHei ), of macOS ( PingFang
/// SC ), of Linux ( Noto Sans CJK ), the korean, the japanese,
/// the thai, the devanagari, the bengali and the arabic follow the same
/// road.
const List<String> kUserTextFallbackFamilies = [
  'Microsoft YaHei', // windows, hanzi
  'PingFang SC', // macos, hanzi
  'Hiragino Sans', // macos, kana
  'Apple SD Gothic Neo', // macos, hangul
  'Noto Sans CJK SC', // linux, hanzi
  'Noto Sans CJK', // linux, hanzi, kana, hangul
  'Malgun Gothic', // windows, hangul
  'Yu Gothic', // windows, kana
  'Leelawadee UI', // windows, thai
  'Thonburi', // macos, thai
  'Noto Sans Thai', // linux, thai
  'Nirmala UI', // windows, devanagari, bengali
  'Devanagari Sangam MN', // macos, devanagari
  'Bangla Sangam MN', // macos, bengali
  'Noto Sans Devanagari', // linux, devanagari
  'Noto Sans Bengali', // linux, bengali
  'Geeza Pro', // macos, arabic
  'Noto Sans Arabic', // linux, arabic
];

/* one style in one call: ts(kFsBody, weight: FontWeight.w600) */
/// One text style in one call: `ts(kFsBody, weight: FontWeight.w600)`.
TextStyle ts(double size,
        {FontWeight? weight, Color? color, double? letterSpacing}) =>
    TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing);

/// The largest text scale the chrome accepts ( lot 294 ): the system
/// zoom enlarges the text, a runaway zoom never breaks the layout.
const double kMaxTextScale = 1.4;

/* Flutter paints text as vectors at the physical resolution of the
   screen ( devicePixelRatio ), so a logical pixel is always crisp,
   whatever the DPI; this helper only makes the SIZE follow the
   accessibility zoom of the system, clamped to [ kMaxTextScale ].
   Lot 607: the zoomed size is rounded to the nearest physical pixel
   ( snapPx of core/pixel_snap.dart ), the days of a 12.1 px label
   painted between two rows are over; the lines that centre their
   ink read snappedInkHeight instead of the bare factor. */
/// One text style in one call, scaled by the system text scale:
/// `tsScaled(context, kFsBody, weight: FontWeight.w600)`.
TextStyle tsScaled(BuildContext context, double size,
        {FontWeight? weight, Color? color, double? letterSpacing}) {
  final scale =
      MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, kMaxTextScale);
  return ts(snapPx(size * scale, dprOf(context)),
      weight: weight, color: color, letterSpacing: letterSpacing);
}
