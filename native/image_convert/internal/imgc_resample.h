/* Lot 513: the resample of the conversion plan. Lot 519 adds the
   separable resize of the tool.
   SPDX-License-Identifier: MIT. */
#ifndef IMGC_RESAMPLE_H
#define IMGC_RESAMPLE_H

#include "../image_convert.h"

namespace imgc {

/* The box filter the plan uses when maxSide shrinks the image: every
   output pixel averages the exact rectangle of source pixels it
   covers, no pixel ever influences a neighbour's answer twice. The
   plan only shrinks ( never upscales ), dw <= sw and dh <= sh, and
   the buffers answer their own packed RGB, w*3 a row. */
void boxDownscale(const unsigned char* src, int sw, int sh,
                  unsigned char* dst, int dw, int dh);

/* Lot 519: the separable resize of the tool. The horizontal pass
   answers float triples in an intermediate of dw * sh, the vertical
   pass mixes them and bakes the packed RGB answer. The box filter
   answers the exact area averages of the import and degenerates to
   the nearest sample on an enlargement, lanczos3 answers the quality
   window in both directions; the sRGB road mixes the encoded values,
   the linear road mixes in light. The caller bounds BOTH the answer
   and the intermediate with the bomb guards before this walks. */
void resampleRgb(const unsigned char* src, int sw, int sh,
                 int dw, int dh, int filter, int colorSpace,
                 unsigned char* dst);

}  // namespace imgc

#endif
