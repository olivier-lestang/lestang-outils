/* Lot 371: the signature status and the save mode it drives, pure
   tests, plus the append-only contract of the incremental save on a
   signed file: the original bytes never move, /Prev walks the
   chain, the second /ID regenerates at every save while the first
   keeps the identity of the original.
   SPDX-License-Identifier: MIT. */

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/pdf_editor_v2/model/signature_status.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart'
    show readSignaturesRaw, stampSaveInfo;

/// One tiny signed PDF: a catalog, one page, one /Sig object whose
/// /ByteRange and hex /Contents ride the dictionary, an /ID pair in
/// the trailer. The offsets of the xref table are computed the way
/// the writers do.
Uint8List _signedPdf() {
  final objs = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [ 3 0 R ] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [ 0 0 612 792 ] >>',
    '<< /Type /Sig /Filter /Adobe.PPKLite '
        '/ByteRange [ 0 20 80 20 ] /Contents <FEEDFACE> >>',
  ];
  final body = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objs.length; i++) {
    offsets.add(body.length);
    body.write('${i + 1} 0 obj ${objs[i]} endobj\n');
  }
  final xrefAt = body.length;
  body.write('xref\n0 5\n0000000000 65535 f \n');
  for (final o in offsets) {
    body.write('${o.toString().padLeft(10, '0')} 00000 n \n');
  }
  body.write('trailer << /Size 5 /Root 1 0 R '
      '/ID [ <0123456789abcdef0123456789abcdef> '
      '<feedfacefeedfacefeedfacefeedface> ] >>\n'
      'startxref\n$xrefAt\n%%EOF\n');
  return Uint8List.fromList(body.toString().codeUnits);
}

/// The /ID pairs of a file, in the order of the trailer chain.
List<List<String>> _idsOf(Uint8List bytes) {
  final text = latin1.decode(bytes);
  return [
    for (final m in RegExp(
            r'/ID \[ <([0-9a-fA-F]+)> <([0-9a-fA-F]+)> \]')
        .allMatches(text))
      [m.group(1)!, m.group(2)!]
  ];
}

void main() {
  test('the ByteRange covers the whole file only when it spans it',
      () {
    expect(byteRangeCoversAll([0, 20, 80, 20], 100), isTrue);
    expect(byteRangeCoversAll([0, 20, 70, 20], 100), isFalse);
    expect(byteRangeCoversAll([1, 20, 79, 20], 100), isFalse);
    expect(byteRangeCoversAll([0, 20, 80], 100), isFalse);
  });

  test('the status: none, valid, partial', () {
    expect(sigStatusOf([], 100, []), 'none');
    expect(
      sigStatusOf([
        {
          'byteRange': [0, 20, 80, 20]
        }
      ], 100, [true]),
      'valid',
    );
    /* a partial coverage answers partial even when it verifies */
    expect(
      sigStatusOf([
        {
          'byteRange': [0, 20, 70, 20]
        }
      ], 100, [true]),
      'partial',
    );
    /* a full coverage that fails its verification answers partial */
    expect(
      sigStatusOf([
        {
          'byteRange': [0, 20, 80, 20]
        }
      ], 100, [false]),
      'partial',
    );
    /* two signatures, one partial: partial */
    expect(
      sigStatusOf([
        {
          'byteRange': [0, 20, 80, 20]
        },
        {
          'byteRange': [0, 20, 70, 20]
        }
      ], 100, [true, true]),
      'partial',
    );
  });

  test('only a signed or certified file asks an incremental save',
      () {
    expect(needsIncrementalSave('none', false), isFalse);
    expect(needsIncrementalSave('valid', false), isTrue);
    expect(needsIncrementalSave('partial', false), isTrue);
    expect(needsIncrementalSave('none', true), isTrue);
  });

  test('the raw seats of the signed file answer', () {
    final sigs = readSignaturesRaw(_signedPdf());
    expect(sigs.length, 1);
    expect(sigs.first['byteRange'], [0, 20, 80, 20]);
  });

  test('the incremental save appends: the original bytes never '
      'move, /Prev walks the chain', () {
    final src = _signedPdf();
    final out = stampSaveInfo(src, "D:20261212170000+01'00'");
    expect(out.length, greaterThan(src.length));
    expect(out.sublist(0, src.length), src);
    final text = latin1.decode(out);
    expect(text.contains('/Prev'), isTrue);
    /* the /Prev points at the xref of the original */
    final startxref = RegExp(r'startxref\n(\d+)\n%%EOF')
        .firstMatch(latin1.decode(src))!;
    expect(text.contains('/Prev ${startxref.group(1)}'), isTrue);
  });

  test('the second /ID regenerates at every save, the first keeps '
      'the identity of the original', () {
    final src = _signedPdf();
    final a = stampSaveInfo(src, "D:20261212170000+01'00'");
    final b = stampSaveInfo(src, "D:20261212180000+01'00'");
    final idsA = _idsOf(a);
    final idsB = _idsOf(b);
    final original = _idsOf(src);
    expect(idsA.last[0], original.first[0]);
    expect(idsB.last[0], original.first[0]);
    expect(idsA.last[1], isNot(idsB.last[1]));
  });
}
