/* The residual pitfalls of the whole-file pass and the worker, found
   on the 12/12 audit and fixed in the lot 372: the nested inline
   /Encrypt dictionary, the /Info of the fresh trailer, the real
   generation of the xref entries, the structural scans outside the
   stream contents, the double /Length rewrite, the escaped literal
   /ID, the absurd /Size cap, the PDFDocEncoding / SASLprep of the
   passwords, the unresolved /Encrypt reference of the giant files,
   and the signatures of an encrypted file ( the /Contents strings
   decrypted, the ByteRange digested on the original ciphertext ).
   No real password rides here.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/pdf_crypt.dart';
import 'package:lestang_outils/features/pdf_crypt/domain/src/aes.dart';
import 'package:lestang_outils/features/pdf_crypt/domain/src/rc4.dart';
import 'package:lestang_outils/features/pdf_signature/pdf_signature.dart';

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

/* AESV3 fileKey 000102..1f, object 12 generation 0, AES-256-CBC
   ( IV at the head, PKCS#7 ). lot 381: algorithm 3.1 gives an AESV3
   file the FILE KEY as the object key, so the ciphertext was
   regenerated with it ( the lots 367-380 vector came from the
   SHA-256 of the code, which froze the bug ). */
const fkV3 =
    '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f';
const streamV3 =
    'a0a1a2a3a4a5a6a7a8a9aaabacadaeaf'
    '385943a36d4b3eab0c37ad18f684f62b6f4f9a67795831b2ac4876e1057da61f3aee7bd8d33a9a58a085cdbf3bcbba5517fd6a3367d32b61e48b22d51658800a';
const plainV3 =
    '48656c6c6f205044462073747265616d2c2074686973206973206120736563726574207061676520636f6e74656e7421';

/* AESV2 ( R4 ): fileKey of the R4 vector, object 7 generation 3. */
const fkV2 = '707010458019885b5df41cfea1e224c8';

Uint8List pkcs7Pad(List<int> d) {
  final p = 16 - (d.length % 16);
  return Uint8List.fromList([...d, ...List.filled(p, p)]);
}

