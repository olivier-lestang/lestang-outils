/* Fitting of the long labels of the application: a label that
   overflows its box by a few percents shrinks a little instead of
   losing its letters, the marker only comes for the clearly longer
   names. The measure answers the smallest honest fit: the full text
   when it fits, the full text shrunk a little when it almost fits,
   the fewest letters gone with the marker when it does not.
   Everything measures with TextPainter under the exact style of the
   rendering, the same font, the same size. First passenger: the
   labels of the shortcut tiles, the other labels of the app call the
   helper the same way.
   Lot 426: the marker of the module walks as THREE POINTS, not the
   single glyph of the ellipsis. Olivier read the old marker as a
   lone dot in a tab of 11 px and in the name of the title bar, the
   glyph of U+2026 folds its three points into one at those sizes
   and the eye of the reader stops at the first. The three points
   sit at the baseline, cost three glyphs of room and read at every
   size. The drawing also walks TextOverflow.ellipsis: the measure
   and the layout of a fallback font never agree to the pixel, and
   the clip of the old road answered NOTHING ( the name vanished
   without a dot ) where the ellipsis answers the marker of the
   layout. A box narrower than the marker alone shows the marker,
   never the void.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

/// The marker of the shortened labels ( lot 426: three points, the
/// glyph of the ellipsis reads as a lone dot at the small sizes ).
const String kFitMarker = '...';

/* one measured answer: the text to draw and the scale of its
   text scaler, 1.0 for a text that keeps its size */
/// The measured fit of a label: the text to draw and its text scale.
class TextFit {
  final String text;
  final double scale;
  const TextFit(this.text, this.scale);

  /// Lot 426: true when the answer carries the marker ( the label
  /// lost letters ), false when the whole text answers.
  bool get shortened => text.endsWith(kFitMarker);
}

/* the natural width of one string under one style; a broken
   substring ( a lone half of a surrogate pair ) measures as
   infinite, the dichotomy walks away from it */
double _measure(String s, TextStyle style, TextScaler scaler) {
  try {
    final tp = TextPainter(
        text: TextSpan(text: s, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler)
      ..layout();
    return tp.width;
  } catch (_) {
    return double.infinity;
  }
}

/// Fits [text] under [style] inside [maxWidth].
///
/// The full text answers with scale 1.0 when it fits, shrunk ( but
/// never under [minScale] ) when it overflows a little, and the
/// longest prefix with [marker] at scale 1.0 when it overflows a
/// lot. The shrunk scale keeps a hair of room for the rounding of
/// the layout. The measure runs under [scaler], the ambient scaler
/// of the rendering when one travels. A box too narrow for the
/// marker alone answers the marker: the reader always sees that
/// the label goes on.
TextFit fitText(String text, TextStyle style, double maxWidth,
    {TextScaler scaler = TextScaler.noScaling,
    double minScale = 0.86,
    String marker = kFitMarker}) {
  if (text.isEmpty) return const TextFit('', 1);
  if (maxWidth <= 0) return TextFit(marker, 1);
  final w = _measure(text, style, scaler);
  if (w <= maxWidth) return TextFit(text, 1);
  final scale = (maxWidth / w) * 0.998;
  if (scale >= minScale) return TextFit(text, scale);
  /* the marker at the full size, the fewest letters gone: the
     prefixes grow with their length, the cut walks by dichotomy
     over the boundaries that never sit inside a surrogate pair
     ( a lone half throws at the paragraph builder ) */
  final m = _measure(marker, style, scaler);
  final cuts = <int>[0];
  for (var i = 0; i < text.length;) {
    final c = text.codeUnitAt(i);
    i += (c >= 0xd800 && c <= 0xdbff && i + 1 < text.length) ? 2 : 1;
    cuts.add(i);
  }
  var lo = 0, hi = cuts.length - 1;
  while (lo < hi) {
    final mid = (lo + hi + 1) ~/ 2;
    if (_measure(text.substring(0, cuts[mid]), style, scaler) + m <= maxWidth) {
      lo = mid;
    } else {
      hi = mid - 1;
    }
  }
  final cut = cuts[lo];
  return TextFit(cut <= 0 ? marker : '${text.substring(0, cut)}$marker', 1);
}

/* the label that fits: the helper measures under the style of the
   rendering, the answer draws once, on one line */
/// A one-line label that shrinks a little instead of growing a
/// marker, [maxWidth] wide at most.
class FitText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final double maxWidth;
  final TextAlign? textAlign;
  const FitText(
      {super.key,
      required this.text,
      required this.style,
      required this.maxWidth,
      this.textAlign});

  @override
  Widget build(BuildContext context) {
    /* the ambient scaler walks into the measure, the answer composes
       on top of it ( the system of the user keeps its word ) */
    final ambient = MediaQuery.textScalerOf(context);
    final fit = fitText(text, style, maxWidth, scaler: ambient);
    /* lot 426: no soft wrap, the ellipsis of the layout as the last
       guard: the text of the measure and the text the engine paints
       never part on a name that ends without a marker, the name
       shortens in front of the reader whatever the font answers */
    return Text(
      fit.text,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      textAlign: textAlign,
      textScaler: fit.scale >= 1 ? null : _Scaled(ambient, fit.scale),
      style: style,
    );
  }
}

/* the ambient scaler under the factor of the fit */
class _Scaled extends TextScaler {
  final TextScaler base;
  final double factor;
  const _Scaled(this.base, this.factor);

  @override
  double scale(double fontSize) => base.scale(fontSize) * factor;

  @override
  double get textScaleFactor => base.textScaleFactor * factor;
}
