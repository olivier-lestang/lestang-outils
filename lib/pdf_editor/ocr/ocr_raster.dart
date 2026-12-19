/* Lot 479: the scale of the raster an OCR walk renders, read from the
   page and from the budgets of the reference instead of a frozen 300
   dpi. A PDF page has no dpi of its own ( only a size in points ), and
   the reference never reads the dpi of a file either: its pipeline
   renders a page at a chosen dpi and then CONSTRAINS the dimensions of
   the network input, `text_det_limit_type` ( min ) with
   `text_det_limit_side_len` ( 736 ) growing a small page and
   `text_det_max_side_limit` ( 4000 ) bounding a giant one ( lots 445
   and 478 of the core ). The three constants below apply that rule to
   the RASTER, where the dpi lives, so any file is accepted: a scan at
   150 dpi, a scan at 600 dpi, an A6 label, an A0 poster, every one of
   them lands inside the window the head of the detector was trained
   for, and none of them asks a buffer the machine refuses.
   The base is 300 dpi, the top of the 200-300 dpi the reference
   recommends for the PDFs ( lot 399 ): a page of A4 keeps exactly the
   raster the measure of the lots 476 to 478 reads, so the numbers of
   the probe stay comparable.
   Pure math, no import of the framework: the test suite walks every
   branch without a page. SPDX-License-Identifier: MIT. */

import 'dart:math' as math;

/// The dpi the raster starts from, the top of the 200-300 dpi the
/// reference recommends for a PDF page.
const double kOcrRasterDpi = 300;

/// The shortest side of a raster, the `limit_side_len` of the
/// reference under its `limit_type` of `min`: under it the page is
/// GROWN, so a small label still shows glyphs the detector sees.
const int kOcrRasterMinSide = 736;

/// The longest side of a raster, the `max_side_limit` of the
/// reference: above it the page is SHRUNK, so a poster asks a buffer
/// the machine holds ( an A0 at 300 dpi would weigh 418 mo of RGB ).
const int kOcrRasterMaxSide = 4000;

/// The pixels per point of the raster of a page of [widthPt] by
/// [heightPt] points: the 300 dpi of the reference, raised until the
/// short side reaches [kOcrRasterMinSide] ( never past
/// [kOcrRasterMaxSide] on the long side ), then lowered until the
/// long side fits [kOcrRasterMaxSide]. A degenerate size answers the
/// untouched base, the guard of the broken page.
double ocrRasterScale(double widthPt, double heightPt) {
  const base = kOcrRasterDpi / 72.0;
  if (!(widthPt > 0) || !(heightPt > 0)) return base;
  final shortPt = math.min(widthPt, heightPt);
  final longPt = math.max(widthPt, heightPt);
  var scale = base;
  /* the GROW of the limit_type min: the short side of a label stands
     under the 736 of the reference, and the long side keeps it */
  if (shortPt * scale < kOcrRasterMinSide) {
    var grow = kOcrRasterMinSide / shortPt;
    if (longPt * grow > kOcrRasterMaxSide) {
      grow = kOcrRasterMaxSide / longPt;
    }
    if (grow > scale) scale = grow;
  }
  /* the SHRINK of the max_side_limit, applied last like the
     DetResizeForTest of the reference ( lot 445 ) */
  if (longPt * scale > kOcrRasterMaxSide) {
    scale = kOcrRasterMaxSide / longPt;
  }
  return scale;
}

/// Scale asked from the render worker before a deskew cache is created.
/// The expanded bounding box at [maxAngleDeg] counts in the same 4000-pixel
/// budget as the ordinary raster. [renderScaleFactor] is the machine profile
/// multiplier already applied by the render client; the returned value is the
/// scale to ASK, so callers still map words through asked * factor.
double ocrRealignRasterScale(double widthPt, double heightPt,
    {double renderScaleFactor = 1.0, double maxAngleDeg = 5.0}) {
  final ordinary = ocrRasterScale(widthPt, heightPt);
  if (!(widthPt > 0) ||
      !(heightPt > 0) ||
      !(maxAngleDeg > 0) ||
      !(renderScaleFactor > 0) ||
      !renderScaleFactor.isFinite) {
    return ordinary;
  }
  final radians = maxAngleDeg * math.pi / 180.0;
  final cosine = math.cos(radians).abs();
  final sine = math.sin(radians).abs();
  final expandedW = widthPt * cosine + heightPt * sine;
  final expandedH = widthPt * sine + heightPt * cosine;
  final expandedLong = math.max(expandedW, expandedH);
  if (expandedLong <= 0) return ordinary;
  final actual = ordinary * renderScaleFactor;
  final largestActual = kOcrRasterMaxSide / expandedLong;
  if (actual <= largestActual) return ordinary;
  return largestActual / renderScaleFactor;
}
