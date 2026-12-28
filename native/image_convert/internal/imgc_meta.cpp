/* Lot 513: the metadata reads. The EXIF orientation is the tag the
   cahier des charges wants BAKED into the pixels: a JPEG shot in
   portrait must answer portrait pixels, whatever the reader. The ICC
   presence rides its own probe flag: the vendored codecs of this lot
   cannot carry the profile through a re-encode, the pinned
   libjpeg-turbo and libpng will, and the caller deserves to know
   what the input carries.
    */
#include "imgc_meta.h"

#include <cstring>

#include "imgc_jpeg_scan.h"
#include "imgc_miniz.h"
#include "imgc_stb.h"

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
  const unsigned long long ifdAt = (unsigned long long)ifdOffset;
  if (ifdOffset < 8 || ifdAt + 2ull > (unsigned long long)tiffLen) return 0;
  const unsigned int count = rd16(tiff + ifdOffset, little);
  if (count > 256) return 0;  /* a hostile IFD walks nowhere */
  const unsigned long long entry = ifdAt + 2ull;
  for (unsigned int i = 0; i < count; ++i) {
    const unsigned long long at =
        entry + (unsigned long long)i * 12ull;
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
  if (!data || len < 8 || std::memcmp(data, "\x89PNG\r\n\x1a\n", 8) != 0) {
    return false;
  }
  int i = 8;
  while (i + 8 <= len) {
    const unsigned int size = be32(data + i);
    if ((long long)i + 12 + (long long)size > (long long)len) return false;
    if (std::memcmp(data + i + 4, "iCCP", 4) == 0) return true;
    i += 12 + (int)size;
  }
  return false;
}

