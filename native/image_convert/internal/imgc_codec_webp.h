/* Lot 526: the vendored libwebp WebP codec table. The WebP line of
   the cahier des charges closes here: the vendored libwebp ( v1.6.0,
   BSD, the COPYING rides its root ) answers the decode and the encode
   of the format, behind the registered codecs and before the built-in
   stb table of the lot 513. The AVIF and JPEG XL libraries stay out
   of this lot, their formats keep the honest IMGC_ERR_NO_CODEC.
   SPDX-License-Identifier: MIT. */
#ifndef IMGC_CODEC_WEBP_H
#define IMGC_CODEC_WEBP_H

#include <vector>

#include "imgc_codec.h"

namespace imgc {

/* The WebP surface of the vendored libwebp, packed RGB, the same
   memory contract as the stb wrappers of the lot 513: the vendor
   buffers never cross the callers, the vectors own the answers. The
   ABI answers the lossy engine through the quality knob ( 1..100 );
   the lossless encode stays the surface of the smoke, the ABI of the
   lot 518 carries no lossless knob. The ICC profile never rides a
   WebP answer of this build, keepIcc stays honest. */
bool webpDecodeRgb(const unsigned char* src, int srcLen,
                  std::vector<unsigned char>* rgb, int* width, int* height);
bool webpEncodeLossyRgb(const unsigned char* rgb, int width, int height,
                        int stride, int quality,
                        std::vector<unsigned char>* out);
bool webpEncodeLosslessRgb(const unsigned char* rgb, int width, int height,
                           int stride, std::vector<unsigned char>* out);

/* The codec table the finders of the registry read before the
   built-in stb table. */
const Codec* webpTable();
int webpCount();

}  // namespace imgc

#endif
