/* Lot 512: the format detection of the probe.
   SPDX-License-Identifier: MIT. */
#ifndef IMGC_DETECT_H
#define IMGC_DETECT_H

#include "../image_convert.h"

namespace imgc {

int orientationOf(int w, int h);

/* Detects the format and reads the dimensions the probe of this lot
   walks. Never throws, never allocates, every read is bounds-checked:
   a truncated file answers flags, never a read past len. */
void detect(const unsigned char* data, int len, ImgcProbeResult* out);

}  // namespace imgc

#endif
