/* Lot 300: the compressed save of the stamper. The rewrite of
   compressPdfTask answers a file whose cross reference is an
   xref stream ( flated, the PNG Up predictor of lot 298 ) and
   whose small objects stay where the source held them; the
   stamper must read its own answer back, the round trip walks:
   a stamped annotation on the compressed file lands in its
   /Annots and reads again. Pure Dart, no engine.
   SPDX-License-Identifier: MIT. */

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart';

/// One tiny classic PDF ( a catalog, one page ), the offsets of
/// its xref table computed the way the writers do.
Uint8List _tinyPdf() {
  final objs = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [ 3 0 R ] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [ 0 0 612 792 ] >>',
  ];
  final body = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objs.length; i++) {
    offsets.add(body.length);
    body.write('${i + 1} 0 obj ${objs[i]} endobj\n');
  }
  final xrefAt = body.length;
  body.write('xref\n0 4\n0000000000 65535 f \n');
  for (final o in offsets) {
    body.write('${o.toString().padLeft(10, '0')} 00000 n \n');
  }
  body.write('trailer << /Size 4 /Root 1 0 R >>\n'
      'startxref\n$xrefAt\n%%EOF\n');
  return Uint8List.fromList(body.toString().codeUnits);
}

void main() {
  test('the compressed save grows an xref stream, readable back', () {
    final src = _tinyPdf();
    final out = compressPdfTask(src);
    /* the header and the shape of the modern files */
    expect(String.fromCharCodes(out, 0, 8), '%PDF-1.7');
    final text = String.fromCharCodes(out);
    expect(text.contains('/Type /XRef'), isTrue);
    expect(text.contains('/Predictor 12'), isTrue);
    expect(text.contains('/DecodeParms << /Columns 7'), isTrue);
    expect(text.contains('startxref'), isTrue);
    /* the classic table of the source is gone */
    expect(text.contains('xref\n0 4'), isFalse);
    /* the round trip: the stamper reads its own answer, a stamped
       annotation on the compressed file lands and reads back */
    final stamped = stampAnnots(out, [
      const PdfAnnot(
          subtype: PdfAnnotSubtype.square,
          page: 1,
          rect: [10, 40, 40, 80],
          author: 'Test',
          modified: "D:20261209090000+01'00'"),
    ]);
    final back = readAnnots(stamped);
    expect(back.length, 1);
    expect(back.first.author, 'Test');
    expect(back.first.subtype, PdfAnnotSubtype.square);
  });

  test('the compressed save refuses nothing: the source answers', () {
    /* a broken file walks in, the same bytes walk out */
    final broken = Uint8List.fromList('not a pdf at all'.codeUnits);
    expect(compressPdfTask(broken), same(broken));
  });

  test('the compressed save of a compressed file stays readable', () {
    /* twice: the rewrite of a rewrite, the numbers never dangle */
    final once = compressPdfTask(_tinyPdf());
    final twice = compressPdfTask(once);
    expect(twice.length, lessThan(once.length + once.length));
    final stamped = stampAnnots(twice, [
      const PdfAnnot(
          subtype: PdfAnnotSubtype.square,
          page: 1,
          rect: [10, 40, 40, 80],
          author: 'Twice'),
    ]);
    expect(readAnnots(stamped).length, 1);
  });
}
