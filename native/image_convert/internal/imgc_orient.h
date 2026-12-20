/* Lot 513: the EXIF orientation bake.
   SPDX-License-Identifier: MIT. */
#ifndef IMGC_ORIENT_H
#define IMGC_ORIENT_H

namespace imgc {

/* Bakes the EXIF orientation into the pixels: the answer is upright
   in every reader and the re-encode drops the tag ( the sanitisation
   of the cahier des charges ). Orientation 1..8, the eight cases of
   the EXIF spec; the dst buffer answers w*h*3 bytes, or h*w*3 when
   the orientation swaps the sides ( 5..8 ). Never throws. */
void orientRgb(const unsigned char* src, int w, int h, int orientation,
               unsigned char* dst);

}  // namespace imgc

#endif
