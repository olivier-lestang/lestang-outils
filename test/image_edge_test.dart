/* The canvas sniffing of the images ( lot 257 ): the headers of
   the png, the jpeg, the gif and the webp say their size, the bomb
   that declares a giant canvas dies before any decoder, the ico
   skips its oversized entries and the svg refuses the documents
   too dense to paint.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/favicon.dart';
import 'package:lestang_outils/core/ico.dart';
import 'package:lestang_outils/core/image_edge.dart';
import 'package:lestang_outils/core/raster.dart';

/* the header of a png, the IHDR alone, no pixels behind */
Uint8List pngHeader(int w, int h) {
  final b = BytesBuilder();
  b.add([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  b.add([0, 0, 0, 13]);
  b.add('IHDR'.codeUnits);
  final v = ByteData(13);
  v.setUint32(0, w);
  v.setUint32(4, h);
  v.setUint8(8, 8); /* the depth */
  v.setUint8(9, 6); /* rgba */
  b.add(v.buffer.asUint8List());
  return b.toBytes();
}

/* the header of a gif, the logical screen descriptor alone */
Uint8List gifHeader(int w, int h) {
  final b = BytesBuilder();
  b.add('GIF89a'.codeUnits);
  final v = ByteData(5);
  v.setUint16(0, w, Endian.little);
  v.setUint16(2, h, Endian.little);
  b.add(v.buffer.asUint8List());
  b.add([0]); /* the packed field, whatever it says */
  return b.toBytes();
}

/* the header of a jpeg: the APP0 walks, the SOF0 answers */
Uint8List jpegHeader(int w, int h) {
  final b = BytesBuilder();
  b.add([0xff, 0xd8]);
  b.add([0xff, 0xe0, 0, 2]); /* the APP0 and its empty length */
  b.add([0xff, 0xc0, 0, 17, 8]); /* the SOF0, its length, the depth */
  final v = ByteData(4);
  v.setUint16(0, h);
  v.setUint16(2, w);
  b.add(v.buffer.asUint8List());
  return b.toBytes();
}

/* the extended header of a webp */
Uint8List webpVp8x(int w, int h) {
  final b = BytesBuilder();
  b.add('RIFF'.codeUnits);
  b.add([0, 0, 0, 0]);
  b.add('WEBP'.codeUnits);
  b.add('VP8X'.codeUnits);
  b.add([10, 0, 0, 0]); /* the size of the chunk */
  b.add([0, 0, 0, 0]); /* the flags and the reserved bytes */
  /* the canvas counts twenty four bits: the pack spells the bytes */
  b.add([(w - 1) & 0xff, ((w - 1) >> 8) & 0xff, ((w - 1) >> 16) & 0xff]);
  b.add([(h - 1) & 0xff, ((h - 1) >> 8) & 0xff, ((h - 1) >> 16) & 0xff]);
  return b.toBytes();
}

/* the lossless header of a webp, its edges packed in bits */
Uint8List webpVp8l(int w, int h) {
  final v = (w - 1) | ((h - 1) << 14);
  final b = BytesBuilder();
  b.add('RIFF'.codeUnits);
  b.add([0, 0, 0, 0]);
  b.add('WEBP'.codeUnits);
  b.add('VP8L'.codeUnits);
  b.add([5, 0, 0, 0]);
  b.add([0x2f]);
  b.add([v & 0xff, (v >> 8) & 0xff, (v >> 16) & 0xff, (v >> 24) & 0xff]);
  return b.toBytes();
}

/* a dib of an ico entry, its pixels optional ( the bomb never
   pays for the bytes it lies about ) */
Uint8List dib(int w, int h, {bool pixels = true}) {
  final b = BytesBuilder();
  final v = ByteData(40);
  v.setUint32(0, 40, Endian.little);
  v.setInt32(4, w, Endian.little);
  v.setInt32(8, h * 2, Endian.little); /* the doubled height */
  v.setUint16(12, 1, Endian.little);
  v.setUint16(14, 32, Endian.little);
  b.add(v.buffer.asUint8List());
  if (pixels) {
    b.add(List<int>.filled(w * h * 4, 255));
    b.add(List<int>.filled(((w + 31) ~/ 32) * 4 * h, 0)); /* the mask */
  }
  return b.toBytes();
}

/* an ico around its dib images */
Uint8List icoOf(List<Uint8List> dibs) {
  final b = BytesBuilder();
  b.add([0, 0, 1, 0, dibs.length, 0]);
  var off = 6 + dibs.length * 16;
  for (final d in dibs) {
    final w = ByteData.sublistView(d).getInt32(4, Endian.little);
    final h = ByteData.sublistView(d).getInt32(8, Endian.little) ~/ 2;
    final e = ByteData(16);
    e.setUint8(0, w >= 256 ? 0 : w);
    e.setUint8(1, h >= 256 ? 0 : h);
    e.setUint16(4, 1, Endian.little);
    e.setUint16(6, 32, Endian.little);
    e.setUint32(8, d.length, Endian.little);
    e.setUint32(12, off, Endian.little);
    b.add(e.buffer.asUint8List());
    off += d.length;
  }
  for (final d in dibs) {
    b.add(d);
  }
  return b.toBytes();
}

void main() {
  test('the png header says its canvas', () {
    expect(imageEdgeOf(pngBytes(64, 32, Uint8List(64 * 32 * 4))), 64);
    expect(imageEdgeOf(pngHeader(20000, 20000)), 20000);
    expect(imageEdgeOf(Uint8List.fromList([0x89, 0x50, 0x4e, 0x47])),
        isNull);
  });

  test('the gif, jpeg and webp headers say their canvas', () {
    expect(imageEdgeOf(gifHeader(100, 50)), 100);
    expect(imageEdgeOf(jpegHeader(100, 32)), 100);
    expect(imageEdgeOf(webpVp8x(100, 50)), 100);
    expect(imageEdgeOf(webpVp8l(100, 50)), 100);
    expect(imageEdgeOf(const []), isNull);
  });

  test('the pass-through asks a sane canvas before the decoder', () {
    final png = pngBytes(8, 8, Uint8List(8 * 8 * 4));
    expect(convertIcon(png), png);
    /* the bombs die at the sniffing, whatever their container */
    expect(convertIcon(pngHeader(20000, 20000)), isNull);
    expect(convertIcon(gifHeader(20000, 20000)), isNull);
    expect(convertIcon(jpegHeader(20000, 20000)), isNull);
    expect(convertIcon(webpVp8x(20000, 20000)), isNull);
    /* a fragment without its header never reaches a decoder */
    expect(
        convertIcon(
            Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 1, 2, 3])),
        isNull);
    expect(convertIcon(Uint8List.fromList([1, 2, 3, 4])), isNull);
  });

  test('the ico skips the entries that walk over its edge', () {
    final giant = icoOf([dib(4000, 4000, pixels: false)]);
    expect(icoToPng(giant), isNull);
    final mixed = icoOf([dib(4000, 4000, pixels: false), dib(2, 2)]);
    expect(icoToPng(mixed), isNotNull);
  });

  test('the svg renderer refuses the documents too dense to paint',
      () {
    String rects(int n) => List<String>.generate(
        n,
        (i) => '<rect x="1" y="1" width="2" height="2" '
            'fill="#000"/>').join();
    const head =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">';
    final dense = '$head${rects(300)}</svg>';
    expect(rasterizeSvgToPng(dense, maxShapes: 100), isNull);
    expect(rasterizeSvgToPng(dense), isNotNull);
  });
}
