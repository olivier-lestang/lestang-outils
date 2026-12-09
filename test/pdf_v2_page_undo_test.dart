/* Lot 311: the undo history of the page operations: the trade of
   the current state against the top snapshot, the death of the
   redo branch on a new push, the eviction of the oldest step and
   the cleanup of the temps. Pure walks, the recorder answers for
   the delete callback of the screen.
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/marks/pdf_marks.dart'
    show PdfMarkModel, PdfMarkType;
import 'package:lestang_outils/pdf_editor_v2/pages/page_undo_stack.dart';

/* one step of a walk: the marks stay light here, the stack never
   reads them */
PageSnapshot _snap(String path, {bool temp = true}) => PageSnapshot(
      path: path,
      marks: const [PdfMarkModel(type: PdfMarkType.rect, page: 1)],
      selection: const [false],
      currentPage: 1,
      savedMarks: 0,
      modified: false,
      temp: temp,
    );

void main() {
  test('the history trades the current state for the top snapshot', () {
    final dropped = <String>[];
    final s = PageUndoStack(onDropTemp: dropped.add);
    s.push(_snap('original.pdf', temp: false));
    expect(s.canUndo, isTrue);
    final before = s.undo(_snap('step1.pdf'));
    expect(before!.path, 'original.pdf');
    expect(s.canUndo, isFalse);
    expect(s.canRedo, isTrue);
    final after = s.redo(_snap('original.pdf', temp: false));
    expect(after!.path, 'step1.pdf');
    expect(s.canRedo, isFalse);
    expect(s.canUndo, isTrue);
    expect(dropped, isEmpty, reason: 'a trade never deletes a temp');
  });

  test('a new push kills the redo branch and deletes its temps', () {
    final dropped = <String>[];
    final s = PageUndoStack(onDropTemp: dropped.add);
    s.push(_snap('original.pdf', temp: false));
    s.undo(_snap('step1.pdf'));
    expect(s.canRedo, isTrue);
    s.push(_snap('original.pdf', temp: false));
    expect(s.canRedo, isFalse);
    expect(dropped, ['step1.pdf']);
  });

  test('the capacity evicts the oldest step and deletes its temp', () {
    final dropped = <String>[];
    final s = PageUndoStack(capacity: 2, onDropTemp: dropped.add);
    s.push(_snap('step1.pdf'));
    s.push(_snap('step2.pdf'));
    s.push(_snap('step3.pdf'));
    expect(s.undoCount, 2);
    expect(dropped, ['step1.pdf']);
    /* the newest steps answer */
    final top = s.undo(_snap('now.pdf'));
    expect(top!.path, 'step3.pdf');
  });

  test('the dispose drops every temp, the original never deletes', () {
    final dropped = <String>[];
    final s = PageUndoStack(onDropTemp: dropped.add);
    s.push(_snap('original.pdf', temp: false));
    s.push(_snap('step1.pdf'));
    s.push(_snap('step2.pdf'));
    /* the undo answers the state before the last operation, the
       current file trades itself into the redo branch */
    final back = s.undo(_snap('step3.pdf'));
    expect(back!.path, 'step2.pdf');
    s.dispose();
    expect(dropped, containsAll(['step1.pdf', 'step3.pdf']));
    expect(dropped, isNot(contains('original.pdf')));
    /* the restored file belongs to the editor, the stack never
       deletes the state it handed out */
    expect(dropped, isNot(contains('step2.pdf')));
    expect(s.canUndo, isFalse);
    expect(s.canRedo, isFalse);
  });
}
