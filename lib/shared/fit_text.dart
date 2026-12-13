/* Fitting of the long labels of the application: a label that
   overflows its box by a few percents shrinks a little instead of
   losing its letters, the ellipsis only comes for the clearly
   longer names. The marker of the platform costs more room than
   the glyphs it eats ( the dots of "Mairie de Par…" read wider
   than the "is" they replace ), so the measure answers the smallest
   honest fit: the full text when it fits, the full text shrunk a
   little when it almost fits, the fewest letters gone with the
   ellipsis when it does not. Everything measures with TextPainter
   under the exact style of the rendering, the same font, the same
   size. First passenger: the labels of the shortcut tiles, the
   other labels of the app call the helper the same way.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

/* one measured answer: the text to draw and the scale of its
   text scaler, 1.0 for a text that keeps its size */
/// The measured fit of a label: the text to draw and its text scale.
class TextFit {
  final String text;
  final double scale;
  const TextFit(this.text, this.scale);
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
/// of the rendering when one travels.
TextFit fitText(String text, TextStyle style, double maxWidth,
    {TextScaler scaler = TextScaler.noScaling,
    double minScale = 0.86,
    String marker = '…'}) {
  if (text.isEmpty) return const TextFit('', 1);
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
   rendering, the answer draws once, clipped on one line */
/// A one-line label that shrinks a little instead of growing an
/// ellipsis, [maxWidth] wide at most.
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
    if (fit.scale >= 1) {
      return Text(fit.text,
          maxLines: 1,
          overflow: TextOverflow.clip,
          textAlign: textAlign,
          style: style);
    }
    return Text(fit.text,
        maxLines: 1,
        overflow: TextOverflow.clip,
        textAlign: textAlign,
        textScaler: _Scaled(ambient, fit.scale),
        style: style);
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
