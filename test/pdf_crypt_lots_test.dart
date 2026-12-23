/* Lot 580: the crypt lot suites of the lots walk one file. Every
   original suite keeps its header, its lot group and its pins
   verbatim below; the consolidation never rewrites an
   assertion, it only packs the suites ( a colliding private
   class walks the prefix of its lot ). The ceiling pin of
   the living comment walks here too (0 pins of 311-580).
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io' show File;
import 'dart:io';
import 'dart:typed_data';
import 'package:convert/convert.dart';
import 'package:ffi/ffi.dart' show malloc;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/features/pdf_crypt/domain/src/aes.dart';
import 'package:lestang_outils/features/pdf_crypt/domain/src/rc4.dart';
import 'package:lestang_outils/features/pdf_crypt/domain/src/wipe_bytes.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_leftovers.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives_dart.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives_native.dart' show copyCryptDocumentBuffer, copyCryptStreamBuffer, cryptFixedLengthValid;
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives_native.dart' show nativeCryptSessionAvailable, nativeCryptSessionClearBytes, nativeCryptSessionOpen;
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives_native.dart';
import 'package:lestang_outils/features/pdf_crypt/pdf_crypt.dart' show CryptScheme;
import 'package:lestang_outils/features/pdf_crypt/pdf_crypt.dart';
import 'package:lestang_outils/features/pdf_signature/pdf_signature.dart' show decryptSignatureContents;
import 'package:lestang_outils/features/pdf_signature/pdf_signature.dart';
import 'package:lestang_outils/pdf_editor/ui/doctabs/doc_tabs.dart';
import 'package:lestang_outils/render_worker/pdf_worker_main.dart' show pdfiumHopeless;

class _Releases {
  int secureCalls = 0;
  int plainCalls = 0;
  int lastSecureCount = -1;

  void secure(ffi.Pointer<ffi.Void> pointer, int count) {
    secureCalls++;
    lastSecureCount = count;
    if (count > 0) {
      pointer.cast<ffi.Uint8>().asTypedList(count).fillRange(0, count, 0);
    }
    malloc.free(pointer);
  }

  void plain(ffi.Pointer<ffi.Void> pointer) {
    plainCalls++;
    malloc.free(pointer);
  }
}

void main() {
  group('Lot 372 pieges', () {
    // original file: pdf_crypt_pieges_372_test.dart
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
  });

  group('Lot 389 pieges', () {
    // original file: pdf_crypt_pieges_389_test.dart
    /* The pitfalls the lot 389 audit found on the crypt side: the
       PDFDocEncoding table ( 0xA0 is the Euro there, 0x9F and 0xAD are
       undefined codes, so U+00A0, U+00AD and U+0178 have no byte at all ),
       the /Length name boundary of the whole-file pass ( /Length1 of a
       Type1 font stream is not a /Length of 1 ) and the criterion of the
       fresh xref. The native twin pins the same /Length1 case in
       native/pdf_crypt/pdf_crypt_smoke.cpp.
       No real password rides here: the file key is a fixed vector.
       SPDX-License-Identifier: MIT. */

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
  });

  group('Lot 390', () {
    // original file: pdf_crypt_lot390_test.dart
    /* The pitfalls the lot 390 audit found on the crypt side: the object
       header of the Dart twin ( a '/Producer (12 0 obj)' used to own the
       stream of object 3, the object key came out of object 12 and an RC4
       stream decoded to garbage that no padding test can catch ), the
       coverage of the fresh xref ( a /Size past the objects of the file used
       to veto every pass: it now keeps every object it found ), the RC4
       object key bounds of both cores, the /U /O bound and the wipes of the
       password bytes. The native twin pins the same decoy, the same table
       and the same bound in native/pdf_crypt/pdf_crypt_smoke.cpp.
       No real password rides here: the file key is a fixed vector.
       SPDX-License-Identifier: MIT. */

    Uint8List _fk(int n) =>
        Uint8List.fromList(List<int>.generate(n, (int i) => 0x10 + i));
    const List<int> _id0 = <int>[
      0x01, 0x23, 0x45, 0x67, 0x89, 0xab, 0xcd, 0xef,
      0xfe, 0xdc, 0xba, 0x98, 0x76, 0x54, 0x32, 0x10,
    ];
    /* RC4-128 ( /V 2 /R 3, /CFM /V2 ). */
    EncryptInfo _rc4({Uint8List? u, Uint8List? o}) => EncryptInfo(
          filter: 'Standard',
          v: 2,
          r: 3,
          p: -3392,
          lengthBytes: 16,
          encryptMetadata: true,
          cfm: 'V2',
          stmF: 'StdCF',
          strF: 'StdCF',
          u: u ?? Uint8List(32),
          o: o ?? Uint8List(32),
          ue: Uint8List(0),
          oe: Uint8List(0),
          perms: Uint8List(0),
          id0: Uint8List.fromList(_id0),
          scheme: CryptScheme.rc4_128,
        );
    /* AES-128 ( /V 4 /R 4, /CFM /AESV2 ): the object key is the MD5 salted
       with 'sAlT'. */
    EncryptInfo _aes() => EncryptInfo(
          filter: 'Standard',
          v: 4,
          r: 4,
          p: -3392,
          lengthBytes: 16,
          encryptMetadata: true,
          cfm: 'AESV2',
          stmF: 'StdCF',
          strF: 'StdCF',
          u: Uint8List(32),
          o: Uint8List(32),
          ue: Uint8List(0),
          oe: Uint8List(0),
          perms: Uint8List(0),
          id0: Uint8List.fromList(_id0),
          scheme: CryptScheme.aes128,
        );

      test('a decoy header in a /Producer string never owns a stream', () {
        final e = _rc4();
        final fk = _fk(16);
        /* the stream belongs to object 3: 976 bytes of 'A' under the key of
           object 3, and the dictionary carries the text of object 12 */
        final ct = rc4(objectKeyOfDart(e, fk, 3, 0), latin1.encode('A' * 976));
        final pdf = StringBuffer()
          ..write('%PDF-1.4\n')
          ..write('1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n')
          ..write('2 0 obj\n<< /Type /Pages /Kids [ ] /Count 0 >>\nendobj\n')
          ..write('3 0 obj\n<< /Length 976 /Producer (12 0 obj) >>\nstream\n')
          ..write(latin1.decode(ct))
          ..write('\nendstream\nendobj\n')
          ..write('trailer\n<< /Size 4 /Root 1 0 R /Encrypt 9 0 R >>\n')
          ..write('startxref\n0\n%%EOF\n');
        final res = decryptPdfBytesDart(
            e, fk, Uint8List.fromList(latin1.encode(pdf.toString())));
        final out = latin1.decode(res.bytes);
        expect(res.allStreamsClear, isTrue);
        /* the key of object 3 cleared the stream; the key of object 12 would
           have decoded 976 bytes of noise */
        expect(out, contains('A' * 976));
        /* the decoy is the text of the dictionary, it survives untouched */
        expect(out, contains('(12 0 obj)'));
      });

      test('a /Size past the objects of the file keeps every object found', () {
        final e = _aes();
        final fk = _fk(16);
        final iv = Uint8List.fromList(List<int>.generate(16, (int i) => 0xA0 + i));
        final padded = Uint8List(16)
          ..setAll(0, latin1.encode('A' * 8))
          ..fillRange(8, 16, 8);
        final ct = cryptPrimitives.aesCbcEncrypt(objectKeyOfDart(e, fk, 3, 0), iv, padded);
        /* the declared /Length is the ciphertext ( 32 ), the clear text is 8
           bytes: the copy moves, so the fresh table is written, and it
           declares twelve objects for the three the file carries. The veto
           of the first draft refused such a file, which is the common case:
           the three objects found keep a used row. */
        final pdf = StringBuffer()
          ..write('%PDF-1.4\n')
          ..write('1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n')
          ..write('2 0 obj\n<< /Type /Pages /Kids [ ] /Count 0 >>\nendobj\n')
          ..write('3 0 obj\n<< /Length 32 >>\nstream\n')
          ..write(latin1.decode(iv))
          ..write(latin1.decode(ct))
          ..write('\nendstream\nendobj\n')
          ..write('trailer\n<< /Size 12 /Root 1 0 R /Encrypt 9 0 R >>\n')
          ..write('startxref\n0\n%%EOF\n');
        final bytes = Uint8List.fromList(latin1.encode(pdf.toString()));
        final res = decryptPdfBytesDart(e, fk, bytes);
        final out = latin1.decode(res.bytes);
        expect(res.allStreamsClear, isTrue);
        expect(out, isNot(equals(pdf.toString())));
        /* the fresh table covers the /Size declared, the gaps are free rows */
        expect(out, contains('xref\n0 12\n'));
        expect(out, contains('65535 f'));
        /* the three objects of the file keep a used row */
        expect(out, contains(' n \n'));
        expect(out, contains('A' * 8));
      });

      test('an RC4 object key stays within 5 and 16 bytes', () {
        final e = _rc4();
        final raw = latin1.encode('a stream of eight bytes');
        final short = decryptStreamWithKey(e, Uint8List(3), raw);
        final long = decryptStreamWithKey(e, Uint8List(17), raw);
        final good = decryptStreamWithKey(e, _fk(16), raw);
        expect(short, isNull);
        expect(long, isNull);
        expect(good, isNotNull);
      });

      test('an /U or /O past 4096 bytes refuses like the native core', () {
        final ok = _rc4();
        final wide = _rc4(u: Uint8List(4097), o: Uint8List(4097));
        expect(ok.hasWellFormedEntries, isTrue);
        expect(wide.hasWellFormedEntries, isFalse);
        expect(validateUserPasswordDart(wide, 'x'), isFalse);
        expect(validateOwnerPasswordDart(wide, 'x'), isFalse);
      });

      test('a password buffer of the caller survives a check', () {
        final e = _rc4();
        final b = passwordBytesFor(e, 'secret');
        expect(b.any((int v) => v != 0), isTrue);
        /* the check derives its own copies, the buffer of the caller is not
           one of them: the test of the lot 380 builds an /U from such a
           buffer and reads it after a check ( the automatic wipe of the
           first draft zeroed it under its own feet ) */
        expect(validateUserPasswordDart(e, 'secret'), isFalse);
        expect(b.any((int v) => v != 0), isTrue);
      });

      test('the wipe covers the buffers of one entry point', () {
        final e = _rc4();
        late Uint8List b;
        withPasswordScope(() {
          b = passwordBytesFor(e, 'secret');
          expect(b.any((int v) => v != 0), isTrue);
        });
        /* the scope is over: the padded bytes left with it */
        expect(b.every((int v) => v == 0), isTrue);
      });

      test('wipeBytes zeroes the buffer in place', () {
        final b = Uint8List.fromList(<int>[1, 2, 3, 4]);
        wipeBytes(b);
        expect(b, equals(Uint8List(4)));
      });
  });

  group('Lot 391', () {
    // original file: pdf_crypt_lot391_test.dart
    /* The two left-overs of the lot 390 audit, closed here.
       1. The whole-file pass held five copies of the document on the Dart
       side ( the input, the latin1 String, the StringBuffer, the string of
       the buffer and the encoded bytes ) and two on the C++ side ( the copy
       the walk builds and the one pdfcAppendFreshXref assigned ). The twin
       now builds its copy as BYTES, straight from the input and from the
       vectors the decryption already returned.
       2. A refusal of the native core left NO trace: the reader retried with
       the password and the panel blamed the producer, so a native bug ( the
       lot 390 poisoned struct was one ) read exactly like a hostile file.
       decryptPdfBytesWith runs the Dart twin, the reference of the desktop,
       on every native veto and answers which pass spoke.
       No real password rides here: the file key is a fixed vector.
       SPDX-License-Identifier: MIT. */

    Uint8List _fk(int n) =>
        Uint8List.fromList(List<int>.generate(n, (int i) => 0x10 + i));
    const List<int> _id0 = <int>[
      0x01, 0x23, 0x45, 0x67, 0x89, 0xab, 0xcd, 0xef,
      0xfe, 0xdc, 0xba, 0x98, 0x76, 0x54, 0x32, 0x10,
    ];
    /* RC4-128 ( /V 2 /R 3, /CFM /V2 ). */
    EncryptInfo _rc4() => EncryptInfo(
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
          id0: Uint8List.fromList(_id0),
          scheme: CryptScheme.rc4_128,
        );
    /// A one stream document whose stream belongs to object 3: 976 bytes of
    /// 'A' under the RC4 key of that object, a matching direct /Length ( so
    /// nothing moves and no fresh table is written ) and the /Encrypt entry
    /// of the trailer to blank.
    Uint8List _rc4Doc(EncryptInfo e, Uint8List fk) {
      final ct = rc4(objectKeyOfDart(e, fk, 3, 0), latin1.encode('A' * 976));
      final pdf = StringBuffer()
        ..write('%PDF-1.4\n')
        ..write('1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n')
        ..write('3 0 obj\n<< /Length 976 >>\nstream\n')
        ..write(latin1.decode(ct))
        ..write('\nendstream\nendobj\n')
        ..write('trailer\n<< /Size 4 /Root 1 0 R /Encrypt 9 0 R >>\n')
        ..write('startxref\n0\n%%EOF\n');
      return Uint8List.fromList(latin1.encode(pdf.toString()));
    }
    /// A document whose stream declares an INDIRECT /Length: the walk keeps
    /// it as it lies and vetoes the whole pass, on both cores, whatever the
    /// key is. The refusal is therefore deterministic.
    Uint8List _refusingDoc() {
      final pdf = StringBuffer()
        ..write('%PDF-1.4\n')
        ..write('3 0 obj\n<< /Length 9 0 R >>\nstream\n')
        ..write('x' * 40)
        ..write('\nendstream\nendobj\n')
        ..write('trailer\n<< /Size 4 /Root 1 0 R /Encrypt 9 0 R >>\n')
        ..write('startxref\n0\n%%EOF\n');
      return Uint8List.fromList(latin1.encode(pdf.toString()));
    }

      test('a core that clears answers its own copy, untouched', () {
        final bytes = _rc4Doc(_rc4(), _fk(16));
        final mine = Uint8List.fromList(<int>[1, 2, 3]);
        final res = decryptPdfBytesWith(
            (EncryptInfo e, Uint8List fk, Uint8List b) =>
                (bytes: mine, allClear: true),
            _rc4(),
            _fk(16),
            bytes);
        expect(res.engine, 'native');
        expect(res.allStreamsClear, isTrue);
        expect(identical(res.bytes, mine), isTrue);
      });

      test('a core that throws leaves the twin alone', () {
        final bytes = _rc4Doc(_rc4(), _fk(16));
        final res = decryptPdfBytesWith(
            (EncryptInfo e, Uint8List fk, Uint8List b) =>
                throw StateError('no core'),
            _rc4(),
            _fk(16),
            bytes);
        expect(res.engine, 'dart');
        expect(res.allStreamsClear, isTrue);
        expect(latin1.decode(res.bytes), contains('A' * 976));
      });

      test('a native veto the twin clears answers the twin copy', () {
        final bytes = _rc4Doc(_rc4(), _fk(16));
        final res = decryptPdfBytesWith(
            (EncryptInfo e, Uint8List fk, Uint8List b) =>
                (bytes: b, allClear: false),
            _rc4(),
            _fk(16),
            bytes);
        /* a native bug: the old path answered the refusal and the file was
           blamed, the twin knows better and its answer is the one that ships */
        expect(res.engine, 'dart-after-native-veto');
        expect(res.allStreamsClear, isTrue);
        final out = latin1.decode(res.bytes);
        expect(out, contains('A' * 976));
        /* the /Encrypt entry is blanked at its own width */
        expect(out, isNot(contains('/Encrypt')));
        expect(out, contains('/Size 4 /Root 1 0 R'));
        expect(out, contains('startxref'));
      });

      test('a native veto the twin shares answers the caller bytes', () {
        final bytes = _refusingDoc();
        final res = decryptPdfBytesWith(
            (EncryptInfo e, Uint8List fk, Uint8List b) =>
                (bytes: Uint8List.fromList(b), allClear: false),
            _rc4(),
            _fk(16),
            bytes);
        /* the two passes agree: the file really resists, /Encrypt stays and
           pdfium retries with the password. The copy the core made leaves at
           once, the caller's own bytes go back */
        expect(res.engine, 'native+dart');
        expect(res.allStreamsClear, isFalse);
        expect(identical(res.bytes, bytes), isTrue);
        expect(latin1.decode(res.bytes), contains('/Encrypt 9 0 R'));
      });

      test('a document with no stream comes back byte for byte', () {
        final plain = Uint8List.fromList(latin1.encode('%PDF-1.4\n'
            '1 0 obj\n<< /Type /Catalog >>\nendobj\n'
            'trailer\n<< /Size 2 /Root 1 0 R >>\n%%EOF\n'));
        final res = decryptPdfBytesDart(_rc4(), _fk(16), plain);
        expect(res.allStreamsClear, isTrue);
        expect(res.engine, 'dart');
        expect(res.bytes, equals(plain));
      });
  });

  group('Lot 404', () {
    // original file: pdf_crypt_lot404_test.dart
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
  });

  group('Lot 405', () {
    // original file: pdf_crypt_lot405_test.dart
    /* The file-to-file pass of the lot 405, seen from Dart: the export
       pdfc_decrypt_pdf_file takes two PATHS instead of two buffers, so a
       500 MB scan holds two buffers in the core ( the file, the copy )
       where pdfc_decrypt_pdf held four, and the Dart heap holds none.
       The whole behaviour ( the walk, the parity with the bytes export, a
       refusal that writes nothing, the five bad argument cases ) is pinned
       by native/pdf_crypt/pdf_crypt_smoke.cpp, which the CI job `native`
       runs on a real file of the disk. This file pins what only Dart can
       see: the marshalling of the paths ( UTF-8, accents included, no
       terminator ), the two guards of the export ( the same path twice, a
       path the core cannot open ) and the fact that the caller's own
       ciphertext is never touched.
       The symbol is absent on the CI runner and on the web target: the
       test returns without a word there, and the bytes pass of the lots
       367-391 keeps answering.
       SPDX-License-Identifier: MIT. */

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

      /* AESV3 ( R5/R6 ): the file key IS the object key ( lot 381 ) */
      final fk = h('000102030405060708090a0b0c0d0e0f'
          '101112131415161718191a1b1c1d1e1f');

      test('lot 405: the file pass marshals the paths and keeps the input', () {
        final pass = nativePdfFilePass();
        /* the CI runner carries no native core: native ?? Dart */
        if (pass == null) return;
        final e = info();
        final dir = Directory.systemTemp.createTempSync('pdfc_405_');
        try {
          /* an accented name: the core converts it to UTF-16 under Windows,
             and the bytes of an UTF-8 path go to fopen as they are elsewhere */
          final inFile = File('${dir.path}/entrée.pdf')
            ..writeAsBytesSync(latin1.encode('%PDF-1.4\n%%EOF\n'));
          final outFile = File('${dir.path}/sortie.pdf');
          /* the same path twice: the reader would truncate the ciphertext the
             walk is about to read, the export answers -1 before any IO */
          expect(pass(e, fk, inFile.path, inFile.path), isNull);
          /* a path the core cannot open answers -1 ( null ), never a record */
          expect(pass(e, fk, '${dir.path}/absent.pdf', outFile.path), isNull);
          /* a file without a single stream still walks: the pass answers a
             record, and the file it was handed is LEFT AS IT WAS ( the caller
             keeps its own ciphertext, the copy is the only new file ) */
          final before = inFile.readAsBytesSync();
          final r = pass(e, fk, inFile.path, outFile.path);
          expect(r, isNotNull);
          expect(inFile.readAsBytesSync(), before);
          /* the record tells the two answers apart: a written copy, and every
             stream cleared ( there was none, the walk had nothing to refuse ) */
          expect(r!.wrote, isTrue);
          expect(r.allClear, isTrue);
          expect(outFile.existsSync(), isTrue);
          expect(latin1.decode(outFile.readAsBytesSync()), contains('%PDF-1.4'));
        } finally {
          try {
            dir.deleteSync(recursive: true);
          } catch (_) {
            /* the temporary folder of the system sweeps it anyway */
          }
        }
      });
  });

  group('Lot 407', () {
    // original file: pdf_crypt_lot407_test.dart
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
  });

  group('Lot 408', () {
    // original file: pdf_crypt_lot408_test.dart
    /* lot 408: the ciphertext leftovers of the file-to-file pass.
       The lot 405 renames the sandbox copy of an encrypted document to
       '<path>.cipher' before the core writes the clear copy. A crash, a
       watchdog restart or a session killed with the machine leaves those
       files in the working folder, and nothing of the next run names them:
       the encrypted content of a document stayed on the disk for nothing.
       The sweep runs before the first request, when no state of the run
       exists to miss them.
       What it must NOT take: the clear copies, the request files, the tiles
       of the render folder ( one stat per tile for nothing ), and a folder
       deeper than its bound.
       SPDX-License-Identifier: MIT. */

      test('lot 408: the sweep drops the ciphertext leaves, keeps the rest', () {
        final root = Directory.systemTemp.createTempSync('lot408');
        addTearDown(() {
          if (root.existsSync()) root.deleteSync(recursive: true);
        });
        final r = root.path;
        File('$r/doc.pdf').writeAsStringSync('the clear copy of the run');
        File('$r/doc.pdf.cipher').writeAsStringSync('the ciphertext of the run');
        File('$r/stray.cipher').writeAsStringSync('a ciphertext nobody names');
        File('$r/upper.CIPHER').writeAsStringSync('the suffix in capitals');
        File('$r/notes.txt').writeAsStringSync('not a ciphertext');
        final sub = Directory('$r/sub')..createSync();
        File('${sub.path}/inner.pdf').writeAsStringSync('clear');
        File('${sub.path}/inner.pdf.cipher').writeAsStringSync('ciphertext');
        final out = Directory('$r/out')..createSync();
        File('${out.path}/tile.cipher').writeAsStringSync('the render folder');
        final deep = Directory('$r/d1/d2/d3/d4/d5')..createSync(recursive: true);
        File('${deep.path}/far.cipher').writeAsStringSync('past the bound');

        /* four: doc.pdf.cipher, stray.cipher, upper.CIPHER, sub/inner.pdf.cipher */
        expect(sweepCipherLeftovers(root), 4);

        expect(File('$r/doc.pdf.cipher').existsSync(), isFalse);
        expect(File('$r/stray.cipher').existsSync(), isFalse);
        expect(File('$r/upper.CIPHER').existsSync(), isFalse);
        expect(File('${sub.path}/inner.pdf.cipher').existsSync(), isFalse);

        expect(File('$r/doc.pdf').existsSync(), isTrue);
        expect(File('${sub.path}/inner.pdf').existsSync(), isTrue);
        expect(File('$r/notes.txt').existsSync(), isTrue);
        expect(File('${out.path}/tile.cipher').existsSync(), isTrue);
        expect(File('${deep.path}/far.cipher').existsSync(), isTrue);
      });

      test('lot 408: the suffix reads in either case, and only as a suffix', () {
        expect(isCipherLeftover('/a/b/doc.pdf.cipher'), isTrue);
        expect(isCipherLeftover(r'C:\tmp\DOC.PDF.Cipher'), isTrue);
        expect(isCipherLeftover('/a/b/cipher'), isFalse);
        expect(isCipherLeftover('/a/b/doc.cipher.pdf'), isFalse);
        expect(isCipherLeftover(''), isFalse);
      });

      test('lot 408: a folder that does not exist answers zero, never throws', () {
        final missing = Directory('/${DateTime.now().microsecondsSinceEpoch}/nope');
        expect(missing.existsSync(), isFalse);
        expect(sweepCipherLeftovers(missing), 0);
      });
  });

  group('Lot 409', () {
    // original file: pdf_crypt_lot409_test.dart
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
  });

  group('Lot 410', () {
    // original file: pdf_crypt_lot410_test.dart
    /* Lot 410: the frontier between the C++ core and Dart, PROVEN on the CI.
       The runner links native/pdf_crypt/pdf_crypt_native.cpp into its own
       executable, where DynamicLibrary.process() finds the exports; no test
       of the Dart suite ever reached that library, so the typedefs of
       crypt_primitives_native.dart met a real symbol only on the machine of
       the user. The analyze job builds the same source as libpdfc.so and
       exports PDFC_LIB: this file sweeps every export the header publishes,
       pins that the binding never names one the core does not carry, and
       compares the attached core with the pure Dart twin on the published
       paths. Without PDFC_LIB it skips, the local run keeps its twins.
       SPDX-License-Identifier: MIT. */

      final path = Platform.environment['PDFC_LIB'] ?? '';
      if (path.isEmpty) {
        test('the C++/Dart frontier waits for the shared library of the CI',
            () {},
            skip: 'PDFC_LIB is not set: this runner carries no native core');
        return;
      }

      final header = File('native/pdf_crypt/pdf_crypt_native.h').readAsStringSync();
      final exported = RegExp(r'PDFC_EXPORT[^(]*\b(pdfc_\w+)\s*\(')
          .allMatches(header)
          .map((RegExpMatch m) => m.group(1)!)
          .toSet();

      test('the header still publishes the 34 exports of the core', () {
        /* lot 411: the four exports of the session joined the 23 of the
           lots 367-410 */
        /* lot 431: pdfc_last_error and pdfc_last_error_clear join the 27 */
        /* lot 496: the capacity-checked _ex variants join the 32 */
        expect(exported.length, 34, reason: 'a forgotten export is a dead lot ( lot 494: pdfc_session_locked )');
      });

      test('every export of the header resolves in the shared library', () {
        final lib = ffi.DynamicLibrary.open(path);
        for (final String name in exported) {
          expect(lib.providesSymbol(name), isTrue,
              reason: '$name: the header publishes it, the library does not');
        }
      });

      test('the binding never names an export the header does not carry', () {
        final src = File(
                'lib/features/pdf_crypt/infrastructure/crypt_primitives_native.dart')
            .readAsStringSync();
        final looked = RegExp("'pdfc_[a-z0-9_]+'")
            .allMatches(src)
            .map((RegExpMatch m) => m.group(0)!.replaceAll("'", ""))
            .toSet();
        expect(looked, isNotEmpty, reason: 'the binding resolves no symbol at all');
        for (final String name in looked) {
          expect(exported, contains(name),
              reason: '$name: the binding looks it up, the core never exports it');
        }
      });

      test('the attached core answers what the Dart twin answers', () {
        attachCryptCoreLibrary(ffi.DynamicLibrary.open(path));
        final nat = nativeCryptPrimitives();
        expect(nat, isNotNull, reason: 'the library loaded but no symbol resolved');
        final twin = CryptPrimitivesDart();
        final data = List<int>.generate(200, (int i) => (i * 7 + 3) & 0xff);
        final key = List<int>.generate(16, (int i) => i + 1);
        final iv = List<int>.generate(16, (int i) => 16 - i);
        final block = List<int>.generate(32, (int i) => (i * 11) & 0xff);
        final rc4Key = <int>[1, 2, 3, 4, 5];
        expect(nat!.md5(data), twin.md5(data));
        expect(nat.sha256(data), twin.sha256(data));
        expect(nat.sha384(data), twin.sha384(data));
        expect(nat.sha512(data), twin.sha512(data));
        expect(nat.rc4(rc4Key, data), twin.rc4(rc4Key, data));
        expect(nat.aesCbcEncrypt(key, iv, block), twin.aesCbcEncrypt(key, iv, block));
        expect(nat.aesCbcDecrypt(key, iv, block), twin.aesCbcDecrypt(key, iv, block));
      });

      test('the attached core answers the published MD5 of abc', () {
        final nat = nativeCryptPrimitives()!;
        final digest = nat.md5('abc'.codeUnits);
        expect(digest.length, 16);
        expect(digest.map((int b) => b.toRadixString(16).padLeft(2, '0')).join(),
            '900150983cd24fb0d6963f7d28e17f72');
      });
  });

  group('Lot 411', () {
    // original file: pdf_crypt_lot411_test.dart
    /* Lot 411: the file key never in Dart. The standard security handler
       derives the file key from the password INSIDE the core and keeps it
       there: the isolate holds a handle, and the two uses the render worker
       made of a Dart-held key ( the file pass of the lot 405, the /Contents
       of a signature of the lot 372 ) walk through it.
       The whole behaviour of the four exports ( the derivation, the padding,
       the user and owner sides, the file pass, one stream, the life of a
       handle ) is pinned by native/pdf_crypt/pdf_crypt_smoke.cpp, which the
       CI jobs `native` and `native-msvc` run on a real file of the disk.
       This file pins what only Dart can see: the names the binding resolves,
       the shape of the signature decryption when no key rides, and the fact
       that a password which opens nothing answers no session instead of a
       handle nobody closes.
       SPDX-License-Identifier: MIT. */

    Uint8List h(String s) => Uint8List.fromList(hex.decode(s));
    const List<String> _kExports = <String>[
      /* lot 432: the adopted key opens a session too */
      'pdfc_session_adopt',
      'pdfc_session_open',
      'pdfc_session_decrypt_file',
      'pdfc_session_decrypt_pdf',
      'pdfc_session_decrypt_pdf_ex', // lot 496
      'pdfc_session_decrypt_stream',
      'pdfc_session_close',
      'pdfc_session_locked', // lot 494
    ];
    /* an R4 /Encrypt with an /U and an /O of zeros: the derivation walks, the
       comparison answers nothing, the core hands no key */
    EncryptInfo info() => EncryptInfo(
          filter: 'Standard',
          v: 4,
          r: 4,
          p: -4,
          lengthBytes: 16,
          encryptMetadata: true,
          cfm: 'AESV2',
          stmF: 'StdCF',
          strF: 'StdCF',
          u: Uint8List(32),
          o: Uint8List(32),
          ue: Uint8List(0),
          oe: Uint8List(0),
          perms: Uint8List(0),
          id0: h('0123456789abcdeffedcba9876543210'),
          scheme: CryptScheme.aes128,
        );

      test('lot 411: the header publishes the exports of the session', () {
        final header =
            File('native/pdf_crypt/pdf_crypt_native.h').readAsStringSync();
        for (final String name in _kExports) {
          expect(header.contains('$name('), isTrue,
              reason: '$name: the core must publish it');
        }
      });

      test('lot 411: the binding resolves exactly the exports of the core', () {
        final src = File(
                'lib/features/pdf_crypt/infrastructure/crypt_primitives_native.dart')
            .readAsStringSync();
        final looked = RegExp(r"'pdfc_session_[a-z_]+'")
            .allMatches(src)
            .map((RegExpMatch m) => m.group(0)!.replaceAll("'", ''))
            .toSet();
        /* The legacy entry remains in _kExports to pin the public header, but
           lot 496 deliberately resolves only the capacity-checked _ex variant.
           Keeping the old symbol exported preserves ABI compatibility without
           requiring a second, unchecked lookup in the Dart binding. */
        final expected = _kExports
            .where((String name) => name != 'pdfc_session_decrypt_pdf')
            .toList();
        expect(looked.toList()..sort(), expected..sort(),
            reason: 'a name the core does not carry is a lookup that never '
                'resolves, and the session silently keeps the key in Dart');
      });

      test('lot 411: a password that opens nothing answers no session', () {
        final path = Platform.environment['PDFC_LIB'] ?? '';
        /* the CI runner alone carries a core as a shared library ( the lot
           410 ); the app resolves it in its own process and the twins answer
           everywhere else */
        if (path.isEmpty) return;
        /* lot 433: an unknown handle answers nothing, never a buffer */
        expect(nativeCryptSessionClearBytes(0, 'x.pdf'), isNull);
        expect(nativeCryptSessionClearBytes(424242, 'x.pdf'), isNull);
        expect(nativeCryptSessionAvailable(), isTrue,
            reason: 'the shared library of the CI carries the four exports');
        final e = info();
        /* a zeroed /U and /O never validate: the core derives, compares and
           answers 0, so no handle is ever created and no registry row leaks */
        expect(openCryptSession(e, 'secret'), isNull);
        expect(openCryptSession(e, ''), isNull);
        expect(
            nativeCryptSessionOpen(e.scheme.index, e.r, e.lengthBytes, e.p,
                e.encryptMetadata, e.u, e.o, e.ue, e.oe, e.id0, Uint8List(0)),
            isNull,
            reason: 'an empty password buffer is a bad argument, not a crash');
      });

      test('lot 411: no key and no core leaves the /Contents untouched', () {
        final raw = <Map<String, dynamic>>[
          <String, dynamic>{'num': 3, 'gen': 0, 'contents': '00112233'},
        ];
        final out = decryptSignatureContents(raw, info(), null);
        expect(out.first['contents'], '00112233',
            reason: 'the caller that holds no key gets the ciphertext back, '
                'it never gets a half decrypted string');
      });

      test('lot 411: the /Contents decryption asks the core, never a key', () {
        var calls = 0;
        var seenObj = -1;
        var seenGen = -1;
        final raw = <Map<String, dynamic>>[
          <String, dynamic>{'num': 7, 'gen': 2, 'contents': '00112233'},
          <String, dynamic>{'num': 9, 'gen': 0, 'contents': 'not hex'},
        ];
        final out = decryptSignatureContents(raw, info(), null,
            viaCore: (int objNum, int genNum, Uint8List c) {
          calls++;
          seenObj = objNum;
          seenGen = genNum;
          expect(c.length, 4, reason: 'the raw hex decodes before the call');
          return Uint8List.fromList(<int>[0xAA, 0xBB]);
        });
        expect(calls, 1, reason: 'the second string is not hex: no call');
        expect(seenObj, 7);
        expect(seenGen, 2);
        expect(out.first['contents'], 'aabb');
        expect(out.last['contents'], 'not hex',
            reason: 'a string the core never reads comes back as it was');
      });
  });

  group('Lot 412', () {
    // original file: pdf_crypt_lot412_test.dart
    /* Lot 412: the open of a file the core owns, and the tooltip of the
       document tab.
       The AES-GCM file of Foxit opened on its SECOND try with no password
       and read " Non protégé ": the file pass of the core had written the
       clear copy, but the worker answered the refusal of pdfium and never
       reopened it. The copy carried no /Encrypt any more, so the next open
       asked nothing and the tab lost its lock. This file pins the decision
       the worker reads ( [pdfiumHopeless] ) and the tooltip of the tab.
       SPDX-License-Identifier: MIT. */

    /// The report as cryptReport shapes it, the keys the worker reads.
    Map<String, dynamic> report({
      Object? scheme = 'rc4_128',
      bool dictResolved = true,
      bool certificateLocked = false,
      bool userEmpty = false,
      bool userValid = false,
      bool ownerValid = false,
    }) =>
        <String, dynamic>{
          'scheme': scheme,
          'dictResolved': dictResolved,
          'certificateLocked': certificateLocked,
          'userEmpty': userEmpty,
          'userValid': userValid,
          'ownerValid': ownerValid,
        };

      group('lot 412: the opens that ask nothing of pdfium', () {
        test('a protected file with no password: the refusal rides at once', () {
          /* the probe of the parent carries no password, and pdfium would
             stall seven seconds before saying the same thing */
          expect(pdfiumHopeless(report(), null), isTrue);
          expect(pdfiumHopeless(report(), ''), isTrue);
          expect(pdfiumHopeless(report(scheme: 'aes256R6'), null), isTrue);
        });

        test('the empty user password keeps its pdfium attempt', () {
          expect(pdfiumHopeless(report(userEmpty: true, userValid: true), null),
              isFalse);
        });

        test('a wrong password keeps its pdfium attempt', () {
          expect(pdfiumHopeless(report(), 'mauvais'), isFalse);
          expect(pdfiumHopeless(report(userEmpty: true), 'mauvais'), isFalse);
        });

        test('an AES-GCM file whose password validates: the core opens it', () {
          expect(pdfiumHopeless(report(scheme: 'aesGcm', userValid: true),
              'User123"'), isTrue);
          /* the owner password validates the file as well */
          expect(pdfiumHopeless(report(scheme: 'aesGcm', ownerValid: true),
              'proprietaire'), isTrue);
        });

        test('a validated AES-GCM file is the only scheme skipped', () {
          expect(pdfiumHopeless(report(userValid: true), 'bon'), isFalse);
          expect(pdfiumHopeless(report(scheme: 'aes256R6', userValid: true), 'x'),
              isFalse);
        });

        test('a certificate lock keeps its pdfium attempt', () {
          expect(pdfiumHopeless(report(scheme: 'pubSec', certificateLocked: true),
              null), isFalse);
        });

        test('an unresolved /Encrypt or an unknown scheme: pdfium speaks', () {
          expect(pdfiumHopeless(report(dictResolved: false), null), isFalse);
          expect(pdfiumHopeless(report(scheme: 'unknown'), null), isFalse);
          expect(pdfiumHopeless(report(scheme: null), null), isFalse);
          expect(pdfiumHopeless(null, null), isFalse);
        });
      });

      testWidgets('lot 412: the tab answers its whole path on hover',
          (tester) async {
        final tr = Translator('fr');
        const path = r'C:\Users\olivl\Downloads\PDF Tests\PDF Secured'
            r'\Siemens - Secured - Foxit - ReadOnly - AES-GCM.pdf';
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: DocTabs(
              translator: tr,
              dark: false,
              docs: const [
                DocTabData(path, 'Siemens - Secured - Foxit - ReadOnly.pdf'),
              ],
              active: 0,
              onSelect: (_) {},
              onClose: (_) {},
              onAdd: () {},
            ),
          ),
        ));
        await tester.pump();
        /* the tooltip of the tab is not in the tree before the mouse */
        expect(find.text(path), findsNothing);

        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);
        /* lot 425: the tab walks the shared module of the long labels, so
           its name loses a few letters when the tab is narrow: the hover
           reads the seat of the whole tab ( its tooltip ), never the
           letters that are left of the name */
        await mouse.moveTo(tester.getCenter(find.byTooltip(path)));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(find.text(path), findsOneWidget);
      });
  });

  group('Lot 413', () {
    // original file: pdf_crypt_lot413_test.dart
    /* Lot 413: ONE password check per open instead of four.
       The AES-256 R6 and the AES-GCM files of the 15/12 asked their
       password after seven seconds, and pdfium was not the reason any more
       ( lot 412 ): the crypt report ran validateUserPassword twice, then
       validateOwnerPassword, then fileKeyOf, and on an R6 or an R7 file
       each of those is a whole algorithm 2.B, a second of AES in the
       worker. The refusal that followed ran two more before the dialog of
       the password opened. This file pins the surface the worker reads
       now: the report takes the check a caller already ran and answers the
       very same map, and the free mode still reads the EMPTY password.
       SPDX-License-Identifier: MIT. */

    Uint8List h(String s) => Uint8List.fromList(hex.decode(s));
    /// The R6 fixture of the suite ( user123 / owner456 ): /U, /O, /UE, /OE
    /// and /Perms of the vectors, the file key 000102..1f.
    EncryptInfo r6() => EncryptInfo(
          filter: 'Standard',
          v: 5,
          r: 6,
          p: -3392,
          lengthBytes: 32,
          encryptMetadata: true,
          cfm: 'AESV3',
          stmF: 'StdCF',
          strF: 'StdCF',
          u: h('290be92f6a8c1c63ab04f127c03f78e2125bc228c8b1c0efdeb132f7b19e1ae1'
              '00112233445566778899aabbccddeeff'),
          o: h('4d1eaaaf015fd00512366807cd007a8f0aff49f70ff5ba4a35f5a75df10881a2'
              'a1a2a3a4a5a6a7a8b1b2b3b4b5b6b7b8'),
          ue: h('84d50f1ad2f60732fe137d095a2437b26127671fd7d16710c163521a1e00e22d'),
          oe: h('c00c8a503bfc20c78d3b0cc08e340b44ddee6c7a7529b57f835e639d52883582'),
          perms: h('4d58b2d6fa8ee714eae7f6f04cf2eba4'),
          id0: h('0123456789abcdeffedcba9876543210'),
          scheme: CryptScheme.aes256R6,
        );
    /// The R4 fixture ( MD5 and RC4, no 2.B at all ): user123 opens it, the
    /// cheap twin of the very same surface.
    EncryptInfo r4() => EncryptInfo(
          filter: 'Standard',
          v: 4,
          r: 4,
          p: -3392,
          lengthBytes: 16,
          encryptMetadata: true,
          cfm: 'AESV2',
          stmF: 'StdCF',
          strF: 'StdCF',
          /* the /U of test/pdf_crypt_test.dart, group R4: user123 opens it */
          u: h('5fc5815bad5ebab25d2869d7ea99a47800112233445566778899aabbccddeeff'),
          o: h('ee8e487f033c93f5a3650c8f0dd9df16181d7e5bf5059679346ec108c25cbfee'),
          /* /V 4 carries no key salt, but the field is required */
          ue: Uint8List(0),
          oe: Uint8List(0),
          perms: Uint8List(0),
          id0: h('0123456789abcdeffedcba9876543210'),
          scheme: CryptScheme.aes128,
        );

      group('lot 413: the report reads ONE check', () {
        test('a handed check answers the very same report', () {
          final e = r4();
          final check = checkPasswordOf(e, 'user123');
          final own = cryptReport(e, 'user123');
          final handed = cryptReport(e, 'user123', check);
          expect(handed, equals(own));
          expect(check.userOk, isTrue);
          expect(check.fileKey, isNotNull);
          expect(handed['userValid'], isTrue);
          expect(handed['userEmpty'], isFalse);
          /* the map carries neither the password nor the key */
          expect(handed.toString().contains('user123'), isFalse);
          expect(handed.containsKey('fileKey'), isFalse);
        });

        test('a refused password answers the same report both ways', () {
          final e = r4();
          final check = checkPasswordOf(e, 'mauvais');
          expect(check.userOk, isFalse);
          expect(check.ownerOk, isFalse);
          expect(check.fileKey, isNull);
          expect(cryptReport(e, 'mauvais', check),
              equals(cryptReport(e, 'mauvais')));
          expect(cryptReport(e, 'mauvais', check)['userValid'], isFalse);
        });

        test('no password: the empty check answers the whole report', () {
          final e = r4();
          final check = checkPasswordOf(e, '');
          expect(cryptReport(e, '', check), equals(cryptReport(e, '')));
          expect(cryptReport(e, '', check)['userEmpty'], check.userOk);
          expect(cryptReport(e, '', check)['ownerValid'], check.ownerOk);
        });

        test('the R6 file walks the same surface, 2.B or not', () {
          final e = r6();
          final check = checkPasswordOf(e, 'user123');
          final handed = cryptReport(e, 'user123', check);
          expect(handed, equals(cryptReport(e, 'user123')));
          expect(check.fileKey, isNotNull);
          expect(handed['labelKey'], 'pdf-crypt-aes-256-r6');
          expect(handed['userValid'], isTrue);
          expect(handed['ownerValid'], isFalse);
          /* the owner side answers on its own password */
          expect(cryptReport(e, 'owner456', checkPasswordOf(e, 'owner456'))['ownerValid'],
              isTrue);
        });

        test('cryptReportOf keeps the signature mark of the skeleton', () {
          final r = cryptReportOf('trailer << /Encrypt '
              '<< /Filter /Standard /V 4 /R 4 /Length 128 /P -3392 '
              '/O <ee8e487f033c93f5a3650c8f0dd9df16181d7e5bf5059679346ec108c25cbfee> '
              '/U <5fc5815bad5ebab25d2869d7ea99a47800112233445566778899aabbccddeeff> '
              '/ID [<0123456789abcdeffedcba9876543210> <00>] >> '
              '/ByteRange [0 10 100 90] >>');
          expect(r, isNotNull);
          expect(r!['signed'], isTrue);
          expect(cryptReportOf('trailer << >>'), isNull);
        });
      });
  });

  group('Lot 468', () {
    // original file: pdf_crypt_lot468_test.dart
    /* Lot 468: the harness and the build of the user see the same warnings.
       MSVC answered C4996 on the getenv of the crypt core, windows/CMakeLists
       compiles that core with /W4 /WX, and the cl lines of the native-msvc job
       passed /D_CRT_SECURE_NO_WARNINGS: the CI stayed green while
       `flutter run -d windows` stopped building on the machine of the user.
       The define is gone from both sides, native/pdf_crypt/pdfc_env.h reads the
       environment on both compilers, and this file pins the three halves of
       that contract: no define anywhere, both sources go through the reader,
       and the /W4 /WX of the real build stays in place.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final cmake = File('windows/CMakeLists.txt').readAsStringSync();
      final env = File('native/pdf_crypt/pdfc_env.h').readAsStringSync();
      final core = File('native/pdf_crypt/pdf_crypt_native.cpp').readAsStringSync();
      final smoke =
          File('native/pdf_crypt/pdf_crypt_smoke.cpp').readAsStringSync();

      /* the comment above the msvc job names the symbol on purpose, so the
         check reads the command lines only: a YAML line that opens on '#' is
         prose, every other line is a flag cl would really receive */
      final commands = ci
          .split('\n')
          .where((String line) => !line.trimLeft().startsWith('#'))
          .join('\n');

      test('no harness defines _CRT_SECURE_NO_WARNINGS', () {
        expect(commands.contains('_CRT_SECURE_NO_WARNINGS'), isFalse,
            reason: 'the CI must see the warnings the build of the user sees');
        expect(cmake.contains('_CRT_SECURE_NO_WARNINGS'), isFalse,
            reason: 'the diagnostic that broke the Windows build stays alive');
      });

      test('the real build still holds the warnings as errors', () {
        expect(cmake.contains('/W4 /WX'), isTrue,
            reason: 'without /WX the C4996 of a getenv comes back unnamed');
      });

      test('the reader owns its buffer on MSVC and leaks nothing', () {
        expect(env.contains('inline std::string pdfcEnv(const char *name)'), isTrue,
            reason: 'the cores share one reader, not two copies');
        expect(env.contains('_dupenv_s(&raw, &len, name)'), isTrue,
            reason: 'MSVC needs the secure twin, getenv is a C4996');
        expect(env.contains('std::free(raw);'), isTrue,
            reason: '_dupenv_s allocates, the reader frees what it took');
      });

      test('the crypt core reads its switch through the reader', () {
        expect(core.contains('#include "pdfc_env.h"'), isTrue);
        expect(core.contains('pdfcEnv("PDFC_NO_AESNI")'), isTrue);
        expect(core.contains('std::getenv('), isFalse,
            reason: 'a getenv in the core breaks the Windows build again');
      });

      test('the smoke reads its temporary folder through the reader', () {
        expect(smoke.contains('#include "pdfc_env.h"'), isTrue);
        expect(smoke.contains('pdfcEnv("TMPDIR")'), isTrue);
        expect(smoke.contains('pdfcEnv("TEMP")'), isTrue);
        expect(smoke.contains('std::getenv('), isFalse,
            reason: 'the smoke compiles under the same /W4 /WX on the runner');
        expect(smoke.contains('_wfopen_s('), isTrue,
            reason: '_wfopen is the C4996 the first green run found');
        expect(smoke.contains('_wfopen('), isFalse,
            reason: 'the wide open answers a handle, not a deprecation');
      });
  });

  group('Lot 494', () {
    // original file: pdf_crypt_lot494_test.dart
    /* Lot 494: the hardening of the crypt boundary, read on the sources:
       the scheme codes of the two sides, the measurable lock of the key
       pages and the allocator rule. SPDX-License-Identifier: MIT. */

    String _read(String p) => File(p).readAsStringSync();

      final head = _read('native/pdf_crypt/pdf_crypt_native.h');
      final cpp = _read('native/pdf_crypt/pdf_crypt_native.cpp');
      final binding =
          _read('lib/features/pdf_crypt/infrastructure/crypt_primitives_native.dart');
      final worker = _read('lib/render_worker/pdf_worker_main.dart');

      test('the Dart codes are the constants of the header', () {
        final defs = RegExp(r'#define PDFC_SCHEME_([A-Z0-9_]+) (\d+)')
            .allMatches(head)
            .map((m) => (m[1]!, int.parse(m[2]!)))
            .toList();
        expect(defs.length, 9);
        const byName = <String, CryptScheme>{
          'NONE': CryptScheme.none,
          'RC4_40': CryptScheme.rc4_40,
          'RC4_128': CryptScheme.rc4_128,
          'AES128': CryptScheme.aes128,
          'AES256R5': CryptScheme.aes256R5,
          'AES256R6': CryptScheme.aes256R6,
          'PUBSEC': CryptScheme.pubSec,
          'UNKNOWN': CryptScheme.unknown,
          'AESGCM': CryptScheme.aesGcm,
        };
        for (final (name, code) in defs) {
          expect(byName[name]!.code, code, reason: 'PDFC_SCHEME_$name');
        }
      });

      test('no native boundary reads the ordinal of the enum any more', () {
        final domain = _read('lib/features/pdf_crypt/domain/pdf_crypt.dart');
        final streams =
            _read('lib/features/pdf_crypt/domain/src/stream_crypt.dart');
        expect(domain, isNot(contains('.scheme.index')));
        expect(streams, isNot(contains('.scheme.index')));
        expect(domain, contains('.scheme.code'));
      });

      test('the lock of the key pages is measurable', () {
        expect(head, contains('PDFC_EXPORT int pdfc_session_locked(uint64_t h);'));
        expect(cpp, contains('PDFC_EXPORT int pdfc_session_locked(uint64_t h) {'));
        expect(binding, contains("('pdfc_session_locked')"));
        expect(binding, contains('keyLocked'));
        expect(worker, contains("crypt['keyLocked']"));
      });

      test('the allocator rule is written and the binding keeps it', () {
        expect(head, contains('pdfc_free or pdfc_free_secure'));
        expect(head, contains('/MD'));
        expect(head, contains('/MT'));
        final frees = RegExp(r"'(pdfc_free[a-z_]*)'")
            .allMatches(binding)
            .map((m) => m[1]!)
            .toSet();
        expect(frees, isNotEmpty);
        for (final f in frees) {
          expect(f == 'pdfc_free' || f == 'pdfc_free_secure', true,
              reason: 'a buffer of the core released by $f');
        }
      });
  });

  group('Lot 496', () {
    // original file: pdf_crypt_lot496_test.dart
    /* Lot 496: dynamic proofs for native buffer metadata and release.
       Only synthetic bytes are used. No password, key, personal document,
       network or secret log takes part in these tests. */

    ffi.Pointer<ffi.Uint8> _bytes(List<int> values) {
      final pointer = malloc<ffi.Uint8>(values.length);
      pointer.asTypedList(values.length).setAll(0, values);
      return pointer;
    }

      test('fixed native lengths never exceed their Dart allocation', () {
        expect(cryptFixedLengthValid(0, 32), isTrue);
        expect(cryptFixedLengthValid(32, 32), isTrue);
        expect(cryptFixedLengthValid(-1, 32), isFalse);
        expect(cryptFixedLengthValid(33, 32), isFalse);
        expect(cryptFixedLengthValid(1 << 40, 32), isFalse);
        expect(cryptFixedLengthValid(1, -1), isFalse);
      });

      test('a document copy is bounded and wipes the real capacity', () {
        final releases = _Releases();
        final result = copyCryptDocumentBuffer(
            _bytes([1, 2, 3, 4]), 4, 4, releases.secure, releases.plain);
        expect(result, Uint8List.fromList([1, 2, 3, 4]));
        expect(releases.secureCalls, 1);
        expect(releases.lastSecureCount, 4);
        expect(releases.plainCalls, 0);
      });

      test('a bad document length is not read and not used for the wipe', () {
        final releases = _Releases();
        final result = copyCryptDocumentBuffer(
            _bytes([1, 2, 3, 4]), 5, 4, releases.secure, releases.plain);
        expect(result, isNull);
        expect(releases.secureCalls, 1);
        expect(releases.lastSecureCount, 4);
        expect(releases.plainCalls, 0);
      });

      test('an invalid document capacity falls back to the core plain free', () {
        final releases = _Releases();
        final result = copyCryptDocumentBuffer(
            _bytes([1, 2, 3, 4]), 4, -1, releases.secure, releases.plain);
        expect(result, isNull);
        expect(releases.secureCalls, 0);
        expect(releases.plainCalls, 1);
      });

      test('a giant or zero document capacity is never a wipe size', () {
        for (final capacity in <int>[1 << 40, 0]) {
          final releases = _Releases();
          final result = copyCryptDocumentBuffer(
              _bytes([1, 2, 3, 4]), 4, capacity, releases.secure, releases.plain);
          expect(result, isNull);
          expect(releases.secureCalls, 0);
          expect(releases.plainCalls, 1);
        }
      });

      test('a document copy failure still wipes and frees in finally', () {
        final releases = _Releases();
        Uint8List failCopy(ffi.Pointer<ffi.Uint8> pointer, int length) {
          throw StateError('injected copy failure');
        }

        expect(
            () => copyCryptDocumentBuffer(_bytes([1, 2, 3, 4]), 4, 4,
                releases.secure, releases.plain,
                copier: failCopy),
            throwsStateError);
        expect(releases.secureCalls, 1);
        expect(releases.lastSecureCount, 4);
      });

      test('a stream copy never exceeds its ciphertext input', () {
        final releases = _Releases();
        final result = copyCryptStreamBuffer(
            _bytes([7, 8, 9]), 3, 3, releases.secure, releases.plain);
        expect(result, Uint8List.fromList([7, 8, 9]));
        expect(releases.secureCalls, 1);
        expect(releases.lastSecureCount, 3);

        final badReleases = _Releases();
        final bad = copyCryptStreamBuffer(_bytes([7, 8, 9]), 5, 3,
            badReleases.secure, badReleases.plain);
        expect(bad, isNull);
        expect(badReleases.secureCalls, 0);
        expect(badReleases.plainCalls, 1);
      });

      test('a stream copy failure still releases the clear buffer', () {
        final releases = _Releases();
        Uint8List failCopy(ffi.Pointer<ffi.Uint8> pointer, int length) {
          throw StateError('injected copy failure');
        }

        expect(
            () => copyCryptStreamBuffer(_bytes([7, 8, 9]), 3, 3,
                releases.secure, releases.plain,
                copier: failCopy),
            throwsStateError);
        expect(releases.secureCalls, 1);
        expect(releases.lastSecureCount, 3);
      });

      test('a null native answer releases nothing', () {
        final releases = _Releases();
        expect(
            copyCryptDocumentBuffer(
                ffi.nullptr, 0, 0, releases.secure, releases.plain),
            isNull);
        expect(
            copyCryptStreamBuffer(
                ffi.nullptr, 0, 0, releases.secure, releases.plain),
            isNull);
        expect(releases.secureCalls, 0);
        expect(releases.plainCalls, 0);
      });
  });
}
