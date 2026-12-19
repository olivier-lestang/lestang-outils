/* Lot 513: the built-in codec table of the vendored stb codecs.
   SPDX-License-Identifier: MIT. */
#ifndef IMGC_CODEC_STB_H
#define IMGC_CODEC_STB_H

#include "imgc_codec.h"

namespace imgc {

/* The built-in codecs of THIS build: stb_image decodes JPEG, PNG,
   BMP, GIF, ICO and TGA, stb_image_write encodes JPEG and PNG. The
   registry answers them when nothing registered claimed the format
   first. */
const Codec* builtinTable();
int builtinCount();

}  // namespace imgc

#endif
