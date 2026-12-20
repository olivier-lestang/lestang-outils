/* Lot 513: the metadata reads. The EXIF orientation is the tag the
   cahier des charges wants BAKED into the pixels: a JPEG shot in
   portrait must answer portrait pixels, whatever the reader. The ICC
   presence rides its own probe flag: the vendored codecs of this lot
   cannot carry the profile through a re-encode, the pinned
   libjpeg-turbo and libpng will, and the caller deserves to know
   what the input carries.
   SPDX-License-Identifier: MIT. */
#include "imgc_meta.h"

#include <cstring>

#include "imgc_jpeg_scan.h"

namespace imgc {

namespace {

unsigned int be32(const unsigned char* p) {
  return ((unsigned int)p[0] << 24) | ((unsigned int)p[1] << 16) |
         ((unsigned int)p[2] << 8) | (unsigned int)p[3];
}

unsigned int rd16(const unsigned char* p, bool little) {
  if (little) return (unsigned int)p[0] | ((unsigned int)p[1] << 8);
  return ((unsigned int)p[0] << 8) | (unsigned int)p[1];
}

unsigned int rd32(const unsigned char* p, bool little) {
  if (little) {
    return (unsigned int)p[0] | ((unsigned int)p[1] << 8) |
           ((unsigned int)p[2] << 16) | ((unsigned int)p[3] << 24);
  }
  return be32(p);
}

}  // namespace

int jpegExifOrientation(const unsigned char* data, int len) {
  int payloadLen = 0;
  const unsigned char* payload =
      jpegAppSegment(data, len, 0xE1, "Exif\0\0", 6, &payloadLen);
  if (!payload || payloadLen < 6 + 8) return 0;
  const unsigned char* tiff = payload + 6;  /* "Exif\0\0" walks first */
  const int tiffLen = payloadLen - 6;
  bool little = false;
  if (tiff[0] == 'I' && tiff[1] == 'I' && tiff[2] == 0x2A &&
      tiff[3] == 0x00) {
    little = true;
  } else if (tiff[0] == 'M' && tiff[1] == 'M' && tiff[2] == 0x00 &&
             tiff[3] == 0x2A) {
    little = false;
  } else {
    return 0;
  }
  const unsigned int ifdOffset = rd32(tiff + 4, little);
  if (ifdOffset < 8 || ifdOffset + 2 > (unsigned int)tiffLen) return 0;
  const unsigned int count = rd16(tiff + ifdOffset, little);
  if (count > 256) return 0;  /* a hostile IFD walks nowhere */
  const unsigned int entry = ifdOffset + 2;
  for (unsigned int i = 0; i < count; ++i) {
    const unsigned long long at =
        (unsigned long long)entry + (unsigned long long)i * 12ull;
    if (at + 12 > (unsigned long long)tiffLen) return 0;
    const unsigned char* e = tiff + (int)at;
    if (rd16(e, little) == 0x0112) {  /* the orientation tag */
      const unsigned int type = rd16(e + 2, little);
      const unsigned int values = rd32(e + 4, little);
      if (values != 1) return 0;
      unsigned int v = 0;
      if (type == 3) {
        v = rd16(e + 8, little);
      } else if (type == 4) {
        v = rd32(e + 8, little);
      } else {
        return 0;
      }
      if (v >= 1 && v <= 8) return (int)v;
      return 0;
    }
  }
  return 0;
}

bool jpegHasIccProfile(const unsigned char* data, int len) {
  int payloadLen = 0;
  return jpegAppSegment(data, len, 0xE2, "ICC_PROFILE\0", 12,
                        &payloadLen) != nullptr;
}

bool pngHasIccProfile(const unsigned char* data, int len) {
  if (len < 8 || std::memcmp(data, "\x89PNG\r\n\x1a\n", 8) != 0) return false;
  int i = 8;
  while (i + 8 <= len) {
    const unsigned int size = be32(data + i);
    if (std::memcmp(data + i + 4, "iCCP", 4) == 0) return true;
    if ((long long)i + 12 + (long long)size > (long long)len) return false;
    i += 12 + (int)size;
  }
  return false;
}

}  // namespace imgc
