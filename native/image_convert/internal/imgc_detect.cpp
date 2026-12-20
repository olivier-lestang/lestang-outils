/* Lot 512: the magic bytes and the container brands. The detect
   walk NEVER allocates and NEVER throws: every read is bounds-checked,
   a truncated file answers the flags, never a crash. The dimensions
   the later codecs refine ride the DIMENSIONS_PENDING flag ( TIFF,
   AVIF, JXL, HEIC and TGA ): the probe of this lot reads the cheap
   headers only ( JPEG, PNG, GIF, BMP, WebP and ICO ).
   Lot 527: the vendored libwebp answers the real bytes: the VP8L
   signature of the spec is 0x2F, the synthetic fixture of the lot
   512 rode a 0x2E the probe mirrored, the real encoder revealed it.
   SPDX-License-Identifier: MIT. */
#include "imgc_detect.h"

#include <cstring>

#include "imgc_jpeg_scan.h"

namespace imgc {

int orientationOf(int w, int h) {
  if (w <= 0 || h <= 0) return IMGC_ORIENT_UNKNOWN;
  if (w > h) return IMGC_ORIENT_LANDSCAPE;
  if (h > w) return IMGC_ORIENT_PORTRAIT;
  return IMGC_ORIENT_SQUARE;
}

namespace {

unsigned int be32(const unsigned char* p) {
  return ((unsigned int)p[0] << 24) | ((unsigned int)p[1] << 16) |
         ((unsigned int)p[2] << 8) | (unsigned int)p[3];
}

unsigned int le16(const unsigned char* p) {
  return (unsigned int)p[0] | ((unsigned int)p[1] << 8);
}

unsigned int le32(const unsigned char* p) {
  return (unsigned int)p[0] | ((unsigned int)p[1] << 8) |
         ((unsigned int)p[2] << 16) | ((unsigned int)p[3] << 24);
}

long long le32s(const unsigned char* p) {
  const unsigned int u = le32(p);
  if (u >= 0x80000000u) return (long long)u - 4294967296LL;
  return (long long)u;
}

int dimFromLL(long long v) {
  if (v < 0) return 0;
  if (v > 2147483647LL) return 2147483647;
  return (int)v;
}

void finish(ImgcProbeResult* out) {
  out->orientation = orientationOf(out->width, out->height);
}

}  // namespace

void detect(const unsigned char* data, int len, ImgcProbeResult* out) {
  out->format = IMGC_FMT_UNKNOWN;
  out->width = 0;
  out->height = 0;
  out->orientation = IMGC_ORIENT_UNKNOWN;
  out->trailingBytes = -1;
  out->trailingAllZero = 0;
  out->flags = 0;
  if (!data || len < 12) return;

  /* JPEG: SOI then a marker. */
  if (data[0] == 0xFF && data[1] == 0xD8 && data[2] == 0xFF) {
    out->format = IMGC_FMT_JPEG;
    int w = 0;
    int h = 0;
    if (jpegDimensions(data, len, &w, &h)) {
      out->width = w;
      out->height = h;
    } else {
      out->flags |= IMGC_PROBE_FLAG_DIMENSIONS_PENDING;
    }
    int trailing = 0;
    int allZero = 0;
    if (jpegTrailingAfterEoi(data, len, &trailing, &allZero)) {
      out->trailingBytes = trailing;
      out->trailingAllZero = allZero;
    } else {
      out->flags |= IMGC_PROBE_FLAG_NO_EOI;
    }
    finish(out);
    return;
  }

  /* PNG: the signature then IHDR. */
  if (std::memcmp(data, "\x89PNG\r\n\x1a\n", 8) == 0) {
    out->format = IMGC_FMT_PNG;
    if (len >= 24) {
      out->width = dimFromLL((long long)be32(data + 16));
      out->height = dimFromLL((long long)be32(data + 20));
    } else {
      out->flags |= IMGC_PROBE_FLAG_DIMENSIONS_PENDING;
    }
    finish(out);
    return;
  }

  /* GIF: the header then the logical screen descriptor. The animated
     flag counts the image descriptors: two answer a sequence. */
  if (std::memcmp(data, "GIF8", 4) == 0 && data[5] == 'a' &&
      (data[4] == '7' || data[4] == '9')) {
    out->format = IMGC_FMT_GIF;
    out->width = dimFromLL((long long)le16(data + 6));
    out->height = dimFromLL((long long)le16(data + 8));
    int descriptors = 0;
    for (int i = 13; i < len; ++i) {
      if (data[i] == 0x2C) ++descriptors;
    }
    if (descriptors > 1) out->flags |= IMGC_PROBE_FLAG_ANIMATED;
    finish(out);
    return;
  }

  /* BMP: the DIB header. The height is signed, a negative value
     answers a top-down bitmap, the size stays the same. */
  if (data[0] == 'B' && data[1] == 'M' && len >= 26) {
    out->format = IMGC_FMT_BMP;
    const long long w = le32s(data + 18);
    const long long h = le32s(data + 22);
    out->width = dimFromLL(w < 0 ? -w : w);
    out->height = dimFromLL(h < 0 ? -h : h);
    finish(out);
    return;
  }

  /* WebP: RIFF then a VP8X ( extended ), VP8L ( lossless ) or VP8
     ( lossy ) chunk. */
  if (std::memcmp(data, "RIFF", 4) == 0 &&
      std::memcmp(data + 8, "WEBP", 4) == 0) {
    out->format = IMGC_FMT_WEBP;
    if (std::memcmp(data + 12, "VP8X", 4) == 0 && len >= 26) {
      out->width = dimFromLL(1 + (long long)data[20] +
                             ((long long)data[21] << 8) +
                             ((long long)data[22] << 16));
      out->height = dimFromLL(1 + (long long)data[23] +
                              ((long long)data[24] << 8) +
                              ((long long)data[25] << 16));
      if ((data[16] & 0x02) != 0) out->flags |= IMGC_PROBE_FLAG_ANIMATED;
    } else if (std::memcmp(data + 12, "VP8L", 4) == 0 && len >= 25 &&
               data[20] == 0x2F) {  /* the lossless signature of the spec */
      const unsigned int bits = le32(data + 21);
      out->width = dimFromLL(1 + (long long)(bits & 0x3FFFu));
      out->height = dimFromLL(1 + (long long)((bits >> 14) & 0x3FFFu));
    } else if (std::memcmp(data + 12, "VP8 ", 4) == 0 && len >= 30 &&
               data[23] == 0x9D && data[24] == 0x01 &&
               data[25] == 0x2A) {
      out->width = dimFromLL((long long)le16(data + 26));
      out->height = dimFromLL((long long)le16(data + 28));
    } else {
      out->flags |= IMGC_PROBE_FLAG_DIMENSIONS_PENDING;
    }
    finish(out);
    return;
  }

  /* ISO base media: the brands answer AVIF, the HEIC family and
     JPEG XL. The dimensions need the box walk of the codecs. */
  if (std::memcmp(data + 4, "ftyp", 4) == 0) {
    if (std::memcmp(data + 8, "avif", 4) == 0 ||
        std::memcmp(data + 8, "avis", 4) == 0) {
      out->format = IMGC_FMT_AVIF;
      if (std::memcmp(data + 8, "avis", 4) == 0) {
        out->flags |= IMGC_PROBE_FLAG_ANIMATED;
      }
      out->flags |= IMGC_PROBE_FLAG_DIMENSIONS_PENDING;
    } else if (std::memcmp(data + 8, "heic", 4) == 0 ||
               std::memcmp(data + 8, "heix", 4) == 0 ||
               std::memcmp(data + 8, "hevc", 4) == 0 ||
               std::memcmp(data + 8, "hevx", 4) == 0 ||
               std::memcmp(data + 8, "mif1", 4) == 0 ||
               std::memcmp(data + 8, "msf1", 4) == 0) {
      out->format = IMGC_FMT_HEIC;
      out->flags |= IMGC_PROBE_FLAG_DIMENSIONS_PENDING;
    } else if (std::memcmp(data + 8, "jxl ", 4) == 0) {
      out->format = IMGC_FMT_JXL;
      out->flags |= IMGC_PROBE_FLAG_DIMENSIONS_PENDING;
    }
    if (out->format != IMGC_FMT_UNKNOWN) {
      finish(out);
      return;
    }
  }

  /* JPEG XL raw codestream. */
  if (data[0] == 0xFF && data[1] == 0x0A) {
    out->format = IMGC_FMT_JXL;
    out->flags |= IMGC_PROBE_FLAG_DIMENSIONS_PENDING;
    finish(out);
    return;
  }

  /* TIFF: the byte order marks. The IFD walk lands with libtiff. */
  if ((data[0] == 'I' && data[1] == 'I' && data[2] == 0x2A &&
       data[3] == 0x00) ||
      (data[0] == 'M' && data[1] == 'M' && data[2] == 0x00 &&
       data[3] == 0x2A)) {
    out->format = IMGC_FMT_TIFF;
    out->flags |= IMGC_PROBE_FLAG_DIMENSIONS_PENDING;
    finish(out);
    return;
  }

  /* ICO: the directory answers the dimensions of the first entry,
     a zero byte means 256. */
  if (data[0] == 0x00 && data[1] == 0x00 && data[2] == 0x01 &&
      data[3] == 0x00) {
    out->format = IMGC_FMT_ICO;
    out->width = data[6] == 0x00 ? 256 : data[6];
    out->height = data[7] == 0x00 ? 256 : data[7];
    finish(out);
    return;
  }

  /* TGA: the footer of the 2.0 spec, the weakest evidence, so the
     check rides last. */
  if (len >= 18 &&
      std::memcmp(data + len - 18, "TRUEVISION-XFILE.", 17) == 0 &&
      data[len - 1] == 0x00) {
    out->format = IMGC_FMT_TGA;
    out->flags |= IMGC_PROBE_FLAG_DIMENSIONS_PENDING;
    finish(out);
    return;
  }
}

}  // namespace imgc
