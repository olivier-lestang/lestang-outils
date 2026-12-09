/* Lot 288: the page plans of the v2 editor: the selection helpers,
   the rotation, the deletion, the duplication, the insertion, the
   extraction, the expansion of the inserted documents and the
   remap of the marks. Pure Dart, no engine.
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/marks/pdf_marks.dart';
import 'package:lestang_outils/pdf_editor_v2/marks/marks_store.dart';
import 'package:lestang_outils/pdf_editor_v2/pages/pages_store.dart';

void main() {
  test('normRotation keeps the angle inside 0..359', () {
    expect(normRotation(0), 0);
    expect(normRotation(90), 90);
    expect(normRotation(360), 0);
    expect(normRotation(-90), 270);
    expect(normRotation(450), 90);
  });

  test('identityPlan holds one reference per page', () {
    final plan = identityPlan(3);
    expect(plan.length, 3);
    expect(plan[0].doc, 0);
    expect(plan[0].page, 1);
    expect(plan[2].page, 3);
    expect(plan[1].rotation, 0);
  });

  /* lot 300: the drag of a thumbnail tile walks movePlan: forward,
     backward, past the end, and the no-ops stay put */
  test('movePlan moves a page anywhere in the plan', () {
    var plan = identityPlan(5);
    plan = movePlan(plan, 1, 4);
    expect([for (final p in plan) p.page], [2, 3, 4, 1, 5]);
    plan = movePlan(plan, 5, 2);
    expect([for (final p in plan) p.page], [2, 5, 3, 4, 1]);
    /* the guards: out of range and the move onto itself */
    final same = movePlan(identityPlan(3), 2, 2);
    expect([for (final p in same) p.page], [1, 2, 3]);
    expect(movePlan(identityPlan(3), 0, 2).length, 3);
    expect(movePlan(identityPlan(3), 2, 9).length, 3);
  });

  test('the selection toggles one tile, all, and counts', () {
    var sel = [false, false, false];
    expect(insertAtOf(sel), 3);
    sel = toggleAtOf(sel, 1);
    expect(sel, [false, true, false]);
    expect(selectedCountOf(sel), 1);
    expect(insertAtOf(sel), 2);
    expect(toggleAllOf(sel), [true, true, true]);
    expect(toggleAllOf([true, true]), [false, false]);
    expect(toggleAllOf(const []), const []);
  });

  test('rotatePlan rotates the selection, the stage tile else', () {
    final plan = identityPlan(3);
    final r = rotatePlan(plan, [true, false, true], 2, 90);
    expect(r[0].rotation, 90);
    expect(r[1].rotation, 0);
    expect(r[2].rotation, 90);
    final cur = rotatePlan(plan, [false, false, false], 2, -90);
    expect(cur[1].rotation, 270);
    expect(cur[0].rotation, 0);
  });

  test('deletePlan and duplicatePlan walk the selection', () {
    final plan = identityPlan(3);
    expect(deletePlan(plan, [true, false, true]).length, 1);
    expect(deletePlan(plan, [true, false, true])[0].page, 2);
    final dup = duplicatePlan(plan, [false, true, false]);
    expect(dup.map((e) => e.page), [1, 2, 2, 3]);
    expect(duplicatePlan(plan, [false, false, false]).length, 3);
  });

  test('the insertions land after the last selected tile', () {
    final plan = identityPlan(3);
    final blank = insertBlankPlan(plan, [false, true, false]);
    expect(blank.length, 4);
    expect(blank[2].doc, -1);
    final doc = insertDocPlan(plan, [false, false, false], 1);
    expect(doc.length, 4);
    expect(doc[3], const PageRef(1, 0, 0));
  });

  test('extractPlan keeps the selection, all pages else', () {
    final plan = identityPlan(3);
    expect(extractPlan(plan, [true, false, false]).length, 1);
    expect(extractPlan(plan, [false, false, false]).length, 3);
  });

  test('expandPlan expands the marker of an inserted document', () {
    final plan = insertDocPlan(identityPlan(2), [true, false], 1);
    final full = expandPlan(plan, [2, 3]);
    expect(full.map((e) => [e.doc, e.page]), [
      [0, 1],
      [1, 1],
      [1, 2],
      [1, 3],
      [0, 2],
    ]);
  });

  test('remapOf maps the pages of the open document, first wins', () {
    final plan = duplicatePlan(identityPlan(2), [true, false]);
    expect(remapOf(plan), {1: 1, 2: 3});
    final del = deletePlan(identityPlan(3), [true, false, false]);
    expect(remapOf(del), {2: 1, 3: 2});
  });

  test('the marks follow their pages through a remap', () {
    final s = MarksStore(author: 'Olivier');
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 0, y: 0, w: 5, h: 5));
    s.add(const PdfMarkModel(
        type: PdfMarkType.typewriter, page: 3, x: 1, y: 1, text: 'hi'));
    s.remapPages({1: 2, 3: 4});
    expect(s.count, 2);
    expect(s.marks[0].page, 2);
    expect(s.marks[1].page, 4);
    s.remapPages({2: 1});
    expect(s.count, 1);
    expect(s.marks[0].page, 1);
    expect(s.marks[0].author, 'Olivier');
  });

  test('the clipboard of the rail copies and pastes tiles ( lot 299 )', () {
    final plan = identityPlan(4);
    /* tiles 2 and 4 selected, tile 2 rotated by a former op ( the
       rotation of one tile only, the selection never rotates it ) */
    final sel = [false, true, false, true];
    final rotated = rotatePlan(plan, [false, true, false, false], 1, 90);
    final clip = copyPagesOf(rotated, sel);
    expect(clip.length, 2);
    expect(clip[0], const PageRef(0, 2, 90));
    expect(clip[1], const PageRef(0, 4, 0));
    /* the paste splices after the last selected tile */
    final pasted = pastePagesOf(plan, clip, sel);
    expect(pasted.length, 6);
    expect(pasted[4], const PageRef(0, 2, 90));
    expect(pasted[5], const PageRef(0, 4, 0));
    /* nothing selected: the paste lands at the end */
    final none = pastePagesOf(plan, clip, [for (final _ in plan) false]);
    expect(none.length, 6);
    expect(none[5], const PageRef(0, 4, 0));
    /* an inserted source never rides the clipboard */
    final mixed = [
      const PageRef(0, 1, 0),
      const PageRef(1, 2, 0),
    ];
    expect(copyPagesOf(mixed, [true, true]).length, 1);
  });

  test('the Ctrl drag of a tile copies it between the seats ( lot 326 )', () {
    final plan = identityPlan(4);
    /* the copy of tile 2 sits before tile 3, the original keeps
       its seat */
    final a = copyPagePlan(plan, 2, 3);
    expect(a.length, 5);
    expect(a[2], const PageRef(0, 2, 0));
    expect(a[3], const PageRef(0, 3, 0));
    /* the last seat lands past the end, like the move */
    final b = copyPagePlan(plan, 1, 4);
    expect(b.length, 5);
    expect(b[3], const PageRef(0, 4, 0));
    expect(b[4], const PageRef(0, 1, 0));
    /* a drop on the source seat still copies, beside the source */
    final c = copyPagePlan(plan, 3, 3);
    expect(c.length, 5);
    expect(c[2], const PageRef(0, 3, 0));
    expect(c[3], const PageRef(0, 3, 0));
    /* the rotation of the tile rides along */
    final rotated = rotatePlan(plan, [false, false, true, false], 1, 90);
    final d = copyPagePlan(rotated, 3, 1);
    expect(d[0], const PageRef(0, 3, 90));
    /* the guards refuse the seats outside the plan */
    expect(copyPagePlan(plan, 0, 2), plan);
    expect(copyPagePlan(plan, 2, 5), plan);
  });
}
