/* The pitfalls the lot 389 audit found on the crypt side: the
   PDFDocEncoding table ( 0xA0 is the Euro there, 0x9F and 0xAD are
   undefined codes, so U+00A0, U+00AD and U+0178 have no byte at all ),
   the /Length name boundary of the whole-file pass ( /Length1 of a
   Type1 font stream is not a /Length of 1 ) and the criterion of the
   fresh xref. The native twin pins the same /Length1 case in
   native/pdf_crypt/pdf_crypt_smoke.cpp.
   No real password rides here: the file key is a fixed vector.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/pdf_crypt.dart';
import 'package:lestang_outils/features/pdf_crypt/domain/src/rc4.dart';
import 'package:lestang_outils/features/pdf_crypt/domain/src/stream_crypt.dart';

/* RC4-128 ( /V 2 /R 3, /CFM /V2 ): the object key is
   MD5( fk || obj || gen ) truncated to min( 16 + 5, 16 ) bytes. */
EncryptInfo _info() => EncryptInfo(
      filter: 'Standard',
      v: 2,
      r: 3,
      p: -3392,
      lengthBytes: 16,
      encryptMetadata: true,
      cfm: 'V2',
      stmF: 'StdCF',
      strF: 'StdCF',
      u: Uint8List(32),
      o: Uint8List(32),
      ue: Uint8List(0),
      oe: Uint8List(0),
      perms: Uint8List(0),
      id0: Uint8List.fromList(const <int>[
        0x01, 0x23, 0x45, 0x67, 0x89, 0xab, 0xcd, 0xef,
        0xfe, 0xdc, 0xba, 0x98, 0x76, 0x54, 0x32, 0x10,
      ]),
      scheme: CryptScheme.rc4_128,
    );

void main() {
  test('a /Length1 font stream survives the whole-file pass', () {
    final e = _info();
    final fk = Uint8List.fromList(
        List<int>.generate(16, (int i) => 0x10 + i));
    /* the stream of object 3, generation 0 */
    final key = objectKeyOfDart(e, fk, 3, 0);
    final clear = latin1.encode('ABCDEFGH');
    final ct = rc4(key, clear);
    final pdf = StringBuffer()
      ..write('%PDF-1.4\n')
      ..write('1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n')
      ..write('2 0 obj\n<< /Type /Pages /Kids [ ] /Count 0 >>\nendobj\n')
      ..write('3 0 obj\n<< /Length 8 /Length1 50 /Length2 40 /Length3 30 >>\n')
      ..write('stream\n')
      ..write(latin1.decode(ct))
      ..write('\nendstream\nendobj\n')
      ..write('trailer\n<< /Size 4 /Root 1 0 R /Encrypt 9 0 R >>\n')
      ..write('startxref\n0\n%%EOF\n');
    final res = decryptPdfBytesDart(
        e, fk, Uint8List.fromList(latin1.encode(pdf.toString())));
    final out = latin1.decode(res.bytes);
    expect(res.allStreamsClear, isTrue);
    expect(out, contains('/Length 8 /Length1 50 /Length2 40 /Length3 30'));
    expect(out, isNot(contains('/Length8')));
    expect(out, contains('ABCDEFGH'));
  });

  test('the PDFDocEncoding table of Annex D', () {
    expect(pdfDocEncode('abc'), Uint8List.fromList(<int>[0x61, 0x62, 0x63]));
    expect(pdfDocEncode('é'), Uint8List.fromList(<int>[0xE9]));
    expect(pdfDocEncode('€'), Uint8List.fromList(<int>[0x80]));
    expect(pdfDocEncode('Œ'), Uint8List.fromList(<int>[0x8C]));
    /* 0xA0 is the Euro: the no-break space has no byte at all */
    expect(pdfDocEncode('\u00A0'), Uint8List.fromList(<int>[0x3F]));
    /* 0xAD ( soft hyphen ) and 0x9F are undefined codes */
    expect(pdfDocEncode('\u00AD'), Uint8List.fromList(<int>[0x3F]));
    expect(pdfDocEncode('\u0178'), Uint8List.fromList(<int>[0x3F]));
    expect(pdfDocEncode('日'), Uint8List.fromList(<int>[0x3F]));
    expect(isPdfDocEncodable('\u00A0'), isFalse);
    expect(isPdfDocEncodable('\u00AD'), isFalse);
    expect(isPdfDocEncodable('\u0178'), isFalse);
    expect(isPdfDocEncodable('café'), isTrue);
    expect(isPdfDocEncodable('€'), isTrue);
    expect(isPdfDocEncodable('ÿ'), isTrue);
    expect(isPdfDocEncodable('Привет'), isFalse);
  });
}
