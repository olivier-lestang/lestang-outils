/* lot 409: an object stream ( /Type /ObjStm ) carries its objects with
   internal offsets, and a CLASSIC xref table cannot point at them: a row
   knows only 'in use at offset N' or 'free', a compressed object has no
   offset of its own, and the free row the fresh table writes for every
   number the scan did not find would DELETE it. Type 2 exists only in a
   cross-reference STREAM ( /Type /XRef, binary rows, /W widths ).
   The pass appends one, and this test pins it on the twin:
   - the fresh table is an xref stream, /W [1 5 3], no classic table;
   - object 6, carried by the stream 3, gets the row ( 2, 3, 0 );
   - the object 0 row stays the head of the free list, the object 9
     ( the blanked /Encrypt ) is free, and the xref stream names its own
     offset;
   - an /ObjStm the pass cannot read ( a filter that is not Flate ) keeps
     the old veto of the lot 368: the original bytes come back.
   The stream vector is AESV3 with the file key of the lot 381 ( the
   object key IS the file key ), and the clear bytes are the zlib stream
   of '6 0 << /Type /Page /Parent 2 0 R >>' ( /First 4 ).
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/pdf_crypt.dart';

Uint8List h(String s) => Uint8List.fromList(hex.decode(s));

EncryptInfo info() => EncryptInfo(
      filter: 'Standard',
      v: 5,
      r: 6,
      p: -3392,
      lengthBytes: 32,
      encryptMetadata: true,
      cfm: 'AESV3',
      stmF: 'StdCF',
      strF: 'StdCF',
      u: Uint8List(48),
      o: Uint8List(48),
      ue: Uint8List(0),
      oe: Uint8List(0),
      perms: Uint8List(0),
      id0: h('0123456789abcdeffedcba9876543210'),
      scheme: CryptScheme.aes256R6,
    );

/* AESV3 ( R5/R6 ): the file key IS the object key, IV at the head of the
   stream, PKCS#7 at its end. 64 bytes: 16 of IV + 48 of ciphertext ( the
   38 bytes of the zlib stream and a block of padding ) */
const _fkV3 = '000102030405060708090a0b0c0d0e0f'
    '101112131415161718191a1b1c1d1e1f';
const _objStm = '404142434445464748494a4b4c4d4e4f'
    'f854895c72edbd0d68146027dcd90e51'
    '0f83d028750ffffff31d2044f886fa3fd3b8030be748fa19579fd9d718defc6e';

String _head(String filter) => '%PDF-1.7\n'
    '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
    '2 0 obj\n<< /Type /Pages /Kids [ ] /Count 0 >>\nendobj\n'
    '3 0 obj\n<< /Type /ObjStm /N 1 /First 4 $filter /Length 64 >>\n'
    'stream\n';

/* the trailer of every fixture: /Size 13, object 3 the only stream */
const _tail = '\nendstream\nendobj\n'
    'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
    '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n'
    'startxref\n999\n%%EOF\n';

Uint8List _build({String filter = '/Filter /FlateDecode'}) =>
    Uint8List.fromList([
      ...latin1.encode(_head(filter)),
      ...h(_objStm),
      ...latin1.encode(_tail),
    ]);

void main() {
  test('lot 409: an /ObjStm is described by the type 2 rows of an '
      'xref stream', () {
    final r = decryptPdfBytesDart(info(), h(_fkV3), _build());
    expect(r.allStreamsClear, isTrue);
    final out = latin1.decode(r.bytes);
    /* the fresh table is a STREAM, and no classic table rides the copy */
    expect(out.contains('/Type /XRef'), isTrue);
    expect(out.contains('/W [1 5 3]'), isTrue);
    expect(out.contains('/Size 14'), isTrue);
    expect(out.contains('\nxref\n'), isFalse);
    /* the /Encrypt entry is blanked, the compressed object has no header
       of its own, and the /ObjStm keeps its compressed bytes */
    expect(out.contains('/Encrypt'), isFalse);
    expect(out.contains('6 0 obj'), isFalse);
    expect(out.contains('/Length 38'), isTrue);
    final hx = out.indexOf('/Type /XRef');
    expect(hx, greaterThan(0));
    final at = out.indexOf('stream\n', hx) + 7;
    expect(at + 14 * 9, lessThanOrEqualTo(out.length));
    int field(int num, int from, int width) {
      var v = 0;
      for (var b = 0; b < width; b++) {
        v = (v << 8) | out.codeUnitAt(at + num * 9 + from + b);
      }
      return v;
    }

    /* object 0: the head of the free list, generation 65535 */
    expect(field(0, 0, 1), 0);
    expect(field(0, 6, 3), 65535);
    /* object 1: in use, at its real offset */
    expect(field(1, 0, 1), 1);
    expect(field(1, 1, 5), out.indexOf('1 0 obj'));
    /* the object the stream carries: type 2, stream 3, entry 0 */
    expect(field(6, 0, 1), 2);
    expect(field(6, 1, 5), 3);
    expect(field(6, 6, 3), 0);
    /* the blanked /Encrypt object is free, and the xref stream names its
       own offset */
    expect(field(9, 0, 1), 0);
    expect(field(13, 0, 1), 1);
    expect(field(13, 1, 5), out.indexOf('13 0 obj'));
    expect(out.contains('/Length 126'), isTrue);
  });

  test('lot 409: an object stream the pass cannot read keeps the veto',
      () {
    /* the crypt layer decrypts this stream, the OBJECT stream does not:
       a filter the pass cannot undo would make it read garbage as object
       numbers, so the whole pass vetoes like the lot 368 did */
    final pdf = _build(filter: '/Filter /LZWDecode');
    final r = decryptPdfBytesDart(info(), h(_fkV3), pdf);
    expect(r.allStreamsClear, isFalse);
    expect(latin1.decode(r.bytes), latin1.decode(pdf));
    expect(latin1.decode(r.bytes).contains('/Encrypt 9 0 R'), isTrue);
  });

  test('lot 409: the public entry point answers what the twin answers', () {
    final pdf = _build();
    final e = info();
    final twin = decryptPdfBytesDart(e, h(_fkV3), pdf);
    final entry = decryptPdfBytes(e, h(_fkV3), pdf);
    expect(entry.allStreamsClear, twin.allStreamsClear);
    expect(latin1.decode(entry.bytes), latin1.decode(twin.bytes));
  });
}
