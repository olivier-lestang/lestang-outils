/* Lot 510: pure planning of the pixel realign. The confined worker measures
   the angle, the native cache resamples the pixels and the final PDF receives
   a JPEG quality 90, never a raw RGB page. No OCR model is involved here.
   Lot 525: the gate of the direct DCT road walks the native
   policy core ( pdfp_realign_direct_eligible, the rule of
   Olivier: the treatment of the PDF files lives in C++ ), this
   file resolves the export and keeps the pure Dart gate of the
   lot 523 as the honest fallback of the targets without it.
    */
import 'dart:ffi' as ffi;
import 'dart:io' as io;
import 'dart:math' as math;

import 'ocr_raster.dart' show ocrRealignRasterScale;

/// The JPEG quality of the page written into the working PDF.
const int kRealignJpegQuality = 90;

/// The expanded cache stays inside the same long-side budget as the raster.
const int kRealignMaxSide = 4000;

/// A hard byte budget for the native RGB cache, before the JPEG encoding.
const int kRealignMaxCacheBytes = 64 * 1024 * 1024;

/// At most four confined native deskew calls run at once.
const int kRealignMaxNativeCalls = 4;

/// Lot 625: the widest correction the two-stage deskew search can answer
/// (the outer fallback reaches +/-15 degrees): the direct DCT road checks
/// its worst-case expanded cache against it.
const double kRealignMaxCorrectionDeg = 15.0;

/// Lot 523: the direct DCT road of a page whose embedded scan answers
/// the pixels itself. The image must read like the page ( the worker
/// refuses a 2 percent aspect drift, the gate keeps a margin under it )
/// and the worst-case expanded cache must stay inside the side and byte
/// budgets of the render road, or the honest render answers.
bool ocrRealignDirectEligible(int imageWidth, int imageHeight,
    double pageWidthPt, double pageHeightPt) {
  if (imageWidth <= 0 || imageHeight <= 0 ||
      !(pageWidthPt > 0) || !(pageHeightPt > 0)) {
    return false;
  }
  final dpiW = imageWidth * 72.0 / pageWidthPt;
  final dpiH = imageHeight * 72.0 / pageHeightPt;
  if (!(dpiW > 0) || !(dpiH > 0) ||
      (dpiW - dpiH).abs() > dpiW * 0.015) {
    return false;
  }
  final expanded = deskewExpandedDimensions(
      imageWidth, imageHeight, kRealignMaxCorrectionDeg);
  if (expanded[0] > kRealignMaxSide || expanded[1] > kRealignMaxSide ||
      expanded[0] * expanded[1] * 3 > kRealignMaxCacheBytes) {
    return false;
  }
  return true;
}

/* Lot 525: the native gate of the direct road. The resolver walks
   the process image first ( the runners link the policy core into
   the executable ), then the PDFP_LIB of the CI ( the shared
   library of the runner, the tests reach the export there ).
   Memoized: the symbol table was walked on every call. A symbol
   that does not resolve answers the twin gate, never a crash. */
typedef _EligC = ffi.Int32 Function(
    ffi.Int32, ffi.Int32, ffi.Int32, ffi.Int32, ffi.Int32, ffi.Int32,
    ffi.Int32, ffi.Int32, ffi.Int32, ffi.Double, ffi.Double, ffi.Int32,
    ffi.Int64, ffi.Double);
typedef _EligD = int Function(
    int, int, int, int, int, int, int, int, int, double, double, int, int,
    double);

_EligD? _eligNative;
bool _eligTried = false;

void _resolveEligNative() {
  if (_eligTried) return;
  _eligTried = true;
  final libs = <ffi.DynamicLibrary>[];
  try {
    libs.add(ffi.DynamicLibrary.process());
  } catch (_) {
    /* the web target and the odd embedder answer no process */
  }
  final envPath = io.Platform.environment['PDFP_LIB'];
  if (envPath != null && envPath.isNotEmpty) {
    try {
      libs.add(ffi.DynamicLibrary.open(envPath));
    } catch (_) {
      /* a stale path answers the twin, never a crash */
    }
  }
  for (final lib in libs) {
    try {
      _eligNative =
          lib.lookupFunction<_EligC, _EligD>(
              'pdfp_realign_direct_eligible');
      return;
    } on ArgumentError {
      /* the next image may carry the export */
    }
  }
}

/// Lot 525: the direct road of one page the inspection proved to
/// be a single full-page image. The decision walks the native
/// policy core ( pdfp_realign_direct_eligible ): the shape of the
/// image dictionary and the budgets of the render road live in
/// C++, the rule of Olivier, and the /Decode array of an inverted
/// scan answers the ordinary render there. The premises the caller
/// holds ( the bare /DCTDecode filter, no decode parms, no soft
/// mask, no stencil, the raw span the parser pinned ) walk as the
/// constants they are. The pure Dart gate of the lot 523 answers
/// the targets without the export, the contract test proves the
/// two agree.
bool realignDirectRoadEligible(
    {required bool imageHasDecode,
    required int imageWidth,
    required int imageHeight,
    required double pageWidthPt,
    required double pageHeightPt}) {
  _resolveEligNative();
  final f = _eligNative;
  if (f != null) {
    return f(
            1, 0, imageHasDecode ? 1 : 0, 0, 0, 0, 1,
            imageWidth, imageHeight, pageWidthPt, pageHeightPt,
            kRealignMaxSide, kRealignMaxCacheBytes,
            kRealignMaxCorrectionDeg) ==
        1;
  }
  /* the twin: the same clauses in pure Dart, the gate of the lot
     523 plus the honest /Decode refusal */
  return !imageHasDecode &&
      ocrRealignDirectEligible(
          imageWidth, imageHeight, pageWidthPt, pageHeightPt);
}

