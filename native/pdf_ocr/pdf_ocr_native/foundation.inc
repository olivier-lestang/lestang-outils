// Fragment of native/pdf_ocr/pdf_ocr_native.cpp: OCR constants, dictionary loading, pixel normalization, and reading order.
//
// Textually included inside the anonymous namespace; not a standalone translation unit.
// Keep the original statement order when editing this fragment.

/* Optional thread-local page timing. The guard is inactive during normal
   recognition, so the production path keeps its original statement order and
   pays only one predictable branch per instrumented stage. */
using PdfoPageClock = std::chrono::steady_clock;
thread_local bool gPageTimingEnabled = false;
thread_local bool gPageTimingHasPage = false;
thread_local PdfoPageTiming gPageTiming = {};

long long pdfoPageElapsedUs(PdfoPageClock::time_point started) {
  return std::chrono::duration_cast<std::chrono::microseconds>(
             PdfoPageClock::now() - started)
      .count();
}

void pdfoPageTimingReset() {
  gPageTiming = PdfoPageTiming();
  gPageTiming.status = -1;
  gPageTimingHasPage = true;
}

struct PdfoPageTimingGuard {
  PdfoPageClock::time_point started;
  bool active;
  PdfoPageTimingGuard() : started(), active(gPageTimingEnabled) {
    if (active) {
      started = PdfoPageClock::now();
      pdfoPageTimingReset();
    }
  }
  ~PdfoPageTimingGuard() {
    if (active) gPageTiming.totalUs = pdfoPageElapsedUs(started);
  }
};

struct PdfoStageTimer {
  long long PdfoPageTiming::*field;
  PdfoPageClock::time_point started;
  bool active;
  explicit PdfoStageTimer(long long PdfoPageTiming::*target)
      : field(target), started(), active(gPageTimingEnabled) {
    if (active) started = PdfoPageClock::now();
  }
  ~PdfoStageTimer() {
    if (active) gPageTiming.*field += pdfoPageElapsedUs(started);
  }
};

/* the constants of ppocrv6.dart, the yml configs of the pinned
   PP-OCRv6 small models */
/* lot 476: the cap of ONE inference of the detector, 1568 pixels by
   default ( lot 398 ). The reference of PaddleOCR never tiles: it
   hands the page whole to the model and bounds the LONGER side with
   the max_side_limit of its det yml ( 4000, the value the pinned
   PP-OCRv6 small ships ). Our tiles stay the default, the probe of
   the lot 476 measures both on the same page, see pdfo_set_det_cap:
   the app never moves the cap, the probe alone does. */
const int kDetCapDefault = 1568;
int gDetCap = kDetCapDefault;
const int kDetMultiple = 32;
const double kDetThreshold = 0.2;
const double kDetBoxThreshold = 0.45;
const double kDetUnclipRatio = 1.4;
const int kDetMinSide = 3;
/* lot 444: the ceiling of the components of one map, the
   max_candidates of the det yml. A photo of a page at 300 dpi
   answers a few hundred components, the speckle of a cheap scan a
   few thousand: the walk stops on the 3000th, the way the reference
   cuts its contour list. */
const int kDetMaxCandidates = 3000;
/* lot 445: the resize of the reference, the DetResizeForTest of the
   det yml with the null of the yml ( limit_side_len 736 of the
   limit_type min, max_side_limit 4000 ): the SHORTER side of a page
   never stands under 736 pixels, the longer never grows past 4000.
   A photo of a page, a scan at 100 dpi, a capture of a window all
   land under the 736 and the eight point lines of the print came
   back as ten pixels of blur that no box covered. */
