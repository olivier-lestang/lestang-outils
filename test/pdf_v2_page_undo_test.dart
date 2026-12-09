/* Lot 311: the undo history of the page operations, lot 332
   the unified history of the document: the base of the open, the
   trade of the current state against the previous entry, the
   death of the redo branch on a new push, the eviction of the
   oldest step and the cleanup of the temps. Pure walks, the
   recorder answers for the delete callback of the screen.
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_marks.dart'
    show PdfMarkModel, PdfMarkType;
import 'package:lestang_outils/pdf_editor_v2/model/page_undo_stack.dart';

/* one step of a walk: the marks stay light here, the history
   never reads them, the seat tells the steps apart */
PageSnapshot _snap(String path, {bool temp = true, int current = 1}) =>
    PageSnapshot(
      path: path,
      marks: const [PdfMarkModel(type: PdfMarkType.rect, page: 1)],
      selection: const [false],
      currentPage: current,
      savedMarks: 0,
      modified: false,
      temp: temp,
    );

void main() {
  test('the unified history walks back through every kind of step', () {
    final dropped = <String>[];
    final h = DocHistory(onDropTemp: dropped.add);
    h.base(_snap('original.pdf', temp: false));
    expect(h.canUndo, isFalse);
    /* a mark gesture, a page operation, another mark gesture */
    h.push(_snap('step1.pdf', current: 2));
    h.push(_snap('step1.pdf', current: 3));
    h.push(_snap('step1.pdf', current: 4));
    expect(h.canUndo, isTrue);
    /* the undo walks the steps back in order: every trade pops
       the top and returns the step BEFORE it, the base answers
       the last one, then nothing */
    final back1 = h.undo(_snap('step1.pdf', current: 4));
    expect(back1!.currentPage, 3);
    final back2 = h.undo(_snap('step1.pdf', current: 3));
    expect(back2!.currentPage, 2);
    expect(back2.path, 'step1.pdf');
    final back3 = h.undo(_snap('step1.pdf', current: 2));
    expect(back3!.currentPage, 1);
    expect(back3.path, 'original.pdf');
    expect(h.canUndo, isFalse);
    expect(h.undo(_snap('original.pdf', temp: false)), isNull);
    /* the redo walks the traded branch back in order */
    expect(h.redo()!.currentPage, 2);
    final again2 = h.redo();
    expect(again2!.currentPage, 3);
    expect(again2.path, 'step1.pdf');
    expect(h.redo()!.currentPage, 4);
    expect(h.canRedo, isFalse);
    expect(dropped, isEmpty, reason: 'a trade never deletes a temp');
  });

  test('a new walk kills the redo branch and deletes its temps', () {
    final dropped = <String>[];
    final h = DocHistory(onDropTemp: dropped.add);
    h.base(_snap('original.pdf', temp: false));
    h.push(_snap('step1.pdf', current: 2));
    h.undo(_snap('step1.pdf', current: 2));
    expect(h.canRedo, isTrue);
    h.push(_snap('step1.pdf', current: 3));
    expect(h.canRedo, isFalse);
    expect(dropped, ['step1.pdf']);
  });

  test('the capacity evicts the oldest step and deletes its temp', () {
    final dropped = <String>[];
    final h = DocHistory(capacity: 2, onDropTemp: dropped.add);
    h.base(_snap('original.pdf', temp: false));
    h.push(_snap('step1.pdf', current: 2));
    expect(h.undoCount, 2);
    h.push(_snap('step2.pdf', current: 3));
    /* the base walks out first, it owns no temp */
    expect(dropped, isEmpty);
    h.push(_snap('step3.pdf', current: 4));
    expect(dropped, ['step1.pdf']);
    expect(h.undoCount, 2);
    /* the newest steps answer */
    final top = h.undo(_snap('step3.pdf', current: 4));
    expect(top!.path, 'step2.pdf');
  });

  test('the rebase answers the open that seeds its annotations', () {
    final dropped = <String>[];
    final h = DocHistory(onDropTemp: dropped.add);
    h.base(_snap('original.pdf', temp: false));
    h.rebase(_snap('original.pdf', temp: false, current: 7));
    expect(h.stepless, isTrue);
    expect(h.canUndo, isFalse);
    /* a walk that landed before the seeding finished keeps its
       place: the rebase replaces the base alone, the redo branch
       dies with its temps */
    h.push(_snap('step1.pdf', current: 2));
    h.undo(_snap('step1.pdf', current: 2));
    h.rebase(_snap('original.pdf', temp: false, current: 7));
    expect(h.canUndo, isFalse);
    expect(h.canRedo, isFalse);
    expect(dropped, ['step1.pdf']);
  });

  test('the dispose drops every temp, the original never deletes', () {
    final dropped = <String>[];
    final h = DocHistory(onDropTemp: dropped.add);
    h.base(_snap('original.pdf', temp: false));
    h.push(_snap('step1.pdf', current: 2));
    h.push(_snap('step2.pdf', current: 3));
    /* the current state IS the top of the history in the real
       screen: the trade pops the top and the current state
       walks onto the redo branch, the step before it comes
       back */
    final back = h.undo(_snap('step2.pdf', current: 3));
    expect(back!.path, 'step1.pdf');
    h.dispose();
    /* at the close every temp of the document walks off the
       disk: the popped step rides the redo branch, both stacks
       answer the cleanup */
    expect(dropped, containsAll(['step1.pdf', 'step2.pdf']));
    expect(dropped, isNot(contains('original.pdf')));
    expect(h.canUndo, isFalse);
    expect(h.canRedo, isFalse);
  });
}