namespace {

void put16be(std::vector<unsigned char>* out, unsigned int v) {
  out->push_back((unsigned char)((v >> 8) & 0xFF));
  out->push_back((unsigned char)(v & 0xFF));
}

void put16le(std::vector<unsigned char>* out, unsigned int v) {
  out->push_back((unsigned char)(v & 0xFF));
  out->push_back((unsigned char)((v >> 8) & 0xFF));
}

void put32le(std::vector<unsigned char>* out, unsigned int v) {
  out->push_back((unsigned char)(v & 0xFF));
  out->push_back((unsigned char)((v >> 8) & 0xFF));
  out->push_back((unsigned char)((v >> 16) & 0xFF));
  out->push_back((unsigned char)((v >> 24) & 0xFF));
}

void put32be(std::vector<unsigned char>* out, unsigned int v) {
  out->push_back((unsigned char)((v >> 24) & 0xFF));
  out->push_back((unsigned char)((v >> 16) & 0xFF));
  out->push_back((unsigned char)((v >> 8) & 0xFF));
  out->push_back((unsigned char)(v & 0xFF));
}

/* Reads the tags of EXIF IFD0 the policy keeps into meta: the rights
   and description ( ASCII type alone ) and the resolution
   ( XResolution, YResolution, ResolutionUnit ). GPS, serial numbers,
   MakerNotes and every other tag are ignored by construction. Every
   offset is bounds checked against tiffLen and every count is capped
   against hostile inputs. */
void readExifRights(const unsigned char* tiff, int tiffLen,
                    ImgcMetadata* meta) {
  if (tiffLen < 8) return;
  bool little = false;
  if (tiff[0] == 'I' && tiff[1] == 'I' && tiff[2] == 0x2A && tiff[3] == 0x00) {
    little = true;
  } else if (tiff[0] == 'M' && tiff[1] == 'M' && tiff[2] == 0x00 &&
             tiff[3] == 0x2A) {
    little = false;
  } else {
    return;
  }
  const unsigned int ifdOffset = rd32(tiff + 4, little);
  if (ifdOffset < 8 ||
      (unsigned long long)ifdOffset + 2 > (unsigned long long)tiffLen) {
    return;
  }
  const unsigned int count = rd16(tiff + ifdOffset, little);
  if (count > 512) return;
  for (unsigned int i = 0; i < count; ++i) {
    const unsigned long long at = (unsigned long long)ifdOffset + 2ull +
                                  (unsigned long long)i * 12ull;
    if (at + 12 > (unsigned long long)tiffLen) return;
    const unsigned char* e = tiff + (int)at;
    const unsigned int tag = rd16(e, little);
    if (tag == 0x011A || tag == 0x011B) {
      /* XResolution / YResolution : one RATIONAL of 8 bytes behind
         an offset, in the byte order of the file. */
      if (rd16(e + 2, little) != 5 || rd32(e + 4, little) != 1) continue;
      const unsigned int off = rd32(e + 8, little);
      if ((unsigned long long)off + 8 > (unsigned long long)tiffLen) {
        continue;
      }
      const unsigned int num = rd32(tiff + off, little);
      const unsigned int den = rd32(tiff + off + 4, little);
      if (num == 0 || den == 0 || num > 1000000 || den > 1000000) continue;
      if (tag == 0x011A) {
        meta->xNumerator = num;
        meta->xDenominator = den;
      } else {
        meta->yNumerator = num;
        meta->yDenominator = den;
      }
      continue;
    }
    if (tag == 0x0128) {
      /* ResolutionUnit : one SHORT inline, 2 = inch, 3 = cm. */
      if (rd16(e + 2, little) != 3 || rd32(e + 4, little) != 1) continue;
      meta->resolutionUnit = rd16(e + 8, little);
      continue;
    }
    if (tag != 0x010E && tag != 0x013B && tag != 0x8298) continue;
    if (rd16(e + 2, little) != 2) continue;  /* ASCII only */
    const unsigned int values = rd32(e + 4, little);
    if (values == 0 || values > 4096) continue;
    const unsigned char* value = nullptr;
    if (values <= 4) {
      value = e + 8;
    } else {
      const unsigned int off = rd32(e + 8, little);
      if ((unsigned long long)off + values > (unsigned long long)tiffLen) {
        continue;
      }
      value = tiff + off;
    }
    std::string s((const char*)value, values);
    while (!s.empty() && s[s.size() - 1] == '\0') s.erase(s.size() - 1);
    if (tag == 0x010E) {
      meta->description = s;
    } else if (tag == 0x013B) {
      meta->artist = s;
    } else {
      meta->copyright = s;
    }
  }
  /* The resolution is kept only when complete and in an absolute
     unit : an incomplete or unitless answer is dropped rather than
     guessed. The EXIF default of ResolutionUnit is the inch. */
  if (meta->xNumerator == 0 || meta->yNumerator == 0) {
    meta->xNumerator = 0;
    meta->xDenominator = 0;
    meta->yNumerator = 0;
    meta->yDenominator = 0;
    meta->resolutionUnit = 0;
    return;
  }
  if (meta->resolutionUnit == 0) meta->resolutionUnit = 2;
  if (meta->resolutionUnit != 2 && meta->resolutionUnit != 3) {
    meta->xNumerator = 0;
    meta->xDenominator = 0;
    meta->yNumerator = 0;
    meta->yDenominator = 0;
    meta->resolutionUnit = 0;
  }
}

/* output = source * target side / effective source side, rounded to
   the nearest integer, clamped to 1..65535. Integer math only: the
   fidelity of the source never depends on a floating point rounding. */
unsigned int scaleRatio(unsigned int num, unsigned int den, int target,
                        int source) {
  const long long numerator = (long long)num * target;
  const long long denominator = (long long)den * source;
  if (denominator <= 0) return 1;
  long long rounded = (numerator * 2 + denominator) / (denominator * 2);
  if (rounded < 1) rounded = 1;
  if (rounded > 65535) rounded = 65535;
  return (unsigned int)rounded;
}

}  // namespace