const int kDetMinSideLen = 736;
const int kDetLongLimit = 4000;
/* lot 424: the tiles of the detector. A 300 dpi A4 lands on it
   2480 by 3507 pixels and pdfo_prep_det shrinks the longer side
   under gDetCap, so the model read the page at 134 dpi: the
   eight point lines stood ten pixels high and never answered a
   box. The tiles cut the page in pieces that each fit under the
   cap, and the seam both neighbours share keeps a word whole. The
   lot 425 gives every box ONE owner, the cell of its centre, see
   axisCellStart below: the ten pixel tolerance of the lot 424 never
   matched two answers of a wide line. The lot 478 keeps the seam
   and the cell, and changes the SHAPE of the pieces: bands of the
   full width of the page, see detGrid below. */
const int kTileOverlap = 96;
/* lot 478: the shape of ONE inference. The memory of the runtime
   walks the AREA of its input and nothing else: the probe of the
   lot 476 watched a 2496 by 2496 input ( 6.23 megapixels ) refused
   by the machine where the 1568 by 1568 of the tiles ( 2.46 ) went
   through, and the square shape has nothing to do with it ( the
   decoder of the detector is fully convolutional, the area is the
   cost ). The cap therefore bounds an AREA, the square of gDetCap,
   and the decoupage keeps the whole WIDTH of the page in one band
   as long as that area allows it: a printed line is wide and flat,
   so a band cuts a line only when the line stands taller than the
   seam ( 96 pixels, 23 points at 300 dpi ), where a column cut
   every line wider than the cap ( lot 477: the seven words of the
   invoice, on a line of 1713 pixels ). Two consecutive bands
   always share the seam, so every line shorter than it sits whole
   in at least one band. kDetMinBand keeps a page of extreme
   proportions ( a banner, a plan ) from asking bands of a few
   pixels: the detector reads nothing under it. */
const int kDetMinBand = 256;
/* lot 425: the second guard of the seams. The ownership gives every
   box one tile, but two boxes that straddle the same seam can land in
   two cells with shifted centres; two boxes that cover half of each
   other, or one that swallows the other at the same height, are the
   same ink and answer once. Two words of a line never overlap, two
   lines never either, so half of the area is a safe line. */
const double kTileSameIou = 0.50;
const double kTileSwallow = 0.75;
const double kTileSameHeight = 1.4;
/* lot 426: the share of the smaller height two boxes must have in
   common to sit on the same printed line ( 70 % ), and the band the
   union of two partial answers replaces. Two words of a line never
   overlap, two columns of a row never either, and a box merged over
   two lines shares only half of the height of one of them. */
const double kTileBandShare = 0.70;
const int kRecHeight = 48;
/* lot 442: the width the head of the lot 402 pinned, and the frame
   the whole process falls back on when a model refuses a wider
   one ( see gRecMaxWidth below ). */
const int kRecMaxWidth = 320;
const double kRecGapRatio = 0.18;
const int kRecInkThreshold = 160;
/* lot 626: the white margin a band keeps around the detected ink.
   Two pixels at the raster scale, always bounded by the blank rows
   available: a band boundary never sits inside a detected box and the
   page partition stays disjoint, so no printed line is cut in two. */
const int kInkMarginPx = 2;
/* lot 442: the frame of the recognition takes the NATURAL width of
   the printed line, the way resize_norm_img of Paddle builds it:
   imgW = kRecHeight * max( w / h ) of the batch, the line never
   cut. The lot 402 pinned the 320 of its training and packed the
   words of a line into chunks of bounded aspect, so a table cell
   read through a frame that carried pieces of its neighbours and a
   long line read in pieces. The cap below bounds the memory of one
   frame, it is not the width of the model.
   Lot 480 raises it from the 2048 of the lot 442 ( forty two times
   the height of the line ) to 16384, which is three hundred and
   forty times that height: the widest raster this application
   renders is 4000 pixels ( the max_side_limit of the lot 479 ), so
   a line of the whole width of the page is read WHOLE down to a
   glyph twelve pixels high, and no printed line is cut any more.
   Paddle has no such cap: resize_norm_img builds the frame of the
   natural aspect of the line, whatever its width. The cap stays as
   the guard of a degenerate crop ( a rule of 4000 pixels one pixel
   high would ask 192000 columns of frame ). */
