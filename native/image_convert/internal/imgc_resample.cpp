/* Lot 513: the box filter of the plan. Integer arithmetic only: the
   source rectangle of an output pixel is exact, the average divides
   by the true count, and a 3507 px A4 keeps its pixels honest under
   the import ceiling.
   SPDX-License-Identifier: MIT. */
#include "imgc_resample.h"

#include <cstddef>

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

}  // namespace imgc
