/* Decoder of the .ico favicons: the container of Windows carries
   png or dib images ( a bmp without its file header, the height
   doubled, an and-mask under the pixels ). The answer is the png
   of the largest readable image — a png payload returns as it is,
   a dib of 32, 24 or 8 bits decodes here, the 32 bits with the
   alpha of the mask when the bytes carry none. Nothing decodes,
   the answer is null and the caller falls back on the initial of
   the name.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'package:lestang_outils/core/image_edge.dart' show imageEdgeOf;
import 'package:lestang_outils/core/raster.dart' show pngBytes;

class _Entry {
  final int w, h, bits, offset, size;
  const _Entry(this.w, this.h, this.bits, this.offset, this.size);
  int get area => w * h;
}

/* the png bytes of the largest readable image of the container */
/// Reads the largest PNG entry of an .ico file, null when none or
/// when an image walks over [maxEdge] pixels of edge ( lot 257 ).
Uint8List? icoToPng(Uint8List b, {int maxEdge = 1024}) {
  if (b.length < 6) return null;
  final head = ByteData.sublistView(b, 0, 6);
  if (head.getUint16(0, Endian.little) != 0 ||
      head.getUint16(2, Endian.little) != 1) {
    return null;
  }
  final count = head.getUint16(4, Endian.little);
  if (count == 0) return null;
  final entries = <_Entry>[];
  for (var i = 0; i < count && 6 + (i + 1) * 16 <= b.length; i++) {
    final e = ByteData.sublistView(b, 6 + i * 16, 6 + (i + 1) * 16);
    final bits = e.getUint16(6, Endian.little);
    final size = e.getUint32(8, Endian.little);
    final off = e.getUint32(12, Endian.little);
    if (size == 0 || off + size > b.length) continue;
    /* the dib knows its own size, the byte of the entry rounds up */
    var w = e.getUint8(0) == 0 ? 256 : e.getUint8(0);
    var h = e.getUint8(1) == 0 ? 256 : e.getUint8(1);
    if (off + 12 <= b.length &&
        b[off] != 0x89 &&
        b[off + 8] > 0) {
      final v = ByteData.sublistView(b, off, b.length);
      w = v.getInt32(4, Endian.little).abs();
      h = v.getInt32(8, Endian.little).abs() ~/ 2;
    }
    if (w == 0 || h == 0) continue;
    /* lot 257: a giant canvas asks the decoder for gigabytes, the
       icon of a tile never needs more than its badge */
    if (w > maxEdge || h > maxEdge) continue;
    entries.add(_Entry(w, h, bits, off, size));
  }
  /* the largest image wins, the deepest bits departage */
  entries.sort((a, b) {
    final byArea = b.area.compareTo(a.area);
    return byArea != 0 ? byArea : b.bits.compareTo(a.bits);
  });
  for (final e in entries) {
    final d = Uint8List.sublistView(b, e.offset, e.offset + e.size);
    if (d.length >= 8 &&
        d[0] == 0x89 &&
        d[1] == 0x50 &&
        d[2] == 0x4e &&
        d[3] == 0x47) {
      /* lot 257: a png that hides a giant canvas never reaches the
         decoder of the display */
      final e = imageEdgeOf(d);
      if (e != null && e <= maxEdge) return d;
      continue;
    }
    final png = _dibToPng(d);
    if (png != null) return png;
  }
  return null;
}

Uint8List? _dibToPng(Uint8List d) {
  if (d.length < 40) return null;
  final v = ByteData.sublistView(d, 0, 40);
  final header = v.getUint32(0, Endian.little);
  if (header < 40) return null;
  final w = v.getInt32(4, Endian.little).abs();
  final rawH = v.getInt32(8, Endian.little);
  final bottomUp = rawH > 0;
  final h = (rawH == 0 ? 0 : rawH.abs() ~/ 2);
  final bits = v.getUint16(14, Endian.little);
  final compression = v.getUint32(16, Endian.little);
  if (w == 0 || h == 0 || compression != 0) return null;
  if (bits != 32 && bits != 24 && bits != 8 && bits != 4) return null;
  final row = ((w * bits + 31) ~/ 32) * 4;
  var p = header;
  Uint8List? palette;
  if (bits == 8) {
    if (p + 1024 > d.length) return null;
    palette = Uint8List.sublistView(d, p, p + 1024);
    p += 1024;
  } else if (bits == 4) {
    if (p + 64 > d.length) return null;
    palette = Uint8List.sublistView(d, p, p + 64);
    p += 64;
  }
  if (p + row * h > d.length) return null;
  /* the and-mask follows the pixels: 0 paints, 1 hides */
  final maskRow = ((w + 31) ~/ 32) * 4;
  final maskAt = p + row * h;
  final hasMask = bottomUp && maskAt + maskRow * h <= d.length;
  bool maskBit(int x, int y) {
    if (!hasMask) return false;
    final o = maskAt + y * maskRow + (x >> 3);
    return (d[o] >> (7 - (x & 7))) & 1 != 0;
  }

  final out = Uint8List(w * h * 4);
  var alphaSeen = false;
  for (var y = 0; y < h; y++) {
    final sy = bottomUp ? h - 1 - y : y;
    for (var x = 0; x < w; x++) {
      final o = (y * w + x) * 4;
      if (maskBit(x, sy)) continue; /* stays transparent */
      if (bits == 32) {
        final q = p + sy * row + x * 4;
        out[o] = d[q + 2];
        out[o + 1] = d[q + 1];
        out[o + 2] = d[q];
        out[o + 3] = d[q + 3];
        if (d[q + 3] != 0) alphaSeen = true;
      } else if (bits == 24) {
        final q = p + sy * row + x * 3;
        out[o] = d[q + 2];
        out[o + 1] = d[q + 1];
        out[o + 2] = d[q];
        out[o + 3] = 255;
        alphaSeen = true;
      } else if (bits == 8) {
        final q = p + sy * row + x;
        final c = d[q] * 4;
        out[o] = palette![c + 2];
        out[o + 1] = palette[c + 1];
        out[o + 2] = palette[c];
        out[o + 3] = 255;
        alphaSeen = true;
      } else {
        /* two pixels per byte, the high nibble paints the even x */
        final q = p + sy * row + (x >> 1);
        final c = ((x & 1) == 0 ? d[q] >> 4 : d[q] & 0x0f) * 4;
        out[o] = palette![c + 2];
        out[o + 1] = palette[c + 1];
        out[o + 2] = palette[c];
        out[o + 3] = 255;
        alphaSeen = true;
      }
    }
  }
  /* the 32 bits dib of the old tooling carries 0 in the alpha
     byte: the mask alone knows the transparency */
  if (bits == 32 && !alphaSeen && hasMask) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        out[((bottomUp ? h - 1 - y : y) * w + x) * 4 + 3] =
            maskBit(x, bottomUp ? h - 1 - y : y) ? 0 : 255;
      }
    }
  }
  return pngBytes(w, h, out);
}
