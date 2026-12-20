/* Lot 515: the pure import plan of the image conversion module.
   The editor screen owns no codec logic anymore: the fixed plan of
   the cahier des charges ( JPEG quality 90, the ICC profile kept,
   the dynamic ceiling ) lives here and the sandboxed worker
   applies it through the native core. A page answers its measure
   in pixels: a vector page converts its points at 300 dpi, a
   scanned page answers the native size of its embedded image when
   the caller knows it ( the PDF probe of the embedded images
   lands with a later lot, the points measure every page
   meanwhile ), an empty document falls back on the A4 at 300 dpi.
   The ceiling only ever shrinks: the native core never upscales,
   an image smaller than the ceiling keeps its native resolution.
   SPDX-License-Identifier: MIT. */

/// The JPEG quality of every import, the validated plan of the
/// cahier des charges.
const int kImportJpegQuality = 90;

/// The measure dpi of a vector page.
const int kImportDpi = 300;

/// The A4 fallback of an empty document: 2480 x 3507 at 300 dpi.
const int kImportFallbackMaxSide = 3507;

/// One page of the document, measured in pixels for the ceiling.
class ImageImportPagePixels {
  const ImageImportPagePixels(this.width, this.height);

  final int width;
  final int height;
}

/// Converts points to pixels at the import dpi. The floor keeps the
/// published A4 measure honest: 595.28 pt answers 2480 px,
/// 841.89 pt answers 3507 px.
int importPixelsFromPoints(double points) {
  if (points <= 0) {
    throw ArgumentError.value(points, 'points');
  }
  return (points * kImportDpi / 72.0).floor();
}

/// A vector page measured from its points at the import dpi.
ImageImportPagePixels importPagePixelsFromPoints(
    double widthPoints, double heightPoints) {
  return ImageImportPagePixels(importPixelsFromPoints(widthPoints),
      importPixelsFromPoints(heightPoints));
}

/// The ceiling of a document: the greatest side its pages answer in
/// pixels. A broken size never lowers the ceiling, an empty
/// document answers the A4 fallback.
int importMaxSide(Iterable<ImageImportPagePixels> pages) {
  var ceiling = 0;
  for (final p in pages) {
    if (p.width > ceiling) ceiling = p.width;
    if (p.height > ceiling) ceiling = p.height;
  }
  return ceiling > 0 ? ceiling : kImportFallbackMaxSide;
}

/// The fixed import plan the cahier des charges validates: JPEG
/// quality 90, the ICC profile kept, a ceiling that only shrinks.
class ImageConvertImportPlan {
  const ImageConvertImportPlan({
    required this.maxSide,
    this.quality = kImportJpegQuality,
    this.keepIcc = true,
  });

  final int quality;
  final bool keepIcc;
  final int maxSide;
}

/// The import plan of a document measured in pixels.
ImageConvertImportPlan importPlanForPages(
    Iterable<ImageImportPagePixels> pages) {
  return ImageConvertImportPlan(maxSide: importMaxSide(pages));
}

/// The import plan of the document on stage: the editor answers the
/// sizes of its pages in points, every page measures at the import
/// dpi and a broken size stays out of the walk.
ImageConvertImportPlan importPlanForPointSizes(
    Iterable<List<double>> pageSizes) {
  final pages = <ImageImportPagePixels>[];
  for (final s in pageSizes) {
    if (s.length < 2) continue;
    final w = s[0];
    final h = s[1];
    if (w <= 0 || h <= 0) continue;
    pages.add(importPagePixelsFromPoints(w, h));
  }
  return importPlanForPages(pages);
}
