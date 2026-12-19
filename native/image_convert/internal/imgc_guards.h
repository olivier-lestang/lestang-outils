/* Lot 512: the decompression bomb guards of the cahier des charges.
   A tiny file may claim 100000 x 100000 pixels: the guards refuse the
   image BEFORE any allocation, the sandboxed worker never even sees
   the request. The ceilings cover every real input of the app: an A4
   scan at 300 dpi answers 2480 x 3507 ( 8.7 megapixels ), a 108 Mpx
   phone sensor 12000 x 9000, and the largest reflex of 2026 stays far
   under 200 Mpx. 256 megapixels leave a wide margin while capping a
   bomb at 768 MiB of RGB.
   SPDX-License-Identifier: MIT. */
#ifndef IMGC_GUARDS_H
#define IMGC_GUARDS_H

namespace imgc {

const int kImgcMaxSidePx = 32768;
const long long kImgcMaxAreaPx = 268435456; /* 256 megapixels */

inline bool guardsPass(long long w, long long h) {
  if (w <= 0 || h <= 0) return false;
  if (w > (long long)kImgcMaxSidePx || h > (long long)kImgcMaxSidePx) {
    return false;
  }
  return w * h <= kImgcMaxAreaPx;
}

}  // namespace imgc

#endif
