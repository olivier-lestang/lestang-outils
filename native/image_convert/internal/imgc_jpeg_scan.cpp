/* Lot 512: the JPEG segment walk. Two questions: the dimensions of
   the SOF, and the weight of the bytes that trail the EOI. The cahier
   des charges of the 19/12 pinned the second: a payload never shown
   can hide after the EOI of a JPEG, the re-encode of imgc_convert
   drops it by construction and the probe REPORTS it so the import
   UI answers it. The walk is bounds-checked at every marker: a
   truncated or hostile file answers flags, never a read past len.
   Lot 513: the same walk answers the APP1 of the EXIF and the APP2
   of the ICC profile through jpegAppSegment.
   SPDX-License-Identifier: MIT. */
#include "imgc_jpeg_scan.h"

#include <cstring>

namespace imgc {

namespace {

unsigned int be16(const unsigned char* p) {
  return ((unsigned int)p[0] << 8) | (unsigned int)p[1];
}

bool standalone(int marker) {
  return marker == 0xD8 || marker == 0xD9 || marker == 0x01 ||
         (marker >= 0xD0 && marker <= 0xD7);
}

bool isSof(int marker) {
  return marker >= 0xC0 && marker <= 0xCF && marker != 0xC4 &&
         marker != 0xC8 && marker != 0xCC;
}

/* The byte length of the segment header starting at i: 2 marker
   bytes + the length field. Returns -1 when the walk cannot read a
   header here. */
int segmentLength(const unsigned char* data, int len, int i) {
  if (i + 4 > len) return -1;
  const unsigned int raw = be16(data + i + 2);
  if (raw < 2u) return -1;
  return 2 + (int)raw;
}

/* Answers the position of the marker that ends the entropy data of a
   SOS, or -1 when the scan meets the bounds first. FF 00 is a stuffed
   byte, FF D0-D7 a restart, FF FF a fill: none of them ends the
   scan. */
int nextMarkerAfterSos(const unsigned char* data, int len, int sosEnd) {
  int k = sosEnd;
  while (k + 1 < len) {
    if (data[k] == 0xFF) {
      const int next = data[k + 1];
      if (next == 0x00 || (next >= 0xD0 && next <= 0xD7)) {
        k += 2;
        continue;
      }
      if (next == 0xFF) {
        k += 1;
        continue;
      }
      return k;
    }
    ++k;
  }
  return -1;
}

}  // namespace

int jpegDimensions(const unsigned char* data, int len, int* w, int* h) {
  if (!data || !w || !h || len < 4) return 0;
  if (data[0] != 0xFF || data[1] != 0xD8) return 0;
  int i = 2;
  while (i + 1 < len) {
    if (data[i] != 0xFF) return 0;
    const int marker = data[i + 1];
    if (marker == 0xFF) {  /* fill byte before a marker */
      ++i;
      continue;
    }
    if (standalone(marker)) {
      i += 2;
      continue;
    }
    const int seg = segmentLength(data, len, i);
    if (seg < 0) return 0;
    if (isSof(marker)) {
      if (seg < 9 || i + 9 > len) return 0;
      *h = (int)be16(data + i + 5);
      *w = (int)be16(data + i + 7);
      return 1;
    }
    if (marker == 0xDA) {
      const int next = nextMarkerAfterSos(data, len, i + seg);
      if (next < 0) return 0;
      i = next;
      continue;
    }
    i += seg;
  }
  return 0;
}

int jpegTrailingAfterEoi(const unsigned char* data, int len, int* trailing,
                         int* allZero) {
  if (!data || !trailing || !allZero || len < 4) return 0;
  if (data[0] != 0xFF || data[1] != 0xD8) return 0;
  *trailing = 0;
  *allZero = 0;
  int eoi = -1;
  int i = 2;
  while (i + 1 < len) {
    if (data[i] != 0xFF) break;  /* desynchronized: no EOI */
    const int marker = data[i + 1];
    if (marker == 0xFF) {
      ++i;
      continue;
    }
    if (marker == 0xD9) {
      eoi = i;
      break;
    }
    if (standalone(marker)) {
      i += 2;
      continue;
    }
    const int seg = segmentLength(data, len, i);
    if (seg < 0) break;
    if (marker == 0xDA) {
      const int next = nextMarkerAfterSos(data, len, i + seg);
      if (next < 0) break;
      i = next;
      continue;
    }
    if (i + seg > len) break;  /* truncated header: no EOI inside */
    i += seg;
  }
  if (eoi < 0) return 0;
  const int after = eoi + 2;
  if (after > len) return 0;
  *trailing = len - after;
  int zero = 1;
  for (int k = after; k < len; ++k) {
    if (data[k] != 0) {
      zero = 0;
      break;
    }
  }
  *allZero = zero;
  return 1;
}

const unsigned char* jpegAppSegment(const unsigned char* data, int len,
                                    int appMarker, const char* signature,
                                    int signatureLen, int* payloadLen) {
  if (!data || !signature || signatureLen < 0 || len < 4) return nullptr;
  if (data[0] != 0xFF || data[1] != 0xD8) return nullptr;
  int i = 2;
  while (i + 1 < len) {
    if (data[i] != 0xFF) return nullptr;
    const int marker = data[i + 1];
    if (marker == 0xFF) {
      ++i;
      continue;
    }
    if (standalone(marker)) {
      i += 2;
      continue;
    }
    const int seg = segmentLength(data, len, i);
    if (seg < 0) return nullptr;
    if (marker == appMarker && seg >= 4 + signatureLen &&
        i + seg <= len) {
      const unsigned char* payload = data + i + 4;
      const int payloadBytes = seg - 4;
      if (std::memcmp(payload, signature, (size_t)signatureLen) == 0) {
        if (payloadLen) *payloadLen = payloadBytes;
        return payload;
      }
    }
    if (marker == 0xDA) {
      const int next = nextMarkerAfterSos(data, len, i + seg);
      if (next < 0) return nullptr;
      i = next;
      continue;
    }
    i += seg;
  }
  return nullptr;
}

}  // namespace imgc
