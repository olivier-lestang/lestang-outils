/* lot 407: an INDIRECT /Length ( '/Length 12 0 R' ) is legal PDF, and the
   walk of both cores VETOED the whole file on it ( the lookahead of the
   direct scan excludes 'N G R', and nothing resolved the reference ).
   The value is now read from the object the reference names, and the
   reference token becomes a DIRECT number of the SAME WIDTH after the
   decryption ( '12 0 R' -> '48    ' ), so no offset of the header moves:
   the objects after the stream shift by the length delta only, and the
   fresh xref table stays right.
   The rules pinned here are the ones of the C++ smoke
   ( testIndirectLength ) and the ones of the lot 404:
   - the LAST 'N G obj' header wins, like the fresh table;
   - a reference the file does not hold keeps the old veto ( all or
     nothing ), the /Encrypt entry included.
   The stream vector is the AESV3 one of the lot 381.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/pdf_crypt.dart';

Uint8List h(String s) => Uint8List.fromList(hex.decode(s));

EncryptInfo info(CryptScheme scheme, int lengthBytes, {bool meta = true}) =>
    EncryptInfo(
      filter: 'Standard',
      v: scheme == CryptScheme.aes128 ? 4 : 5,
      r: scheme == CryptScheme.aes128 ? 4 : 6,
      p: -3392,
      lengthBytes: lengthBytes,
      encryptMetadata: meta,
      cfm: scheme == CryptScheme.aes128 ? 'AESV2' : 'AESV3',
      stmF: 'StdCF',
      strF: 'StdCF',
      u: Uint8List(48),
      o: Uint8List(48),
      ue: Uint8List(0),
      oe: Uint8List(0),
      perms: Uint8List(0),
      id0: h('0123456789abcdeffedcba9876543210'),
      scheme: scheme,
    );

/* AESV3 ( R5/R6 ): the file key IS the object key, IV at the head of the
   stream, PKCS#7 at its end. 80 bytes: 16 of IV + 64 of ciphertext */
const _fkV3 = '000102030405060708090a0b0c0d0e0f'
    '101112131415161718191a1b1c1d1e1f';
const _streamV3 = 'a0a1a2a3a4a5a6a7a8a9aaabacadaeaf'
    '385943a36d4b3eab0c37ad18f684f62b6f4f9a67795831b2ac4876e1057da61f'
    '3aee7bd8d33a9a58a085cdbf3bcbba5517fd6a3367d32b61e48b22d51658800a';
const _plainV3 = 'Hello PDF stream, this is a secret page content!';

/* the trailer of every fixture: /Size 13, object 12 holds the integer the
   /Length reference names */
const _tail = '\nendstream\nendobj\n'
    '12 0 obj\n80\nendobj\n'
    'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
    '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n'
    'startxref\n999\n%%EOF\n';

String _head(String length) => '%PDF-1.7\n'
    '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
    '3 0 obj\n<< /Type /Page /Producer (indirect) /Length $length >>\n'
    'stream\n';

Uint8List _build(String length, {String body = _tail}) => Uint8List.fromList([
      ...latin1.encode(_head(length)),
      ...h(_streamV3),
      ...latin1.encode(body),
    ]);

void main() {
  test('lot 407: /Length 12 0 R is resolved and becomes a direct number',
      () {
    final pdf = _build('12 0 R');
    final r = decryptPdfBytesDart(info(CryptScheme.aes256R6, 32), h(_fkV3), pdf);
    expect(r.allStreamsClear, isTrue);
    final out = latin1.decode(r.bytes);
    /* the stream IS decrypted */
    expect(out.contains(_plainV3), isTrue);
    /* the reference is gone, and the token kept its 6 characters: the
       four spared characters pad with spaces after the two digits */
    expect(out.contains('12 0 R'), isFalse);
    final lt = out.indexOf('/Length ');
    expect(lt, greaterThan(0));
    /* the token keeps its 6 characters: the 48 clear bytes of the stream,
       then the four spaces the reference left free */
    expect(out.substring(lt + 8, lt + 14), '48    ');
    /* the object that held the value rides untouched, and the /Encrypt
       entry of the trailer is blanked outside the streams */
    expect(out.contains('12 0 obj\n80\nendobj'), isTrue);
    expect(out.contains('/Encrypt'), isFalse);
    /* the stream shrank by 16 bytes, so a fresh table was appended, and
       the row of object 12 still points at its real header */
    final xref = out.substring(out.lastIndexOf('\nxref\n') + 1);
    final rows = RegExp(r'^(\d{10}) (\d{5}) ([nf]) $', multiLine: true)
        .allMatches(xref)
        .toList();
    expect(rows.length, 13);
    expect(rows[12].group(1),
        out.indexOf('12 0 obj\n80\nendobj').toString().padLeft(10, '0'));
    expect(rows[12].group(3), 'n');
    expect(rows[3].group(3), 'n');
  });

  test('lot 407: a reference the file does not hold keeps the veto', () {
    final pdf = _build('99 0 R');
    final r = decryptPdfBytesDart(info(CryptScheme.aes256R6, 32), h(_fkV3), pdf);
    expect(r.allStreamsClear, isFalse);
    /* all or nothing: the ORIGINAL bytes come back, /Encrypt and all */
    expect(latin1.decode(r.bytes), latin1.decode(pdf));
    expect(latin1.decode(r.bytes).contains('/Encrypt'), isTrue);
    expect(latin1.decode(r.bytes).contains('/Length 99 0 R'), isTrue);
  });

  test('lot 407: the LAST header of the named object wins', () {
    /* an incremental update rewrote the length object: the direct scan of
       the core and the twin both keep the last '12 0 obj' ( lot 404 rule ) */
    const body = '\nendstream\nendobj\n'
        '12 0 obj\n12\nendobj\n'
        '12 0 obj\n80\nendobj\n'
        'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
        '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n'
        'startxref\n999\n%%EOF\n';
    final pdf = _build('12 0 R', body: body);
    final r = decryptPdfBytesDart(info(CryptScheme.aes256R6, 32), h(_fkV3), pdf);
    expect(r.allStreamsClear, isTrue);
    final out = latin1.decode(r.bytes);
    expect(out.contains(_plainV3), isTrue);
    final lt = out.indexOf('/Length ');
    expect(lt, greaterThan(0));
    expect(out.substring(lt + 8, lt + 14), '48    ');
  });

  test('lot 407: the public entry point answers what the twin answers', () {
    final pdf = _build('12 0 R');
    final e = info(CryptScheme.aes256R6, 32);
    final twin = decryptPdfBytesDart(e, h(_fkV3), pdf);
    final entry = decryptPdfBytes(e, h(_fkV3), pdf);
    expect(entry.allStreamsClear, twin.allStreamsClear);
    expect(latin1.decode(entry.bytes), latin1.decode(twin.bytes));
  });
}
