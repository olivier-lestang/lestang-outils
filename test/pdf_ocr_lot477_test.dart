/* Lot 477: the copy the cell refuses rejoins its line, PROVEN by the
   source itself. The lot 425 gave every box one owner, the cell of its
   centre, because two tiles never agree on the ends of a wide line. The
   first measure of the lot 476 found what that rule costs: on the
   invoice of the 12/01/19 ( 2480 by 3503 pixels at 300 dpi, cap 1568 )
   two lines of about 1700 pixels run wider than the 1568 of a tile, so
   the tile of the column 0 answers their beginning while the tile of
   the column 1 answers their end. Both copies carry their centre inside
   the cell of the column 1, the cell kept the end of the line, and the
   beginning left the page: the dialog read "e metre le 28/01/19 entre
   09:00 et 11:00" and "lation effectuee par nos soins", seven words of
   the layer lost and one word mutilated, 311 of the 350 words of the
   layer read.
   This file pins the buffer of the refused copies, the pass that merges
   one into the box of its line, the band and the ink that pass asks
   for, its order before the sweep of the lot 426, the silence of a copy
   that finds no partner, and the two list parameters of the harness,
   which refused the natural `-Caps 1568,2496` of PowerShell.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();

  test('the cell keeps aside the copy it refuses ( lot 477 )', () {
    expect(core, contains('std::vector<PdfoBox> deferred;'),
        reason: 'the refused copies have nowhere to wait, the beginning '
            'of a line wider than a tile leaves the page');
    expect(core, contains('deferred.push_back(page);'),
        reason: 'the cell throws the copy away again instead of setting '
            'it aside');
    expect(
        core,
        contains('if (cx < cellX0 || cx >= cellX1 || cy < cellY0 || '
            'cy >= cellY1) {'),
        reason: 'the ownership of the lot 425 is gone, a seam answers '
            'twice again');
  });

  test('a refused copy rejoins the line it belongs to ( lot 477 )', () {
    expect(core, contains('for (const PdfoBox& lost : deferred) {'),
        reason: 'nothing reads the copies set aside');
    expect(core, contains('if (!sameBand(kept, lost)) continue;'),
        reason: 'a copy of one line could join the box of another line');
    expect(core, contains('if (boxIntersection(kept, lost) <= 0) continue;'),
        reason: 'two words side by side, which never overlap, become one '
            'box');
    expect(core, contains('kept = unionBox(kept, lost);'),
        reason: 'the beginning of the line never reaches the box of its '
            'line');
  });

  test('the pass reads the refused copies before the sweep ( lot 477 )', () {
    final pass = core.indexOf('for (const PdfoBox& lost : deferred) {');
    final comment = core.indexOf('/* lot 426: the same printed line');
    final sweep = core.indexOf('while (again) {');
    expect(pass >= 0 && comment > 0 && sweep > 0, isTrue,
        reason: 'the pass, the comment of the lot 426 or its sweep is '
            'gone from the detection');
    expect(pass < comment, isTrue,
        reason: 'the sweep of the lot 426 runs first, a union it makes '
            'never catches the copy set aside');
    expect(pass < sweep, isTrue,
        reason: 'the union of a line of the lot 426 sees a list the pass '
            'has not widened yet');
  });

  test('a refused copy without a partner leaves as it always did ( lot 477 )',
      () {
    final start = core.indexOf('for (const PdfoBox& lost : deferred) {');
    final end = core.indexOf('/* lot 426: the same printed line', start);
    expect(start >= 0 && end > start, isTrue,
        reason: 'the pass of the lot 477 has no end to read');
    final body = core.substring(start, end);
    expect(body.contains('push_back'), isFalse,
        reason: 'a copy with no partner enters the list and the page '
            'carries the ink twice');
  });

  test('the harness takes a comma list without quotes ( lot 477 )', () {
    /* PowerShell reads -Caps 1568,2496 as an array of two strings, so a
       plain [string] parameter answers "Impossible de convertir la
       valeur en type System.String" before the build even starts: the
       run of the 18/12 at 21h10 stopped there. Both lists are [string[]]
       now, and the script joins them back into the one comma list the
       probe parses itself. */
    final ps1 = File('tools/ocr_diag/run.ps1').readAsStringSync();
    expect(ps1, contains(r'[string[]]$Caps'),
        reason: 'only a quoted cap list binds, the natural one throws');
    expect(ps1, contains(r'[string[]]$Pages'),
        reason: 'Pages 1,2 fails the same way as Caps 1568,2496');
    expect(ps1, contains(r'$env:OCR_PROBE_CAPS = $capsText'),
        reason: 'the joined cap list never reaches the probe');
    expect(ps1, contains(r'$env:OCR_PROBE_PAGES = $pagesText'),
        reason: 'the joined page list never reaches the probe');
  });
}
