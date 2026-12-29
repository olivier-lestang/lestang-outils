/* Lot 629 WP3: native realign geometry of selectable OCR words. */
#include "pdf_realign.h"

#include "pdf_units.h"

#include <cmath>

namespace pdf_realign {
namespace {

bool finiteValue(double value) { return std::isfinite(value); }

bool positiveValue(double value) {
  return std::isfinite(value) && value > 0.0;
}

}  // namespace

bool validGeometry(const PdfRealignGeometry& geometry,
                   const double transform[6]) {
  if (!positiveValue(geometry.sourceWidth) ||
      !positiveValue(geometry.sourceHeight) ||
      !positiveValue(geometry.sourcePageWidthPt) ||
      !positiveValue(geometry.sourcePageHeightPt) ||
      !positiveValue(geometry.outputWidth) ||
      !positiveValue(geometry.outputHeight) ||
      !positiveValue(geometry.outputPageWidthPt) ||
      !positiveValue(geometry.outputPageHeightPt)) {
    return false;
  }
  if (!transform) return false;
  for (int i = 0; i < 6; ++i) {
    if (!finiteValue(transform[i])) return false;
  }
  return true;
}

int transformWords(const PdfRealignGeometry& geometry,
                   const double transform[6], const PdfRealignWord* words,
                   int count, PdfPlacedWord* out, int outCap) {
  if (count < 0 || outCap < 0 || (count > 0 && (!words || !out)) ||
      !validGeometry(geometry, transform)) {
    return PDF_REALIGN_INVALID_ARGUMENT;
  }
  if (outCap < count) return PDF_REALIGN_SHORT_BUFFER;

  const double sourceDpiX =
      72.0 * geometry.sourceWidth / geometry.sourcePageWidthPt;
  const double sourceDpiY =
      72.0 * geometry.sourceHeight / geometry.sourcePageHeightPt;
  const double outputDpiX =
      72.0 * geometry.outputWidth / geometry.outputPageWidthPt;
  const double outputDpiY =
      72.0 * geometry.outputHeight / geometry.outputPageHeightPt;
  if (!positiveValue(sourceDpiX) || !positiveValue(sourceDpiY) ||
      !positiveValue(outputDpiX) || !positiveValue(outputDpiY)) {
    return PDF_REALIGN_INVALID_ARGUMENT;
  }

  int placed = 0;
  for (int i = 0; i < count; ++i) {
    const PdfRealignWord& word = words[i];
    if (!finiteValue(word.x) || !finiteValue(word.y) ||
        !positiveValue(word.w) || !positiveValue(word.h)) {
      continue;
    }
    double source[8];
    bool useQuad = word.hasQuad != 0;
    if (useQuad) {
      for (int j = 0; j < 8; ++j) {
        if (!finiteValue(word.quad[j])) {
          useQuad = false;
          break;
        }
      }
    }
    if (useQuad) {
      for (int j = 0; j < 8; ++j) source[j] = word.quad[j];
    } else {
      source[0] = word.x;
      source[1] = word.y;
      source[2] = word.x + word.w;
      source[3] = word.y;
      source[4] = word.x + word.w;
      source[5] = word.y + word.h;
      source[6] = word.x;
      source[7] = word.y + word.h;
    }

    double output[8];
    for (int corner = 0; corner < 4; ++corner) {
      const double pixelsX =
          pdf_units::pointsToPixels(source[corner * 2], sourceDpiX);
      const double pixelsY =
          pdf_units::pointsToPixels(source[corner * 2 + 1], sourceDpiY);
      const double movedX =
          transform[0] * pixelsX + transform[1] * pixelsY + transform[2];
      const double movedY =
          transform[3] * pixelsX + transform[4] * pixelsY + transform[5];
      const double outX = pdf_units::pixelsToPoints(movedX, outputDpiX);
      const double outY = pdf_units::pixelsToPoints(movedY, outputDpiY);
      if (!finiteValue(outX) || !finiteValue(outY)) {
        return PDF_REALIGN_INTERNAL_ERROR;
      }
      output[corner * 2] = outX;
      output[corner * 2 + 1] = outY;
    }

    double left = output[0];
    double right = output[0];
    double top = output[1];
    double bottom = output[1];
    for (int corner = 1; corner < 4; ++corner) {
      const double x = output[corner * 2];
      const double y = output[corner * 2 + 1];
      if (x < left) left = x;
      if (x > right) right = x;
      if (y < top) top = y;
      if (y > bottom) bottom = y;
    }
    if (!positiveValue(right - left) || !positiveValue(bottom - top)) {
      continue;
    }

    PdfPlacedWord& target = out[placed];
    target.sourceIndex = i;
    target.x = left;
    target.y = top;
    target.w = right - left;
    target.h = bottom - top;
    for (int j = 0; j < 8; ++j) target.quad[j] = output[j];
    ++placed;
  }
  return placed;
}

}  // namespace pdf_realign
