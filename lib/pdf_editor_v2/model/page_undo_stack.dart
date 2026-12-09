/* Lot 311: the undo and the redo of the page operations. The
   walks of the plan ( a rotation, a delete, a duplicate, a paste,
   a reorder, an insert ) rebuild the document into a temp file
   every time, the bytes of every step already sit on the disk:
   the history keeps one LIGHT snapshot per step ( the path of the
   file, deep copies of the marks, the selection, the seat, the
   flags ), never the bytes. Twenty five steps answer for a whole
   working session at a few kilobytes each, the eviction deletes
   the temp of the step that walks out. Pure Dart, no io inside:
   the caller hands the delete callback, the test suite walks
   every branch with a recorder.
   SPDX-License-Identifier: MIT. */

import 'package:lestang_outils/pdf_editor_v2/model/pdf_marks.dart'
    show PdfMarkModel;

/// One instant of one document: the file on disk owns the bytes,
/// the snapshot owns the light state around them. [marks] holds
/// deep copies the snapshot owns alone, [temp] tells the prefix
/// walk of the editor ( a file the stack may delete on eviction,
/// the original of the user never wears it ).
class PageSnapshot {
  const PageSnapshot({
    required this.path,
    required this.marks,
    required this.selection,
    required this.currentPage,
    required this.savedMarks,
    required this.modified,
    required this.temp,
  });

  final String path;
  final List<PdfMarkModel> marks;
  final List<bool> selection;
  final int currentPage;
  final int savedMarks;
  final bool modified;
  final bool temp;
}

/// The undo history of the page operations of ONE document. The
/// screen pushes the snapshot of the state BEFORE every applied
/// plan, [undo] and [redo] trade the snapshot of the CURRENT
/// state for the one on top of the other stack. A new operation
/// kills the redo branch: its temps walk off the disk through
/// [onDropTemp].
class PageUndoStack {
  PageUndoStack({this.capacity = 25, this.onDropTemp});

  /// How many steps the undo stack keeps, the oldest walks out
  /// first ( its temp deletes ).
  final int capacity;

  /// Deletes the temp file of a dropped snapshot, the screen owns
  /// the io, the stack stays pure.
  final void Function(String path)? onDropTemp;

  final List<PageSnapshot> _undo = [];
  final List<PageSnapshot> _redo = [];

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  int get undoCount => _undo.length;
  int get redoCount => _redo.length;

  /// One applied operation lands: [snap] is the state BEFORE it.
  /// The redo branch dies ( its temps delete ), the stack keeps
  /// the newest [capacity] steps.
  void push(PageSnapshot snap) {
    _dropAll(_redo);
    _undo.add(snap);
    while (_undo.length > capacity) {
      _dropOne(_undo, 0);
    }
  }

  /// The state before the last operation comes back, the CURRENT
  /// state [current] walks onto the redo stack. Null when the
  /// history is empty.
  PageSnapshot? undo(PageSnapshot current) {
    if (_undo.isEmpty) return null;
    final snap = _undo.removeLast();
    _redo.add(current);
    return snap;
  }

  /// The state of the redo branch comes back, the CURRENT state
  /// [current] walks back onto the undo stack.
  PageSnapshot? redo(PageSnapshot current) {
    if (_redo.isEmpty) return null;
    final snap = _redo.removeLast();
    _undo.add(current);
    return snap;
  }

  /// The editor closes: every temp of both stacks walks off the
  /// disk, the original of the user never wears the prefix.
  void dispose() {
    _dropAll(_undo);
    _dropAll(_redo);
  }

  void _dropAll(List<PageSnapshot> stack) {
    while (stack.isNotEmpty) {
      _dropOne(stack, stack.length - 1);
    }
  }

  void _dropOne(List<PageSnapshot> stack, int at) {
    final snap = stack.removeAt(at);
    if (snap.temp) onDropTemp?.call(snap.path);
  }
}
