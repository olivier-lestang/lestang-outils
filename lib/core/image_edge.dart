/* The canvas of an image read from its header alone ( lot 257 ):
   the favicons ask the raster formats the size they declare
   BEFORE any decoder allocates its buffers: a png, a jpeg, a gif
   or a webp that hides its canvas or announces a giant one ( the
   decompression bomb ) never reaches the display. The answer is
   the largest edge in pixels, null when the header stays silent.
   SPDX-License-Identifier: MIT. */

/// The largest edge the header of [bytes] declares, null when the
/// bytes are not a png, a jpeg, a gif or a webp, or when the
/// header keeps its canvas to itself.
int? imageEdgeOf(List<int> bytes) {
  final b = bytes;
  int at(int i) => b.length > i ? b[i] : -1;
  int be16(int i) => b.length > i + 1 ? (b[i] << 8) | b[i + 1] : -1;
  int le16(int i) => b.length > i + 1 ? b[i] | (b[i + 1] << 8) : -1;
  int le24(int i) =>
      b.length > i + 2 ? b[i] | (b[i + 1] << 8) | (b[i + 2] << 16) : -1;
  int le32(int i) =>
      b.length > i + 3
          ? b[i] | (b[i + 1] << 8) | (b[i + 2] << 16) | (b[i + 3] << 24)
          : -1;

  /* the png writes its canvas in the IHDR, right behind the
     signature: two big endian words, no chunk walk */
  if (at(0) == 0x89 && at(1) == 0x50 && at(2) == 0x4e && at(3) == 0x47) {
    if (b.length < 24) return null;
    final w = (b[16] << 24) | (b[17] << 16) | (b[18] << 8) | b[19];
    final h = (b[20] << 24) | (b[21] << 16) | (b[22] << 8) | b[23];
    return _edge(w, h);
  }

  /* the gif writes its canvas in the logical screen descriptor */
  if (at(0) == 0x47 && at(1) == 0x49 && at(2) == 0x46) {
    if (b.length < 10) return null;
    return _edge(le16(6), le16(8));
  }

  /* the jpeg walks its segments: the first SOF carries the canvas */
  if (at(0) == 0xff && at(1) == 0xd8) {
    var i = 2;
    while (i + 9 <= b.length) {
      if (b[i] != 0xff) return null;
      final m = b[i + 1];
      /* the markers without a length walk two bytes */
      if (m == 0xd8 || m == 0x01 || (m >= 0xd0 && m <= 0xd7)) {
        i += 2;
        continue;
      }
      final len = be16(i + 2);
      if (len < 2) return null;
      const sof = [
        0xc0, 0xc1, 0xc2, 0xc3, 0xc5, 0xc6, 0xc7,
        0xc9, 0xca, 0xcb, 0xcd, 0xce, 0xcf,
      ];
      if (sof.contains(m)) {
        final h = be16(i + 5);
        final w = be16(i + 7);
        return _edge(w, h);
      }
      if (m == 0xd9) return null; /* the end came without a frame */
      i += 2 + len;
    }
    return null;
  }

  /* the webp carries its canvas in its first chunk */
  if (at(0) == 0x52 && at(1) == 0x49 && at(2) == 0x46 && at(3) == 0x46 &&
      at(8) == 0x57 && at(9) == 0x45 && at(10) == 0x42 && at(11) == 0x50) {
    /* the extended header tells the canvas at once */
    if (at(12) == 0x56 && at(13) == 0x50 &&
        at(14) == 0x38 && at(15) == 0x58) {
      final w = le24(24);
      final h = le24(27);
      if (w < 0 || h < 0) return null;
      return _edge(w + 1, h + 1);
    }
    /* the lossy frame keeps fourteen bits per edge behind its tag */
    if (at(12) == 0x56 && at(13) == 0x50 &&
        at(14) == 0x38 && at(15) == 0x20) {
      final w = le16(26);
      final h = le16(28);
      if (w < 0 || h < 0) return null;
      return _edge(w & 0x3fff, h & 0x3fff);
    }
    /* the lossless frame packs its edges in fourteen bits */
    if (at(12) == 0x56 && at(13) == 0x50 &&
        at(14) == 0x38 && at(15) == 0x4c) {
      if (at(20) != 0x2f) return null;
      final v = le32(21);
      if (v < 0) return null;
      return _edge((v & 0x3fff) + 1, ((v >> 14) & 0x3fff) + 1);
    }
    return null;
  }
  return null;
}

/* the largest edge, null when the canvas is absent or absurd */
int? _edge(int w, int h) {
  if (w <= 0 || h <= 0) return null;
  return w > h ? w : h;
}
