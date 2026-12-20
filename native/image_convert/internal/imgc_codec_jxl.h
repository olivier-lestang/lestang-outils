/* Lot 528: the vendored libjxl JPEG XL codec table. The JPEG XL
   line of the cahier des charges closes here: the vendored libjxl
   ( v0.13.0, the BSD-style license of the JPEG XL Project Authors,
   the LICENSE and the PATENTS ride its root ) drives the codestream,
   the vendored highway ( Apache-2.0 ), brotli and skcms of its
   third_party answer behind it through its own cmake. The table
   answers behind the registered codecs and the webp and avif
   tables, before the built-in stb table of the lot 513, the
   finders of the lot 512 never change shape. Only the TIFF
   decoder keeps its honest later lot.
   SPDX-License-Identifier: MIT. */
#ifndef IMGC_CODEC_JXL_H
#define IMGC_CODEC_JXL_H

#include <vector>

#include "imgc_codec.h"

namespace imgc {

/* The JPEG XL surface of the vendored libjxl, packed RGB, the same
   memory contract as the webp and avif wrappers: the vendor buffers
   never cross the callers, the vectors own the answers. The quality
   knob of the ABI rides the jxl encoder, the quality 100 answers the
   distance 0.0 of the JPEG XL spec ( the lossless keeps the original
   profile, byte exact ), the qualities under 100 answer the sRGB
   distance of the tool, a tenth per step under 100. The ICC profile
   never rides a JPEG XL answer of this build, keepIcc stays honest. */
bool jxlDecodeRgb(const unsigned char* src, int srcLen,
                  std::vector<unsigned char>* rgb, int* width, int* height);
bool jxlEncodeRgb(const unsigned char* rgb, int width, int height,
                  int stride, int quality,
                  std::vector<unsigned char>* out);

/* The codec table the finders of the registry read after the avif
   table and before the built-in stb table. */
const Codec* jxlTable();
int jxlCount();

}  // namespace imgc

#endif