void main() {
  group('lot 372 whole-file pitfalls', () {
    test('P1: a nested inline /Encrypt dictionary is blanked whole', () {
      final e = info(CryptScheme.aes256R6, 32);
      const head = '%PDF-1.7\n'
          '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '12 0 obj\n<< /Length 80 >>\nstream\n';
      const tail = '\nendstream\nendobj\n'
          'trailer\n<< /Size 13 /Root 1 0 R /Encrypt << /Filter /Standard '
          '/V 5 /R 6 /CF << /StdCF << /CFM /AESV3 >> >> >> >>\n';
      final pdf = Uint8List.fromList([
        ...latin1.encode(head),
        ...h(streamV3),
        ...latin1.encode(tail),
      ]);
      final res = decryptPdfBytesDart(e, h(fkV3), pdf);
      expect(res.allStreamsClear, isTrue);
      final out = latin1.decode(res.bytes);
      /* the whole dictionary went to spaces: no /CFM survives, and
         only the four structural '>>' remain ( the catalog of the
         stream header, the original trailer, the appended fresh one ) */
      expect(out.contains('/CFM'), isFalse);
      expect(out.split('>>').length - 1, 4);
    });

    test('P2: the fresh trailer keeps the /Info of the last revision', () {
      final e = info(CryptScheme.aes256R6, 32);
      const head = '%PDF-1.7\n'
          '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '12 0 obj\n<< /Length 80 >>\nstream\n';
      const tail = '\nendstream\nendobj\n'
          'trailer\n<< /Size 13 /Root 1 0 R /Info 5 0 R /Encrypt 9 0 R >>\n';
      final pdf = Uint8List.fromList([
        ...latin1.encode(head),
        ...h(streamV3),
        ...latin1.encode(tail),
      ]);
      final res = decryptPdfBytesDart(e, h(fkV3), pdf);
      expect(res.allStreamsClear, isTrue);
      final out = latin1.decode(res.bytes);
      expect(out.contains('/Info 5 0 R'), isTrue);
    });

    test('P3: the xref entry carries the real generation', () {
      final e = info(CryptScheme.aes256R6, 32);
      const head = '%PDF-1.7\n'
          '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '7 3 obj\n<< /X 1 >>\nendobj\n'
          '12 0 obj\n<< /Length 80 >>\nstream\n';
      const tail = '\nendstream\nendobj\n'
          'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R >>\n';
      final pdf = Uint8List.fromList([
        ...latin1.encode(head),
        ...h(streamV3),
        ...latin1.encode(tail),
      ]);
      final res = decryptPdfBytesDart(e, h(fkV3), pdf);
      expect(res.allStreamsClear, isTrue);
      final out = latin1.decode(res.bytes);
      expect(out.contains(' 00003 n '), isTrue);
    });

    test('P4: a /ObjStm inside a clear stream content does not veto', () {
      final e = info(CryptScheme.aes256R6, 32, meta: false);
      const meta = '<?xpacket begin /ObjStm fake in a metadata stream end?>';
      const head = '%PDF-1.7\n'
          '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '12 0 obj\n<< /Type /Metadata /Length ${meta.length} >>\nstream\n';
      const tail = '\nendstream\nendobj\n'
          'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R >>\n';
      final pdf = Uint8List.fromList([
        ...latin1.encode(head),
        ...latin1.encode(meta),
        ...latin1.encode(tail),
      ]);
      final res = decryptPdfBytesDart(e, h(fkV3), pdf);
      expect(res.allStreamsClear, isTrue);
      final out = latin1.decode(res.bytes);
      expect(out.contains('/ObjStm'), isTrue);
    });

    test('P5: a double /Length rewrites the LAST one, the decoy survives', () {
      final e = info(CryptScheme.aes256R6, 32);
      const head = '%PDF-1.7\n'
          '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '12 0 obj\n<< /Length 999 /Length 80 >>\nstream\n';
      const tail = '\nendstream\nendobj\n'
          'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R >>\n';
      final pdf = Uint8List.fromList([
        ...latin1.encode(head),
        ...h(streamV3),
        ...latin1.encode(tail),
      ]);
      final res = decryptPdfBytesDart(e, h(fkV3), pdf);
      expect(res.allStreamsClear, isTrue);
      final out = latin1.decode(res.bytes);
      expect(out.contains('/Length 999'), isTrue);
      expect(out.contains('/Length 48'), isTrue);
      expect(out.contains('/Length 80'), isFalse);
    });

    test('P6: an escaped parenthesis in a literal /ID survives whole', () {
      final e = info(CryptScheme.aes256R6, 32);
      const head = '%PDF-1.7\n'
          '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '12 0 obj\n<< /Length 80 >>\nstream\n';
      const tail = '\nendstream\nendobj\n'
          'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
          '/ID (<a\\)b>)(<c>) >>\n';
      final pdf = Uint8List.fromList([
        ...latin1.encode(head),
        ...h(streamV3),
        ...latin1.encode(tail),
      ]);
      final res = decryptPdfBytesDart(e, h(fkV3), pdf);
      expect(res.allStreamsClear, isTrue);
      final out = latin1.decode(res.bytes);
      expect(out.contains('/ID (<a\\)b>)(<c>)'), isTrue);
    });

    test('P7: an absurd /Size vetoes the pass, original bytes back', () {
      final e = info(CryptScheme.aes256R6, 32);
      const head = '%PDF-1.7\n'
          '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '12 0 obj\n<< /Length 80 >>\nstream\n';
      const tail = '\nendstream\nendobj\n'
          'trailer\n<< /Size 3000000 /Root 1 0 R /Encrypt 9 0 R >>\n';
      final pdf = Uint8List.fromList([
        ...latin1.encode(head),
        ...h(streamV3),
        ...latin1.encode(tail),
      ]);
      final res = decryptPdfBytesDart(e, h(fkV3), pdf);
      expect(res.allStreamsClear, isFalse);
      expect(res.bytes, pdf);
    });
  });

  group('lot 372 password encodings', () {
    test('PDFDocEncoding: Latin-1 one byte, the WinAnsi high range, ? else', () {
      expect(pdfDocEncode('abc'), Uint8List.fromList([0x61, 0x62, 0x63]));
      expect(pdfDocEncode('é'), Uint8List.fromList([0xE9]));
      expect(pdfDocEncode('€'), Uint8List.fromList([0x80]));
      expect(pdfDocEncode('a€b'), Uint8List.fromList([0x61, 0x80, 0x62]));
      expect(pdfDocEncode('日'), Uint8List.fromList([0x3F]));
    });

    test('saslprepLight folds the decomposed Latin forms', () {
      expect(saslprepLight('é'), 'é');
      expect(saslprepLight('e\u0301x'), 'éx');
      expect(saslprepLight('abc'), 'abc');
    });
  });

  group('lot 372 unresolved /Encrypt reference', () {
    test('a reference without its object answers encrypted + unknown', () {
      const skel =
          'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R /ID [<0123>] >>\n';
      final e = parseEncrypt(skel);
      expect(e, isNotNull);
      expect(e!.dictResolved, isFalse);
      expect(e.scheme, CryptScheme.unknown);
      final rep = cryptReportOf(skel);
      expect(rep, isNotNull);
      expect(rep!['dictResolved'], isFalse);
      expect(rep['labelKey'], 'pdf-crypt-unknown');
      expect(rep['userValid'], isFalse);
    });
  });

  group('lot 372 signatures of an encrypted file', () {
    test('RC4: the /Contents string decrypts with the object key', () {
      final e = info(CryptScheme.rc4_128, 16);
      final fk = h(fkV2);
      const cms = '3081fakeDERnotreallyCMSbutbytes';
      final key = objectKeyOfDart(e, fk, 7, 3);
      final enc = rc4(key, latin1.encode(cms));
      final rawSigs = [
        {
          'num': 7,
          'gen': 3,
          'byteRange': [0, 10, 20, 30],
          'contents': hex.encode(enc),
        }
      ];
      final out = decryptSignatureContents(rawSigs, e, fk);
      expect(out.single['contents'], hex.encode(latin1.encode(cms)));
      expect(out.single['byteRange'], [0, 10, 20, 30]);
    });

    test('AESV2: zero-IV CBC + PKCS#7 unpad', () {
      final e = info(CryptScheme.aes128, 16);
      final fk = h(fkV2);
      const cms = 'another CMS blob, 42 bytes long..............';
      final key = objectKeyOfDart(e, fk, 7, 3);
      final enc = Aes.cbcEncrypt(key, List.filled(16, 0), pkcs7Pad(latin1.encode(cms)));
      final rawSigs = [
        {
          'num': 7,
          'gen': 3,
          'byteRange': [0, 10, 20, 30],
          'contents': hex.encode(enc),
        }
      ];
      final out = decryptSignatureContents(rawSigs, e, fk);
      expect(out.single['contents'], hex.encode(latin1.encode(cms)));
    });
  });
}
