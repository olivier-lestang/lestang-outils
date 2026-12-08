/* Lot 287: the drawing layer of the v2 viewer, above the rendered
   page. The active ribbon tool draws here ( text, shapes, line,
   arrow, highlight, freehand, redact ), the eraser removes what
   the tap hits, the select tool picks and moves the marks. The pan
   handlers stay null in the plain select mode so the page keeps
   scrolling under the finger.
   Lot 295: the stage factor runs from PDF points to pixels ( it
   was inverted, a drawn box landed small and near the top left
   corner and the hit test missed it ), the drawing tools wear
   the precise cross of the mouse, the text tool drags a
   transparent box and asks its words inside, the hover of a mark
   shows its author, and the selection counts inside the page.
   SPDX-License-Identifier: MIT. */

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show PointerHoverEvent;
import 'package:lestang_outils/pdf_editor_v2/marks/pdf_marks.dart';

import '../editor_style.dart';
import 'marks_store.dart';

/// The default box of a text mark the plain tap drops, in PDF
/// points ( a drag draws its own box ).
const double kTextMarkDefaultW = 220.0;

/// The default height of the box of the plain tap.
const double kTextMarkDefaultH = 28.0;

/// The width the author tip asks for, stage pixels.
const double kAuthorTipW = 150.0;

/// The interactive marks layer of one page.
class MarksOverlay extends StatefulWidget {
  const MarksOverlay({
    super.key,
    required this.page,
    required this.pdfW,
    required this.pdfH,
    required this.tool,
    required this.marks,
    required this.selected,
    required this.onAdd,
    required this.onEraseAt,
    required this.onSelect,
    required this.onMoveSelected,
    required this.onTextAt,
    required this.onEditText,
  });

  final int page;
  final double pdfW;
  final double pdfH;
  final String tool;
  final List<PdfMarkModel> marks;

  /// The index of the selected mark INSIDE [marks] ( the list of
  /// the page ), -1 when none: the store owns the global index.
  final int selected;
  final void Function(PdfMarkModel) onAdd;
  final void Function(double, double) onEraseAt;
  final void Function(int) onSelect;
  final void Function(double, double) onMoveSelected;

  /// Asks the words of a text mark inside a box ( PDF points, the
  /// drag passes its box, the plain tap the default box ).
  final void Function(double x, double y, double w, double h) onTextAt;
  final void Function() onEditText;

  @override
  State<MarksOverlay> createState() => _MarksOverlayState();
}

class _MarksOverlayState extends State<MarksOverlay> {
  bool _drawing = false;
  bool _moving = false;
  double _x1 = 0, _y1 = 0, _mx = 0, _my = 0;
  final List<double> _points = [];
  PdfMarkModel? _draft;

  /* lot 295: stage pixels per PDF point, both axes: the pointer
     divides, the painter multiplies, one factor each way */
  double _sx = 1, _sy = 1;
  double _w = 0;

  /* lot 295: the author tip follows the hover, anchored where the
     hover of the mark begins */
  String? _hoverAuthor;
  bool _hoverHit = false;
  double _hoverX = 0, _hoverY = 0;

  bool get _draws => widget.tool != 'select' && widget.tool != 'hand';

  bool get _canMove => widget.tool == 'select' && widget.selected >= 0;

  double _px(Offset o) => o.dx / _sx;

