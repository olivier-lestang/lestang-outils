/* The stream decryption tests of the crypt panel ( lot 367 ):
   the per-object key ( algorithm 3.1 ) and the AES-CBC / RC4
   decryption pinned on vectors an independent implementation
   ( node:crypto ) generated, then REGENERATED at the lot 381 from the
   formulas of ISO 32000-2 in Python ( the lots 367-380 vectors had been
   produced from the code they test, so they froze the bug: AESV3 without
   a derivation, AESV2 without the 'sAlT' salt ), plus the whole-file
   decrypted copy. No real password rides here.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/pdf_crypt.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives_native.dart';

Uint8List h(String s) => Uint8List.fromList(hex.decode(s));

EncryptInfo info(CryptScheme scheme, int lengthBytes, {bool meta = true}) => EncryptInfo(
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
  /* Vectors of node:crypto: AESV3 fileKey 000102..1f, object 12
     generation 0, AES-256-CBC( IV at the head, PKCS#7 ). */
  const fkV3 = '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f';
  /* lot 381: algorithm 3.1 gives an AESV3 file the FILE KEY as the
     object key, so the vector IS the file key whatever obj and gen say */
  const objKeyV3 = fkV3;
  const streamV3 =
      'a0a1a2a3a4a5a6a7a8a9aaabacadaeaf'
      '385943a36d4b3eab0c37ad18f684f62b6f4f9a67795831b2ac4876e1057da61f3aee7bd8d33a9a58a085cdbf3bcbba5517fd6a3367d32b61e48b22d51658800a';
  const plainV3 =
      '48656c6c6f205044462073747265616d2c2074686973206973206120736563726574207061676520636f6e74656e7421';

  /* AESV2 ( R4 ) and RC4 ( R3 ): fileKey of the R4 vector, object 7
     generation 3. AESV2 salts the hash with 'sAlT'
     ( MD5( fk || 07 00 00 || 03 00 || sAlT )[:16], lot 381 ), the RC4
     filters do not ( MD5( fk || 07 00 00 || 03 00 )[:16] ). */
  const fkV2 = '707010458019885b5df41cfea1e224c8';
  const objKeyV2 = '16488bdcff77a9d0582f2ebedf96eb61';
  const objKeyRc4 = 'a5402672a9afc2aad1578dbb0a9b49e6';
  const streamV2 =
      'b0b1b2b3b4b5b6b7b8b9babbbcbdbebf'
      'e03415b1e3485ee2d6b17e5cbfa120e1548977477d14502e3343c3be29e40a97';
  const plainV2 = '41455356322073656372657420636f6e74656e742e';
  const streamR =
      '5916e412967b6e1842319954b3eee05c1b4178836be6055938e0e5cd86871da48249ffc6d2';
  const plainR =
      '5243342073656372657420636f6e74656e742c206e6f204956206e6f2070616464696e672e';

  /* The stream the lots 367-380 called the 'PXC v2 R5' trap: it was
     encrypted with the FILE KEY, which is exactly the object key of
     algorithm 3.1 for an AESV3 file ( lot 381: no fallback needed ). */
  const fkPXC = 'b28c9d1dc2fd27ff7ccd935de4ff49a45b0c18d95c5fb040c5777a98aed6ae88';
  const streamP =
      'c0c1c2c3c4c5c6c7c8c9cacbcccdcecf'
      '693aa4f4a7ecfa6869991ee9eece4732f40176abd2f22081cc0a43b2775d406115c14d47a8338b91158a78c42ccedc398341a0678c552ebab36cdd8ce72e37a2';
  const plainP =
      '5058432076322066616c6c6261636b20636f6e74656e742c20656e63727970746564207769746820746865207261772066696c65206b65792e';
  /* S7: a stream whose DECRYPTED content spells '/Encrypt 9 0 R' */
  const streamS7 =
      'a0a1a2a3a4a5a6a7a8a9aaabacadaeaf'
      '6a70f4d3fe4cd695157ea617d93e40a7e76833aada20cca708663a089f05f0ead07b961163cb38fa2a5449724ba513e6';
  const plainS7 = 'stream keeps /Encrypt 9 0 R inside, pad!';

  /* lot 382: the AES-GCM vector of the /AESV4 crypt filter ( V6/R7,
     ISO/TS 32003 ), produced OUTSIDE this code ( NIST SP 800-38D GHASH
     and CTR, verified on the test cases 3 and 15 of the GCM
     specification ). File key 000102..1f ( fkV3 ), IV 0102030405060708090a0b0c,
     the serialized stream being IV || ciphertext || tag with no padding.
     native/pdf_crypt/pdf_crypt_smoke.cpp pins the very same bytes. */
  const gcmStream =
      '0102030405060708090a0b0c'
      '4d8f36b983b4a0c20a82103362768b456e639596fe1e70acd27f984abef73396a9'
      'a3d8924ec58df8d58cd98aabaf9d33ead7'
      '1975f9f3b8c4d69dbb207a182c979ff8';
  const gcmPlain =
      '48656c6c6f205044462073747265616d2c207468697320697320616e204145'
      '532d47434d207061676520636f6e74656e7421';

  group('object key ( algorithm 3.1 )', () {
    test('AESV3 ( R5/R6 ): the object key IS the file key ( lot 381 )', () {
      final e = info(CryptScheme.aes256R6, 32);
      final k = objectKeyOf(e, h(fkV3), 12, 0);
      expect(hex.encode(k), objKeyV3);
      expect(k.length, 32);
      /* no derivation: the object and generation numbers change nothing */
      expect(hex.encode(objectKeyOf(e, h(fkV3), 42, 7)), objKeyV3);
      expect(hex.encode(objectKeyOfDart(e, h(fkV3), 42, 7)), objKeyV3);
      final e5 = info(CryptScheme.aes256R5, 32);
      expect(hex.encode(objectKeyOf(e5, h(fkV3), 12, 0)), objKeyV3);
    });

    test('AESV2 salts the MD5 with sAlT, RC4 does not ( lot 381 )', () {
      final e = info(CryptScheme.aes128, 16);
      expect(hex.encode(objectKeyOf(e, h(fkV2), 7, 3)), objKeyV2);
      expect(hex.encode(objectKeyOfDart(e, h(fkV2), 7, 3)), objKeyV2);
      final r = info(CryptScheme.rc4_128, 16);
      expect(hex.encode(objectKeyOf(r, h(fkV2), 7, 3)), objKeyRc4);
      expect(hex.encode(objectKeyOfDart(r, h(fkV2), 7, 3)), objKeyRc4);
    });

    test('AES-GCM ( V6/R7 ): the object key IS the file key ( lot 382 )', () {
      final e = info(CryptScheme.aesGcm, 32);
      final k = objectKeyOf(e, h(fkV3), 12, 0);
      expect(hex.encode(k), fkV3);
      expect(k.length, 32);
      expect(hex.encode(objectKeyOfDart(e, h(fkV3), 42, 7)), fkV3);
    });

    test('both keep min( n + 5, 16 ) bytes ( lot 376 )', () {
      final a = info(CryptScheme.aes128, 16);
      expect(objectKeyOf(a, h(fkV2), 7, 3).length, 16);
      /* a /Length of 20 still clamps to 16, a /Length of 5 answers 10 */
      expect(objectKeyOf(info(CryptScheme.aes128, 20), h(fkV2), 7, 3).length,
          16);
      expect(objectKeyOf(info(CryptScheme.rc4_40, 5), h(fkV2), 7, 3).length, 10);
    });
  });

  group('stream decryption', () {
    test('AESV3: IV at the head, PKCS#7 stripped', () {
      final e = info(CryptScheme.aes256R6, 32);
      final d = decryptStreamAuto(e, h(fkV3), 12, 0, h(streamV3));
      expect(d, isNotNull);
      expect(d!.fallbackUsed, isFalse);
      expect(hex.encode(d.content), plainV3);
    });

    test('AESV2 ( R4 )', () {
      final e = info(CryptScheme.aes128, 16);
      final d = decryptStreamAuto(e, h(fkV2), 7, 3, h(streamV2));
      expect(d, isNotNull);
      expect(d!.fallbackUsed, isFalse);
      expect(hex.encode(d.content), plainV2);
    });

    test('RC4 ( R3 ): the whole stream, no IV no padding', () {
      final e = info(CryptScheme.rc4_128, 16);
      final d = decryptStreamAuto(e, h(fkV2), 7, 3, h(streamR));
      expect(d, isNotNull);
      expect(hex.encode(d!.content), plainR);
    });

    test('the PXC v2 R5 stream answers the STANDARD key ( lot 381 )', () {
      final e = info(CryptScheme.aes256R5, 32);
      /* the object key of an AESV3 file is the file key, so the vector
         encrypted with the raw key decrypts with the standard one */
      final std = decryptStreamWithKey(
          e, objectKeyOf(e, h(fkPXC), 42, 0), h(streamP));
      expect(std, isNotNull);
      expect(hex.encode(std!), plainP);
      final d = decryptStreamAuto(e, h(fkPXC), 42, 0, h(streamP));
      expect(d, isNotNull);
      expect(d!.fallbackUsed, isFalse);
      expect(hex.encode(d.content), plainP);
    });
  });

  group('AES-GCM ( lot 382 )', () {
    test('the tag authenticates and the keystream answers the plaintext', () {
      final e = info(CryptScheme.aesGcm, 32);
      final d = decryptStreamAuto(e, h(fkV3), 12, 0, h(gcmStream));
      expect(d, isNotNull);
      expect(d!.fallbackUsed, isFalse);
      expect(hex.encode(d.content), gcmPlain);
      /* the pure Dart twin agrees with the native core on this vector */
      final twin = decryptStreamAutoDart(e, h(fkV3), 12, 0, h(gcmStream));
      expect(twin, isNotNull);
      expect(hex.encode(twin!.content), gcmPlain);
    });

    test('a tampered tag, a wrong key and a short stream refuse', () {
      final e = info(CryptScheme.aesGcm, 32);
      final badTag = h(gcmStream);
      badTag[badTag.length - 1] ^= 0x01;
      expect(decryptStreamAuto(e, h(fkV3), 12, 0, badTag), isNull);
      final badBody = h(gcmStream);
      badBody[13] ^= 0x01;
      expect(decryptStreamAuto(e, h(fkV3), 12, 0, badBody), isNull);
      final wrongKey = h(fkV3);
      wrongKey[0] ^= 0x01;
      expect(decryptStreamAuto(e, wrongKey, 12, 0, h(gcmStream)), isNull);
      /* 28 bytes is the shortest serialized stream: IV 12 + tag 16 */
      expect(decryptStreamAuto(e, h(fkV3), 12, 0, h(gcmStream).sublist(0, 27)),
          isNull);
    });
  });

  group('whole-file decrypted copy', () {
    test('clears the streams, rewrites /Length, blanks /Encrypt, appends a fresh xref', () {
      final e = info(CryptScheme.aes256R6, 32);
      const head = '%PDF-1.7\n'
          '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '12 0 obj\n<< /Length 80 >>\nstream\n';
      const tail = '\nendstream\nendobj\n'
          'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
          '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n';
      final pdf = Uint8List.fromList([
        ...latin1.encode(head),
        ...h(streamV3),
        ...latin1.encode(tail),
      ]);
      final res = decryptPdfBytes(e, h(fkV3), pdf);
      final out = latin1.decode(res.bytes);
      expect(res.allStreamsClear, isTrue);
      /* the stream of object 12 reads in the clear */
      expect(out.contains('Hello PDF stream, this is a secret page content!'),
          isTrue);
      /* the /Length rides the decrypted width, same digits width */
      expect(RegExp(r'/Length 48').hasMatch(out), isTrue);
      /* the /Encrypt entry of the trailer is blanked */
      expect(out.contains('/Encrypt'), isFalse);
      /* the AES stream shrank by 32 bytes: a fresh xref + trailer were
         appended ( incremental update ) with the recalculated offsets */
      final obj1 = head.indexOf('1 0 obj');
      final obj12 = head.indexOf('12 0 obj');
      expect(out.contains('${obj1.toString().padLeft(10, '0')} 00000 n'),
          isTrue);
      expect(out.contains('${obj12.toString().padLeft(10, '0')} 00000 n'),
          isTrue);
      final xrefPos = pdf.length - (80 - 48);
      expect(out.endsWith('startxref\n$xrefPos\n%%EOF\n'), isTrue);
    });

    test('AES-GCM: the stream reads in the clear, /Length and xref follow',
        () {
      final e = info(CryptScheme.aesGcm, 32);
      const head = '%PDF-1.7\n'
          '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '12 0 obj\n<< /Length 78 >>\nstream\n';
      const tail = '\nendstream\nendobj\n'
          'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
          '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n';
      final pdf = Uint8List.fromList([
        ...latin1.encode(head),
        ...h(gcmStream),
        ...latin1.encode(tail),
      ]);
      final res = decryptPdfBytes(e, h(fkV3), pdf);
      final out = latin1.decode(res.bytes);
      expect(res.allStreamsClear, isTrue);
      expect(
          out.contains('Hello PDF stream, this is an AES-GCM page content!'),
          isTrue);
      /* 78 bytes of ciphertext answer 50 clear bytes, same digits width */
      expect(RegExp(r'/Length 50').hasMatch(out), isTrue);
      expect(out.contains('/Encrypt'), isFalse);
      /* the stream shrank by 28 bytes: a fresh xref follows */
      final xrefPos = pdf.length - 28;
      expect(out.endsWith('startxref\n$xrefPos\n%%EOF\n'), isTrue);
    });

    test('a fake stream inside a plain string changes nothing', () {
      final e = info(CryptScheme.aes256R6, 32);
      const head = '%PDF-1.7\n'
          '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '5 0 obj\n<< /Title (voir stream ici) >>\nendobj\n'
          '12 0 obj\n<< /Length 80 >>\nstream\n';
      const tail = '\nendstream\nendobj\n'
          'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
          '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n';
      final pdf = Uint8List.fromList([
        ...latin1.encode(head),
        ...h(streamV3),
        ...latin1.encode(tail),
      ]);
      final res = decryptPdfBytes(e, h(fkV3), pdf);
      final out = latin1.decode(res.bytes);
      expect(res.allStreamsClear, isTrue);
      expect(out.contains('Hello PDF stream, this is a secret page content!'),
          isTrue);
      /* the string that carries the fake keyword is preserved verbatim */
      expect(out.contains('(voir stream ici)'), isTrue);
      expect(out.contains('/Encrypt'), isFalse);
    });

    test('an indirect /Length is resolved, the reference becomes a number',
        () {
      /* lot 407: this test pinned the OLD rule ( 'the original bytes back,
         /Encrypt kept' ). The audit listed the refusals that touch real
         files and an indirect /Length was the first of them: the value is
         now read from the object the reference names, and the 6 bytes of
         the reference become a direct number of the SAME width. */
      final e = info(CryptScheme.aes256R6, 32);
      const head = '%PDF-1.7\n'
          '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '12 0 obj\n<< /Length 13 0 R >>\nstream\n';
      const tail = '\nendstream\nendobj\n13 0 obj\n80\nendobj\n'
          'trailer\n<< /Size 14 /Root 1 0 R /Encrypt 9 0 R '
          '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n';
      final pdf = Uint8List.fromList([
        ...latin1.encode(head),
        ...h(streamV3),
        ...latin1.encode(tail),
      ]);
      final res = decryptPdfBytes(e, h(fkV3), pdf);
      expect(res.allStreamsClear, isTrue);
      final out = latin1.decode(res.bytes);
      expect(out.contains('Hello PDF stream, this is a secret page content!'),
          isTrue);
      expect(out.contains('/Length 13 0 R'), isFalse);
      final lt = out.indexOf('/Length ');
      expect(lt, greaterThan(0));
      /* '13 0 R' was 6 bytes and '48' keeps 6: the four spared characters
         pad with spaces, the separator before >> is untouched */
      expect(out.substring(lt + 8, lt + 14), '48    ');
      /* the object that held the value is untouched, /Encrypt is blanked */
      expect(out.contains('13 0 obj\n80\nendobj'), isTrue);
      expect(out.contains('/Encrypt'), isFalse);
    });

    test('EncryptMetadata false: the metadata stream is copied verbatim', () {
      final e = info(CryptScheme.aes256R6, 32, meta: false);
      final clearMeta =
          '<x:xmpmeta>clear metadata, not encrypted</x:xmpmeta>'
              .padRight(80);
      const head = '%PDF-1.7\n'
          '1 0 obj\n<< /Type /Catalog /Pages 2 0 R /Metadata 14 0 R >>\n'
          'endobj\n'
          '12 0 obj\n<< /Length 80 >>\nstream\n';
      final tail = '\nendstream\nendobj\n'
          '14 0 obj\n<< /Type /Metadata /Length 80 >>\nstream\n'
          '$clearMeta'
          '\nendstream\nendobj\n'
          'trailer\n<< /Size 15 /Root 1 0 R /Encrypt 9 0 R '
          '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n';
      final pdf = Uint8List.fromList([
        ...latin1.encode(head),
        ...h(streamV3),
        ...latin1.encode(tail),
      ]);
      final res = decryptPdfBytes(e, h(fkV3), pdf);
      final out = latin1.decode(res.bytes);
      expect(res.allStreamsClear, isTrue);
      expect(out.contains('Hello PDF stream, this is a secret page content!'),
          isTrue);
      /* the clear metadata stream is never decrypted, copied verbatim */
      expect(
          out.contains(
              '<x:xmpmeta>clear metadata, not encrypted</x:xmpmeta>'),
          isTrue);
      expect(out.contains('/Encrypt'), isFalse);
    });
    test('S5: a double object header, the last one wins the xref', () {
      const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '12 0 obj\n<< /Type /Dummy >>\nendobj\n'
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
      final r = decryptPdfBytesDart(info(CryptScheme.aes256R6, 32), h(fkV3), pdf);
      expect(r.allStreamsClear, isTrue);
      final out = latin1.decode(r.bytes);
      expect(out.contains(latin1.decode(h(plainV3))), isTrue);
      final first12 = out.indexOf('12 0 obj\n<< /Type /Dummy >>');
      final second12 =
          RegExp(r'12 0 obj\n<< /Length \d+ >>').firstMatch(out)!.start;
      expect(second12, greaterThan(first12));
      final xref = out.substring(out.lastIndexOf('\nxref\n') + 1);
      final rows = RegExp(r'^(\d{10}) (\d{5}) ([nf]) $', multiLine: true)
          .allMatches(xref)
          .toList();
      expect(rows.length, 13); /* objects 0..12 */
      /* the xref row of object 12 points at the LAST header */
      expect(rows[12].group(1), second12.toString().padLeft(10, '0'));
    });

    test('S6: an empty stream (/Length 0) is copied verbatim, no veto', () {
      const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '13 0 obj\n<< /Length 0 >>\nstream\n\nendstream\nendobj\n'
          '12 0 obj\n<< /Length 80 >>\nstream\n';
      const tail = '\nendstream\nendobj\n'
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
      expect(out.contains(latin1.decode(h(plainV3))), isTrue);
      expect(out.contains('/Length 0'), isTrue);
    });

    test('S7: /Encrypt inside a decrypted stream content survives', () {
      const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '12 0 obj\n<< /Length 64 >>\nstream\n';
      const tail = '\nendstream\nendobj\n'
          'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
          '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n'
          'startxref\n999\n%%EOF\n';
      final pdf = Uint8List.fromList([
        ...latin1.encode(head),
        ...h(streamS7),
        ...latin1.encode(tail),
      ]);
      final r = decryptPdfBytesDart(info(CryptScheme.aes256R6, 32), h(fkV3), pdf);
      expect(r.allStreamsClear, isTrue);
      final out = latin1.decode(r.bytes);
      expect(out.contains(plainS7), isTrue);
      /* only the in-stream one: the trailer one is blanked */
      expect(out.split('/Encrypt').length - 1, 1);
      expect(out.contains('/Length 40'), isTrue);
    });

    test('S8: a previous xref STREAM, the appended trailer carries /XRefStm', () {
      const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '12 0 obj\n<< /Length 80 >>\nstream\n';
      const mid = '\nendstream\nendobj\n'
          '20 0 obj\n<< /Type /XRef /Length 0 >>\nstream\n\nendstream\nendobj\n'
          'trailer\n<< /Size 21 /Root 1 0 R '
          '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n';
      final headB = latin1.encode(head);
      final midB = latin1.encode(mid);
      final prev = headB.length + 80 + midB.length;
      final pdf = Uint8List.fromList([
        ...headB,
        ...h(streamV3),
        ...midB,
        ...latin1.encode('startxref\n$prev\n%%EOF\n'),
      ]);
      final r = decryptPdfBytesDart(info(CryptScheme.aes256R6, 32), h(fkV3), pdf);
      expect(r.allStreamsClear, isTrue);
      final out = latin1.decode(r.bytes);
      expect(out.contains(latin1.decode(h(plainV3))), isTrue);
      expect(out.contains('/XRefStm $prev'), isTrue);
      expect(out.contains('/Prev $prev'), isTrue);
    });

    test('S9: the C++ core answers the same bytes as the Dart twin ( desktop only )', () {
      final native = nativeDecryptPdf();
      if (native == null) return; /* the CI runner carries no native crypt */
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
      final r = native(e.scheme.index, e.lengthBytes, e.encryptMetadata,
          h(fkV3), pdf);
      if (r == null) {
        fail('the native pass did not answer');
      }
      final d = decryptPdfBytesDart(e, h(fkV3), pdf);
      expect(r.allClear, d.allStreamsClear);
      expect(r.bytes, d.bytes);
    });
    test('S10: /CFM /None routes the streams plain, copied verbatim', () {
      const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '12 0 obj\n<< /Length 80 >>\nstream\n';
      final o48 = 'ab' * 48;
      final u48 = 'cd' * 32;
      final trailer = '\nendstream\nendobj\ntrailer\n'
          '<< /Size 13 /Root 1 0 R /Encrypt << /Filter /Standard /V 2 /R 3 /Length 40 '
          '/CF << /StdCF << /CFM /None >> >> /StmF /StdCF /StrF /StdCF '
          '/O <$o48> /U <$u48> >> >>\n'
          'startxref\n999\n%%EOF\n';
      final pdf = Uint8List.fromList([
        ...latin1.encode(head),
        ...h(streamV3),
        ...latin1.encode(trailer),
      ]);
      final r = decryptPdfBytesDart(info(CryptScheme.aes256R6, 32), h(fkV3), pdf);
      expect(r.allStreamsClear, isTrue);
      final out = latin1.decode(r.bytes);
      /* the stream is plain already: verbatim, NOT decrypted */
      expect(out.contains(String.fromCharCodes(h(streamV3))), isTrue);
      expect(out.split('/Encrypt').length - 1, 0);
    });

    test('S11: a /Length that counts the EOL before endstream still decrypts', () {
      const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '12 0 obj\n<< /Length 81 >>\nstream\n';
      const tail = '\nendstream\nendobj\n'
          'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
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
      expect(out.contains(latin1.decode(h(plainV3))), isTrue);
      expect(out.contains('/Length 48'), isTrue);
    });

    test('S12: an object stream (/ObjStm) refuses the whole-file copy', () {
      const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '15 0 obj\n<< /Type /ObjStm /N 1 /First 8 /Length 0 >>\nstream\n\nendstream\nendobj\n'
          '12 0 obj\n<< /Length 80 >>\nstream\n';
      const tail = '\nendstream\nendobj\n'
          'trailer\n<< /Size 16 /Root 1 0 R /Encrypt 9 0 R '
          '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n'
          'startxref\n999\n%%EOF\n';
      final pdf = Uint8List.fromList([
        ...latin1.encode(head),
        ...h(streamV3),
        ...latin1.encode(tail),
      ]);
      final r = decryptPdfBytesDart(info(CryptScheme.aes256R6, 32), h(fkV3), pdf);
      expect(r.allStreamsClear, isFalse);
      expect(r.bytes, pdf); /* the ORIGINAL bytes come back */
    });

    test('S16: a /Length of 1000..1016 keeps its width, a giant /Gen clamps', () {
      final e = info(CryptScheme.aes256R6, 32);
      final fk = h(fkV3);
      final objKey = objectKeyOf(e, fk, 12, 0);
      final iv = Uint8List.fromList(List<int>.generate(16, (i) => 0xA0 + i));
      final plain =
          Uint8List.fromList(List<int>.generate(976, (i) => 65 + (i % 26)));
      /* PKCS#7 of a full block: 976 + 16 = 992 bytes of ciphertext, so
         the stream is 16 + 992 = 1008 bytes and /Length wears 4 digits
         while the decrypted content wears 3 ( the pad of the lot 372
         rewrite was broken exactly there ) */
      final ct = cryptPrimitives.aesCbcEncrypt(
          objKey, iv, [...plain, ...List.filled(16, 16)]);
      final stream = Uint8List.fromList([...iv, ...ct]);
      expect(stream.length, 1008);
      const head = '%PDF-1.7\n'
          '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '12 0 obj\n<< /Length 1008 >>\nstream\n';
      const tail = '\nendstream\nendobj\n'
          '4 999999 obj\n<< /Type /X >>\nendobj\n'
          'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
          '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n'
          'startxref\n999\n%%EOF\n';
      final pdf = Uint8List.fromList(
          [...latin1.encode(head), ...stream, ...latin1.encode(tail)]);
      final r = decryptPdfBytesDart(e, fk, pdf);
      expect(r.allStreamsClear, isTrue);
      final out = latin1.decode(r.bytes);
      /* the content reads in the clear */
      expect(out.contains(latin1.decode(plain)), isTrue);
      /* the token keeps its 12 bytes: '/Length' + 2 spaces + '976', the
         lot 372 line wrote '/Length @@{ * pad}976' ( 9 bytes too long ) */
      expect(out.contains('/Length  976'), isTrue);
      expect(out.contains('@@'), isFalse);
      expect(out.contains('/Length 1008'), isFalse);
      /* one row per object, 20 bytes each, and the row of 12 points at
         the very header of 12 ( the lot 372 offsets were 9 bytes off ) */
      final xrefIdx = out.lastIndexOf('\nxref\n') + 1;
      final rows = RegExp(r'^(\d{10}) (\d{5}) ([nf]) $', multiLine: true)
          .allMatches(out.substring(xrefIdx))
          .toList();
      expect(rows.length, 13);
      expect(rows[0].group(3), 'f');
      expect(rows[12].group(1),
          out.indexOf('12 0 obj').toString().padLeft(10, '0'));
      expect(rows[12].group(3), 'n');
      /* the giant generation of object 4 is clamped to 65535 */
      expect(rows[4].group(2), '65535');
      expect(rows[4].group(1),
          out.indexOf('4 999999 obj').toString().padLeft(10, '0'));
      expect(rows[4].group(3), 'n');
    });

    test('S13: a /ID in literal strings survives in the appended trailer', () {
      const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '12 0 obj\n<< /Length 80 >>\nstream\n';
      const tail = '\nendstream\nendobj\n'
          'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R /ID (abc)(def) >>\n'
          'startxref\n999\n%%EOF\n';
      final pdf = Uint8List.fromList([
        ...latin1.encode(head),
        ...h(streamV3),
        ...latin1.encode(tail),
      ]);
      final r = decryptPdfBytesDart(info(CryptScheme.aes256R6, 32), h(fkV3), pdf);
      expect(r.allStreamsClear, isTrue);
      final out = latin1.decode(r.bytes);
      expect(out.contains(latin1.decode(h(plainV3))), isTrue);
      expect(out.contains('/ID (abc)(def)'), isTrue);
    });

    test('S14: a certificate-locked signed file answers its flags', () {
      final o48 = 'ab' * 48;
      final u48 = 'cd' * 48;
      final skel = 'trailer\n<< /Size 13 /Root 1 0 R /ByteRange [0 10 20 30] '
          '/Encrypt << /Filter /Adobe.PPKLite /V 5 /R 6 /Length 32 /P -3392 '
          '/CF << /StdCF << /CFM /AESV3 >> >> /StmF /StdCF /StrF /StdCF '
          '/O <$o48> /U <$u48> /OE <$o48> /UE <$u48> '
          '/Perms <$o48> >> '
          '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n';
      final rep = cryptReportOf(skel, 'whatever');
      expect(rep, isNotNull);
      expect(rep!['certificateLocked'], isTrue);
      expect(rep['filter'], 'Adobe.PPKLite');
      expect(rep['signed'], isTrue);
    });

    test('S15: the C++ stream core answers the Dart twin ( desktop only )', () {
      final native = nativeDecryptStreamAuto();
      final nativeKey = nativeObjectKey();
      if (native == null || nativeKey == null) {
        return; /* the CI runner carries no native crypt */
      }
      final e = info(CryptScheme.aes256R6, 32);
      final rn = native(
          e.scheme.index, e.lengthBytes, h(fkV3), 12, 0, h(streamV3));
      final rd = decryptStreamAutoDart(e, h(fkV3), 12, 0, h(streamV3));
      if (rn == null || rd == null) {
        fail('the native stream core did not answer');
      }
      expect(rn.fallbackUsed, isFalse);
      expect(hex.encode(rn.content), plainV3);
      expect(hex.encode(rn.content), hex.encode(rd.content));
      final e2 = info(CryptScheme.aes256R5, 32);
      final rp = native(
          e2.scheme.index, e2.lengthBytes, h(fkPXC), 42, 0, h(streamP));
      final dp = decryptStreamAutoDart(e2, h(fkPXC), 42, 0, h(streamP));
      if (rp == null || dp == null) {
        fail('the native AESV3 stream of the PXC vector did not answer');
      }
      expect(rp.fallbackUsed, isFalse);
      expect(rp.fallbackUsed, dp.fallbackUsed);
      expect(hex.encode(rp.content), plainP);
      expect(hex.encode(rp.content), hex.encode(dp.content));
      final k1 = nativeKey(e.scheme.index, e.lengthBytes, h(fkV3), 12, 0);
      if (k1 == null) fail('the native object key did not answer');
      expect(hex.encode(k1), objKeyV3);
      expect(hex.encode(k1), hex.encode(objectKeyOfDart(e, h(fkV3), 12, 0)));
    });
  });
}
