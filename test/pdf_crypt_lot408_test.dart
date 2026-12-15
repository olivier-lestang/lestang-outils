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
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_leftovers.dart';

void main() {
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
}
