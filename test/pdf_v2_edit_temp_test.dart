/* Lot 317: the temp files of the page walks. The prefix tells
   them apart, the stale walk reads the clock the caller hands (
   the pure half of edit_temp_files.dart ), the purge walk itself
   needs a live folder, it answers the log door alone.
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/io/edit_temp_files.dart';

void main() {
  test('the prefix tells the temps of the page walks', () {
    expect(isEditTempFile('/tmp/lestang-v2-edit-1765287743210.pdf'),
        isTrue);
    expect(isEditTempFile(r'C:\Temp\lestang-v2-edit-1.pdf'), isTrue);
    expect(isEditTempFile('/tmp/rapport.pdf'), isFalse);
    expect(isEditTempFile('/tmp/lestang-v2-print-1.pdf'), isFalse);
    expect(isEditTempFile(''), isFalse);
  });

  test('the stale walk reads the injected clock', () {
    final now = DateTime(2026, 12, 9, 10);
    final fresh = now.subtract(const Duration(hours: 2));
    final old = now.subtract(const Duration(hours: 25));
    /* a young temp stays: another window of the app may hold it */
    expect(isStaleEditTemp('lestang-v2-edit-1.pdf', fresh, now), isFalse);
    /* an old orphan walks out */
    expect(isStaleEditTemp('lestang-v2-edit-1.pdf', old, now), isTrue);
    /* a foreign file never answers, whatever its age */
    expect(isStaleEditTemp('rapport.pdf', old, now), isFalse);
    /* the boundary sits at modified plus maxAge */
    expect(
        isStaleEditTemp('lestang-v2-edit-1.pdf',
            now.subtract(const Duration(hours: 24)), now),
        isTrue);
    expect(
        isStaleEditTemp('lestang-v2-edit-1.pdf',
            now.subtract(const Duration(hours: 24)),
            now.subtract(const Duration(milliseconds: 1))),
        isFalse);
    /* a custom maxAge answers the same walk */
    expect(
        isStaleEditTemp('lestang-v2-edit-1.pdf', fresh, now,
            maxAge: const Duration(hours: 1)),
        isTrue);
  });
}
