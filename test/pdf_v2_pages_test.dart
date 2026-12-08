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
        type: PdfMarkType.text, page: 3, x: 1, y: 1, text: 'hi'));
    s.remapPages({1: 2, 3: 4});
    expect(s.count, 2);
    expect(s.marks[0].page, 2);
    expect(s.marks[1].page, 4);
    s.remapPages({2: 1});
    expect(s.count, 1);
    expect(s.marks[0].page, 1);
    expect(s.marks[0].author, 'Olivier');
  });
}
