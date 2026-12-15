/* The two short fixes of the lot 404, the ones the audit listed as
   correctness bugs without an ABI change.
   (a) /Metadata is a NAME PAIR: the walk of both cores copied an
   ENCRYPTED stream verbatim when its dictionary merely spelled the word
   ( '/Producer (/Metadata de test)' ) and declared the pass clear, so
   the reader opened a copy full of ciphertext with no refusal to fall
   back on.
   (b) The fresh xref of the Dart twin filled its table with the
   \d+\s+\d+\s+obj(?!\w) regex while the C++ core and _objHeaderAt
   require a real delimiter after the keyword: a header the core rejects
   ('12 0 obj#' inside a string) won the row of object 12 on the Dart
   side, and the same document came out with two different tables.
   (c) The debug confrontation compares the two CLEAR copies, not only
   the refusals of the lot 391.
   The stream vectors are the ones of the lot 381 ( ISO 32000-2 7.6.2 ),
   the same bytes pdf_crypt_stream_test.dart pins.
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

void main() {
  /* AESV3 ( R5/R6 ): the file key IS the object key ( lot 381 ), IV at the
     head of the stream, PKCS#7 at its end */
  const fkV3 = '000102030405060708090a0b0c0d0e0f'
      '101112131415161718191a1b1c1d1e1f';
  const streamV3 =
      'a0a1a2a3a4a5a6a7a8a9aaabacadaeaf'
      '385943a36d4b3eab0c37ad18f684f62b6f4f9a67795831b2ac4876e1057da61f'
      '3aee7bd8d33a9a58a085cdbf3bcbba5517fd6a3367d32b61e48b22d51658800a';
  const plainV3 = 'Hello PDF stream, this is a secret page content!';

  test('lot 404: a /Producer string that spells /Metadata hides nothing', () {
    /* encryptMetadata false: only a REAL /Type /Metadata stream may be
       copied verbatim */
    final e = info(CryptScheme.aes256R6, 32, meta: false);
    const head = '%PDF-1.7\n'
        '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
        '12 0 obj\n<< /Producer (/Metadata de test) /Length 80 >>\n'
        'stream\n';
    const tail = '\nendstream\nendobj\n'
        'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
        '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n'
        'startxref\n999\n%%EOF\n';
    final pdf = Uint8List.fromList([
      ...latin1.encode(head),
      ...h(streamV3),
      ...latin1.encode(tail),
    ]);
    final r = decryptPdfBytesDart(e, h(fkV3), pdf);
    expect(r.allStreamsClear, isTrue);
    final out = latin1.decode(r.bytes);
    /* the stream WAS encrypted: it reads in the clear in the copy */
    expect(out.contains(plainV3), isTrue);
    /* and the dictionary of the object is untouched */
    expect(out.contains('/Producer (/Metadata de test)'), isTrue);
    expect(out.contains('/Encrypt'), isFalse);
  });

  test('lot 404: the real /Type /Metadata stream is still copied verbatim',
      () {
    final e = info(CryptScheme.aes256R6, 32, meta: false);
    const clearMeta = '<x:xmpmeta>clear metadata, not encrypted</x:xmpmeta>';
    const head = '%PDF-1.7\n'
        '1 0 obj\n<< /Type /Catalog /Pages 2 0 R /Metadata 12 0 R >>\n'
        'endobj\n'
        '12 0 obj\n<< /Type /Metadata /Subtype /XML '
        '/Length ${clearMeta.length} >>\nstream\n';
    const tail = '\nendstream\nendobj\n'
        'trailer\n<< /Size 15 /Root 1 0 R /Encrypt 9 0 R '
        '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n'
        'startxref\n999\n%%EOF\n';
    final pdf = Uint8List.fromList([
      ...latin1.encode(head),
      ...latin1.encode(clearMeta),
      ...latin1.encode(tail),
    ]);
    final r = decryptPdfBytesDart(e, h(fkV3), pdf);
    /* the content is 53 bytes ( the length rides the dictionary ): no
       filter could decrypt it, so a walk that tried would veto the whole
       pass */
    expect(r.allStreamsClear, isTrue);
    final out = latin1.decode(r.bytes);
    expect(out.contains(clearMeta), isTrue);
    expect(out.contains('/Encrypt'), isFalse);
  });

  test('lot 404: a decoy header the core rejects never wins the fresh table',
      () {
    const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
        '12 0 obj\n<< /Length 80 >>\nstream\n';
    /* object 13 carries a header-shaped run the RIGHT boundary of
       pdfcMatchObjHeader / _objHeaderAt rejects: '12 0 obj#' */
    const tail = '\nendstream\nendobj\n'
        '13 0 obj\n<< /Producer (see) 12 0 obj# /Note (12 0 obj) >>\n'
        'endobj\n'
        'trailer\n<< /Size 14 /Root 1 0 R /Encrypt 9 0 R '
        '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n'
        'startxref\n999\n%%EOF\n';
    final pdf = Uint8List.fromList([
      ...latin1.encode(head),
      ...h(streamV3),
      ...latin1.encode(tail),
    ]);
    final r = decryptPdfBytesDart(info(CryptScheme.aes256R6, 32), h(fkV3), pdf);
    expect(r.allStreamsClear, isTrue);
    final out = latin1.decode(r.bytes);
    expect(out.contains(plainV3), isTrue);
    final xref = out.substring(out.lastIndexOf('\nxref\n') + 1);
    final rows = RegExp(r'^(\d{10}) (\d{5}) ([nf]) $', multiLine: true)
        .allMatches(xref)
        .toList();
    expect(rows.length, 14); /* objects 0..13 of /Size */
    final real12 = out.indexOf('12 0 obj\n<< /Length');
    expect(real12, greaterThan(0));
    /* the row of object 12 points at the header the C++ core keeps, not
       at the decoy of object 13 */
    expect(rows[12].group(1), real12.toString().padLeft(10, '0'));
    expect(rows[12].group(3), 'n');
  });

  test('lot 404: the debug confrontation names the first divergent byte', () {
    const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
        '12 0 obj\n<< /Length 80 >>\nstream\n';
    const tail = '\nendstream\nendobj\n'
        'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
        '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n'
        'startxref\n999\n%%EOF\n';
    final pdf = Uint8List.fromList([
      ...latin1.encode(head),
      ...h(streamV3),
      ...latin1.encode(tail),
    ]);
    final e = info(CryptScheme.aes256R6, 32);
    final logs = <String>[];
    cryptDebugCompare = true;
    cryptDebugLog = logs.add;
    addTearDown(() {
      cryptDebugCompare = false;
      cryptDebugLog = null;
    });
    /* a core that answers a copy of its own: the confrontation logs the
       offset where the two copies part */
    final diverging = decryptPdfBytesWith(
        (EncryptInfo en, Uint8List fk, Uint8List b) =>
            (bytes: Uint8List.fromList(latin1.encode('not the copy')),
                allClear: true),
        e,
        h(fkV3),
        pdf);
    expect(diverging.engine, 'native');
    expect(latin1.decode(diverging.bytes), 'not the copy');
    expect(logs.length, 1);
    expect(logs.single, contains('diverge'));
    /* the twin's own copy: nothing to report */
    logs.clear();
    final twin = decryptPdfBytesDart(e, h(fkV3), pdf);
    final agreeing = decryptPdfBytesWith(
        (EncryptInfo en, Uint8List fk, Uint8List b) =>
            (bytes: twin.bytes, allClear: true),
        e,
        h(fkV3),
        pdf);
    expect(agreeing.engine, 'native');
    expect(logs, isEmpty);
  });
}
