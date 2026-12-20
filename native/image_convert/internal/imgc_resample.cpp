/* Lot 513: the box filter of the plan. Integer arithmetic only: the
   source rectangle of an output pixel is exact, the average divides
   by the true count, and a 3507 px A4 keeps its pixels honest under
   the import ceiling.
   Lot 519: the separable resize of the tool rides the same file: the
   box keeps its exact areas, lanczos3 answers the quality window
   and the linear option mixes in light.
   SPDX-License-Identifier: MIT. */
#include "imgc_resample.h"

#include <cmath>
#include <cstddef>
#include <vector>

namespace imgc {

void boxDownscale(const unsigned char* src, int sw, int sh,
                  unsigned char* dst, int dw, int dh) {
  for (int dy = 0; dy < dh; ++dy) {
    const int sy0 = (int)((long long)dy * sh / dh);
    int sy1 = (int)((long long)(dy + 1) * sh / dh);
    if (sy1 <= sy0) sy1 = sy0 + 1;
    if (sy1 > sh) sy1 = sh;
    for (int dx = 0; dx < dw; ++dx) {
      const int sx0 = (int)((long long)dx * sw / dw);
      int sx1 = (int)((long long)(dx + 1) * sw / dw);
      if (sx1 <= sx0) sx1 = sx0 + 1;
      if (sx1 > sw) sx1 = sw;
      unsigned long long r = 0;
      unsigned long long g = 0;
      unsigned long long b = 0;
      for (int sy = sy0; sy < sy1; ++sy) {
        const unsigned char* p =
            src + ((size_t)sy * (size_t)sw + (size_t)sx0) * 3u;
        for (int sx = 0; sx < sx1 - sx0; ++sx) {
          r += p[0];
          g += p[1];
          b += p[2];
          p += 3;
        }
      }
      const unsigned long long count =
          (unsigned long long)(sx1 - sx0) * (unsigned long long)(sy1 - sy0);
      unsigned char* d = dst + ((size_t)dy * (size_t)dw + (size_t)dx) * 3u;
      d[0] = (unsigned char)(r / count);
      d[1] = (unsigned char)(g / count);
      d[2] = (unsigned char)(b / count);
    }
  }
}


namespace {

/* The sRGB transfer of the cahier des charges: the encoded byte is
   not the light it carries, the linear option mixes in light. */
const double kResizePi = 3.14159265358979323846;

double srgbToLinear(int v) {
  const double c = (double)v / 255.0;
  if (c <= 0.04045) return c / 12.92;
  return std::pow((c + 0.055) / 1.055, 2.4);
}

int linearToSrgbByte(double l) {
  double s = 0.0;
  if (l <= 0.0031308) {
    s = l * 12.92;
  } else {
    s = 1.055 * std::pow(l, 1.0 / 2.4) - 0.055;
  }
  if (s < 0.0) s = 0.0;
  if (s > 1.0) s = 1.0;
  return (int)(s * 255.0 + 0.5);
}

int clampByte(double v) {
  if (v < 0.0) v = 0.0;
  if (v > 255.0) v = 255.0;
  return (int)(v + 0.5);
}

double sinc(double x) {
  if (x > -1e-12 && x < 1e-12) return 1.0;
  return std::sin(kResizePi * x) / (kResizePi * x);
}

double lanczos3(double x) {
  const double ax = x < 0.0 ? -x : x;
  if (ax >= 3.0) return 0.0;
  return sinc(x) * sinc(x / 3.0);
}

/* One axis of the separable pass: the first source index and the
   normalized weights of every output pixel. */
struct AxisPlan {
  int taps;
  std::vector<int> starts;
  std::vector<double> weights;
};

AxisPlan axisPlan(int srcCount, int dstCount, bool box) {
  AxisPlan plan;
  plan.taps = 1;
  plan.starts.resize((size_t)dstCount);
  const double scale = (double)dstCount / (double)srcCount;
  if (box && dstCount <= srcCount) {
    /* the exact area box of the import: every output pixel averages
       the source rectangle it covers, the weights normalize by the
       true count and the padding taps answer zero */
    int maxTaps = 1;
    for (int o = 0; o < dstCount; ++o) {
      const int s0 = (int)((long long)o * srcCount / dstCount);
      int s1 = (int)((long long)(o + 1) * srcCount / dstCount);
      if (s1 <= s0) s1 = s0 + 1;
      if (s1 > srcCount) s1 = srcCount;
      if (s1 - s0 > maxTaps) maxTaps = s1 - s0;
    }
    plan.taps = maxTaps;
    plan.weights.reserve((size_t)maxTaps * (size_t)dstCount);
    for (int o = 0; o < dstCount; ++o) {
      const int s0 = (int)((long long)o * srcCount / dstCount);
      int s1 = (int)((long long)(o + 1) * srcCount / dstCount);
      if (s1 <= s0) s1 = s0 + 1;
      if (s1 > srcCount) s1 = srcCount;
      plan.starts[(size_t)o] = s0;
      const double w = 1.0 / (double)(s1 - s0);
      for (int t = 0; t < maxTaps; ++t) {
        plan.weights.push_back(t < s1 - s0 ? w : 0.0);
      }
    }
    return plan;
  }
  if (box) {
    /* the box has no honest enlargement: every output pixel answers
       its nearest source sample */
    for (int o = 0; o < dstCount; ++o) {
      int s = (int)(((double)o + 0.5) * (double)srcCount /
                    (double)dstCount);
      if (s < 0) s = 0;
      if (s >= srcCount) s = srcCount - 1;
      plan.starts[(size_t)o] = s;
      plan.weights.push_back(1.0);
    }
    return plan;
  }
  /* lanczos3: the windowed sinc of the quality road, down and up */
  const double fscale = scale < 1.0 ? 1.0 / scale : 1.0;
  const double radius = 3.0 * fscale;
  const int taps = (int)std::floor(2.0 * radius) + 2;
  plan.taps = taps;
  plan.weights.reserve((size_t)taps * (size_t)dstCount);
  std::vector<double> block((size_t)taps);
  for (int o = 0; o < dstCount; ++o) {
    const double center = ((double)o + 0.5) * scale - 0.5;
    const int i0 = (int)std::floor(center - radius);
    plan.starts[(size_t)o] = i0;
    double sum = 0.0;
    for (int t = 0; t < taps; ++t) {
      const double x = ((double)(i0 + t) - center) / fscale;
      block[(size_t)t] = lanczos3(x);
      sum += block[(size_t)t];
    }
    if (sum == 0.0) sum = 1.0;
    for (int t = 0; t < taps; ++t) {
      plan.weights.push_back(block[(size_t)t] / sum);
    }
  }
  return plan;
}

}  // namespace

void resampleRgb(const unsigned char* src, int sw, int sh, int dw,
                 int dh, int filter, int colorSpace,
                 unsigned char* dst) {
  /* the automatic filter: the exact box carries the frank
     reductions, lanczos3 answers the mild scales and the honest
     enlargements */
  bool box = filter == IMGC_RESIZE_FILTER_BOX;
  if (filter == IMGC_RESIZE_FILTER_AUTO) {
    box = (double)dw / (double)sw <= 0.5;
  }
  const bool linear = colorSpace == IMGC_RESIZE_COLOR_LINEAR;
  const AxisPlan hx = axisPlan(sw, dw, box);
  const AxisPlan vt = axisPlan(sh, dh, box);
  /* the horizontal pass answers float triples, the vertical pass
     mixes them and bakes the final bytes */
  std::vector<float> mid((size_t)dw * (size_t)sh * 3u);
  for (int y = 0; y < sh; ++y) {
    const unsigned char* row = src + (size_t)y * (size_t)sw * 3u;
    float* out = &mid[(size_t)y * (size_t)dw * 3u];
    for (int dx = 0; dx < dw; ++dx) {
      const int i0 = hx.starts[(size_t)dx];
      double r = 0.0;
      double g = 0.0;
      double b = 0.0;
      for (int t = 0; t < hx.taps; ++t) {
        const double w = hx.weights[(size_t)dx * (size_t)hx.taps +
                                    (size_t)t];
        if (w == 0.0) continue;
        int sx = i0 + t;
        if (sx < 0) sx = 0;
        if (sx >= sw) sx = sw - 1;
        const unsigned char* q = row + (size_t)sx * 3u;
        double rv = (double)q[0];
        double gv = (double)q[1];
        double bv = (double)q[2];
        if (linear) {
          rv = srgbToLinear((int)q[0]);
          gv = srgbToLinear((int)q[1]);
          bv = srgbToLinear((int)q[2]);
        }
        r += w * rv;
        g += w * gv;
        b += w * bv;
      }
      float* o = out + (size_t)dx * 3u;
      o[0] = (float)r;
      o[1] = (float)g;
      o[2] = (float)b;
    }
  }
  for (int dy = 0; dy < dh; ++dy) {
    const int j0 = vt.starts[(size_t)dy];
    for (int dx = 0; dx < dw; ++dx) {
      double r = 0.0;
      double g = 0.0;
      double b = 0.0;
      for (int t = 0; t < vt.taps; ++t) {
        const double w = vt.weights[(size_t)dy * (size_t)vt.taps +
                                    (size_t)t];
        if (w == 0.0) continue;
        int sy = j0 + t;
        if (sy < 0) sy = 0;
        if (sy >= sh) sy = sh - 1;
        const float* q =
            &mid[((size_t)sy * (size_t)dw + (size_t)dx) * 3u];
        r += w * (double)q[0];
        g += w * (double)q[1];
        b += w * (double)q[2];
      }
      unsigned char* o =
          dst + ((size_t)dy * (size_t)dw + (size_t)dx) * 3u;
      if (linear) {
        o[0] = (unsigned char)linearToSrgbByte(r);
        o[1] = (unsigned char)linearToSrgbByte(g);
        o[2] = (unsigned char)linearToSrgbByte(b);
      } else {
        o[0] = (unsigned char)clampByte(r);
        o[1] = (unsigned char)clampByte(g);
        o[2] = (unsigned char)clampByte(b);
      }
    }
  }
}
}  // namespace imgc
