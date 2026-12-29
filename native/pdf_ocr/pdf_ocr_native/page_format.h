#ifndef LESTANG_OUTILS_PDF_OCR_PAGE_FORMAT_H_
#define LESTANG_OUTILS_PDF_OCR_PAGE_FORMAT_H_

#include <algorithm>
#include <cmath>

namespace pdfo_page_format {

constexpr double kPointsPerMm = 72.0 / 25.4;
constexpr double kUsLetterShortMm = 215.9;
constexpr double kUsLetterLongMm = 279.4;
constexpr double kUsLegalShortMm = 215.9;
constexpr double kUsLegalLongMm = 355.6;

inline double mmToPoints(double mm) { return mm * kPointsPerMm; }

/* The A4 family window is defined by the normalized sides of the page.
   US Letter minus ten percent is the lower bound, US Legal plus ten
   percent is the upper bound. The original page orientation is retained
   by the caller; only this classification is orientation independent. */
inline bool matchesA4Window(double widthPt, double heightPt) {
  if (!std::isfinite(widthPt) || !std::isfinite(heightPt) ||
      widthPt <= 0.0 || heightPt <= 0.0) {
    return false;
  }
  const double shortSide = std::min(widthPt, heightPt);
  const double longSide = std::max(widthPt, heightPt);
  const double lowerShort = mmToPoints(kUsLetterShortMm * 0.90);
  const double lowerLong = mmToPoints(kUsLetterLongMm * 0.90);
  const double upperShort = mmToPoints(kUsLegalShortMm * 1.10);
  const double upperLong = mmToPoints(kUsLegalLongMm * 1.10);
  return shortSide >= lowerShort && shortSide <= upperShort &&
         longSide >= lowerLong && longSide <= upperLong;
}

}  // namespace pdfo_page_format

#endif  // LESTANG_OUTILS_PDF_OCR_PAGE_FORMAT_H_