const int kRecFrameCap = 16384;
/* lot 428: the gap that makes two COLUMNS of a line, twice the height
   of the line. A word space stays under half of it ( kRecGapRatio
   cuts a word at 18 % ), a table cell of the invoice sits a hundred
   pixels from its neighbour where the line stands twenty five high.
   The chunks then answer one frame per cell, where the older packing
   read a whole table row through a single frame and lost the cells. */
const double kRecColGapRatio = 2.0;
/* the ImageNet statistics of the DETECTION head, the BGR order of
   the DecodeImage; the recognition head walks its own -1..1 scale
   ( normalizeRecPixel, lot 423 ) */
const double kMean[3] = {0.485, 0.456, 0.406};
const double kStd[3] = {0.229, 0.224, 0.225};

/* lot 481: the recognition callback lends the output tensor of the
   runtime, with its real steps and classes. No output buffer is
   sized here, so the steps and classes caps of the lots 442 to 480
   are gone. Only the input frame keeps kRecFrameCap above. */

int clampInt(int v, int lo, int hi) {
  return v < lo ? lo : (v > hi ? hi : v);
}

/* lot 442: the widest frame the head of this process accepted. It
   starts at the cap; only the EXPLICIT code 4 of a callback that
   refuses a frame wider than kRecMaxWidth drops it to kRecMaxWidth,
   and the splitter cuts the lines again the way the lot 428 did. A
   model exported on a fixed 320 therefore keeps working, at the price
   of the frames of the lot 402. Lot 482: every other error leaves the
   cap unchanged and crosses the page instead of becoming a refusal. */
int gRecMaxWidth = kRecFrameCap;

void setRecFrameCap(int w) {
  gRecMaxWidth = (w <= 0) ? kRecFrameCap : clampInt(w, 1, kRecFrameCap);
}

/* lot 476: the cap of the detector, the one lever the measure of a
   page needs. A cap of 0 restores the 1568 of the tiles, the ceiling
   stays the max_side_limit of the det yml ( 4000 ): a cap under the
   default never makes a tile smaller than the resolution the models
   were measured on, a cap over the ceiling never asks the detector
   for a page the reference itself would refuse. The value is read at
   every inference, never cached: the probe sets it once, before the
   first page of a walk. */
void setDetCap(int cap) {
  gDetCap = (cap <= 0)
      ? kDetCapDefault
      : clampInt(cap, kDetCapDefault, kDetLongLimit);
}

/* lot 446: the fallback of a frame stays inside ONE page. The lot
   442 dropped the whole process to the 320 of the lot 402 when a
   head refused a wider frame, and the drop outlived the page: one
   wide table of a scan read every page after it squeezed into 320
   columns, a scan of a hundred pages read the last ninety nine
   through a frame three times too narrow. The guard hands the
   width of the process back when pdfo_recognize_rgb returns,
   whatever it returns. */
struct RecCapGuard {
  int saved;
  RecCapGuard() : saved(gRecMaxWidth) {}
  ~RecCapGuard() { gRecMaxWidth = saved; }
};

/* Dart .round(): half away from zero */
int dartRound(double v) {
  return (int)std::lround(v);
}

/* The raw entries of the character_dict section, the quotes of
   the yml strip and the doubled quotes fold the way YAML reads
   them ( the lot 399: the raw parser read every digit wrapped in
   quotes ). */
std::vector<std::string> parseDict(const char* yml) {
  std::vector<std::string> out;
  if (!yml) return out;
  bool inDict = false;
  const char* p = yml;
  while (*p) {
    const char* nl = std::strchr(p, 10);
    size_t len = nl ? (size_t)(nl - p) : std::strlen(p);
    if (len > 0 && p[len - 1] == 13) len--;
    const std::string line(p, len);
    if (inDict) {
      if (line.rfind("  - ", 0) == 0) {
        std::string c = line.substr(4);
        if (c.length() >= 2 && c.front() == 39 && c.back() == 39) {
          c = c.substr(1, c.length() - 2);
          std::string folded;
          for (size_t i = 0; i < c.length(); i++) {
            if (c[i] == 39 && i + 1 < c.length() && c[i + 1] == 39) {
              folded += (char)39;
              i++;
            } else {
              folded += c[i];
            }
          }
          c = folded;
        }
        out.push_back(c);
      } else if (!line.empty()) {
        break;
      }
      if (!nl) break;
      p = nl + 1;
      continue;
    }
    if (line == "  character_dict:") inDict = true;
    if (!nl) break;
    p = nl + 1;
  }
  return out;
}

