/* Lot 526: the vendored libwebp WebP codec. The entries follow the
   exact contract of the stb ones of the lot 513: the decode answers
   the packed RGB and the dims, the SHORT_BUFFER probe answers them
   too, the encode answers the size through outLen and never writes
   past the cap. The WebP buffers of the vendor never cross the
   boundary: WebPFree owns them, the vectors own the answers.
   SPDX-License-Identifier: MIT. */
#include "imgc_codec_webp.h"

#include <cstring>
#include <vector>

#include "src/webp/decode.h"
#include "src/webp/encode.h"

namespace imgc {

bool webpDecodeRgb(const unsigned char* src, int srcLen,
                  std::vector<unsigned char>* rgb, int* width, int* height) {
  int w = 0;
  int h = 0;
  unsigned char* pixels = WebPDecodeRGB(src, (size_t)srcLen, &w, &h);
  if (pixels == nullptr) return false;
  const size_t count = (size_t)w * (size_t)h * 3u;
  rgb->assign(pixels, pixels + count);
  WebPFree(pixels);
  *width = w;
  *height = h;
  return true;
}

bool webpEncodeLossyRgb(const unsigned char* rgb, int width, int height,
                        int stride, int quality,
                        std::vector<unsigned char>* out) {
  unsigned char* encoded = nullptr;
  const size_t len =
      WebPEncodeRGB(rgb, width, height, stride, (float)quality, &encoded);
  if (len == 0 || encoded == nullptr) return false;
  out->assign(encoded, encoded + len);
  WebPFree(encoded);
  return true;
}

bool webpEncodeLosslessRgb(const unsigned char* rgb, int width, int height,
                           int stride, std::vector<unsigned char>* out) {
  unsigned char* encoded = nullptr;
  const size_t len = WebPEncodeLosslessRGB(rgb, width, height, stride, &encoded);
  if (len == 0 || encoded == nullptr) return false;
  out->assign(encoded, encoded + len);
  WebPFree(encoded);
  return true;
}

}  // namespace imgc

namespace {

int decodeEntry(const unsigned char* src, int srcLen, unsigned char* dst,
                int dstCap, int* width, int* height, int* stride) {
  std::vector<unsigned char> pixels;
  int w = 0;
  int h = 0;
  if (!imgc::webpDecodeRgb(src, srcLen, &pixels, &w, &h)) {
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

int encodeEntry(const unsigned char* rgb, int width, int height,
                int stride, const ImgcConvertParams* params,
                unsigned char* dst, int dstCap, int* outLen) {
  std::vector<unsigned char> encoded;
  if (!imgc::webpEncodeLossyRgb(rgb, width, height, stride, params->quality,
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

const imgc::Codec kWebpCodecs[] = {
    {IMGC_FMT_WEBP, "libwebp WebP ( vendored )", &decodeEntry, &encodeEntry},
};

}  // namespace

namespace imgc {

const Codec* webpTable() { return kWebpCodecs; }

int webpCount() {
  return (int)(sizeof(kWebpCodecs) / sizeof(kWebpCodecs[0]));
}

}  // namespace imgc
