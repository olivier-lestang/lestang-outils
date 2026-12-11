/* The deny-write handle of the lot 356: the acquire takes the
   seat, the readers of the other programs never wait, the second
   ask of the same file answers null while the first lives, the
   release answers the next ask and walks twice without a hiccup,
   a gone path answers null.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/io/file_lock.dart';

void main() {
  test('the lock takes the seat and the readers never wait', () async {
    final dir = await Directory.systemTemp.createTemp('lot356');
    final p = '${dir.path}${Platform.pathSeparator}doc.pdf';
    File(p).writeAsStringSync('pdf');
    final first = FileWriteLock.acquire(p);
    expect(first, isNotNull);
    /* the share keeps the READ alone: the viewers of the team
       read while the tab lives */
    expect(File(p).readAsStringSync(), 'pdf');
    /* a second ask answers the refusal: another writer holds the
       file, the read only badge of the lot 354 answers */
    expect(FileWriteLock.acquire(p), isNull);
    first!.release();
    await dir.delete(recursive: true);
  });

  test('the release answers the next ask and walks twice', () async {
    final dir = await Directory.systemTemp.createTemp('lot356');
    final p = '${dir.path}${Platform.pathSeparator}doc.pdf';
    File(p).writeAsStringSync('pdf');
    final lock = FileWriteLock.acquire(p);
    expect(lock, isNotNull);
    lock!.release();
    /* the release walks twice without a hiccup */
    lock.release();
    final next = FileWriteLock.acquire(p);
    expect(next, isNotNull);
    next!.release();
    await dir.delete(recursive: true);
  });

  test('a gone path answers null', () {
    expect(FileWriteLock.acquire('/gone/nowhere/doc.pdf'), isNull);
  });
}