/* The dictionary a recognition head decodes with: the yml
   characters, then the trailing space of use_space_char. */
std::vector<std::string> loadRecDict(const char* yml) {
  std::vector<std::string> dict = parseDict(yml);
  dict.push_back(" ");
  return dict;
}

/* The bilinear sample of one pixel of the RGB image, the
   INTER_LINEAR of the cv2 reference. */
void sampleBilinear(const unsigned char* rgb, int w, int h,
                    double sx, double sy,
                    double& r, double& g, double& b) {
  if (sx < 0.0) sx = 0.0;
  if (sy < 0.0) sy = 0.0;
  if (sx > (double)(w - 1)) sx = (double)(w - 1);
  if (sy > (double)(h - 1)) sy = (double)(h - 1);
  const int x0 = (int)std::floor(sx);
  const int y0 = (int)std::floor(sy);
  const int x1 = (x0 + 1 < w) ? x0 + 1 : x0;
  const int y1 = (y0 + 1 < h) ? y0 + 1 : y0;
  const double fx = sx - x0;
  const double fy = sy - y0;
  const unsigned char* p00 = rgb + (((size_t)y0 * w + x0) * 3);
  const unsigned char* p10 = rgb + (((size_t)y0 * w + x1) * 3);
  const unsigned char* p01 = rgb + (((size_t)y1 * w + x0) * 3);
  const unsigned char* p11 = rgb + (((size_t)y1 * w + x1) * 3);
  const double w00 = (1 - fx) * (1 - fy);
  const double w10 = fx * (1 - fy);
  const double w01 = (1 - fx) * fy;
  const double w11 = fx * fy;
  r = p00[0] * w00 + p10[0] * w10 + p01[0] * w01 + p11[0] * w11;
  g = p00[1] * w00 + p10[1] * w10 + p01[1] * w01 + p11[1] * w11;
  b = p00[2] * w00 + p10[2] * w10 + p01[2] * w01 + p11[2] * w11;
}

/* The normalization of one pixel of the DETECTION input, channel
   first, the BGR order of the DecodeImage of the det yml: its
   NormalizeImage carries mean 0.485 / 0.456 / 0.406 and std
   0.229 / 0.224 / 0.225, scale 1/255. */
void normalizePixel(double r, double g, double b,
                    float* out, size_t plane, size_t i) {
  out[i] = (float)((b / 255.0 - kMean[0]) / kStd[0]);
  out[plane + i] = (float)((g / 255.0 - kMean[1]) / kStd[1]);
  out[2 * plane + i] = (float)((r / 255.0 - kMean[2]) / kStd[2]);
}

/* The normalization of one pixel of the RECOGNITION frame ( lot
   423 ). The two models never share their scaling: the det yml
   carries a NormalizeImage, the rec yml carries a RecResizeImg
   ALONE, and the resize_norm_img of Paddle walks
   ( v / 255 - 0.5 ) / 0.5 there, the -1..1 scale of the training
   of the head, NOT the ImageNet statistics. The old shared
   normalization read every glyph through a doubled contrast: the
   head stayed right on the clean words and slipped on the close
   ones ( "8,33" read "3L0R" ), at a confidence the wrong scale
   made MORE certain, not less. */
void normalizeRecPixel(double r, double g, double b,
                       float* out, size_t plane, size_t i) {
  out[i] = (float)(b / 127.5 - 1.0);
  out[plane + i] = (float)(g / 127.5 - 1.0);
  out[2 * plane + i] = (float)(r / 127.5 - 1.0);
}

