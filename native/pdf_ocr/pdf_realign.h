/* Lot 629 WP3: native geometry of selectable OCR words after a page
   realign. The forward affine matrix of the native deskew cache moves
   every word quadrilateral from the source page points to the output
   page points. All unit conversions ride the pdf_units module; Dart
   only serializes words and displays the returned polygons. */
#ifndef PDF_OCR_REALIGN_H
#define PDF_OCR_REALIGN_H

#include "pdf_ocr_native.h"

/* Page geometry in pixels and PDF points. Width and height are doubles
   so the pure API accepts any positive raster scale. */
typedef struct PdfRealignGeometry {
  double sourceWidth;
  double sourceHeight;
  double sourcePageWidthPt;
  double sourcePageHeightPt;
  double outputWidth;
  double outputHeight;
  double outputPageWidthPt;
  double outputPageHeightPt;
} PdfRealignGeometry;

/* One source word in source page points. quad, when hasQuad is nonzero,
   carries the four corners top-left, top-right, bottom-right,
   bottom-left; otherwise the box corners are used. */
typedef struct PdfRealignWord {
  double x;
  double y;
  double w;
  double h;
  double quad[8];
  int hasQuad;
} PdfRealignWord;

/* One word placed on the output page points. sourceIndex keeps the
   metadata of the source word; quad always carries the moved polygon. */
typedef struct PdfPlacedWord {
  int sourceIndex;
  double x;
  double y;
  double w;
  double h;
  double quad[8];
} PdfPlacedWord;

enum PdfRealignStatus {
  PDF_REALIGN_OK = 0,
  PDF_REALIGN_SHORT_BUFFER = -1,
  PDF_REALIGN_INVALID_ARGUMENT = -2,
  PDF_REALIGN_INTERNAL_ERROR = -7
};

namespace pdf_realign {

bool validGeometry(const PdfRealignGeometry& geometry,
                   const double transform[6]);

/* Moves every valid source word into the output page. Returns the number
   of placed words, or a negative PdfRealignStatus. Invalid source boxes
   are skipped and keep their sourceIndex in the output. */
int transformWords(const PdfRealignGeometry& geometry,
                   const double transform[6], const PdfRealignWord* words,
                   int count, PdfPlacedWord* out, int outCap);

}  // namespace pdf_realign

PDFO_EXPORT int pdfo_realign_transform_words(
    const PdfRealignGeometry* geometry, const double* transform,
    const PdfRealignWord* words, int wordsCap, int count, PdfPlacedWord* out,
    int outCap, int* outCount);

#endif  // PDF_OCR_REALIGN_H
