part of 'marks_store.dart';

/* Module: Undo operation values, tool and drag helpers, and the marks clipboard.
   This part shares the marks store library so private operations
   remain encapsulated. */

/* lot 298: one entry of the undo stack: the add and the remove
   keep the mark and the seat it owned, the change keeps both
   sides of the edit */
enum _MarkOpKind { add, remove, change, batch }

class _MarkOp {
  const _MarkOp.add(this.index, this.before)
      : kind = _MarkOpKind.add,
        after = null,
        kids = const [];
  const _MarkOp.remove(this.index, this.before)
      : kind = _MarkOpKind.remove,
        after = null,
        kids = const [];
  const _MarkOp.change(this.index, this.before, this.after)
      : kind = _MarkOpKind.change,
        kids = const [];

  /* lot 300: the batch of one gesture or of one command over N
     objects: one undo entry, the kids replay in order on redo
     and backwards on undo */
  _MarkOp.batch(this.kids)
      : kind = _MarkOpKind.batch,
        index = -1,
        before = kids.first.before,
        after = null;

  final _MarkOpKind kind;
  final int index;
  final PdfMarkModel before;
  final PdfMarkModel? after;
  final List<_MarkOp> kids;
}

/// The mark type of one tool of the ribbon.
PdfMarkType? typeOfTool(String tool) {
  switch (tool) {
    case 'text':
      return PdfMarkType.typewriter;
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

/* lot 331: the clipboard of the marks, the one object every
   document of the tabs shares ( the store kept it per document
   before, a copy never crossed a tab ). The copy freezes the
   models of the selection, every paste of the same clip lands
   one step right and down from the previous one; the store
   stamps the fresh metadata of the paste itself. Pure, no io. */
class MarksClipboard {
  MarksClipboard(this.models);

  /// The frozen models of the copied selection, oldest first.
  final List<PdfMarkModel> models;

  int _pastes = 0;

  /// The stride of the next paste of this clip, one step further
  /// every time the same clip lands again.
  int takeShift() => ++_pastes;
}
