/* Lot 426: two partial answers of one printed line become their union,
   PROVEN by the source itself. After the lot 425 every box has one
   owner, but a tile that cuts a line at its own place answers a box
   covering the first words while its neighbour answers one covering
   the last ones: two centres, two cells, and each half covers about a
   third of the other, so neither the cell nor the half of the union
   of the lot 425 folds them. The dialog of the 15/12 at 21h10 still
   reads "un un ensemble immobilier immobilier" and "a a ete depose
   depose le le" on the contract: 331 boxes survived where the page
   carries about a hundred lines.
   This file pins the band both boxes must share, the union that
   replaces them, and the sweep that restarts after every merge.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final header =
      File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();

  test('two boxes share the band of a printed line ( lot 426 )', () {
    expect(core, contains('const double kTileBandShare = 0.70;'),
        reason: 'the share of the height that makes two boxes one line '
            'is gone');
    expect(core, contains('bool sameBand(const PdfoBox& a, '
        'const PdfoBox& b) {'),
        reason: 'the band test is gone, a line cut by two tiles answers '
            'twice');
    expect(core, contains('return (double)common / small >= kTileBandShare;'),
        reason: 'the band no longer compares the common height to the '
            'smaller one');
    expect(core, contains('if (ratio > kTileSameHeight) return false;'),
        reason: 'a box merged over two lines could join a single line');
  });

  test('the union replaces the two partial answers ( lot 426 )', () {
    expect(core, contains('PdfoBox unionBox(const PdfoBox& a, '
        'const PdfoBox& b) {'),
        reason: 'the union of two boxes of a line is gone');
    expect(core, contains('out.score = a.score > b.score ? a.score : '
        'b.score;'),
        reason: 'the union forgets the sharper of the two answers');
    expect(core, contains('if (!sameBand(*i, *j)) continue;'),
        reason: 'the sweep merges boxes of two different lines');
    expect(core, contains('if (boxIntersection(*i, *j) <= 0) continue;'),
        reason: 'the sweep merges two words of a line side by side, they '
            'never overlap');
    expect(core, contains('*i = unionBox(*i, *j);'),
        reason: 'the union of a line never reaches the list');
    expect(core, contains('boxes->erase(j);'),
        reason: 'the second half of the line stays and prints twice');
    expect(core, contains('while (again) {'),
        reason: 'one pass only: a union never catches the box the first '
            'pass left behind');
  });

  test('the header names the union of a line ( lot 426 )', () {
    expect(header,
        contains('partial answers of one printed line become their union'),
        reason: 'the C API of the core no longer says how a line cut by '
            'two tiles answers once');
    expect(header, contains('one printed line become their union'),
        reason: 'the comment of pdfo_recognize_rgb lost the lot 426');
  });
}