/* Expands the box by unclipRatio * area / perimeter, the rectangle
   walk of the Vatti offset, clamped to the map ( lot 444: the
   distance d of the reference, ON EACH SIDE, where the lot 402
   grew the box by half of it and the 40 % of its own crop paid the
   rest ). */
PdfoBox unclipBox(const PdfoBox& b, int mapW, int mapH) {
  const double area = (double)b.w * b.h;
  const double perimeter = 2.0 * (b.w + b.h);
  if (perimeter <= 0.0) return b;
  const double d = area * kDetUnclipRatio / perimeter;
  const int x = clampInt((int)std::floor(b.x - d), 0, mapW - 1);
  const int y = clampInt((int)std::floor(b.y - d), 0, mapH - 1);
  const int x2 = clampInt((int)std::ceil(b.x + b.w + d), 1, mapW);
  const int y2 = clampInt((int)std::ceil(b.y + b.h + d), 1, mapH);
  PdfoBox out;
  out.x = x;
  out.y = y;
  out.w = x2 - x;
  out.h = y2 - y;
  out.score = b.score;
  return out;
}

/* Groups the boxes into lines by vertical overlap, the lines top
   to bottom, the boxes of a line left to right. */
void sortReadingOrder(std::vector<PdfoBox>& boxes) {
  std::stable_sort(boxes.begin(), boxes.end(),
                   [](const PdfoBox& a, const PdfoBox& b) {
                     return a.y != b.y ? a.y < b.y : a.x < b.x;
                   });
  std::vector<std::vector<PdfoBox>> lines;
  for (const PdfoBox& b : boxes) {
    bool placed = false;
    for (std::vector<PdfoBox>& line : lines) {
      const int ly = line.front().y;
      const int lh = line.front().h;
      if (b.y < ly + lh && b.y + b.h > ly) {
        line.push_back(b);
        placed = true;
        break;
      }
    }
    if (!placed) lines.push_back(std::vector<PdfoBox>(1, b));
  }
  std::stable_sort(lines.begin(), lines.end(),
                   [](const std::vector<PdfoBox>& a,
                      const std::vector<PdfoBox>& b) {
                     return a.front().y < b.front().y;
                   });
  std::vector<PdfoBox> out;
  for (std::vector<PdfoBox>& line : lines) {
    std::stable_sort(line.begin(), line.end(),
                     [](const PdfoBox& a, const PdfoBox& b) {
                       return a.x < b.x;
                     });
    out.insert(out.end(), line.begin(), line.end());
  }
  boxes.swap(out);
}



/* A small physical page keeps one recognition band. The comparison uses
   area, not pixels: rotation and the chosen raster DPI cannot change it. */
bool pageAreaBelow90PercentA5(double widthPt, double heightPt) {
  if (!std::isfinite(widthPt) || !std::isfinite(heightPt) ||
      widthPt <= 0.0 || heightPt <= 0.0) return false;
  const double a5WidthPt = 148.0 * 72.0 / 25.4;
  const double a5HeightPt = 210.0 * 72.0 / 25.4;
  const double area = widthPt * heightPt;
  const double a5Area = a5WidthPt * a5HeightPt;
  return std::isfinite(area) && area < 0.90 * a5Area;
}


/* Physical dimensions of the page currently decoded. Zero means that the
   caller did not provide them; pixel dimensions alone are not used to infer
   an ISO paper format. */
thread_local double gPageWidthPt = 0.0;
thread_local double gPageHeightPt = 0.0;

/* PP-Layout zones of the page currently recognized. The worker sets them
   after the layout inference and the recognition guard clears them on every
   exit, so a failed page can never leak zones into the next one. */
thread_local std::vector<PdfoBox> gLayoutBoxes;

struct PdfoLayoutBoxesReset {
  ~PdfoLayoutBoxesReset() { gLayoutBoxes.clear(); }
};
