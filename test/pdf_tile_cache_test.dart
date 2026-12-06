/* The byte budget LRU of the rendered tiles ( lot 231 ), the test
   suite walks the eviction without a worker: the budget drops the
   oldest tile first, a read refreshes the age, a tile bigger
   than the whole budget never enters.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/render_worker/pdf_tile_cache.dart';

Uint8List _tile(int size) => Uint8List.fromList(List.filled(size, 7));

void main() {
  test('the budget evicts the oldest tile first', () {
    final c = TileLru(budgetBytes: 300);
    c.put('a', _tile(100));
    c.put('b', _tile(100));
    c.put('c', _tile(100));
    /* the newcomer d asks its room: a, the oldest, leaves */
    c.put('d', _tile(100));
    expect(c.get('a'), isNull);
    expect(c.get('b'), isNotNull);
    expect(c.get('c'), isNotNull);
    expect(c.get('d'), isNotNull);
    expect(c.totalBytes, 300);
  });

  test('a read refreshes the age of its tile', () {
    final c = TileLru(budgetBytes: 200);
    c.put('a', _tile(100));
    c.put('b', _tile(100));
    /* the scroll reads a again: b owns the age of the exit now */
    expect(c.get('a'), isNotNull);
    c.put('c', _tile(100));
    expect(c.get('b'), isNull);
    expect(c.get('a'), isNotNull);
    expect(c.get('c'), isNotNull);
  });

  test('a tile bigger than the whole budget never enters', () {
    final c = TileLru(budgetBytes: 100);
    c.put('giant', _tile(400));
    expect(c.length, 0);
    expect(c.totalBytes, 0);
    expect(c.get('giant'), isNull);
  });

  test('removeWhere drops a document and pays its bytes back', () {
    final c = TileLru(budgetBytes: 1000);
    c.put('doc1|1|0|false|800|full', _tile(100));
    c.put('doc1|2|0|false|800|full', _tile(100));
    c.put('doc2|1|0|false|800|full', _tile(100));
    c.removeWhere((k) => k.startsWith('doc1|'));
    expect(c.length, 1);
    expect(c.totalBytes, 100);
    expect(c.get('doc2|1|0|false|800|full'), isNotNull);
  });

  test('clear empties everything', () {
    final c = TileLru(budgetBytes: 1000);
    c.put('a', _tile(100));
    c.put('b', _tile(100));
    c.clear();
    expect(c.length, 0);
    expect(c.totalBytes, 0);
  });

  test('trimTo evicts the oldest tiles down to the cap ( lot 244 )', () {
    final c = TileLru(budgetBytes: 1000);
    c.put('a', _tile(100));
    c.put('b', _tile(100));
    c.put('c', _tile(100));
    c.trimTo(150);
    expect(c.totalBytes, 100);
    expect(c.get('a'), isNull);
    expect(c.get('c'), isNotNull);
  });
}