/// One page render plan. pageWidthPt and pageHeightPt are the PDF points of
/// the source page; askedScale is sent to the confined render worker.
class OcrRealignPlan {
  const OcrRealignPlan({
    required this.pageWidthPt,
    required this.pageHeightPt,
    required this.askedScale,
  });

  final double pageWidthPt;
  final double pageHeightPt;
  final double askedScale;
}

OcrRealignPlan ocrRealignPlanOf(double widthPt, double heightPt,
    {double renderScaleFactor = 1.0}) {
  if (!(widthPt > 0) ||
      !(heightPt > 0) ||
      !widthPt.isFinite ||
      !heightPt.isFinite) {
    throw ArgumentError('invalid realign page size');
  }
  return OcrRealignPlan(
    pageWidthPt: widthPt,
    pageHeightPt: heightPt,
    askedScale: ocrRealignRasterScale(widthPt, heightPt,
        renderScaleFactor: renderScaleFactor,
        maxAngleDeg: kRealignMaxCorrectionDeg),
  );
}

/// The exact expanded dimensions of the native cache. The C++ cache rotates
/// the four pixel-corner centres around the image centre and keeps
/// ceil(range) + 1 pixels on each axis.
List<int> deskewExpandedDimensions(int width, int height, double correctionDeg) {
  if (width <= 0 || height <= 0 ||
      !correctionDeg.isFinite ||
      correctionDeg.abs() >= 89.0) {
    throw ArgumentError('invalid deskew dimensions');
  }
  final angle = correctionDeg * math.pi / 180.0;
  final cosine = math.cos(angle);
  final sine = math.sin(angle);
  final centerX = (width - 1) / 2.0;
  final centerY = (height - 1) / 2.0;
  final cornerX = <double>[0, width - 1.0, 0, width - 1.0];
  final cornerY = <double>[0, 0, height - 1.0, height - 1.0];
  var minX = double.infinity;
  var minY = double.infinity;
  var maxX = double.negativeInfinity;
  var maxY = double.negativeInfinity;
  for (var i = 0; i < 4; i++) {
    final dx = cornerX[i] - centerX;
    final dy = cornerY[i] - centerY;
    final x = cosine * dx - sine * dy;
    final y = sine * dx + cosine * dy;
    if (x < minX) minX = x;
    if (y < minY) minY = y;
    if (x > maxX) maxX = x;
    if (y > maxY) maxY = y;
  }
  final wantedW = (maxX - minX).ceil() + 1;
  final wantedH = (maxY - minY).ceil() + 1;
  if (wantedW < 1 || wantedH < 1) {
    throw StateError('invalid expanded deskew dimensions');
  }
  return <int>[wantedW, wantedH];
}

/// Validates the metrics answered by the confined worker before any PDF write.
String validateOcrRealignMetrics({
  required int sourceWidth,
  required int sourceHeight,
  required int outputWidth,
  required int outputHeight,
  required double sourcePageWidthPt,
  required double sourcePageHeightPt,
  required double outputPageWidthPt,
  required double outputPageHeightPt,
  required double dpi,
}) {
  if (sourceWidth <= 0 || sourceHeight <= 0 ||
      outputWidth <= 0 || outputHeight <= 0 ||
      sourceWidth > kRealignMaxSide || sourceHeight > kRealignMaxSide ||
      outputWidth > kRealignMaxSide || outputHeight > kRealignMaxSide ||
      outputWidth * outputHeight * 3 > kRealignMaxCacheBytes) {
    return 'realign raster budget';
  }
  if (!(sourcePageWidthPt > 0) || !(sourcePageHeightPt > 0) ||
      !(outputPageWidthPt > 0) || !(outputPageHeightPt > 0) ||
      !sourcePageWidthPt.isFinite || !sourcePageHeightPt.isFinite ||
      !outputPageWidthPt.isFinite || !outputPageHeightPt.isFinite ||
      !(dpi > 0) || !dpi.isFinite) {
    return 'realign page metrics';
  }
  final expectedW = outputWidth * 72.0 / dpi;
  final expectedH = outputHeight * 72.0 / dpi;
  const tolerance = 0.02;
  if ((outputPageWidthPt - expectedW).abs() > expectedW * tolerance ||
      (outputPageHeightPt - expectedH).abs() > expectedH * tolerance) {
    return 'realign dpi mismatch';
  }
  return '';
}
