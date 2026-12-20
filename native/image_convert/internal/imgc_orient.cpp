/* Lot 513: the orientation bake, the eight cases of the EXIF spec
   written once, in the open. The mapping answers the reference table
   of the spec: 2 flips horizontally, 3 rotates 180, 4 flips
   vertically, 5 transposes, 6 rotates 90 clockwise, 7 transverses,
   8 rotates 270 clockwise.
   SPDX-License-Identifier: MIT. */
#include "imgc_orient.h"

#include <cstring>

namespace imgc {

void orientRgb(const unsigned char* src, int w, int h, int orientation,
               unsigned char* dst) {
  if (orientation < 1 || orientation > 8) orientation = 1;
  if (orientation == 1) {
    if (dst != src) std::memcpy(dst, src, (size_t)w * (size_t)h * 3u);
    return;
  }
  const int ow = orientation >= 5 ? h : w;
  const int oh = orientation >= 5 ? w : h;
  for (int y = 0; y < oh; ++y) {
    for (int x = 0; x < ow; ++x) {
      int sx = 0;
      int sy = 0;
      switch (orientation) {
        case 2: sx = w - 1 - x; sy = y; break;
        case 3: sx = w - 1 - x; sy = h - 1 - y; break;
        case 4: sx = x; sy = h - 1 - y; break;
        case 5: sx = y; sy = x; break;
        case 6: sx = y; sy = h - 1 - x; break;
        case 7: sx = h - 1 - y; sy = w - 1 - x; break;
        case 8: sx = h - 1 - y; sy = x; break;
        default: sx = x; sy = y; break;  /* orientation 1, above */
      }
      const unsigned char* s = src + ((size_t)sy * (size_t)w + (size_t)sx) * 3u;
      unsigned char* d = dst + ((size_t)y * (size_t)ow + (size_t)x) * 3u;
      d[0] = s[0];
      d[1] = s[1];
      d[2] = s[2];
    }
  }
}

}  // namespace imgc