bool extractJpegMetadata(const unsigned char* data, int len,
                         ImgcMetadata* out) {
  if (!data || !out || len < 4 || data[0] != 0xFF || data[1] != 0xD8) {
    return false;
  }
  out->icc.clear();
  out->description.clear();
  out->artist.clear();
  out->copyright.clear();
  out->xNumerator = 0;
  out->xDenominator = 0;
  out->yNumerator = 0;
  out->yDenominator = 0;
  out->resolutionUnit = 0;
  /* ICC segments can arrive in any order: they are reassembled by
     sequence number. The bytes ridden by the segments are bounded by
     the source size, and the assembled profile is capped. */
  const size_t kMaxIcc = 4u * 1024u * 1024u;
  std::vector<std::vector<unsigned char> > parts;
  std::vector<bool> have;
  unsigned int iccCount = 0;
  int pos = 2;
  while (pos + 4 <= len) {
    if (data[pos] != 0xFF) break;
    const int marker = data[pos + 1];
    if (marker == 0xFF) {
      pos += 1;  /* a fill byte */
      continue;
    }
    if (marker == 0xDA || marker == 0xD9) break;  /* SOS or EOI */
    if (marker == 0x01 || (marker >= 0xD0 && marker <= 0xD8)) {
      pos += 2;  /* a standalone marker */
      continue;
    }
    const int segLen = (data[pos + 2] << 8) | data[pos + 3];
    if (segLen < 2 || (long long)pos + 2 + segLen > len) break;
    const unsigned char* payload = data + pos + 4;
    const int payloadLen = segLen - 2;
    if (marker == 0xE2 && payloadLen > 14 &&
        std::memcmp(payload, "ICC_PROFILE\0", 12) == 0) {
      const int seq = payload[12];
      const int count = payload[13];
      const int dataLen = payloadLen - 14;
      if (count > 0 && seq >= 1 && seq <= count && dataLen >= 0) {
        if (iccCount == 0) {
          iccCount = (unsigned int)count;
          parts.resize((size_t)count);
          have.assign((size_t)count, false);
        }
        if ((unsigned int)count == iccCount) {
          parts[(size_t)(seq - 1)].assign(payload + 14,
                                          payload + 14 + dataLen);
          have[(size_t)(seq - 1)] = true;
        }
      }
    } else if (marker == 0xE1 && payloadLen > 6 &&
               std::memcmp(payload, "Exif\0\0", 6) == 0) {
      readExifRights(payload + 6, payloadLen - 6, out);
    }
    pos += 2 + segLen;
  }
  if (iccCount > 0) {
    bool complete = true;
    size_t total = 0;
    for (unsigned int i = 0; i < iccCount; ++i) {
      if (!have[i]) {
        complete = false;
        break;
      }
      total += parts[i].size();
    }
    if (complete && total > 0 && total <= kMaxIcc) {
      out->icc.reserve(total);
      for (unsigned int i = 0; i < iccCount; ++i) {
        out->icc.insert(out->icc.end(), parts[i].begin(), parts[i].end());
      }
    }
  }
  return !out->icc.empty() || out->hasRights() || out->hasResolution();
}

