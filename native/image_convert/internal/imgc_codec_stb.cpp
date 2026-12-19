/* Lot 513: the built-in stb codecs. The TIFF, WebP, AVIF and JPEG XL
   libraries of the cahier des charges land with their own lots, the
   formats without a table answer the honest IMGC_ERR_NO_CODEC, the
   HEIC keeps its royalty refusal.
   SPDX-License-Identifier: MIT. */
#include "imgc_codec_stb.h"

#include <cstring>

#include "imgc_stb.h"

namespace {

int decodeEntry(const unsigned char* src, int srcLen, unsigned char* dst,
                int dstCap, int* width, int* height, int* stride) {
  std::vector<unsigned char> pixels;
  int w = 0;
  int h = 0;
  if (!imgc::stbDecodeRgb(src, srcLen, &pixels, &w, &h)) {
    return IMGC_ERR_DECODE;
  }
  const long long needed = (long long)w * (long long)h * 3;
  *width = w;
  *height = h;
  *stride = w * 3;
  if (!dst || (long long)dstCap < needed) {
    return IMGC_ERR_SHORT_BUFFER;  /* the dims answer the retry */
  }
  if (needed > 0) std::memcpy(dst, pixels.data(), (size_t)needed);
  return (int)needed;
}

int encodeJpegEntry(const unsigned char* rgb, int width, int height,
                    int stride, const ImgcConvertParams* params,
                    unsigned char* dst, int dstCap, int* outLen) {
  std::vector<unsigned char> encoded;
  if (!imgc::stbEncodeJpeg(rgb, width, height, stride, params->quality,
                           &encoded)) {
    *outLen = 0;
    return IMGC_ERR_ENCODE;
  }
  *outLen = (int)encoded.size();
  if (!dst || (long long)dstCap < (long long)encoded.size()) {
    return IMGC_ERR_SHORT_BUFFER;
  }
  std::memcpy(dst, encoded.data(), encoded.size());
  return IMGC_OK;
}

int encodePngEntry(const unsigned char* rgb, int width, int height,
                   int stride, const ImgcConvertParams* params,
                   unsigned char* dst, int dstCap, int* outLen) {
  (void)params;  /* the PNG of stb answers no quality knob */
  std::vector<unsigned char> encoded;
  if (!imgc::stbEncodePng(rgb, width, height, stride, &encoded)) {
    *outLen = 0;
    return IMGC_ERR_ENCODE;
  }
  *outLen = (int)encoded.size();
  if (!dst || (long long)dstCap < (long long)encoded.size()) {
    return IMGC_ERR_SHORT_BUFFER;
  }
  std::memcpy(dst, encoded.data(), encoded.size());
  return IMGC_OK;
}

const imgc::Codec kBuiltinCodecs[] = {
    {IMGC_FMT_JPEG, "stb_image JPEG ( baseline )", &decodeEntry,
     &encodeJpegEntry},
    {IMGC_FMT_PNG, "stb_image PNG", &decodeEntry, &encodePngEntry},
    {IMGC_FMT_BMP, "stb_image BMP", &decodeEntry, nullptr},
    {IMGC_FMT_GIF, "stb_image GIF", &decodeEntry, nullptr},
    {IMGC_FMT_ICO, "stb_image ICO", &decodeEntry, nullptr},
    {IMGC_FMT_TGA, "stb_image TGA", &decodeEntry, nullptr},
};

}  // namespace

namespace imgc {

const Codec* builtinTable() { return kBuiltinCodecs; }

int builtinCount() {
  return (int)(sizeof(kBuiltinCodecs) / sizeof(kBuiltinCodecs[0]));
}

}  // namespace imgc
