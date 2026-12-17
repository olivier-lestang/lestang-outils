/* Lot 472: the certification signature read on the raw bytes
   ( /Perms /DocMDP, ISO 32000-2 12.8.2.2 ).
   SPDX-License-Identifier: MIT. */

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart';

/// A tiny PDF whose catalog names a certification signature: the
/// offsets and the table of the cross reference are written here, the
/// way a producer writes them.
Uint8List certificationPdf(int p,
    {bool viaPerms = true, String version = '1.2', bool signed = true}) {
  final objs = <String>[
    '<< /Type /Catalog /Pages 2 0 R${viaPerms ? ' /Perms 5 0 R' : ''} >>',
    '<< /Type /Pages /Kids [] /Count 0 >>',
    signed
        ? '<< /Type /Sig /ByteRange [0 10 20 30] /Contents <00>'
            ' /Reference [ << /Type /SigRef /TransformMethod /DocMDP'
            ' /TransformParams << /P $p /V /$version >> >> ] >>'
        : '<< /Type /X >>',
    '<< /Type /X >>',
    '<< /DocMDP 3 0 R >>',
  ];
  final b = StringBuffer('%PDF-1.7\n');
  final offs = <int>[];
  for (var i = 0; i < objs.length; i++) {
    offs.add(b.length);
    b.write('${i + 1} 0 obj\n${objs[i]}\nendobj\n');
  }
  final xref = b.length;
  b.write('xref\n0 ${objs.length + 1}\n0000000000 65535 f \n');
  for (final o in offs) {
    b.write('${o.toString().padLeft(10, '0')} 00000 n \n');
  }
  b.write('trailer\n<< /Size ${objs.length + 1} /Root 1 0 R >>\n');
  b.write('startxref\n$xref\n%%EOF\n');
  return Uint8List.fromList(b.toString().codeUnits);
}

void main() {
  test('the catalog names the certification and its level ( lot 472 )', () {
    for (final p in [1, 2, 3]) {
      final m = readDocMdp(certificationPdf(p));
      expect(m, isNotNull);
      expect(m!.p, p);
      expect(m.fromPerms, isTrue);
      expect(m.sigNum, 3);
    }
  });

  test('a transform without the catalog entry is still read', () {
    final m = readDocMdp(certificationPdf(2, viaPerms: false));
    expect(m, isNotNull);
    expect(m!.p, 2);
    expect(m.fromPerms, isFalse);
    expect(m.sigNum, 3);
  });

  test('a file without a certification answers null', () {
    expect(readDocMdp(certificationPdf(3, signed: false)), isNull);
  });

  test('a level the ISO never defines is not guessed', () {
    expect(readDocMdp(certificationPdf(4)), isNull);
    expect(readDocMdp(certificationPdf(0)), isNull);
  });

  test('a transform of a version this reader does not know is left', () {
    expect(readDocMdp(certificationPdf(1, version: '1.3')), isNull);
    expect(readDocMdp(certificationPdf(1, version: '1.2')), isNotNull);
  });

  test('bytes that do not parse answer null, never a throw', () {
    expect(readDocMdp(Uint8List.fromList('not a pdf'.codeUnits)), isNull);
  });
}
