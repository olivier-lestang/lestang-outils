/* Lot 620: layout analysis, pure geometry and one injected
   inference. See pdf_ocr_layout.h for the contracts. The RGB
   source is never modified and no exception crosses. */
#include "pdf_ocr_layout.h"

#include <algorithm>
#include <chrono>
#include <cmath>
#include <vector>

namespace pdfo_layout {
namespace {

const double kCubicA = -0.75;
const double kMean[3] = {0.485, 0.456, 0.406};
const double kStd[3] = {0.229, 0.224, 0.225};

struct Region {
  double left;
  double top;
  double right;
  double bottom;
};

bool positive(const Region& r) {
  return r.right > r.left && r.bottom > r.top;
}

double nowMs() {
  return std::chrono::duration<double, std::milli>(
             std::chrono::steady_clock::now().time_since_epoch())
      .count();
}

}  // namespace

Options defaultOptions() { return Options(); }

bool validOptions(const Options& options) {
  return options.scoreThreshold >= 0.0 && options.scoreThreshold <= 1.0 &&
         options.keepTopK >= 1 && options.keepTopK <= kMaxBlocks &&
         options.minRegionWidth >= 0.0 && options.minRegionHeight >= 0.0;
}

double cubicWeight(double x) {
  x = std::fabs(x);
  if (x < 1.0) {
    return (kCubicA + 2.0) * x * x * x - (kCubicA + 3.0) * x * x + 1.0;
  }
  if (x < 2.0) {
    return kCubicA * x * x * x - 5.0 * kCubicA * x * x +
           8.0 * kCubicA * x - 4.0 * kCubicA;
  }
  return 0.0;
}

int preprocessRgb(const unsigned char* rgb, int width, int height,
                  int channels, float* outChw, float* outScaleFactor) {
  if (rgb == NULL || outChw == NULL || outScaleFactor == NULL ||
      width <= 0 || height <= 0 || (channels != 3 && channels != 4)) {
    return PDFO_LAYOUT_INVALID_ARGUMENT;
  }
  const double scaleX = static_cast<double>(width) / kSide;
  const double scaleY = static_cast<double>(height) / kSide;
  outScaleFactor[0] = static_cast<float>(kSide / static_cast<double>(height));
  outScaleFactor[1] = static_cast<float>(kSide / static_cast<double>(width));

  std::vector<float> plane(kSide * kSide, 0.0f);
  std::vector<float> weightsX(kSide * 4);
  std::vector<int> indicesX(kSide * 4);
  std::vector<float> weightsY(kSide * 4);
  std::vector<int> indicesY(kSide * 4);

  for (int oy = 0; oy < kSide; ++oy) {
    const double sy = (oy + 0.5) * scaleY - 0.5;
    const int iy = static_cast<int>(std::floor(sy));
    const double fy = sy - iy;
    for (int k = 0; k < 4; ++k) {
      weightsY[oy * 4 + k] = static_cast<float>(cubicWeight(fy - (k - 1)));
      int index = iy + (k - 1);
      index = std::max(0, std::min(height - 1, index));
      indicesY[oy * 4 + k] = index;
    }
  }
  for (int ox = 0; ox < kSide; ++ox) {
    const double sx = (ox + 0.5) * scaleX - 0.5;
    const int ix = static_cast<int>(std::floor(sx));
    const double fx = sx - ix;
    for (int k = 0; k < 4; ++k) {
      weightsX[ox * 4 + k] = static_cast<float>(cubicWeight(fx - (k - 1)));
      int index = ix + (k - 1);
      index = std::max(0, std::min(width - 1, index));
      indicesX[ox * 4 + k] = index;
    }
  }

  for (int c = 0; c < 3; ++c) {
    std::fill(plane.begin(), plane.end(), 0.0f);
    for (int oy = 0; oy < kSide; ++oy) {
      for (int ox = 0; ox < kSide; ++ox) {
        double sum = 0.0;
        for (int ky = 0; ky < 4; ++ky) {
          const int sy = indicesY[oy * 4 + ky];
          const double wy = weightsY[oy * 4 + ky];
          for (int kx = 0; kx < 4; ++kx) {
            const int sx = indicesX[ox * 4 + kx];
            const double w =
                wy * weightsX[ox * 4 + kx];
            sum += w * rgb[(sy * width + sx) * channels + c];
          }
        }
        plane[oy * kSide + ox] = static_cast<float>(sum);
      }
    }
    const double inv = 1.0 / (255.0 * kStd[c]);
    const double shift = kMean[c] / kStd[c];
    float* out = outChw + c * kSide * kSide;
    for (int i = 0; i < kSide * kSide; ++i) {
      out[i] = static_cast<float>(plane[i] * inv - shift);
    }
  }
  return PDFO_LAYOUT_OK;
}

int parseBoxes(const float* data, int length, int pageWidth,
               int pageHeight, const Options& options,
               PdfoLayoutBlock* out, int outCap) {
  if (data == NULL || length < 0 || length % 6 != 0 || pageWidth <= 0 ||
      pageHeight <= 0 || !validOptions(options) || outCap < 0 ||
      (out == NULL && outCap > 0)) {
    return PDFO_LAYOUT_INVALID_ARGUMENT;
  }
  std::vector<PdfoLayoutBlock> kept;
  const int rows = length / 6;
  for (int i = 0; i < rows; ++i) {
    const float* row = data + i * 6;
    const double score = row[1];
    if (!std::isfinite(row[0]) || !std::isfinite(score) ||
        !std::isfinite(row[2]) || !std::isfinite(row[3]) ||
        !std::isfinite(row[4]) || !std::isfinite(row[5]) ||
        !(score >= options.scoreThreshold)) {
      continue;
    }
    PdfoLayoutBlock block;
    block.classId = static_cast<int>(row[0] + 0.5f);
    block.score = score;
    block.left = std::max(0.0, std::min(
                                   static_cast<double>(pageWidth),
                                   static_cast<double>(row[2])));
    block.top = std::max(0.0, std::min(
                                  static_cast<double>(pageHeight),
                                  static_cast<double>(row[3])));
    block.right = std::max(0.0, std::min(
                                    static_cast<double>(pageWidth),
                                    static_cast<double>(row[4])));
    block.bottom = std::max(0.0, std::min(
                                     static_cast<double>(pageHeight),
                                     static_cast<double>(row[5])));
    if (!positive(Region{block.left, block.top, block.right, block.bottom})) {
      continue;
    }
    kept.push_back(block);
  }
  std::stable_sort(kept.begin(), kept.end(),
                   [](const PdfoLayoutBlock& a, const PdfoLayoutBlock& b) {
                     return a.score > b.score;
                   });
  if (static_cast<int>(kept.size()) > options.keepTopK) {
    kept.resize(options.keepTopK);
  }
  const int needed = static_cast<int>(kept.size());
  if (needed > outCap) {
    return needed;
  }
  for (int i = 0; i < needed; ++i) {
    out[i] = kept[i];
  }
  return needed;
}

int subtract(const PdfoLayoutRegion& rect, const PdfoLayoutBlock& block,
             PdfoLayoutRegion* out, int outCap) {
  if (out == NULL || outCap < 0) {
    return PDFO_LAYOUT_INVALID_ARGUMENT;
  }
  Region r{rect.left, rect.top, rect.right, rect.bottom};
  Region b{block.left, block.top, block.right, block.bottom};
  const Region inter{std::max(r.left, b.left), std::max(r.top, b.top),
                     std::min(r.right, b.right),
                     std::min(r.bottom, b.bottom)};
  if (!positive(inter) || !positive(r)) {
    if (outCap < 1) {
      return 1;
    }
    out[0] = rect;
    return 1;
  }
  PdfoLayoutRegion pieces[4];
  int count = 0;
  const Region strips[4] = {
      {r.left, r.top, r.right, inter.top},
      {r.left, inter.bottom, r.right, r.bottom},
      {r.left, inter.top, inter.left, inter.bottom},
      {inter.right, inter.top, r.right, inter.bottom}};
  for (int i = 0; i < 4; ++i) {
    if (!positive(strips[i])) {
      continue;
    }
    pieces[count].left = strips[i].left;
    pieces[count].top = strips[i].top;
    pieces[count].right = strips[i].right;
    pieces[count].bottom = strips[i].bottom;
    pieces[count].fromLayout = rect.fromLayout;
    ++count;
  }
  if (count > outCap) {
    return count;
  }
  for (int i = 0; i < count; ++i) {
    out[i] = pieces[i];
  }
  return count;
}

int planBands(int pageWidth, int pageHeight, const PdfoLayoutBlock* blocks,
              int blockCount, int layoutOk, const Options& options,
              PdfoLayoutRegion* out, int outCap) {
  if (pageWidth <= 0 || pageHeight <= 0 || blockCount < 0 ||
      blockCount > kMaxBlocks || !validOptions(options) || outCap < 0 ||
      (out == NULL && outCap > 0) ||
      (blocks == NULL && blockCount > 0)) {
    return PDFO_LAYOUT_INVALID_ARGUMENT;
  }
  std::vector<PdfoLayoutRegion> regions;
  if (!layoutOk || blockCount == 0) {
    PdfoLayoutRegion whole;
    whole.left = 0.0;
    whole.top = 0.0;
    whole.right = pageWidth;
    whole.bottom = pageHeight;
    whole.fromLayout = 0;
    regions.push_back(whole);
  } else {
    std::vector<PdfoLayoutRegion> leftovers;
    PdfoLayoutRegion page;
    page.left = 0.0;
    page.top = 0.0;
    page.right = pageWidth;
    page.bottom = pageHeight;
    page.fromLayout = 0;
    leftovers.push_back(page);
    for (int i = 0; i < blockCount; ++i) {
      std::vector<PdfoLayoutRegion> next;
      for (std::size_t j = 0; j < leftovers.size(); ++j) {
        PdfoLayoutRegion pieces[4];
        const int n = subtract(leftovers[j], blocks[i], pieces, 4);
        for (int k = 0; k < n && k < 4; ++k) {
          next.push_back(pieces[k]);
        }
      }
      leftovers.swap(next);
    }
    for (int i = 0; i < blockCount; ++i) {
      PdfoLayoutRegion band;
      band.left = blocks[i].left;
      band.top = blocks[i].top;
      band.right = blocks[i].right;
      band.bottom = blocks[i].bottom;
      band.fromLayout = 1;
      regions.push_back(band);
    }
    for (std::size_t i = 0; i < leftovers.size(); ++i) {
      const double w = leftovers[i].right - leftovers[i].left;
      const double h = leftovers[i].bottom - leftovers[i].top;
      if (w >= options.minRegionWidth && h >= options.minRegionHeight) {
        regions.push_back(leftovers[i]);
      }
    }
  }
  const int needed = static_cast<int>(regions.size());
  if (needed > outCap) {
    return needed;
  }
  for (int i = 0; i < needed; ++i) {
    out[i] = regions[i];
  }
  return needed;
}

int ownerOfPoint(const PdfoLayoutBlock* blocks, int count, double x,
                 double y) {
  if (blocks == NULL || count <= 0) {
    return -1;
  }
  int owner = -1;
  double best = -1.0;
  for (int i = 0; i < count; ++i) {
    const PdfoLayoutBlock& b = blocks[i];
    if (x >= b.left && x < b.right && y >= b.top && y < b.bottom &&
        b.score > best) {
      owner = i;
      best = b.score;
    }
  }
  return owner;
}

Result detectRgb(void* ctx, PdfoLayoutFn infer, const unsigned char* rgb,
                 int width, int height, int channels,
                 const Options& options) {
  Result result;
  try {
    if (rgb == NULL || infer == NULL || width <= 0 || height <= 0 ||
        (channels != 3 && channels != 4) || !validOptions(options)) {
      result.status = PDFO_LAYOUT_INVALID_ARGUMENT;
      return result;
    }
    std::vector<float> chw(3 * kSide * kSide);
    float scaleFactor[2] = {0.0f, 0.0f};
    double mark = nowMs();
    const int prep =
        preprocessRgb(rgb, width, height, channels, chw.data(), scaleFactor);
    result.timing.preprocessMs = nowMs() - mark;
    if (prep != PDFO_LAYOUT_OK) {
      result.status = prep;
      return result;
    }
    const float* raw = NULL;
    int rawLength = 0;
    mark = nowMs();
    const int inferred = infer(ctx, chw.data(), kSide, scaleFactor, &raw,
                               &rawLength);
    result.timing.inferenceMs = nowMs() - mark;
    if (inferred != 0 || raw == NULL || rawLength < 0 ||
        rawLength % 6 != 0) {
      result.status = PDFO_LAYOUT_FAILED;
      return result;
    }
    mark = nowMs();
    std::vector<PdfoLayoutBlock> blocks(kMaxBlocks);
    const int parsed = parseBoxes(raw, rawLength, width, height, options,
                                  blocks.data(), kMaxBlocks);
    result.timing.parseMs = nowMs() - mark;
    if (parsed < 0 || parsed > kMaxBlocks) {
      result.status = PDFO_LAYOUT_FAILED;
      return result;
    }
    result.blockCount = parsed;
    for (int i = 0; i < parsed; ++i) {
      result.blocks[i] = blocks[i];
    }
    result.status = PDFO_LAYOUT_OK;
    return result;
  } catch (...) {
    result.status = PDFO_LAYOUT_FAILED;
    result.blockCount = 0;
    return result;
  }
}

}  // namespace pdfo_layout
