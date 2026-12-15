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
import 'dart:convert';
import 'dart:io';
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

void main() {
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
}