  double _py(Offset o) => o.dy / _sy;

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(
        Theme.of(context).brightness == Brightness.dark);
    return LayoutBuilder(builder: (context, constraints) {
      _sx = constraints.maxWidth > 0
          ? constraints.maxWidth / widget.pdfW
          : 1;
      _sy = constraints.maxHeight > 0
          ? constraints.maxHeight / widget.pdfH
          : 1;
      _w = constraints.maxWidth;
      return MouseRegion(
        cursor: _cursor,
        onHover: _onHover,
        onExit: (_) => _clearHover(),
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onPanStart: _draws
              ? _onPanStart
              : _canMove
                  ? _onMoveStart
                  : null,
          onPanUpdate: _draws
              ? _onPanUpdate
              : _canMove
                  ? _onMoveUpdate
                  : null,
          onPanEnd: _draws
              ? _onPanEnd
              : _canMove
                  ? _onMoveEnd
                  : null,
          onTapUp: _onTapUp,
          onDoubleTap: widget.tool == 'select' ? _onDoubleTap : null,
          child: Stack(children: [
            CustomPaint(
              painter: _MarksPainter(
                marks: widget.marks,
                selected: widget.selected,
                draft: _draft,
                sx: _sx,
                sy: _sy,
              ),
              child: const SizedBox.expand(),
            ),
            if (_hoverAuthor != null) _authorTip(p),
          ]),
        ),
      );
    });
  }

  /* lot 295: the drawing tools wear the thin cross, the select
     tool moves the mark under the pointer, the plain stage keeps
     the arrow of the platform */
  MouseCursor get _cursor {
    if (_draws) return SystemMouseCursors.precise;
    if (widget.tool == 'select' && _hoverHit) {
      return SystemMouseCursors.move;
    }
    return SystemMouseCursors.basic;
  }

  void _onHover(PointerHoverEvent e) {
    final x = _px(e.localPosition), y = _py(e.localPosition);
    var hit = false;
    String? author;
    for (var i = widget.marks.length - 1; i >= 0; i--) {
      if (widget.marks[i].hits(x, y)) {
        hit = true;
        final a = widget.marks[i].author;
        author = a == null || a.isEmpty ? null : a;
        break;
      }
    }
    if (hit == _hoverHit && author == _hoverAuthor) return;
    setState(() {
      _hoverHit = hit;
      _hoverAuthor = author;
      _hoverX = e.localPosition.dx;
      _hoverY = e.localPosition.dy;
    });
  }

  void _clearHover() {
    if (_hoverAuthor == null && !_hoverHit) return;
    setState(() {
      _hoverAuthor = null;
      _hoverHit = false;
    });
  }

  /* the name of the author rides near the pointer while it stays
     on the mark: the standard /T the save writes, shown the way
     the readers do */
  Widget _authorTip(EditorPalette p) {
    final top = _hoverY >= 34 ? _hoverY - 30 : _hoverY + 14;
    final maxLeft = _w > kAuthorTipW ? _w - kAuthorTipW : 0.0;
    var left = _hoverX + 12;
    if (left > maxLeft) left = maxLeft;
    if (left < 0) left = 0;
    return Positioned(
      left: left,
      top: top,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: p.chrome,
            border: Border.all(color: p.borderStrong),
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 4),
            ],
          ),
          child: Text(_hoverAuthor!,
              style: TextStyle(fontSize: kAuthorTipFs, color: p.text)),
        ),
      ),
    );
  }

  void _onPanStart(DragStartDetails d) {
    _drawing = true;
    if (widget.tool == 'freehand') {
      _points
        ..clear()
        ..add(_px(d.localPosition))
        ..add(_py(d.localPosition));
    } else {
      _x1 = _px(d.localPosition);
      _y1 = _py(d.localPosition);
    }
    _draft = null;
    setState(() {});
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (!_drawing) return;
    if (widget.tool == 'freehand') {
      final x = _px(d.localPosition), y = _py(d.localPosition);
      final n = _points.length;
      if (n < 2 ||
          (x - _points[n - 2]).abs() + (y - _points[n - 1]).abs() >=
              kMarkFreehandStep) {
        _points..add(x)..add(y);
      }
      _draft = markFromDrag(
        tool: widget.tool,
        page: widget.page,
        x1: _points.first,
        y1: _points[1],
        x2: x,
        y2: y,
        points: List.of(_points),
      );
    } else {
      _draft = markFromDrag(
        tool: widget.tool,
        page: widget.page,
        x1: _x1,
        y1: _y1,
        x2: _px(d.localPosition),
        y2: _py(d.localPosition),
      );
    }
    setState(() {});
  }

  void _onPanEnd(DragEndDetails d) {
    if (!_drawing) return;
    _drawing = false;
    final m = _draft;
    _draft = null;
    setState(() {});
    if (m == null) return;
    if (widget.tool == 'text') {
      /* lot 295: the text tool draws its transparent box, the
         words ask inside it */
      widget.onTextAt(m.x, m.y, m.w, m.h);
    } else {
      widget.onAdd(m);
    }
  }

  void _onMoveStart(DragStartDetails d) {
    _moving = true;
    _mx = _px(d.localPosition);
    _my = _py(d.localPosition);
  }

  void _onMoveUpdate(DragUpdateDetails d) {
    if (!_moving) return;
    final x = _px(d.localPosition), y = _py(d.localPosition);
    widget.onMoveSelected(x - _mx, y - _my);
    _mx = x;
    _my = y;
  }

  void _onMoveEnd(DragEndDetails d) => _moving = false;

  void _onTapUp(TapUpDetails d) {
    final x = _px(d.localPosition), y = _py(d.localPosition);
    switch (widget.tool) {
      case 'text':
        widget.onTextAt(x, y, kTextMarkDefaultW, kTextMarkDefaultH);
        break;
      case 'eraser':
        widget.onEraseAt(x, y);
        break;
      case 'select':
        var hit = -1;
        for (var i = widget.marks.length - 1; i >= 0; i--) {
          if (widget.marks[i].hits(x, y)) {
            hit = i;
            break;
          }
        }
        widget.onSelect(hit);
        break;
      default:
        break;
    }
  }

  void _onDoubleTap() {
    final i = widget.selected;
    if (i < 0 || i >= widget.marks.length) return;
    if (widget.marks[i].type == PdfMarkType.text) widget.onEditText();
  }
}

