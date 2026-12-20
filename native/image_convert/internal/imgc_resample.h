/* Lot 513: the resample of the conversion plan.
   SPDX-License-Identifier: MIT. */
#ifndef IMGC_RESAMPLE_H
#define IMGC_RESAMPLE_H

namespace imgc {

/* The box filter the plan uses when maxSide shrinks the image: every
   output pixel averages the exact rectangle of source pixels it
   covers, no pixel ever influences a neighbour's answer twice. The
   plan only shrinks ( never upscales ), dw <= sw and dh <= sh, and
   the buffers answer their own packed RGB, w*3 a row. */
void boxDownscale(const unsigned char* src, int sw, int sh,
                  unsigned char* dst, int dw, int dh);

}  // namespace imgc

#endif
