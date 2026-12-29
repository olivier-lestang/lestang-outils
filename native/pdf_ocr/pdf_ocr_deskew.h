/* Lot 502: deterministic page deskew for the OCR worker.
   The estimator reads lower ink edges ( a dark pixel whose lower
   neighbour is light ). The default search first covers -5..+5 degrees
   with a 1 degree coarse pass and a 0.1 degree fine pass; a boundary
   refusal can fall back to [-15, -5] or [+5, +15] degrees. Six
   independent zones are then combined with a robust, inverse-variance
   weighted consensus. Corrections inside the inclusive +/-0.3 degree
   deadband are reported as zero. The RGB source is never modified.
   A separate RAII cache holds the single resampled RGB page.
    */
#ifndef PDF_OCR_DESKEW_H
#define PDF_OCR_DESKEW_H

#include "pdf_ocr_native.h"

#include <cstddef>
#include <cstdint>
#include <vector>

/* Positive statuses are a safe "do not rotate" answer, not a crash.
   Negative statuses follow the OCR boundary: bad argument, budget and
   internal exception. Zone index is row * 2 + column, row major. */
enum PdfoDeskewStatus {
  PDFO_DESKEW_OK = 0,
  PDFO_DESKEW_INSUFFICIENT_EVIDENCE = 1,
  PDFO_DESKEW_CONFLICTING_ZONES = 2,
  PDFO_DESKEW_SPATIAL_GRADIENT = 3,
  PDFO_DESKEW_ANGLE_OUT_OF_RANGE = 4,
  PDFO_DESKEW_UNSTABLE_ESTIMATE = 5,
  PDFO_DESKEW_INVALID_ARGUMENT = -2,
  PDFO_DESKEW_MEMORY_LIMIT = -3,
  PDFO_DESKEW_INTERNAL_ERROR = -7
};

/* One recognized word whose rectangle became a quadrilateral when the
   deskewed OCR cache returns to the original page coordinates. */
typedef struct PdfoQuadWord {
  double x0;
  double y0;
  double x1;
  double y1;
  double x2;
  double y2;
  double x3;
  double y3;
  double score;
  int textOff;
  int textLen;
} PdfoQuadWord;

namespace pdfo_deskew {

static const int kZoneCount = 6;

struct Options {
  /* The default [-5, +5] range is the fast first stage. Non-default
     custom ranges remain single-stage and keep their historical meaning. */
  double minAngleDeg = -5.0;
  double maxAngleDeg = 5.0;
  double coarseStepDeg = 1.0;
  double fineStepDeg = 0.1;
  /* Outer bands are excluded from ESTIMATION only, never from OCR. */
  double marginFraction = 0.05;
  /* Zero derives the tolerance as two fine steps. */
  double consensusToleranceDeg = 0.0;
  /* Inclusive no-correction interval around zero. The public FFI keeps
     this native default; it does not add a field to the stable ABI. */
  double correctionDeadbandDeg = 0.3;
  int luminanceThreshold = 140;
  int analysisMaxSide = 1100;
  int minInlierZones = 3;
  std::size_t maxAnalysisBytes = 16u * 1024u * 1024u;
};

struct Zone {
  int valid = 0;
  int inlier = 0;
  int row = 0;
  int column = 0;
  int lineCount = 0;
  double angleDeg = 0.0;
  double varianceDeg2 = 0.0;
  double weight = 0.0;
  double score = 0.0;
};

struct Estimate {
  int status = PDFO_DESKEW_INSUFFICIENT_EVIDENCE;
  int validZones = 0;
  int inlierZones = 0;
  int analysisWidth = 0;
  int analysisHeight = 0;
  int angleEvaluations = 0;
  /* Content angle and the correction to apply have opposite signs. */
  double angleDeg = 0.0;
  double correctionDeg = 0.0;
  double varianceDeg2 = 0.0;
  double dispersionDeg = 0.0;
  double inlierWeightRatio = 0.0;
  Zone zones[kZoneCount];
};

Options defaultOptions();
bool validOptions(const Options& options);

/* Public angular values use two decimals. The consensus applies the same
   quantization before its deadband so native and Dart make the same decision. */
double roundDegrees(double value);

/* Maximum-weight consistent subset on the angle line. Invalid zones
   carry no zero angle and no weight. Acceptance requires at least
   minInlierZones, a strict weighted majority and no significant spatial
   gradient between groups that each contain at least two zones. */
int consensus(const Zone* zones, int zoneCount, const Options& options,
              Estimate* out);

/* RGB input, row major, with an explicit byte stride. The analysis uses
   a reduced grayscale copy; no full-page grayscale or rotated copy is
   allocated here. */
Estimate estimateRgb(const unsigned char* rgb, int width, int height,
                     int stride, const Options& options);

struct Affine {
  /* x' = m[0] * x + m[1] * y + m[2]
     y' = m[3] * x + m[4] * y + m[5] */
  double m[6];
};

struct PageCache {
  int width = 0;
  int height = 0;
  int stride = 0;
  double correctionDeg = 0.0;
  Affine toDeskewed = {{1.0, 0.0, 0.0, 0.0, 1.0, 0.0}};
  Affine toOriginal = {{1.0, 0.0, 0.0, 0.0, 1.0, 0.0}};
  std::vector<unsigned char> rgb;

