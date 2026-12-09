/* Lot 311: the undo and the redo of the page operations. Lot
   332: the ONE history of the document. Every undoable walk ( a
   mark gesture, a paste, a text edit, a page operation ) lands
   one light state AFTER itself: the open pushed the base, the
   history holds the states in order, the undo trades the current
   state against the previous entry, the redo walks the traded
   branch back. The bytes of every step already sit on the disk:
   the history keeps one LIGHT snapshot per step ( the path of
   the file, deep copies of the marks, the selection, the seat,
   the flags ), never the bytes. Twenty five steps answer for a
   whole working session at a few kilobytes each, the eviction
   deletes the temp of the step that walks out. The screen
   decides the restore by the path: a step of another file
   reopens it, a step of the same file restores the marks in
   place. Pure Dart, no io inside: the caller hands the delete
   callback, the test suite walks every branch with a recorder.
   SPDX-License-Identifier: MIT. */

import 'package:lestang_outils/pdf_editor_v2/model/pdf_marks.dart'
    show PdfMarkModel;

/// One instant of one document: the file on disk owns the bytes,
/// the snapshot owns the light state around them. [marks] holds
/// deep copies the snapshot owns alone, [temp] tells the prefix
/// walk of the editor ( a file the history may delete on
/// eviction, the original of the user never wears it ).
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

/// The unified undo history of ONE document ( lot 332 ). The
/// screen pushes the state of the open as the base, then one
/// state after every undoable walk; [undo] trades the current
/// state for the previous entry, [redo] walks the traded branch
/// back. A new walk kills the redo branch: its temps walk off
/// the disk through [onDropTemp].
class DocHistory {
  DocHistory({this.capacity = 25, this.onDropTemp});

  /// How many steps the history keeps, the oldest walks out
  /// first ( its temp deletes ).
  final int capacity;

  /// Deletes the temp file of a dropped step, the screen owns
  /// the io, the history stays pure.
  final void Function(String path)? onDropTemp;

  final List<PageSnapshot> _undo = [];
  final List<PageSnapshot> _redo = [];

  /// True while at least one walk can come back: the base alone
  /// answers nothing.
  bool get canUndo => _undo.length > 1;

  bool get canRedo => _redo.isNotEmpty;

  /// The depth of the walk, the draft key of the screen reads it.
  int get undoCount => _undo.length;

  int get redoCount => _redo.length;

  /// True while the base sits alone ( the screen rebases the
  /// seeding of the open onto it ).
  bool get stepless => _undo.length <= 1;

  /// The state of the open lands as the base of every walk.
  void base(PageSnapshot snap) {
    _dropAll(_redo);
    _undo
      ..clear()
      ..add(snap);
  }

  /* lot 332: the open finished seeding its annotations: the base
     becomes the seeded state while nothing walked yet, the
     imported marks answer the undo of everything else */
  void rebase(PageSnapshot snap) {
    _dropAll(_redo);
    if (_undo.isEmpty) {
      _undo.add(snap);
    } else {
      _undo[0] = snap;
    }
  }

  /// One undoable walk lands: [snap] is the state AFTER it. The
  /// redo branch dies ( its temps delete ), the history keeps
  /// the newest [capacity] steps.
  void push(PageSnapshot snap) {
    _dropAll(_redo);
    _undo.add(snap);
    while (_undo.length > capacity) {
      _dropOne(_undo, 0);
    }
  }

  /// The state before the last walk comes back, the CURRENT
  /// state [current] walks onto the redo branch. Null when the
  /// base sits alone.
  PageSnapshot? undo(PageSnapshot current) {
    if (!canUndo) return null;
    _redo.add(current);
    _undo.removeLast();
    return _undo.last;
  }

  /// The state of the redo branch comes back. Null when the
  /// branch holds nothing.
  PageSnapshot? redo() {
    if (_redo.isEmpty) return null;
    final snap = _redo.removeLast();
    _undo.add(snap);
    return snap;
  }

  /// The editor closes: every temp of the history walks off the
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
