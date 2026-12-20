/* Lot 528: the vendored libavif and libaom AVIF codec table. The
   AVIF line of the cahier des charges closes here: the vendored
   libavif ( v1.4.2, BSD-2-Clause, the LICENSE rides its root )
   drives the container and the vendored libaom ( the AV1 codec of
   the AOMedia consortium, BSD with its royalty free patent license,
   the LICENSE and the PATENTS ride its root ) answers the encode and
   the decode behind it, through the aom adapter of libavif. The
   table answers behind the registered codecs and before the built-in
   stb table of the lot 513, the finders of the lot 512 never change
   shape. The JPEG XL library stays out of this lot, its format keeps
   the honest IMGC_ERR_NO_CODEC.
   SPDX-License-Identifier: MIT. */
#ifndef IMGC_CODEC_AVIF_H
#define IMGC_CODEC_AVIF_H

#include <vector>

#include "imgc_codec.h"

namespace imgc {

/* The AVIF surface of the vendored libavif, packed RGB, the same
   memory contract as the webp wrapper of the lot 527: the vendor
   buffers never cross the callers, the vectors own the answers. The
   quality knob of the ABI rides the avif encoder, the quality 100 is
   the lossless of the AVIF spec ( the identity matrix carries the
   RGB through the YUV planes ), the qualities under 100 answer the
   lossy BT709 4:2:0 of the tool. The ICC profile never rides an
   AVIF answer of this build, keepIcc stays honest. */
bool avifDecodeRgb(const unsigned char* src, int srcLen,
                   std::vector<unsigned char>* rgb, int* width, int* height);
bool avifEncodeRgb(const unsigned char* rgb, int width, int height,
                   int stride, int quality,
                   std::vector<unsigned char>* out);

/* The codec table the finders of the registry read before the
   built-in stb table. */
const Codec* avifTable();
int avifCount();

}  // namespace imgc

#endif