std::vector<unsigned char> buildJpegMetadataSegments(const ImgcMetadata& meta) {
  std::vector<unsigned char> out;
  /* APP1: a rebuilt EXIF block that carries the kept tags alone:
     rights, resolution, no orientation tag since the pixels were
     already rotated by the conversion, so carrying it would rotate
     them twice. The JFIF density is never touched: the EXIF alone
     carries the value, faithfully to the source. */
  if (meta.hasRights() || meta.hasResolution()) {
    struct OutEntry {
      unsigned int tag;
      unsigned int type;  /* 2 = ASCII, 3 = SHORT, 5 = RATIONAL */
      std::vector<unsigned char> data;
      unsigned int shortValue;
    };
    std::vector<OutEntry> tags;
    if (!meta.description.empty()) {
      OutEntry e;
      e.tag = 0x010E;
      e.type = 2;
      e.shortValue = 0;
      e.data.assign(meta.description.begin(), meta.description.end());
      e.data.push_back(0);
      tags.push_back(e);
    }
    if (meta.hasResolution()) {
      OutEntry xr;
      xr.tag = 0x011A;
      xr.type = 5;
      xr.shortValue = 0;
      put32le(&xr.data, meta.xNumerator);
      put32le(&xr.data, meta.xDenominator);
      tags.push_back(xr);
      OutEntry yr;
      yr.tag = 0x011B;
      yr.type = 5;
      yr.shortValue = 0;
      put32le(&yr.data, meta.yNumerator);
      put32le(&yr.data, meta.yDenominator);
      tags.push_back(yr);
      OutEntry ru;
      ru.tag = 0x0128;
      ru.type = 3;
      ru.shortValue = meta.resolutionUnit;
      tags.push_back(ru);
    }
    if (!meta.artist.empty()) {
      OutEntry e;
      e.tag = 0x013B;
      e.type = 2;
      e.shortValue = 0;
      e.data.assign(meta.artist.begin(), meta.artist.end());
      e.data.push_back(0);
      tags.push_back(e);
    }
    if (!meta.copyright.empty()) {
      OutEntry e;
      e.tag = 0x8298;
      e.type = 2;
      e.shortValue = 0;
      e.data.assign(meta.copyright.begin(), meta.copyright.end());
      e.data.push_back(0);
      tags.push_back(e);
    }
    std::vector<unsigned char> entries;
    std::vector<unsigned char> area;
    const unsigned int ifdSize =
        2u + (unsigned int)tags.size() * 12u + 4u;
    const unsigned int dataOffset = 8u + ifdSize;  /* TIFF header included */
    for (size_t i = 0; i < tags.size(); ++i) {
      const OutEntry& e = tags[i];
      put16le(&entries, e.tag);
      put16le(&entries, e.type);
      if (e.type == 3) {
        put32le(&entries, 1);
        put16le(&entries, e.shortValue);
        put16le(&entries, 0);
        continue;
      }
      const unsigned int unit = e.type == 5 ? 8u : 1u;
      put32le(&entries, (unsigned int)(e.data.size() / unit));
      if (e.data.size() <= 4) {
        for (unsigned int k = 0; k < 4; ++k) {
          entries.push_back(k < e.data.size() ? e.data[k] : 0);
        }
      } else {
        put32le(&entries, dataOffset + (unsigned int)area.size());
        area.insert(area.end(), e.data.begin(), e.data.end());
      }
    }
    std::vector<unsigned char> tiff;
    tiff.push_back('I');
    tiff.push_back('I');
    tiff.push_back(0x2A);
    tiff.push_back(0x00);
    put32le(&tiff, 8);
    put16le(&tiff, (unsigned int)tags.size());
    tiff.insert(tiff.end(), entries.begin(), entries.end());
    put32le(&tiff, 0);  /* no next IFD */
    tiff.insert(tiff.end(), area.begin(), area.end());
    const unsigned int segLen = 2u + 6u + (unsigned int)tiff.size();
    if (segLen <= 65535u) {
      out.push_back(0xFF);
      out.push_back(0xE1);
      put16be(&out, segLen);
      const char name[6] = {'E', 'x', 'i', 'f', 0, 0};
      out.insert(out.end(), name, name + 6);
      out.insert(out.end(), tiff.begin(), tiff.end());
    }
  }
  /* APP2: the ICC profile split into numbered segments. */
  if (!meta.icc.empty()) {
    const size_t kChunk = 65519u;  /* 65535 - 2 - 14: largest segment */
    const size_t count = (meta.icc.size() + kChunk - 1) / kChunk;
    if (count > 0 && count <= 255) {
      for (size_t seq = 1; seq <= count; ++seq) {
        const size_t begin = (seq - 1) * kChunk;
        const size_t left = meta.icc.size() - begin;
        const size_t chunk = left < kChunk ? left : kChunk;
        out.push_back(0xFF);
        out.push_back(0xE2);
        put16be(&out, (unsigned int)(2 + 14 + chunk));
        const char name[12] = {'I', 'C', 'C', '_', 'P', 'R',
                               'O', 'F', 'I', 'L', 'E', 0};
        out.insert(out.end(), name, name + 12);
        out.push_back((unsigned char)seq);
        out.push_back((unsigned char)count);
        out.insert(out.end(), meta.icc.begin() + begin,
                   meta.icc.begin() + begin + chunk);
      }
    }
  }
  return out;
}

