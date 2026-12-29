/* Lot 629 WP3: C ABI of the native realign word geometry. No exception
   crosses extern "C". */
#include "pdf_realign.h"

PDFO_EXPORT int pdfo_realign_transform_words(
    const PdfRealignGeometry* geometry, const double* transform,
    const PdfRealignWord* words, int wordsCap, int count, PdfPlacedWord* out,
    int outCap, int* outCount) {
  if (outCount) *outCount = 0;
  try {
    if (!geometry || !transform || !outCount || wordsCap < 0 || outCap < 0 ||
        count < 0 || count > wordsCap || (count > 0 && (!words || !out))) {
      return PDF_REALIGN_INVALID_ARGUMENT;
    }
    if (outCap < count) return PDF_REALIGN_SHORT_BUFFER;
    const int placed = pdf_realign::transformWords(*geometry, transform, words,
                                                   count, out, outCap);
    if (placed < 0) return placed;
    *outCount = placed;
    return PDF_REALIGN_OK;
  } catch (...) {
    return PDF_REALIGN_INTERNAL_ERROR;
  }
}