  std::size_t bytes() const { return rgb.size(); }
  void clear();
};

/* One lanczos3 resampling into an expanded white canvas ( lot 523: the
   quality window of the shared resize kernel replaces the bilinear face
   of the lot 502 ). The expanded bounds keep all four source corners;
   maxCacheBytes is checked before allocation and multiplication
   overflows are refused. */
int makePageCache(const unsigned char* rgb, int width, int height,
                  int stride, double correctionDeg,
                  std::size_t maxCacheBytes, PageCache* out);

void transformPoint(const Affine& transform, double x, double y,
                    double* outX, double* outY);

/* OCR words are produced in the deskewed cache, then their four corners
   return to the original page through toOriginal. Text and score keep
   their existing meaning. Corner order: top-left, top-right, bottom-right,
   bottom-left in the cache before transformation. */
int transformWords(const Affine& toOriginal, const PdfoWord* words,
                   int count, PdfoQuadWord* out);

}  // namespace pdfo_deskew

/* FFI options. maxAnalysisMb is converted to bytes by the checked wrapper;
   the pure C++ API above accepts an exact byte budget for small tests. */
typedef struct PdfoDeskewOptions {
  double minAngleDeg;
  double maxAngleDeg;
  double coarseStepDeg;
  double fineStepDeg;
  double marginFraction;
  double consensusToleranceDeg;
  int luminanceThreshold;
  int analysisMaxSide;
  int minInlierZones;
  int maxAnalysisMb;
} PdfoDeskewOptions;

typedef struct PdfoDeskewResult {
  int status;
  int validZones;
  int inlierZones;
  int analysisWidth;
  int analysisHeight;
  int angleEvaluations;
  int reserved0;
  int reserved1;
  double angleDeg;
  double correctionDeg;
  double varianceDeg2;
  double dispersionDeg;
  double inlierWeightRatio;
  double zoneAngleDeg[6];
  double zoneVarianceDeg2[6];
  double zoneWeight[6];
  double zoneScore[6];
  int zoneLineCount[6];
  int zoneValid[6];
  int zoneInlier[6];
} PdfoDeskewResult;

PDFO_EXPORT int pdfo_deskew_default_options(PdfoDeskewOptions* out);

PDFO_EXPORT int pdfo_deskew_estimate_rgb_ex(
    const unsigned char* rgb, int width, int height, int stride, int rgbCap,
    const PdfoDeskewOptions* options, PdfoDeskewResult* out);

/* The returned RGB view belongs to outOwner and must be released through
   outOwner with pdfo_deskew_free in a finally path after OCR and word
   transformation. outRgb is a borrowed view of outOwner->rgb, never a second
   allocation. outToDeskewed and outToOriginal each receive six doubles. */
PDFO_EXPORT int pdfo_deskew_cache_rgb_ex(
    const unsigned char* rgb, int width, int height, int stride, int rgbCap,
    double correctionDeg, int maxCacheMb, unsigned char** outRgb,
    void** outOwner, int* outWidth, int* outHeight, int* outStride, int* outCap,
    double* outToDeskewed, double* outToOriginal);

PDFO_EXPORT int pdfo_deskew_transform_words(
    const double* toOriginal, const PdfoWord* words, int wordsCap, int count,
    PdfoQuadWord* out, int outCap);

PDFO_EXPORT void pdfo_deskew_free(void* pointer);
PDFO_EXPORT const char* pdfo_deskew_last_error(void);

#endif