namespace {

bool appendPngChunk(std::vector<unsigned char>* out, const char type[4],
                    const unsigned char* data, size_t len) {
  if (len > 0x7fffffffull) return false;
  put32be(out, (unsigned int)len);
  const size_t crcStart = out->size();
  out->insert(out->end(), type, type + 4);
  if (len > 0) out->insert(out->end(), data, data + len);
  const mz_ulong crc =
      mz_crc32(MZ_CRC32_INIT, out->data() + crcStart, 4 + len);
  put32be(out, (unsigned int)crc);
  return true;
}

bool resolutionToPixelsPerMetre(unsigned int num, unsigned int den,
                                unsigned int unit, unsigned int* out) {
  if (num == 0 || den == 0 || !out) return false;
  unsigned long long value = 0;
  if (unit == 2) {
    /* inch -> metre: num / den * 5000 / 127, rounded. */
    const unsigned long long denominator = (unsigned long long)den * 127ull;
    value = ((unsigned long long)num * 5000ull + denominator / 2ull) /
            denominator;
  } else if (unit == 3) {
    /* centimetre -> metre: num / den * 100, rounded. */
    value = ((unsigned long long)num * 100ull + den / 2ull) / den;
  } else {
    return false;
  }
  if (value == 0 || value > 0xffffffffull) return false;
  *out = (unsigned int)value;
  return true;
}

}  // namespace

bool buildPngMetadataChunks(const ImgcMetadata& meta,
                            std::vector<unsigned char>* out) {
  if (!out) return false;
  out->clear();
  if (meta.icc.size() > 0x7fffffffull) return false;
  if (!meta.icc.empty()) {
    std::vector<unsigned char> compressed;
    if (!stbCompressZlib(meta.icc.data(), (int)meta.icc.size(), &compressed)) {
      return false;
    }
    std::vector<unsigned char> payload;
    const char name[3] = {'I', 'C', 'C'};
    payload.insert(payload.end(), name, name + 3);
    payload.push_back(0);  /* profile name terminator */
    payload.push_back(0);  /* compression method: zlib */
    payload.insert(payload.end(), compressed.begin(), compressed.end());
    if (!appendPngChunk(out, "iCCP", payload.data(), payload.size())) {
      out->clear();
      return false;
    }
  }
  if (meta.hasResolution()) {
    unsigned int xPpm = 0;
    unsigned int yPpm = 0;
    if (resolutionToPixelsPerMetre(meta.xNumerator, meta.xDenominator,
                                   meta.resolutionUnit, &xPpm) &&
        resolutionToPixelsPerMetre(meta.yNumerator, meta.yDenominator,
                                   meta.resolutionUnit, &yPpm)) {
      std::vector<unsigned char> payload;
      put32be(&payload, xPpm);
      put32be(&payload, yPpm);
      payload.push_back(1);  /* pixels per metre */
      if (!appendPngChunk(out, "pHYs", payload.data(), payload.size())) {
        out->clear();
        return false;
      }
    }
  }
  /* Reuse the JPEG policy builder and extract its APP1 payload: the
     PNG eXIf chunk carries the TIFF block alone, without the six-byte
     Exif\0\0 prefix. Both routes therefore keep the same tags. */
  const std::vector<unsigned char> segments = buildJpegMetadataSegments(meta);
  size_t pos = 0;
  while (pos + 4 <= segments.size()) {
    if (segments[pos] != 0xFF) break;
    const unsigned int marker = segments[pos + 1];
    const unsigned int segLen =
        ((unsigned int)segments[pos + 2] << 8) | segments[pos + 3];
    if (segLen < 2 || pos + 2 + segLen > segments.size()) break;
    if (marker == 0xE1) {
      const unsigned char* payload = segments.data() + pos + 4;
      const size_t payloadLen = segLen - 2;
      if (payloadLen > 6 && std::memcmp(payload, "Exif\0\0", 6) == 0) {
        if (!appendPngChunk(out, "eXIf", payload + 6, payloadLen - 6)) {
          out->clear();
          return false;
        }
      }
    }
    pos += 2 + segLen;
  }
  return true;
}

