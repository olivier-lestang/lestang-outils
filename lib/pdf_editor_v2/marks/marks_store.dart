/* Lot 287: the pure editing state of the marks overlay: add, undo,
   redo, erase at a point, move the selected mark, edit its text.
   Every new mark is stamped with its standard metadata ( author,
   creation and modification dates, ISO 32000-1 ) so the save can
   write them into the file. No widget, no io: the screen keeps one
   store per open document and the tests walk every operation.
   SPDX-License-Identifier: MIT. */

import 'dart:math' as math;

import 'package:lestang_outils/pdf_editor_v2/marks/pdf_annot_meta.dart'
    show pdfAnnotDateTz;
import 'package:lestang_outils/pdf_editor_v2/marks/pdf_marks.dart';

/// The color the highlight tool wears.
const int kHighlightColor = 0xffffff00;

/// The store of the marks of one document.
class MarksStore {
  MarksStore({this.author = ''});

  /// The author stamped on every new mark ( the /T at the save ).
  String author;

  final List<PdfMarkModel> _marks = [];
  final List<PdfMarkModel> _redo = [];
  int _selected = -1;

  /// Every mark, oldest first.
  List<PdfMarkModel> get marks => List.unmodifiable(_marks);

  /// The index of the selected mark, -1 when none.
  int get selected => _selected;

  set selected(int i) {
    _selected = i >= 0 && i < _marks.length ? i : -1;
  }

  /// Lot 295: the index of the selected mark inside its page list
  /// ( the list [ofPage] hands the overlay ), -1 when the
  /// selection is empty or lives on another page.
  int selectedOnPage(int page) {
    if (_selected < 0 || _selected >= _marks.length) return -1;
    var local = -1;
    for (var i = 0; i <= _selected; i++) {
      if (_marks[i].page == page) local++;
    }
    return _marks[_selected].page == page ? local : -1;
  }

  /// Lot 295: selects the [localIndex]-th mark of [page] ( the
  /// overlay counts inside the page ), -1 clears the selection.
  void selectOnPage(int page, int localIndex) {
    if (localIndex < 0) {
      _selected = -1;
      return;
    }
    var seen = -1;
    for (var i = 0; i < _marks.length; i++) {
      if (_marks[i].page == page) seen++;
      if (seen == localIndex) {
        _selected = i;
        return;
      }
    }
    _selected = -1;
  }

  /// How many marks live on the document.
  int get count => _marks.length;

  bool get canUndo => _marks.isNotEmpty;

  bool get canRedo => _redo.isNotEmpty;

  /// The marks of one page ( 1-based ), drawing order.
  List<PdfMarkModel> ofPage(int page) =>
      [for (final m in _marks) if (m.page == page) m];

  /// Adds a mark, stamps its metadata, selects it, clears redo.
  void add(PdfMarkModel m) {
    final now = pdfAnnotDateTz(DateTime.now());
    _marks.add(PdfMarkModel(
      type: m.type,
      page: m.page,
      x: m.x,
      y: m.y,
      w: m.w,
      h: m.h,
      points: m.points,
      text: m.text,
      color: m.color,
      fontSize: m.fontSize,
      dashed: m.dashed,
      author: author.isEmpty ? m.author : author,
      created: m.created ?? now,
      modified: m.modified ?? now,
    ));
    _redo.clear();
    _selected = _marks.length - 1;
  }

  /// Undoes the last add or erase.
  bool undo() {
    if (_marks.isEmpty) return false;
    _redo.add(_marks.removeLast());
    if (_selected >= _marks.length) _selected = -1;
    return true;
  }

  /// Redoes the last undo.
  bool redo() {
    if (_redo.isEmpty) return false;
    _marks.add(_redo.removeLast());
    _selected = _marks.length - 1;
    return true;
  }

  /// Erases the topmost mark hit by ( x, y ), display points.
  bool eraseAt(double x, double y) {
    for (var i = _marks.length - 1; i >= 0; i--) {
      if (_marks[i].hits(x, y)) {
        _redo.clear();
        _marks.removeAt(i);
        if (_selected >= _marks.length) _selected = -1;
        return true;
      }
    }
    return false;
  }

  /// Moves the selected mark by ( dx, dy ), display points.
  bool moveSelected(double dx, double dy) {
    if (_selected < 0 || _selected >= _marks.length) return false;
    _marks[_selected] = _marks[_selected].moved(dx, dy);
    _redo.clear();
    return true;
  }

