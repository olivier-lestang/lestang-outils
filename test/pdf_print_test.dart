/* The tests of the print ranges ( lot 227 ): the pure parser of
   the selection field answers numbers, bounds and its refusals,
   the dialog owns the widgets, the suite owns the grammar alone.
   No engine, no worker, everything runs on the VM.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/backstage/print/'
    'print_selection_dialog.dart';

void main() {
  group('parsePrintPageRanges', () {
    test('numbers, bounds and their mixes', () {
      expect(parsePrintPageRanges('3', 10), {2});
      expect(parsePrintPageRanges('1-3, 5', 10), {0, 1, 2, 4});
      expect(parsePrintPageRanges('2-', 10),
          {1, 2, 3, 4, 5, 6, 7, 8, 9});
      expect(parsePrintPageRanges('-4', 10), {0, 1, 2, 3});
      expect(parsePrintPageRanges('  7 ', 10), {6});
    });

    test('an open bound answers the whole run', () {
      final all = <int>{};
      for (var i = 0; i < 10; i++) {
        all.add(i);
      }
      expect(parsePrintPageRanges('-', 10), all);
      expect(parsePrintPageRanges(', ,', 10), isEmpty);
      expect(parsePrintPageRanges('', 10), isEmpty);
    });

    test('out of range dies, a reversed bound refuses itself', () {
      expect(parsePrintPageRanges('99', 10), isEmpty);
      expect(parsePrintPageRanges('0', 10), isEmpty);
      expect(parsePrintPageRanges('5-2', 10), isEmpty);
      expect(parsePrintPageRanges('11-20', 10), isEmpty);
    });

    test('garbage never picks a page', () {
      expect(parsePrintPageRanges('abc', 10), isEmpty);
      expect(parsePrintPageRanges('1-x', 10), isEmpty);
      expect(parsePrintPageRanges('x-1', 10), isEmpty);
      expect(parsePrintPageRanges('1..3', 10), isEmpty);
    });

    test('the bounds clamp inside the run', () {
      expect(parsePrintPageRanges('-99', 5), {0, 1, 2, 3, 4});
      expect(parsePrintPageRanges('3-99', 5), {2, 3, 4});
      expect(parsePrintPageRanges('1-1', 5), {0});
    });
  });
}
