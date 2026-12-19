/* Lot 512: the codec registry. The cahier des charges pinned the
   libraries without royalty ( libjpeg-turbo, libpng + zlib, libwebp,
   libavif + libaom, libtiff, libjxl and stb_image ); they land lot
   by lot and the registry keeps the decode and the encode of a
   format behind one pointer: imgc_decode_rgb and imgc_convert never
   change shape when a table arrives. The registry of THIS lot stays
   empty on purpose: the smoke pins the NO_CODEC refusals, a codec
   that answers nothing never reaches the app.
   SPDX-License-Identifier: MIT. */
#ifndef IMGC_CODEC_H
#define IMGC_CODEC_H

#include "../image_convert.h"

namespace imgc {

struct Codec {
  int format;
  const char* name;
  int (*decode)(const unsigned char* src, int srcLen,
                unsigned char* dst, int dstCap,
                int* width, int* height, int* stride);
  int (*encode)(const unsigned char* rgb, int width, int height,
                int stride, const ImgcConvertParams* params,
                unsigned char* dst, int dstCap, int* outLen);
};

void registerCodec(const Codec* codec);
const Codec* findDecoder(int format);
const Codec* findEncoder(int format);

}  // namespace imgc

#endif