/// The size of the words of the author tip.
const double kAuthorTipFs = 11.0;

/// Paints the marks of the page and the live draft of the drag,
/// scaled from the PDF points to the stage pixels.
class _MarksPainter extends CustomPainter {
  _MarksPainter({
    required this.marks,
    required this.selected,
    required this.draft,
    required this.sx,
    required this.sy,
  });

  final List<PdfMarkModel> marks;
  final int selected;
  final PdfMarkModel? draft;
  final double sx;
  final double sy;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < marks.length; i++) {
      _paintMark(canvas, marks[i], i == selected);
    }
    if (draft != null) _paintMark(canvas, draft!, false, live: true);
  }

  void _paintMark(Canvas canvas, PdfMarkModel m, bool isSel,
      {bool live = false}) {
    final paint = Paint()
      ..color = Color(m.color).withValues(alpha: live ? 0.6 : 1.0)
      ..strokeWidth = kMarkStroke * sx
      ..style = PaintingStyle.stroke;
    final rect = Rect.fromLTWH(m.x * sx, m.y * sy, m.w * sx, m.h * sy);
    switch (m.type) {
      case PdfMarkType.text:
      case PdfMarkType.stamp:
        if (live && m.type == PdfMarkType.text && m.text.isEmpty) {
          /* lot 295: the draft of the text tool shows the
             transparent box the drag draws */
          canvas.drawRect(rect, paint);
          break;
        }
        final tp = TextPainter(
          text: TextSpan(
            text: m.text,
            style:
                TextStyle(color: Color(m.color), fontSize: m.fontSize * sy),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(m.x * sx, m.y * sy));
        if (m.type == PdfMarkType.stamp) canvas.drawRect(rect, paint);
        break;
      case PdfMarkType.rect:
        canvas.drawRect(rect, paint);
        break;
      case PdfMarkType.ellipse:
        canvas.drawOval(rect, paint);
        break;
      case PdfMarkType.line:
      case PdfMarkType.arrow:
      case PdfMarkType.arrow2:
        final pts = m.points.length >= 4
            ? m.points
            : [m.x, m.y, m.x + m.w, m.y + m.h];
        final p1 = Offset(pts[0] * sx, pts[1] * sy);
        final p2 = Offset(pts[2] * sx, pts[3] * sy);
        canvas.drawLine(p1, p2, paint);
        if (m.type != PdfMarkType.line) {
          _arrowHead(canvas, p1, p2, paint, m.type == PdfMarkType.arrow2);
        }
        break;
      case PdfMarkType.highlight:
        final hp = Paint()
          ..color = Color(m.color).withValues(alpha: 0.35)
          ..style = PaintingStyle.fill;
        canvas.drawRect(rect, hp);
        break;
      case PdfMarkType.freehand:
      case PdfMarkType.polygon:
        _strokePoints(canvas, m.points, paint,
            close: m.type == PdfMarkType.polygon);
        break;
      case PdfMarkType.cloud:
        _strokePoints(
            canvas, cloudPoints(m.x, m.y, m.w, m.h), paint,
            close: true);
        break;
      case PdfMarkType.redact:
        final rp = Paint()
          ..color = const Color(0xff000000)
          ..style = PaintingStyle.fill;
        canvas.drawRect(rect, rp);
        break;
    }
    if (isSel) {
      final sel = Paint()
        ..color = const Color(0xff2563eb)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      canvas.drawRect(rect.inflate(4), sel);
    }
  }

  void _arrowHead(Canvas canvas, Offset from, Offset to, Paint paint,
      bool both) {
    final angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
    const len = 10.0;
    for (final a in [angle + math.pi - 0.45, angle + math.pi + 0.45]) {
      canvas.drawLine(
          to,
          Offset(to.dx + math.cos(a) * len, to.dy + math.sin(a) * len),
          paint);
    }
    if (both) {
      for (final a in [angle - 0.45, angle + 0.45]) {
        canvas.drawLine(
            from,
            Offset(from.dx + math.cos(a) * len,
                from.dy + math.sin(a) * len),
            paint);
      }
    }
  }

  void _strokePoints(Canvas canvas, List<double> pts, Paint paint,
      {required bool close}) {
    if (pts.length < 4) return;
    final path = Path()..moveTo(pts[0] * sx, pts[1] * sy);
    for (var i = 2; i + 1 < pts.length; i += 2) {
      path.lineTo(pts[i] * sx, pts[i + 1] * sy);
    }
    if (close) path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MarksPainter old) =>
      old.marks != marks ||
      old.selected != selected ||
      old.draft != draft;
}
