/* Lot 311: the undo and the redo of the page operations. Lot
   332: the ONE history of the document. Every undoable walk ( a
   mark gesture, a paste, a text edit, a page operation ) lands
   one light state AFTER itself: the open pushed the base, the
   history holds the states in order, the undo trades the current
   state against the previous entry, the redo walks the traded
   branch back. The bytes of every step already sit on the disk:
   the history keeps one LIGHT snapshot per step ( the path of the
   file, deep copies of the marks, the selection, the seat,
   the flags ), never the bytes. Twenty five steps answer for a
   whole working session at a few kilobytes each, the eviction
   deletes the temp of the step that walks out. The screen
   decides the restore by the path: a step of another file
   reopens it, a step of the same file restores the marks in
   place.
   Lot 426: the history also holds the WORDING of every step, a
   stack of names beside the stack of states, so the list of the
   chevrons of the title bar reads "Mise en gras", "Saisie de
   texte" where it used to count "Annuler 3". The wording is the
   glossary KEY of the command ( the store of the marks names its
   ops ), never a painted word: the bar of the title translates
   it at the display, so a window that walks to another language
   lists its history in that language too. The base of the open
   owns no wording, the steps trade their wording with the states
   ( an undone step carries its name onto the redo branch, the
   redo brings it back unchanged ).
   Pure Dart, no io inside: the caller hands the delete
   callback, the test suite walks every branch with a recorder.
   SPDX-License-Identifier: MIT. */

import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart'
    show PdfMarkModel;
import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart'
    show PageOcrWord;
import 'realign_undo.dart' show RealignUndoState;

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
    this.ocrWords = const {},
    this.realignUndo = const RealignUndoState(),
  });

  final String path;
  final List<PdfMarkModel> marks;
  final List<bool> selection;
  final int currentPage;
  final int savedMarks;
  final bool modified;
  final bool temp;

  /// Lot 511: the selectable OCR layer and the exact realignment
  /// snapshots ride with the light history state. The PDF bytes stay
  /// on disk; these maps only name pages and temporary snapshot paths.
  final Map<int, List<PageOcrWord>> ocrWords;
  final RealignUndoState realignUndo;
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

  /* lot 426: the wording of every state, the same length as its
     stack, the base of the open answers the empty string */
  final List<String> _undoLabels = [];
  final List<String> _redoLabels = [];

  /// True while at least one walk can come back: the base alone
  /// answers nothing.
  bool get canUndo => _undo.length > 1;

  bool get canRedo => _redo.isNotEmpty;

  /// The depth of the walk, the draft key of the screen reads it.
  int get undoCount => _undo.length;

  int get redoCount => _redo.length;

  /// Lot 426: the wording of the [undoCount] - 1 steps that can
  /// come back, the NEWEST LAST ( the list of the chevrons reads
  /// the stack reversed ). The base of the open answers nothing.
  List<String> get undoLabels =>
      _undo.length <= 1 ? const [] : _undoLabels.sublist(1);

  /// Lot 426: the wording of the steps of the redo branch, the
  /// step the next redo brings back LAST.
  List<String> get redoLabels => List<String>.unmodifiable(_redoLabels);

  /// Lot 426: the wording of the step [undo] would walk back, the
  /// empty string when the stack holds its base alone ( the screen
  /// hands it back to the redo, the two lists keep one name per
  /// step ).
  String get topUndoLabel =>
      _undo.length <= 1 ? '' : _undoLabels[_undoLabels.length - 1];

  /// True while the base sits alone ( the screen rebases the
  /// seeding of the open onto it ).
  bool get stepless => _undo.length <= 1;

  /// The state of the open lands as the base of every walk.
  void base(PageSnapshot snap) {
    _dropAll(_redo, _redoLabels);
    _undo
      ..clear()
      ..add(snap);
    _undoLabels
      ..clear()
      ..add('');
  }

  /* lot 332: the open finished seeding its annotations: the base
     becomes the seeded state while nothing walked yet, the
     imported marks answer the undo of everything else */
  void rebase(PageSnapshot snap) {
    _dropAll(_redo, _redoLabels);
    if (_undo.isEmpty) {
      _undo.add(snap);
      _undoLabels.add('');
    } else {
      _undo[0] = snap;
      if (_undoLabels.isNotEmpty) _undoLabels[0] = '';
    }
  }

  /// One undoable walk lands: [snap] is the state AFTER it, the
  /// [label] its wording ( the glossary key of the command, lot
  /// 426 ). The redo branch dies ( its temps delete ), the
  /// history keeps the newest [capacity] steps.
  void push(PageSnapshot snap, {String label = ''}) {
    _dropAll(_redo, _redoLabels);
    while (_undoLabels.length < _undo.length) {
      _undoLabels.add('');
    }
    _undo.add(snap);
    _undoLabels.add(label);
    while (_undo.length > capacity) {
      _dropOne(_undo, _undoLabels, 0);
    }
  }

  /// The state before the last walk comes back, the CURRENT
  /// state [current] walks onto the redo branch with its
  /// [label]. Null when the base sits alone.
  PageSnapshot? undo(PageSnapshot current, {String label = ''}) {
    if (!canUndo) return null;
    _redo.add(current);
    _redoLabels.add(label);
    _undo.removeLast();
    if (_undoLabels.length > _undo.length) _undoLabels.removeLast();
    return _undo.last;
  }

  /// The state of the redo branch comes back with its wording.
  /// Null when the branch holds nothing.
  PageSnapshot? redo() {
    if (_redo.isEmpty) return null;
    final snap = _redo.removeLast();
    final label = _redoLabels.isEmpty ? '' : _redoLabels.removeLast();
    while (_undoLabels.length < _undo.length) {
      _undoLabels.add('');
    }
    _undo.add(snap);
    _undoLabels.add(label);
    return snap;
  }

  /// The editor closes: every temp of the history walks off the
  /// disk, the original of the user never wears the prefix.
  void dispose() {
    _dropAll(_undo, _undoLabels);
    _dropAll(_redo, _redoLabels);
  }

  void _dropAll(List<PageSnapshot> stack, List<String> labels) {
    while (stack.isNotEmpty) {
      _dropOne(stack, labels, stack.length - 1);
    }
    labels.clear();
  }

  void _dropOne(List<PageSnapshot> stack, List<String> labels, int at) {
    final snap = stack.removeAt(at);
    if (at < labels.length) labels.removeAt(at);
    if (snap.temp) onDropTemp?.call(snap.path);
  }
}