int injectPngMetadata(const unsigned char* png, int pngLen,
                      const unsigned char* chunks, int chunksLen,
                      unsigned char* dst, int* outLen) {
  static const unsigned char kSignature[8] = {0x89, 'P', 'N', 'G',
                                               '\r', '\n', 0x1A, '\n'};
  if (!png || !dst || !outLen || pngLen < 33 || chunksLen < 0 ||
      (chunksLen > 0 && !chunks) ||
      (long long)pngLen + chunksLen > 0x7fffffffll ||
      std::memcmp(png, kSignature, 8) != 0 || be32(png + 8) != 13 ||
      std::memcmp(png + 12, "IHDR", 4) != 0) {
    return -1;
  }
  std::memcpy(dst, png, 33);
  if (chunksLen > 0) std::memcpy(dst + 33, chunks, chunksLen);
  std::memcpy(dst + 33 + chunksLen, png + 33, pngLen - 33);
  *outLen = pngLen + chunksLen;
  return 0;
}

void scaleMetadataResolution(ImgcMetadata* meta, int targetW, int targetH,
                             int sourceW, int sourceH) {
  if (!meta || !meta->hasResolution() || sourceW <= 0 || sourceH <= 0 ||
      targetW <= 0 || targetH <= 0) {
    return;
  }
  /* The unit stays the source one ( inch or cm ): only the values
     follow the resize ratio, the physical print size stays constant,
     a half sized image answers half the dpi. */
  meta->xNumerator =
      scaleRatio(meta->xNumerator, meta->xDenominator, targetW, sourceW);
  meta->yNumerator =
      scaleRatio(meta->yNumerator, meta->yDenominator, targetH, sourceH);
  meta->xDenominator = 1;
  meta->yDenominator = 1;
}

int injectJpegMetadata(const unsigned char* jpeg, int jpegLen,
                       const unsigned char* segments, int segmentsLen,
                       unsigned char* dst, int* outLen) {
  if (!jpeg || !dst || !outLen || jpegLen < 4 || segmentsLen < 0 ||
      (segmentsLen > 0 && !segments) || jpeg[0] != 0xFF ||
      jpeg[1] != 0xD8 ||
      (long long)jpegLen + (long long)segmentsLen > 0x7fffffffll) {
    return -1;
  }
  /* The stb answer starts with SOI and a JFIF APP0: the policy segments
     are inserted right after it, before every other segment. */
  int insertAt = 2;
  if (jpegLen >= 6 && jpeg[2] == 0xFF && jpeg[3] == 0xE0) {
    const int segLen = (jpeg[4] << 8) | jpeg[5];
    if (segLen >= 2 && (long long)insertAt + 2 + segLen <= jpegLen) {
      insertAt += 2 + segLen;
    }
  }
  std::memcpy(dst, jpeg, insertAt);
  if (segmentsLen > 0) {
    std::memcpy(dst + insertAt, segments, segmentsLen);
  }
  std::memcpy(dst + insertAt + segmentsLen, jpeg + insertAt,
              jpegLen - insertAt);
  *outLen = jpegLen + segmentsLen;
  return 0;
}

}  // namespace imgc
