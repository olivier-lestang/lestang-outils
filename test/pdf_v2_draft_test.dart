/* Lot 321: the automatic draft. The hash answers the same name
   every session, the stale walk reads the clock the caller hands
   ( the pure half of draft_files.dart ), the io half never
   throws, a folder that refuses answers the log door alone.
   SPDX-License-Identifier: MIT. */

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/io/draft_files.dart';

void main() {
  test('the hash of the draft name walks the same walk every run', () {
    /* the FNV-1a walk, checked against its published vectors */
    expect(fnv1a32Hex(''), '811c9dc5');
    expect(fnv1a32Hex('a'), 'e40c292c');
    expect(fnv1a32Hex('report.pdf'), '9ba50147');
    expect(fnv1a32Hex('C:/Users/olivier/docs/sv25.pdf'), '9663c42b');
    /* the non latin names of the world answer the same walk */
    expect(fnv1a32Hex('café.pdf'), '43927aac');
    expect(fnv1a32Hex('文档.pdf'), 'f22646c3');
  });

  test('the draft name of a document stays stable and apart', () {
    final a = draftNameOf('/docs/rapport.pdf');
    final b = draftNameOf('/docs/rapport.pdf');
    expect(a, b);
    expect(a.startsWith(kDraftPrefix), isTrue);
    expect(a.endsWith('.pdf'), isTrue);
    /* two documents never share a draft */
    expect(draftNameOf('/docs/rapport.pdf'),
        isNot(draftNameOf('/docs/other.pdf')));
    /* the path and the file answer the same walk */
    expect(draftNameOf('rapport.pdf'), isNot(a));
    /* the folder of the walk answers the injection */
    expect(
        draftPathOf('/docs/rapport.pdf', folder: '/tmp'),
        '/tmp/${draftNameOf('/docs/rapport.pdf')}');
  });

  test('the prefix tells the drafts apart', () {
    expect(isDraftFile('lestang-v2-draft-9663c42b.pdf'), isTrue);
    expect(isDraftFile('rapport.pdf'), isFalse);
    expect(isDraftFile('lestang-v2-edit-1.pdf'), isFalse);
    expect(isDraftFile(''), isFalse);
  });

  test('the stale walk reads the injected clock', () {
    final now = DateTime(2026, 12, 9, 10);
    final fresh = now.subtract(const Duration(hours: 2));
    final old = now.subtract(const Duration(hours: 25));
    /* a young draft stays: its window may still sit behind */
    expect(isStaleDraft('lestang-v2-draft-1.pdf', fresh, now), isFalse);
    /* an old draft walks out with the purge */
    expect(isStaleDraft('lestang-v2-draft-1.pdf', old, now), isTrue);
    /* a foreign file never answers, whatever its age */
    expect(isStaleDraft('rapport.pdf', old, now), isFalse);
    /* the boundary sits at modified plus maxAge */
    expect(
        isStaleDraft('lestang-v2-draft-1.pdf',
            now.subtract(const Duration(hours: 24)), now),
        isTrue);
    expect(
        isStaleDraft('lestang-v2-draft-1.pdf',
            now.subtract(const Duration(hours: 24)),
            now.subtract(const Duration(milliseconds: 1))),
        isFalse);
    /* a custom maxAge answers the same walk */
    expect(
        isStaleDraft('lestang-v2-draft-1.pdf', fresh, now,
            maxAge: const Duration(hours: 1)),
        isTrue);
  });

  test('the io half writes, answers and deletes, never throws', () async {
    final folder = await Directory.systemTemp.createTemp('draft-test');
    addTearDown(() => folder.delete(recursive: true));
    final path = draftPathOf('/docs/rapport.pdf', folder: folder.path);
    expect(await draftExists(path), isFalse);
    await writeDraft(path, [1, 2, 3, 4]);
    expect(await draftExists(path), isTrue);
    expect(await File(path).length(), 4);
    await deleteDraft(path);
    expect(await draftExists(path), isFalse);
    /* a delete of a miss stays silent */
    await deleteDraft(path);
    /* a folder that refuses never throws, the log answers alone */
    await writeDraft('/no/such/folder/x.pdf', [1]);
    expect(await draftExists('/no/such/folder/x.pdf'), isFalse);
  });
}
