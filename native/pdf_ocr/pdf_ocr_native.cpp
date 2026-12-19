/* Lot 402: the native OCR core, the C++ twin of the pure Dart
   pipeline of the lots 335-399. The Dart twins stay the walking
   code of the app until the FFI lot retires them, this core
   answers the audit: the native smoke walks every piece with
   deterministic fakes, the CI compiles and runs it in seconds,
   the slow ONNX smoke leaves the Dart suite. The inference rides
   the two callbacks, the core never links onnxruntime.
   SPDX-License-Identifier: MIT. */
#include "pdf_ocr_native.h"

#include <algorithm>
#include <climits>
#include <cmath>
#include <cstring>
#include <string>
#include <utility>
#include <vector>
#include <cstdio>
#include <exception>

namespace {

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

/* Lot 497: every product that sizes or indexes a native buffer is
   computed in size_t and checked by division BEFORE the multiplication.
   The public lengths stay int for ABI compatibility, so a tensor whose
   element count cannot be represented by the callback is refused too. */
bool pdfoSizeMul(size_t a, size_t b, size_t* out) {
  if (!out || (a != 0 && b > ((size_t)-1) / a)) return false;
  *out = a * b;
  return true;
}

bool pdfoNarrowInt(size_t value, int* out) {
  if (!out || value > (size_t)INT_MAX) return false;
  *out = (int)value;
  return true;
}

/* d0, d1 and d2 are dimensions in ELEMENTS, never bytes. Keeping the
   product under INT_MAX also keeps the legacy int indexes representable. */
bool pdfoTensorLength(int d0, int d1, int d2, size_t* out) {
  if (d0 <= 0 || d1 <= 0 || d2 <= 0) return false;
  size_t n = 0;
  size_t plane = 0;
  int narrowed = 0;
  if (!pdfoSizeMul((size_t)d0, (size_t)d1, &plane) ||
      !pdfoSizeMul(plane, (size_t)d2, &n) ||
      !pdfoNarrowInt(n, &narrowed) || !out) {
    return false;
  }
  *out = n;
  return true;
}

bool pdfoRgbLength(int w, int h, size_t* out) {
  return pdfoTensorLength(w, h, 3, out);
}

bool pdfoCapCovers(int cap, size_t needed) {
  return cap >= 0 && (size_t)cap >= needed;
}

/* The _ex YAML capacity includes the trailing NUL. The bounded walk is
   the only read performed before the legacy parser receives the string. */
bool pdfoCStringWithin(const char* text, int cap) {
  if (!text || cap <= 0) return false;
  for (int i = 0; i < cap; i++) {
    if (text[i] == 0) return true;
  }
  return false;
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

}  // namespace

namespace {

/* lot 492: no exception crosses the C boundary. Every export wraps
   its body in try / catch, and the reason lands here, in a fixed
   buffer: a std::string would allocate during the unwind, and a
   second failure inside the handler would terminate the process
   anyway. thread_local, because two workers are two threads of one
   process. -7 is the internal exception, -1 stays the short buffer,
   -2 the bad argument, -5 the dictionary and -6 the inference. */
thread_local char gPdfoLastError[160] = {0};

void pdfoClearError() { gPdfoLastError[0] = '\0'; }

void pdfoFail(const char* where, const char* what) {
  std::snprintf(gPdfoLastError, sizeof(gPdfoLastError), "%s: %s", where,
                what != nullptr ? what : "unknown exception");
}

} // namespace

PDFO_EXPORT void pdfo_set_rec_max_width(int w) {
  pdfoClearError();
  try {
    setRecFrameCap(w);
  } catch (const std::exception& e) {
    pdfoFail("pdfo_set_rec_max_width", e.what());
  } catch (...) {
    pdfoFail("pdfo_set_rec_max_width", "unknown exception");
  }
}

PDFO_EXPORT int pdfo_rec_max_width(void) {
  pdfoClearError();
  try {
    return gRecMaxWidth;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_rec_max_width", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_rec_max_width", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT void pdfo_set_det_cap(int cap) {
  pdfoClearError();
  try {
    setDetCap(cap);
  } catch (const std::exception& e) {
    pdfoFail("pdfo_set_det_cap", e.what());
  } catch (...) {
    pdfoFail("pdfo_set_det_cap", "unknown exception");
  }
}

PDFO_EXPORT int pdfo_det_cap(void) {
  pdfoClearError();
  try {
    return gDetCap;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_det_cap", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_det_cap", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT int pdfo_dict_size(const char* yml) {
  pdfoClearError();
  try {
    int count = 0;
    if (!pdfoNarrowInt(parseDict(yml).size(), &count)) return -2;
    return count;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_dict_size", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_dict_size", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT int pdfo_dict_entry(const char* yml, int i, char* out, int cap) {
  pdfoClearError();
  try {
    if (!yml || i < 0) return -2;
    const std::vector<std::string> dict = parseDict(yml);
    if ((size_t)i >= dict.size() || cap < 0) return -2;
    const std::string& e = dict[(size_t)i];
    int needed = 0;
    if (!pdfoNarrowInt(e.size(), &needed)) return -2;
    if (!out) return needed;
    if (!pdfoCapCovers(cap, e.size() + 1)) return -1;
    std::memcpy(out, e.data(), e.size());
    out[e.size()] = 0;
    return needed;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_dict_entry", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_dict_entry", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT int pdfo_ctc_decode(const int* idx, int n, const char* yml,
                    char* out, int cap) {
  pdfoClearError();
  try {
    if (!idx || n < 0 || !yml) return -2;
    const std::vector<std::string> dict = loadRecDict(yml);
    std::string buf;
    int prev = -1;
    for (int s = 0; s < n; s++) {
      const int c = idx[s];
      if (c == prev) continue;
      prev = c;
      if (c == 0) continue;
      if (c >= 1 && (size_t)(c - 1) < dict.size()) {
        buf += dict[(size_t)(c - 1)];
      }
    }
    int needed = 0;
    if (cap < 0 || !pdfoNarrowInt(buf.size(), &needed)) return -2;
    if (!out) return needed;
    if (!pdfoCapCovers(cap, buf.size() + 1)) return -1;
    std::memcpy(out, buf.data(), buf.size());
    out[buf.size()] = 0;
    return needed;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_ctc_decode", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_ctc_decode", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT double pdfo_step_confidence(const float* row, int classes) {
  pdfoClearError();
  try {
    if (!row || classes <= 0) return 0.0;
    double maxV = row[0];
    double sum = 0.0;
    for (int c = 0; c < classes; c++) {
      const double v = row[c];
      sum += v;
      if (v > maxV) maxV = v;
    }
    if (sum > 0.5 && sum < 1.5) {
      if (maxV < 0.0) return 0.0;
      if (maxV > 1.0) return 1.0;
      return maxV;
    }
    double esum = 0.0;
    for (int c = 0; c < classes; c++) {
      esum += std::exp((double)row[c] - maxV);
    }
    return 1.0 / esum;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_step_confidence", e.what());
    return -1.0;
  } catch (...) {
    pdfoFail("pdfo_step_confidence", "unknown exception");
    return -1.0;
  }
}

/* lot 443: the confidence of a LINE, the rule of rec_postprocess:
   the mean of the max of the steps the CTC KEEPS, the repeats of
   the greedy path and the blank out. The mean over EVERY step of
   the lot 397 read 0.98 on a line the head had read wrong: the
   blank and the repeated step carry the highest probabilities of
   the row and drowned the characters that decide the text, so the
   filter at 0.5 of the Dart side never dropped anything. */
PDFO_EXPORT double pdfo_line_confidence(const int* idx, int n,
                                        const float* logits, int classes) {
  pdfoClearError();
  try {
    if (!idx || n <= 0 || !logits || classes <= 0) return 0.0;
    double sum = 0.0;
    int kept = 0;
    int prev = -1;
    for (int s = 0; s < n; s++) {
      const int c = idx[s];
      if (c == prev) continue;
      prev = c;
      if (c == 0) continue;
      sum += pdfo_step_confidence(&logits[(size_t)s * classes], classes);
      kept++;
    }
    if (kept <= 0) return 0.0;
    return sum / kept;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_line_confidence", e.what());
    return -1.0;
  } catch (...) {
    pdfoFail("pdfo_line_confidence", "unknown exception");
    return -1.0;
  }
}

PDFO_EXPORT int pdfo_boxes_from_map(const float* map, int mw, int mh,
                        PdfoBox* out, int cap) {
  pdfoClearError();
  try {
    if (!map || mw <= 0 || mh <= 0) return -2;
    std::vector<char> seen((size_t)mw * mh, 0);
    std::vector<PdfoBox> boxes;
    std::vector<size_t> stack;
    for (int y0 = 0; y0 < mh; y0++) {
      if (boxes.size() >= (size_t)kDetMaxCandidates) break;
      for (int x0 = 0; x0 < mw; x0++) {
        const size_t s0 = (size_t)y0 * (size_t)mw + (size_t)x0;
        if (seen[s0] || map[s0] < kDetThreshold) continue;
        if (boxes.size() >= (size_t)kDetMaxCandidates) break;
        stack.clear();
        stack.push_back(s0);
        seen[s0] = 1;
        int minX = x0, maxX = x0, minY = y0, maxY = y0;
        while (!stack.empty()) {
          const size_t s = stack.back();
          stack.pop_back();
          const int x = (int)(s % (size_t)mw);
          const int y = (int)(s / (size_t)mw);
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
          /* lot 444: the EIGHT neighbours of the pixel, the
             connectivity of the findContours of OpenCV that the
             reference walks. Four never join two stems that touch on
             a corner and the thin glyph of a small size then falls
             under kDetMinSide, so the box of a whole word never
             appears. */
          for (int dy = -1; dy <= 1; dy++) {
            const int ny = y + dy;
            if (ny < 0 || ny >= mh) continue;
            for (int dx = -1; dx <= 1; dx++) {
              if (dx == 0 && dy == 0) continue;
              const int nx = x + dx;
              if (nx < 0 || nx >= mw) continue;
              const size_t ns = (size_t)ny * (size_t)mw + (size_t)nx;
              if (seen[ns] || map[ns] < kDetThreshold) continue;
              seen[ns] = 1;
              stack.push_back(ns);
            }
          }
        }
        const int bw = maxX - minX + 1;
        const int bh = maxY - minY + 1;
        if (bw < kDetMinSide || bh < kDetMinSide) continue;
        /* lot 444: the score of the box, the box_score_fast of the
           reference: the mean of the map over the RECTANGLE of the
           component, never over the pixels it covers. A scribble or
           a border touches a tenth of its rectangle, the mean falls
           under kDetBoxThreshold and the box drops, where the mean
           over the pixels of a component always read 0.9 whatever
           the shape of the ink. */
        double boxSum = 0.0;
        for (int y = minY; y <= maxY; y++) {
          const float* row = map + (size_t)y * mw;
          for (int x = minX; x <= maxX; x++) boxSum += row[x];
        }
        const double score = boxSum / ((double)bw * (double)bh);
        if (score < kDetBoxThreshold) continue;
        PdfoBox raw;
        raw.x = minX;
        raw.y = minY;
        raw.w = bw;
        raw.h = bh;
        raw.score = score;
        boxes.push_back(unclipBox(raw, mw, mh));
      }
    }
    sortReadingOrder(boxes);
    int count = 0;
    if (cap < 0 || !pdfoNarrowInt(boxes.size(), &count)) return -2;
    if (!out) return count;
    if (!pdfoCapCovers(cap, boxes.size())) return -1;
    if (!boxes.empty()) {
      std::memcpy(out, boxes.data(), boxes.size() * sizeof(PdfoBox));
    }
    return count;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_boxes_from_map", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_boxes_from_map", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT int pdfo_split_band(const unsigned char* rgb, int w, int h,
                    int cx, int cy, int cw, int ch,
                    PdfoBox* segs, int cap) {
  pdfoClearError();
  try {
    if (!rgb || w <= 0 || h <= 0 || cw <= 0 || ch <= 0) return -2;
    /* the crop rect, clamped the way cropRect walks */
    const int x0 = clampInt(cx, 0, w - 1);
    const int y0 = clampInt(cy, 0, h - 1);
    const int w0 = clampInt(cw, 1, w - x0);
    const int h0 = clampInt(ch, 1, h - y0);
    /* the rows of ink of the crop ( lot 427 ) */
    std::vector<char> rowInk((size_t)h0, 0);
    for (int y = 0; y < h0; y++) {
      for (int x = 0; x < w0; x++) {
        const unsigned char* p =
            rgb + (((size_t)(y0 + y) * w + (x0 + x)) * 3);
        if (p[0] < kRecInkThreshold || p[1] < kRecInkThreshold ||
            p[2] < kRecInkThreshold) {
          rowInk[(size_t)y] = 1;
          break;
        }
      }
    }
    /* lot 427: the printed lines of the crop. The detector answers
       ONE box over two printed lines ( a label and its value on two
       rows, a small block of the header ), and the head then reads a
       single frame carrying both: the columns of the two lines are
       the same columns, the runs cut across them and the chunks
       alternate. The dialog of the 15/12 at 21h39 read "votre
       vendeur Votre vendeur conseil est service EST CHRISTELLE C."
       where the page prints one label per row.
       The rows of ink cut the crop in lines first. The dot of an i,
       the accent of a capital, leave a band far thinner than the
       line under them, a few rows apart: they never cut a line in
       two. */
    std::vector<std::pair<int, int>> bands;
    {
      int s = -1;
      for (int y = 0; y <= h0; y++) {
        const bool inked = y < h0 && rowInk[(size_t)y] != 0;
        if (inked) {
          if (s < 0) s = y;
        } else if (s >= 0) {
          bands.push_back(std::make_pair(s, y - 1));
          s = -1;
        }
      }
      if (bands.empty()) return 0;
      std::vector<std::pair<int, int>> folded;
      for (size_t i = 0; i < bands.size(); i++) {
        if (!folded.empty()) {
          const int prevH = folded.back().second - folded.back().first + 1;
          const int curH = bands[i].second - bands[i].first + 1;
          const int gapRows = bands[i].first - folded.back().second - 1;
          const int tall = prevH > curH ? prevH : curH;
          const int thin = prevH < curH ? prevH : curH;
          /* a dot or an accent: a band at most half of its neighbour,
             closer than one line, or a gap under a quarter of it */
          const bool near = gapRows < tall;
          const bool piece = 2 * thin < tall;
          const bool thinGap = 4 * gapRows < tall;
          if (near && (piece || thinGap)) {
            folded.back().second = bands[i].second;
            continue;
          }
        }
        folded.push_back(bands[i]);
      }
      bands.swap(folded);
    }
    /* the rows every line owns: the middle of the gap it shares with
       its neighbour, the whole crop for a single line, so the frame
       of the lot 399 never moves */
    std::vector<PdfoBox> out;
    for (size_t i = 0; i < bands.size(); i++) {
      const int top =
          (i == 0) ? 0 : (bands[i - 1].second + 1 + bands[i].first) / 2;
      const int bottom =
          (i + 1 == bands.size())
              ? h0
              : (bands[i].second + 1 + bands[i + 1].first) / 2;
      const int bandH = bands[i].second - bands[i].first + 1;
      if (bottom <= top || bandH <= 0) continue;
      /* the column profile of THIS line */
      std::vector<char> ink((size_t)w0, 0);
      for (int y = top; y < bottom; y++) {
        for (int x = 0; x < w0; x++) {
          const unsigned char* p =
              rgb + (((size_t)(y0 + y) * w + (x0 + x)) * 3);
          if (p[0] < kRecInkThreshold || p[1] < kRecInkThreshold ||
              p[2] < kRecInkThreshold) {
            ink[(size_t)x] = 1;
          }
        }
      }
      int gap = (int)std::ceil(bandH * kRecGapRatio);
      if (gap < 1) gap = 1;
      /* the word runs of this line */
      std::vector<int> runStart;
      std::vector<int> runEnd;
      int s = -1;
      int last = -1;
      for (int x = 0; x < w0; x++) {
        if (ink[(size_t)x]) {
          if (s < 0) s = x;
          last = x;
        } else if (s >= 0 && x - last >= gap) {
          runStart.push_back(s);
          runEnd.push_back(last);
          s = -1;
          last = -1;
        }
      }
      if (s >= 0) {
        runStart.push_back(s);
        runEnd.push_back(last);
      }
      if (runStart.empty()) continue;
      /* lot 442: the chunk of a line reaches the width of a frame of
         the head, so a printed line answers ONE segment. The word
         gaps only split again for a head that fell back on the 320
         of the lot 402 ( gRecMaxWidth ), and the ceiling keeps a
         lone word crop whole, where the lot 399 read quotes at score
         1.0. */
      int maxChunk =
          (int)std::floor((double)gRecMaxWidth * bandH / kRecHeight);
      if (maxChunk < 1) maxChunk = 1;
      const int columnGap = (int)std::ceil(bandH * kRecColGapRatio);
      const auto pushChunk = [&](int from, int to) {
        PdfoBox seg;
        seg.x = x0 + runStart[(size_t)from];
        seg.y = y0 + top;
        seg.w = runEnd[(size_t)to] - runStart[(size_t)from] + 1;
        seg.h = bottom - top;
        seg.score = 0.0;
        out.push_back(seg);
      };
      /* lot 428: a run joins the chunk of its line until the frame would
         grow past its aspect, or until the gap before it is a COLUMN */
      int chunkFirst = 0;
      for (int r = 1; r < (int)runStart.size(); r++) {
        const int gapBefore = runStart[(size_t)r] - runEnd[(size_t)r - 1];
        const bool wide =
            runEnd[(size_t)r] - runStart[(size_t)chunkFirst] + 1 > maxChunk;
        if (!wide && gapBefore <= columnGap) continue;
        pushChunk(chunkFirst, r - 1);
        chunkFirst = r;
      }
      pushChunk(chunkFirst, (int)runStart.size() - 1);
    }
    if (!segs) return (int)out.size();
    if (cap < (int)out.size()) return -1;
    if (!out.empty()) {
      std::memcpy(segs, out.data(), out.size() * sizeof(PdfoBox));
    }
    return (int)out.size();
  } catch (const std::exception& e) {
    pdfoFail("pdfo_split_band", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_split_band", "unknown exception");
    return -7;
  }
}

/* lot 424: the preparation of ONE rectangle of the page, the
   detector reads one tile at a time. The whole page call below
   answers the same bytes it always did ( the origin 0,0 and the
   full width and height ), the smoke and the Dart contract of
   the lot 421 never move. */
static int prepDetRect(const unsigned char* rgb, int w, int h, int rx,
                       int ry, int tw, int th, int sideLimit, float* out,
                       int cap, int* pw, int* ph, double* ratio) {
  if (!rgb || w <= 0 || h <= 0 || tw <= 0 || th <= 0) return -2;
  if (sideLimit <= 0) sideLimit = gDetCap;
  /* the DetResizeForTest never shrinks past the cap ( the lot 398 ).
     lot 478: the cap of the SHRINK is the side of the rectangle the
     caller hands over, never the cap of the area. A band of 2480 by
     960 pixels under a 1568 cap of area is 2480 wide, and the old
     line shrank it to 63 % before the tiles had even chosen it: the
     tiler bounds the area, the prep obeys the rectangle it is given,
     so a band lands on the model at its native resolution. The whole
     page call of pdfo_prep_det still passes the cap, its contract
     never moves. */
  double r = (tw >= th) ? (double)sideLimit / tw : (double)sideLimit / th;
  if (r > 1.0) r = 1.0;
  /* lot 445: the other half of the DetResizeForTest, the one that
     GROWS. The reference scales a page whose shorter side stands
     under the 736 of its limit_side_len ( the limit_type min of the
     yml ) and never past the 4000 of its max_side_limit, so a photo
     of a page at 600 by 800 pixels, a scan at 100 dpi, read the
     glyphs at the size the head of the detector was trained for.
     The page that passes the 1568 of the cap keeps its resolution
     and its tiles ( lot 424 ) : the reference would SHRINK it to
     the 736, which loses more than it gains, and the tiles of this
     core already read the small print a 300 dpi page carries. */
  if (tw == w && th == h) {
    const int shortSide = tw < th ? tw : th;
    const int longSide = tw < th ? th : tw;
    if (shortSide < kDetMinSideLen) {
      double grow = (double)kDetMinSideLen / shortSide;
      if ((double)longSide * grow > (double)kDetLongLimit) {
        grow = (double)kDetLongLimit / longSide;
      }
      if (grow > 1.0 && grow > r) r = grow;
    }
  }
  const int sideCap = r > 1.0 ? kDetLongLimit : sideLimit;
  const int rw = clampInt(dartRound(tw * r), 1, sideCap);
  const int rh = clampInt(dartRound(th * r), 1, sideCap);
  const int pW = (rw + kDetMultiple - 1) / kDetMultiple * kDetMultiple;
  const int pH = (rh + kDetMultiple - 1) / kDetMultiple * kDetMultiple;
  if (pw) *pw = pW;
  if (ph) *ph = pH;
  if (ratio) *ratio = r;
  size_t detLength = 0;
  int need = 0;
  if (!pdfoTensorLength(3, pW, pH, &detLength) ||
      !pdfoNarrowInt(detLength, &need) || cap < 0) {
    return -2;
  }
  if (!out) return need;
  if (!pdfoCapCovers(cap, detLength)) return -1;
  const size_t plane = detLength / 3;
  for (int y = 0; y < pH; y++) {
    for (int x = 0; x < pW; x++) {
      double rr = 0.0, gg = 0.0, bb = 0.0;
      if (x < rw && y < rh) {
        sampleBilinear(rgb, w, h,
                       rx + (x + 0.5) * (double)tw / rw - 0.5,
                       ry + (y + 0.5) * (double)th / rh - 0.5, rr, gg, bb);
      }
      normalizePixel(rr, gg, bb, out, plane, (size_t)y * pW + x);
    }
  }
  return need;
}

PDFO_EXPORT int pdfo_prep_det(const unsigned char* rgb, int w, int h,
                              float* out, int cap, int* pw, int* ph,
                              double* ratio) {
  pdfoClearError();
  try {
    return prepDetRect(rgb, w, h, 0, 0, w, h, gDetCap, out, cap, pw, ph,
                       ratio);
  } catch (const std::exception& e) {
    pdfoFail("pdfo_prep_det", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_prep_det", "unknown exception");
    return -7;
  }
}

/* lot 478: the grid of the detector over one page. The reference
   never cuts a page: it bounds its LONG side ( max_side_limit, the
   4000 of the det yml ) and hands the whole image to the model, so
   an A4 at 300 dpi asks ONE inference of 2496 by 3520 pixels, 8.79
   megapixels. That input does not fit in the memory of the machine
   the lot 476 probe ran on ( 2496 by 2496, 6.23 megapixels, was
   refused: "ReorderInput ... bad allocation" ), so we cut the page,
   and we cut it where the text does not run: in BANDS of the full
   width, because a printed line is wide and flat. A band keeps a
   line whole as long as the line stands under the seam of 96
   pixels, and consecutive bands always share kTileOverlap, so every
   line shorter than the seam sits whole in at least one band. */
struct DetGrid {
  int ex; /* the width of a band, in pixels of the page */
  int ey; /* its height, in pixels of the page */
  int cols;
  int rows;
};

/* how many bands an axis wants: the first one covers its extent,
   every next one steps back by the seam, so the last one lands on
   the edge of the page */
int axisCount(int size, int extent) {
  if (size <= extent) return 1;
  const int step = extent - kTileOverlap;
  if (step <= 0) return 1;
  return (size - kTileOverlap + step - 1) / step;
}

/* the bands of an axis share their seams evenly: the first starts
   at 0, the last ends on the size, the ones between land at their
   share of what the extent leaves over */
int axisStart(int i, int n, int size, int extent) {
  if (n <= 1 || size <= extent) return 0;
  const int s = dartRound((double)i * (size - extent) / (n - 1));
  return clampInt(s, 0, size - extent);
}

int axisLen(int start, int size, int extent) {
  return clampInt(extent, 1, size - start);
}

/* lot 478: the two extents of one page, from the AREA of the cap and
   the width of the page. The width takes all the room the reference
   would give it ( the page, or the max_side_limit of 4000 ), the
   height takes what the area leaves of that width, rounded DOWN to
   a multiple of 32 so the detector never reads a band of black
   padding on its own height. Measured on the pages of the probe: an
   A4 at 300 dpi ( 2480 by 3507 ) answers 2480 by 960, one column
   and four bands, 9.5 megapixels instead of the 14.8 of the six
   square tiles, and the line of 1713 pixels of the invoice now sits
   in ONE band. */
static int axisExtent(int size) {
  /* the page keeps itself while the reference would keep it: its own
     size under the max_side_limit of 4000, or a sliver over it that
     no seam would ever separate ( a 4050 pixel page stays one piece,
     two pieces of 4000 would see 3040 pixels twice ) */
  if (size <= kDetLongLimit) return size;
  if (size - kDetLongLimit <= kTileOverlap) return size;
  /* a page wider or taller than the 4000 of the reference: its pieces
     share it EVENLY, they never each take the 4000. A 4960 pixel page
     would otherwise answer two bands of 4000 starting on the 0 and
     the 960, so 3040 of its pixels would land on the model twice,
     and a 600 dpi A4 costs 68 megapixels of inference instead of the
     44 of this rule ( 2528 pixels of band, 2 columns, 18 bands ) */
  long n = 2;
  while ((long)size + (long)(n - 1) * kTileOverlap >
         (long)n * kDetLongLimit) {
    n++;
  }
  long e = ((long)size + (long)(n - 1) * kTileOverlap + (n - 1)) / n;
  if (e > kDetLongLimit) e = kDetLongLimit;
  return (int)e;
}

DetGrid detGrid(int w, int h) {
  DetGrid g;
  const long budget = (long)gDetCap * (long)gDetCap;
  g.ex = axisExtent(w);
  g.ey = axisExtent(h);
  if ((long)g.ex * (long)g.ey > budget) {
    long band = budget / (long)g.ex;
    band = (band / kDetMultiple) * kDetMultiple;
    if (band < kDetMinBand) band = kDetMinBand;
    if (band < (long)g.ey) g.ey = (int)band;
  }
  /* a sliver over the area keeps the page whole, the way a sliver
     over the 4000 of the side does: a 2480 by 1010 page would
     otherwise answer two bands that see 96 % of the same ink */
  if (h > g.ey && h - g.ey <= kTileOverlap) g.ey = h;
  g.cols = axisCount(w, g.ex);
  g.rows = axisCount(h, g.ey);
  return g;
}

/* the side the preparation must obey: every rectangle the grid hands
   over stands under it on both axes, so its ratio lands on 1.0 and
   the band reaches the model at the resolution of the page */
int gridSide(const DetGrid& g) { return g.ex > g.ey ? g.ex : g.ey; }

/* lot 425: the tiles OVERLAP by design ( 656 pixels on the width of
   a 300 dpi A4, 598 on its height ), so the words sitting on a seam
   answer in two or three tiles. The lot 424 tried to spot the twins
   by their centre and their size within ten pixels: it never matched,
   because two tiles disagree by tens of pixels on the ends of a wide
   line while covering 95 % of the same ink, and the page came back
   with the words of every seam twice ( the dialog of the 15/12 at
   20h31 reads "RUE RUE ARMAND ARMA NUMES"; 190 boxes on the invoice
   against 139 before the tiling, 348 on the contract against 228, and
   348 is 1.53 times 228, which is the share of the page two tiles
   cover at once ).
   This fix does not guess: every axis SPLITS the page at the middle
   of its seams, one cell per tile, half open intervals, the page
   partitioned. A box belongs to the tile whose cell holds its centre,
   so a word has exactly one owner and the text layer cannot carry it
   twice, whatever the two tiles answered. Measured on a 2480 by 3507
   page: two columns, one boundary at 1240; three rows, the boundaries
   at 1269 and 2238. lot 478 moves the extents the rule reads, never
   the rule: the same A4 at 300 dpi now answers ONE band column and
   four bands of 960 pixels, so the boundaries fall on the 904, the
   1751 and the 2599. */
int axisCellStart(int i, int n, int size, int extent) {
  if (i <= 0) return 0;
  const int seam =
      axisStart(i - 1, n, size, extent) + extent +
      axisStart(i, n, size, extent);
  return seam / 2;
}

int axisCellEnd(int i, int n, int size, int extent) {
  if (i >= n - 1) return size;
  const int seam =
      axisStart(i, n, size, extent) + extent +
      axisStart(i + 1, n, size, extent);
  return seam / 2;
}

/* the ink the two boxes share, in pixels of the page */
long boxIntersection(const PdfoBox& a, const PdfoBox& b) {
  const long ax2 = (long)a.x + a.w;
  const long ay2 = (long)a.y + a.h;
  const long bx2 = (long)b.x + b.w;
  const long by2 = (long)b.y + b.h;
  const long ix = (ax2 < bx2 ? ax2 : bx2) - (a.x > b.x ? a.x : b.x);
  const long iy = (ay2 < by2 ? ay2 : by2) - (a.y > b.y ? a.y : b.y);
  if (ix <= 0 || iy <= 0) return 0;
  return ix * iy;
}

/* the same ink twice: half of the union, or the bigger box swallowing
   the smaller one at the same height ( a line and one of its words ),
   never two lines of different heights ( a box the detector merged
   over two lines must not swallow the lines it covers ) */
bool sameInk(const PdfoBox& a, const PdfoBox& b) {
  const long inter = boxIntersection(a, b);
  if (inter <= 0) return false;
  const double sa = (double)a.w * a.h;
  const double sb = (double)b.w * b.h;
  const double uni = sa + sb - (double)inter;
  if (uni > 0.0 && (double)inter / uni >= kTileSameIou) return true;
  const double small = sa < sb ? sa : sb;
  if (small <= 0.0) return false;
  const double ratio =
      a.h > b.h ? (double)a.h / b.h : (double)b.h / a.h;
  return ratio <= kTileSameHeight && (double)inter / small >= kTileSwallow;
}

/* lot 426: two boxes sit on the same printed line when their
   vertical bands coincide at 70 % of the smaller height */
bool sameBand(const PdfoBox& a, const PdfoBox& b) {
  const int top = a.y > b.y ? a.y : b.y;
  const int bottom =
      (a.y + a.h) < (b.y + b.h) ? (a.y + a.h) : (b.y + b.h);
  const int common = bottom - top;
  if (common <= 0) return false;
  const int small = a.h < b.h ? a.h : b.h;
  if (small <= 0) return false;
  const double ratio = a.h > b.h ? (double)a.h / b.h : (double)b.h / a.h;
  if (ratio > kTileSameHeight) return false;
  return (double)common / small >= kTileBandShare;
}

/* the rectangle that covers both boxes, the sharper score of the two */
PdfoBox unionBox(const PdfoBox& a, const PdfoBox& b) {
  const int x0 = a.x < b.x ? a.x : b.x;
  const int y0 = a.y < b.y ? a.y : b.y;
  const int x1 = (a.x + a.w) > (b.x + b.w) ? (a.x + a.w) : (b.x + b.w);
  const int y1 = (a.y + a.h) > (b.y + b.h) ? (a.y + a.h) : (b.y + b.h);
  PdfoBox out;
  out.x = x0;
  out.y = y0;
  out.w = x1 - x0;
  out.h = y1 - y0;
  out.score = a.score > b.score ? a.score : b.score;
  return out;
}

/* the detection of the whole page, tile by tile: every tile lands
   on the detector at its own resolution, its ratio brings the
   boxes back to the pixels of the page ( the space the crops and
   the bands below have always walked ). Every box then goes to the
   cell of its centre, one owner and never two ( lot 425 ), and the
   copy the cell refuses still reaches the line it belongs to when
   that line answers elsewhere ( lot 477 ) */
int detectPage(const unsigned char* rgb, int w, int h, PdfoDetFn det,
               void* detCtx, std::vector<PdfoBox>* boxes) {
  /* lot 478: the grid of the page, bands of its full width, see
     detGrid above */
  const DetGrid grid = detGrid(w, h);
  const int cols = grid.cols;
  const int rows = grid.rows;
  const int side = gridSide(grid);
  /* lot 477: the boxes the cell rule refuses, the pass below reads
     them last. A tile that meets a line only at its own edge answers
     a box whose centre sits in the cell of the NEIGHBOUR, so the cell
     drops the only copy that carries the beginning of the line. */
  std::vector<PdfoBox> deferred;
  /* lot 478: one input and one box list for the whole page, reused
     band after band, never one allocation per band. Lot 481: the
     probability map is BORROWED from the runtime, so no vector of
     pW * pH floats coexists with its output and its activations.
     The memory of ONE inference is the input, the output of the
     runtime and its activations, never the number of bands. */
  std::vector<float> detIn;
  std::vector<PdfoBox> tileBoxes;
  for (int ty = 0; ty < rows; ty++) {
    for (int tx = 0; tx < cols; tx++) {
      const int x0 = axisStart(tx, cols, w, grid.ex);
      const int y0 = axisStart(ty, rows, h, grid.ey);
      const int tw = axisLen(x0, w, grid.ex);
      const int th = axisLen(y0, h, grid.ey);
      int pW = 0;
      int pH = 0;
      double ratio = 1.0;
      const int detNeed = prepDetRect(rgb, w, h, x0, y0, tw, th, side,
                                      nullptr, 0, &pW, &pH, &ratio);
      if (detNeed <= 0) return -2;
      detIn.resize((size_t)detNeed);
      if (prepDetRect(rgb, w, h, x0, y0, tw, th, side, detIn.data(), detNeed,
                      &pW, &pH, &ratio) != detNeed) {
        return -2;
      }
      const float* prob = nullptr;
      int probLength = 0;
      int mW = 0;
      int mH = 0;
      size_t probNeeded = 0;
      const bool probShape = pdfoTensorLength(pW, pH, 1, &probNeeded);
      if (det(detCtx, detIn.data(), pW, pH, &prob, &probLength,
              &mW, &mH) != 0 ||
          mW != pW || mH != pH || prob == nullptr || !probShape ||
          probLength < 0 || (size_t)probLength != probNeeded) {
        return -3;
      }
      const int boxNeed =
          pdfo_boxes_from_map_ex(prob, pW, pH, probLength, nullptr, 0);
      if (boxNeed < 0) return -2;
      tileBoxes.resize((size_t)boxNeed);
      if (boxNeed > 0 && pdfo_boxes_from_map_ex(prob, pW, pH, probLength,
                                             tileBoxes.data(),
                                             boxNeed) != boxNeed) {
        return -2;
      }
      /* lot 425: the cell of this tile, the half open rectangle the
         page gives it; a word belongs to the tile whose cell holds
         its centre, so a seam answers once whatever the two tiles
         saw */
      const int cellX0 = axisCellStart(tx, cols, w, grid.ex);
      const int cellX1 = axisCellEnd(tx, cols, w, grid.ex);
      const int cellY0 = axisCellStart(ty, rows, h, grid.ey);
      const int cellY1 = axisCellEnd(ty, rows, h, grid.ey);
      for (int bi = 0; bi < boxNeed; bi++) {
        const PdfoBox& b = tileBoxes[(size_t)bi];
        PdfoBox page;
        page.x = dartRound(b.x / ratio) + x0;
        page.y = dartRound(b.y / ratio) + y0;
        page.w = dartRound(b.w / ratio);
        page.h = dartRound(b.h / ratio);
        page.score = b.score;
        if (page.w <= 0 || page.h <= 0) continue;
        const int cx = page.x + page.w / 2;
        const int cy = page.y + page.h / 2;
        if (cx < cellX0 || cx >= cellX1 || cy < cellY0 || cy >= cellY1) {
          /* lot 477: the owner of the centre may be the tile that CUT
             this box. The copy is kept aside, the pass below merges it
             into the box of its line when one exists, and drops it the
             way the cell rule always dropped it when none does: the
             page never carries the ink twice either way. */
          deferred.push_back(page);
          continue;
        }
        bool twin = false;
        for (PdfoBox& kept : *boxes) {
          if (!sameInk(kept, page)) continue;
          if (page.score > kept.score) kept = page;
          twin = true;
          break;
        }
        if (!twin) boxes->push_back(page);
      }
    }
  }
  /* lot 477: a box the cell refused goes back to the line it belongs
     to. The first measure of the lot 476 read the invoice of the
     12/01/19 ( 2480 by 3503 pixels, 300 dpi, cap 1568 ) and showed
     where the cell rule bites: two columns, the second tile starting
     on the 912, three rows starting on the 0, the 970 and the 1939,
     the cells ending on the 1240, the 1269 and the 2238. The line
     "Notre technicien effectuera le metre le 28/01/19 entre 09:00 et
     11:00" runs from the 196 to the 1909, the line "Metre valable
     pour une installation effectuee par nos soins" from the 199 to
     the 1686: neither fits in the 1568 of a tile, so the tile of the
     column 0 answers the beginning of the line and the tile of the
     column 1 answers the end of it, and the two copies carry their
     centre inside the cell of the column 1. The cell kept the end of
     the line and threw the beginning away: the dialog read "e metre
     le 28/01/19 entre 09:00 et 11:00" and "lation effectuee par nos
     soins", seven words of the layer lost and one word mutilated,
     measured at 311 words of the 350 of the layer before this pass.
     The two copies of one line share the band and the ink: the union
     of them carries the line whole and the rec reads it ONCE. A box
     the cell refused with no partner is still dropped the way the
     cell rule always dropped it: nothing of the page enters twice. */
  for (const PdfoBox& lost : deferred) {
    for (PdfoBox& kept : *boxes) {
      if (!sameBand(kept, lost)) continue;
      if (boxIntersection(kept, lost) <= 0) continue;
      kept = unionBox(kept, lost);
      break;
    }
  }
  /* lot 426: the same printed line answered twice, each tile cutting
     it at its own place, leaves two PARTIAL boxes whose centres fall
     in two cells and whose halves cover a third of each other: the
     cell of a centre and the union of the lot 425 see neither. They
     overlap, they sit on the same band, so they are one line and
     their union is the box. The sweep restarts on every merge, the
     union may catch a box the first pass had left behind. */
  bool again = true;
  while (again) {
    again = false;
    for (std::vector<PdfoBox>::iterator i = boxes->begin();
         i != boxes->end() && !again; ++i) {
      for (std::vector<PdfoBox>::iterator j = i + 1; j != boxes->end();
           ++j) {
        if (!sameBand(*i, *j)) continue;
        if (boxIntersection(*i, *j) <= 0) continue;
        *i = unionBox(*i, *j);
        boxes->erase(j);
        again = true;
        break;
      }
    }
  }
  /* the tiles answer tile after tile, the text layer reads the page
     top to bottom and left to right ( lot 425 ) */
  sortReadingOrder(*boxes);
  return 0;
}

PDFO_EXPORT int pdfo_prep_rec(const unsigned char* rgb, int w, int h,
                  int cx, int cy, int cw, int ch,
                  float* out, int cap, int* recW) {
  pdfoClearError();
  try {
    if (!rgb || w <= 0 || h <= 0 || cw <= 0 || ch <= 0) return -2;
    const int x0 = clampInt(cx, 0, w - 1);
    const int y0 = clampInt(cy, 0, h - 1);
    const int w0 = clampInt(cw, 1, w - x0);
    const int h0 = clampInt(ch, 1, h - y0);
    /* lot 442: the frame IS the line, its width the one the ratio of
       the crop asks for, never a fixed grid that squeezed a line of
       nine hundred pixels into 320 columns. Lot 467 walks
       resize_norm_img of Paddle to the letter: max_wh_ratio starts at
       rec_image_shape[2] / rec_image_shape[1], the 320 / 48 of the
       training, so the width never falls UNDER 320 and a short line
       sits at the LEFT of the frame, the rest of it the np.zeros pad
       of the reference. That pad is a 0.0 in the -1..1 scale of the
       head, never the -1 of the ink: it reads as a blank, not as a
       glyph. imgW = int( imgH * ratio ) truncates like the Python
       one, resized_w = ceil( imgH * w0 / h0 ) bounds the columns the
       crop really fills. The cap of gRecMaxWidth bounds the memory
       of one frame. */
    const double ratio = (double)w0 / (double)h0;
    /* Lot 497: clamp in double BEFORE any floating-to-int conversion.
       A degenerate but representable crop can ask a ratio far beyond
       INT_MAX; the old cast was undefined before clampInt could run. */
    const double natural = (double)kRecHeight * ratio;
    const double bounded = natural > (double)gRecMaxWidth
        ? (double)gRecMaxWidth
        : natural;
    int rec = (int)bounded;
    if (rec < kRecMaxWidth) rec = kRecMaxWidth;
    rec = clampInt(rec, 1, gRecMaxWidth);
    const double usedNatural = std::ceil(natural);
    const int used = usedNatural >= (double)rec
        ? rec
        : (usedNatural <= 1.0 ? 1 : (int)usedNatural);
    if (recW) *recW = rec;
    size_t frameLength = 0;
    int need = 0;
    if (!pdfoTensorLength(3, rec, kRecHeight, &frameLength) ||
        !pdfoNarrowInt(frameLength, &need) || cap < 0) {
      return -2;
    }
    if (!out) return need;
    if (!pdfoCapCovers(cap, frameLength)) return -1;
    const size_t plane = frameLength / 3;
    for (int y = 0; y < kRecHeight; y++) {
      for (int x = 0; x < rec; x++) {
        const size_t i = (size_t)y * rec + x;
        if (x >= used) {
          out[i] = 0.0f;
          out[plane + i] = 0.0f;
          out[2 * plane + i] = 0.0f;
          continue;
        }
        double rr = 0.0, gg = 0.0, bb = 0.0;
        sampleBilinear(rgb, w, h,
                       x0 + (x + 0.5) * (double)w0 / used - 0.5,
                       y0 + (y + 0.5) * (double)h0 / kRecHeight - 0.5,
                       rr, gg, bb);
        normalizeRecPixel(rr, gg, bb, out, plane, i);
      }
    }
    return need;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_prep_rec", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_prep_rec", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT int pdfo_recognize_rgb(const unsigned char* rgb, int w, int h,
                       const char* yml,
                       PdfoDetFn det, void* detCtx,
                       PdfoRecFn rec, void* recCtx,
                       PdfoWord* words, int wordsCap,
                       char* textBuf, int textCap,
                       int* wordsNeeded, int* textNeeded) {
  pdfoClearError();
  try {
    if (wordsNeeded) *wordsNeeded = 0;
    if (textNeeded) *textNeeded = 0;
    if (!rgb || w <= 0 || h <= 0 || !yml || !det || !rec) return -2;
    const std::vector<std::string> dict = loadRecDict(yml);
    if (dict.size() <= 1) return -5;
    /* lot 446: a fallback of the frame never outlives the page */
    const RecCapGuard recCapGuard;
    (void)recCapGuard;
    /* lot 424: the detection walks the page in tiles, the boxes
       come back in the pixels of the page */
    std::vector<PdfoBox> boxes;
    const int detEnd = detectPage(rgb, w, h, det, detCtx, &boxes);
    if (detEnd != 0) return detEnd;
    /* every box answers its words */
    std::vector<PdfoWord> outWords;
    std::string text;
    std::vector<float> recFrame;
    std::vector<int> idx;
    for (const PdfoBox& b : boxes) {
      /* lot 442: the unclip of pdfo_boxes_from_map already grew the
         box by the distance the DB postprocess gives its polygon
         ( kDetUnclipRatio ), so the crop IS the box. The 40 % above
         and below and the 30 % on the sides of the lot 398 read the
         glyphs through a frame twice too tall: the band of a line 21
         pixels high stood 59 pixels, more white than ink, and the
         head lost the small characters. */
      const int cx = clampInt(b.x, 0, w - 1);
      const int cy = clampInt(b.y, 0, h - 1);
      const int cw = clampInt(b.w, 1, w - cx);
      const int chh = clampInt(b.h, 1, h - cy);
      /* lot 442: a callback that refuses the natural width of the
         line ( a model exported on a fixed 320 ) answers its old
         frame from now on. The splitter walks again for this box and
         the marks drop what the wide attempt had written. */
      const size_t wordsMark = outWords.size();
      const size_t textMark = text.size();
      for (int attempt = 0; attempt < 2; attempt++) {
        const int segNeed =
            pdfo_split_band(rgb, w, h, cx, cy, cw, chh, nullptr, 0);
        if (segNeed < 0) return -2;
        if (segNeed == 0) break;
        std::vector<PdfoBox> segs((size_t)segNeed);
        if (pdfo_split_band(rgb, w, h, cx, cy, cw, chh, segs.data(),
                            segNeed) != segNeed) {
          return -2;
        }
        bool refused = false;
        for (const PdfoBox& seg : segs) {
          int recW = 0;
          const int frameNeed =
              pdfo_prep_rec(rgb, w, h, seg.x, seg.y, seg.w, seg.h, nullptr,
                            0, &recW);
          if (frameNeed <= 0) return -2;
          if (recFrame.size() < (size_t)frameNeed) {
            recFrame.resize((size_t)frameNeed);
          }
          if (pdfo_prep_rec(rgb, w, h, seg.x, seg.y, seg.w, seg.h,
                            recFrame.data(), frameNeed, &recW) !=
              frameNeed) {
            return -2;
          }
          /* lot 481: the head owns its output tensor. The callback
             lends its pointer, its length and the real shape, so the
             steps and the classes need no cap and no retry. The session
             keeps the tensor alive while this line decodes and releases
             it before the next inference. */
          const float* logits = nullptr;
          int logitsLength = 0;
          int steps = 0;
          int classes = 0;
          /* lot 483: diagnostic metadata only. It describes the crop
             and the attempt; it never changes preprocessing or decoding. */
          PdfoRecTrace trace;
          trace.x = seg.x;
          trace.y = seg.y;
          trace.w = seg.w;
          trace.h = seg.h;
          trace.attempt = attempt;
          trace.fallback = (gRecMaxWidth == kRecMaxWidth) ? 1 : 0;
          const int code = rec(recCtx, recFrame.data(), recW, kRecHeight,
                               &logits, &logitsLength, &steps, &classes, &trace);
          size_t logitsNeeded = 0;
          const bool logitsShape =
              pdfoTensorLength(steps, classes, 1, &logitsNeeded);
          const bool lineRead =
              code == 0 && logits != nullptr && logitsShape &&
              logitsLength >= 0 && (size_t)logitsLength == logitsNeeded;
          if (!lineRead) {
            /* lot 482: only the explicit width refusal may lower the
               frame. A runtime error or a malformed output is not a
               narrow model: hiding it behind the 320 fallback dropped
               words while the page still answered success, and the
               lower cap could spoil every following line. */
            /* -1 belongs to the short output buffers of the Dart
               caller. A callback must never trigger that retry. */
            if (code != 4) return code < 0 && code != -1 ? code : -6;
            refused = true;
            break;
          }
          /* the argmax of every step */
          idx.assign((size_t)steps, 0);
          for (int st = 0; st < steps; st++) {
            const float* row = &logits[(size_t)st * classes];
            int best = 0;
            float bestV = row[0];
            for (int c = 1; c < classes; c++) {
              const float v = row[c];
              if (v > bestV) {
                bestV = v;
                best = c;
              }
            }
            idx[(size_t)st] = best;
          }
          /* the greedy CTC over the dictionary */
          std::string word;
          int prev = -1;
          for (int st = 0; st < steps; st++) {
            const int c = idx[(size_t)st];
            if (c == prev) continue;
            prev = c;
            if (c == 0) continue;
            if (c >= 1 && (size_t)(c - 1) < dict.size()) {
              word += dict[(size_t)(c - 1)];
            }
          }
          if (word.empty()) continue;
          PdfoWord wordOut;
          /* lot 421: the segments already carry ABSOLUTE page
             coordinates ( pdfo_split_band adds the clamped x0 / y0 of
             its crop ), the old `px + ( seg.x - cx )` added the crop
             offset a SECOND time and slid every word of a box that
             hugs the left or the top edge to the left or up ( px < 0
             clamps cx to 0, the difference is then negative ) */
          wordOut.x = seg.x;
          wordOut.y = seg.y;
          wordOut.w = seg.w;
          wordOut.h = seg.h;
          /* lot 443: the score of the line reads the characters the
             CTC kept, never the blanks between them */
          wordOut.score = pdfo_line_confidence_ex(
              idx.data(), steps, steps, logits, classes, logitsLength);
          int textOff = 0;
          int textLen = 0;
          if (!pdfoNarrowInt(text.size(), &textOff) ||
