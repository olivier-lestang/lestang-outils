/* Lot 620: layout analysis for the OCR worker. The PP-DocLayout-S
   graph answers text blocks on a page; the blocks become bands of
   the recognition, the rectangles the blocks leave uncovered stay
   on the default band method, and a degraded layout never blocks
   the OCR. The module is modular: a future model or a future
   language rides the same inference callback, the same bands plan
   and the same point ownership, without touching the geometry.
   The ONNX inference rides one callback, the way the detection and
   the recognition ride theirs: the core answers deterministic
   fakes in the native smoke, the app injects the onnxruntime
   session. The RGB source is never modified.
    */
#ifndef PDF_OCR_LAYOUT_H
#define PDF_OCR_LAYOUT_H

#include "pdf_ocr_native.h"

#include <cstddef>

/* Positive statuses are safe degraded answers, not a crash: the
   default bands of the page still run. Negative statuses follow
   the OCR boundary: bad argument or internal exception. */
enum PdfoLayoutStatus {
  PDFO_LAYOUT_OK = 0,
  PDFO_LAYOUT_UNAVAILABLE = 1,
  PDFO_LAYOUT_FAILED = 2,
  PDFO_LAYOUT_INVALID_ARGUMENT = -2,
  PDFO_LAYOUT_INTERNAL_ERROR = -7
};

/* One detected layout block, in page pixels. The class index walks
   the 23 labels of the official inference.yml, in their order. */
typedef struct PdfoLayoutBlock {
  int classId;
  double score;
  double left;
  double top;
  double right;
  double bottom;
} PdfoLayoutBlock;

/* One region of the recognition walk: a block of the layout, or a
   rectangle the default band method must still read. */
typedef struct PdfoLayoutRegion {
  double left;
  double top;
  double right;
  double bottom;
  int fromLayout;
} PdfoLayoutRegion;

/* The layout inference: reads the normalized CHW RGB input
   ( 3 * 480 * 480 floats ) and the scale_factor [ 1 ][ 2 ], answers
   the raw boxes [ N ][ 6 ] = [ class, score, x1, y1, x2, y2 ] in
   page pixels through a borrowed pointer, its length stays valid
   until the next inference. Returns 0 on success. Mirrors PdfoDetFn:
   the app injects the multi input onnxruntime session, the native
   smoke answers deterministic fakes. */
typedef int (*PdfoLayoutFn)(void* ctx, const float* chw, int side,
                            const float* scaleFactor, const float** out,
                            int* outLength);

namespace pdfo_layout {

/* The side of the square input: the official yml resizes to
   480 x 480 with keep_ratio false, the page is stretched and the
   boxes return in page pixels through the scale_factor input. */
static const int kSide = 480;
static const double kScoreThreshold = 0.3;
static const int kKeepTopK = 100;
static const int kMaxBlocks = 512;

struct Options {
  double scoreThreshold = kScoreThreshold;
  int keepTopK = kKeepTopK;
  /* Leftover rectangles under one of these sizes are ignored and
     logged by the caller, never sent to the default bands. */
  double minRegionWidth = 24.0;
  double minRegionHeight = 24.0;
};

Options defaultOptions();
bool validOptions(const Options& options);

/* The cubic convolution weight of the official resize ( interp 2,
   the Catmull-Rom variant A = -0.75 of OpenCV INTER_CUBIC ). */
double cubicWeight(double x);

/* RGB input, row major, 3 or 4 channels ( a BGR source swaps its
   two channels before the call ). Answers the normalized NCHW
   tensor ( 3 * kSide * kSide floats, ImageNet mean and std ) and
   the scale_factor [ kSide / height, kSide / width ], the two
   scales stay independent. Pure geometry: no runtime needed.
   outChw must hold 3 * kSide * kSide floats. Returns 0 on success. */
int preprocessRgb(const unsigned char* rgb, int width, int height,
                  int channels, float* outChw, float* outScaleFactor);

/* Raw graph rows to blocks: the rows under the score threshold
   drop, the coordinates clamp to the page, the best keepTopK rows
   stay by score. Returns the number of blocks needed and writes
   nothing when outCap is too small, so the FFI boundary returns
   the needed count instead of truncating. */
int parseBoxes(const float* data, int length, int pageWidth,
               int pageHeight, const Options& options,
               PdfoLayoutBlock* out, int outCap);

/* Subtracting one block from one region: up to four rectangles,
   the top strip, the bottom strip and the left and right strips
   of the middle band. Returns the number written. */
int subtract(const PdfoLayoutRegion& rect, const PdfoLayoutBlock& block,
             PdfoLayoutRegion* out, int outCap);

/* The bands plan of one page. A degraded layout ( layoutOk = 0 )
   or no block answers the whole page on the default method. The
   return convention is the one of parseBoxes: the needed count,
   nothing written when outCap is too small. */
int planBands(int pageWidth, int pageHeight, const PdfoLayoutBlock* blocks,
              int blockCount, int layoutOk, const Options& options,
              PdfoLayoutRegion* out, int outCap);

/* The block that owns the point, -1 outside every block: the entry
   point of the future block identifiers of the text layer. */
int ownerOfPoint(const PdfoLayoutBlock* blocks, int count, double x,
                 double y);

struct StepTiming {
  double preprocessMs = 0.0;
  double inferenceMs = 0.0;
  double parseMs = 0.0;
};

struct Result {
  int status = PDFO_LAYOUT_FAILED;
  PdfoLayoutBlock blocks[kMaxBlocks];
  int blockCount = 0;
  StepTiming timing;
};

/* One layout pass: preprocessing, inference callback, parsing.
   The timings answer the per step logs of the worker. No exception
   crosses: a failure answers PDFO_LAYOUT_FAILED and the caller
   keeps the default bands through planBands. */
Result detectRgb(void* ctx, PdfoLayoutFn infer, const unsigned char* rgb,
                 int width, int height, int channels,
                 const Options& options);

}  // namespace pdfo_layout

/* FFI boundary: capacity checked, no exception crosses extern "C". */
typedef struct PdfoLayoutOptions {
  double scoreThreshold;
  int keepTopK;
  double minRegionWidth;
  double minRegionHeight;
} PdfoLayoutOptions;

PDFO_EXPORT int pdfo_layout_default_options(PdfoLayoutOptions* out);

PDFO_EXPORT int pdfo_layout_preprocess_rgb(
    const unsigned char* rgb, int width, int height, int channels,
    int rgbCap, float* outChw, int outChwCap, float* outScaleFactor);

PDFO_EXPORT int pdfo_layout_parse_boxes(
    const float* data, int length, int pageWidth, int pageHeight,
    const PdfoLayoutOptions* options, PdfoLayoutBlock* out, int outCap);

PDFO_EXPORT int pdfo_layout_plan_bands(
    int pageWidth, int pageHeight, const PdfoLayoutBlock* blocks,
    int blockCount, int layoutOk, const PdfoLayoutOptions* options,
    PdfoLayoutRegion* out, int outCap);

PDFO_EXPORT int pdfo_layout_owner_of_point(
    const PdfoLayoutBlock* blocks, int count, double x, double y);

PDFO_EXPORT const char* pdfo_layout_last_error(void);

#endif