  /// Replaces the words of the selected text mark and refreshes
  /// its modification date.
  bool updateSelectedText(String text) {
    if (_selected < 0 || _selected >= _marks.length) return false;
    final m = _marks[_selected];
    _marks[_selected] = PdfMarkModel(
      type: m.type,
      page: m.page,
      x: m.x,
      y: m.y,
      w: m.w,
      h: m.h,
      points: m.points,
      text: text,
      color: m.color,
      fontSize: m.fontSize,
      dashed: m.dashed,
      author: m.author,
      created: m.created,
      modified: pdfAnnotDateTz(DateTime.now()),
    );
    _redo.clear();
    return true;
  }

  /// Forgets every mark ( a closed document ).
  void clear() {
    _marks.clear();
    _redo.clear();
    _selected = -1;
  }

  /// Lot 288: the pages walk through a page plan ( a reorder, a
  /// deletion ): every mark lands on the new index of its page, a
  /// mark whose page left the plan drops out, the metadata of the
  /// mark ( author, dates ) rides along.
  void remapPages(Map<int, int> oldToNew) {
    final kept = <PdfMarkModel>[];
    for (final mk in _marks) {
      final np = oldToNew[mk.page];
      if (np == null) continue;
      kept.add(PdfMarkModel(
        type: mk.type,
        page: np,
        x: mk.x,
        y: mk.y,
        w: mk.w,
        h: mk.h,
        points: List.of(mk.points),
        text: mk.text,
        color: mk.color,
        fontSize: mk.fontSize,
        dashed: mk.dashed,
        author: mk.author,
        created: mk.created,
        modified: mk.modified,
      ));
    }
    _marks
      ..clear()
      ..addAll(kept);
    _redo.clear();
    if (_selected >= _marks.length) _selected = -1;
  }
}

/// The mark type of one tool of the ribbon.
PdfMarkType? typeOfTool(String tool) {
  switch (tool) {
    case 'text':
      return PdfMarkType.text;
    case 'rect':
      return PdfMarkType.rect;
    case 'ellipse':
      return PdfMarkType.ellipse;
    case 'line':
      return PdfMarkType.line;
    case 'arrow':
      return PdfMarkType.arrow;
    case 'highlight':
      return PdfMarkType.highlight;
    case 'freehand':
      return PdfMarkType.freehand;
    case 'redact':
      return PdfMarkType.redact;
    case 'polygon':
      return PdfMarkType.polygon;
    case 'cloud':
      return PdfMarkType.cloud;
    case 'stamp':
      return PdfMarkType.stamp;
    default:
      return null;
  }
}

/// The mark of one drag on the page ( display points, y down ):
/// the box tools normalize the corners, the line tools snap the
/// end to the ray of the drag, the freehand needs at least two
/// points, a tremble smaller than the minimum size leaves nothing.
PdfMarkModel? markFromDrag({
  required String tool,
  required int page,
  required double x1,
  required double y1,
  required double x2,
  required double y2,
  List<double> points = const [],
  String text = '',
  int color = 0xffdc2626,
  double fontSize = 14,
}) {
  final type = typeOfTool(tool);
  if (type == null) return null;
  if (tool == 'freehand') {
    if (points.length < 4) return null;
    var x0 = points[0], y0 = points[1], x1b = points[0], y1b = points[1];
    for (var i = 2; i + 1 < points.length; i += 2) {
      if (points[i] < x0) x0 = points[i];
      if (points[i] > x1b) x1b = points[i];
      if (points[i + 1] < y0) y0 = points[i + 1];
      if (points[i + 1] > y1b) y1b = points[i + 1];
    }
    if (x1b - x0 < kMarkMinSize || y1b - y0 < kMarkMinSize) return null;
    return PdfMarkModel(
      type: type,
      page: page,
      x: x0,
      y: y0,
      w: x1b - x0,
      h: y1b - y0,
      points: List.of(points),
      color: color,
    );
  }
  final x = math.min(x1, x2);
  final y = math.min(y1, y2);
  final w = (x2 - x1).abs();
  final h = (y2 - y1).abs();
  if (w < kMarkMinSize && h < kMarkMinSize) return null;
  var pts = <double>[];
  if (tool == 'line' || tool == 'arrow' || tool == 'arrow2') {
    final end = snappedLineEnd(x1, y1, x2, y2);
    pts = [x1, y1, end[0], end[1]];
  }
  return PdfMarkModel(
    type: type,
    page: page,
    x: x,
    y: y,
    w: w,
    h: h,
    points: pts,
    text: text,
    color: tool == 'highlight' ? kHighlightColor : color,
    fontSize: fontSize,
  );
}
