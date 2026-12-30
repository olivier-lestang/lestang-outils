part of 'marks_overlay.dart';

/* Module: handle geometry and the custom marks painter.
   This part shares the overlay library so private implementation
   types remain encapsulated. */

/// The size of the words of the author tip.
const double kAuthorTipFs = 11.0;

/* Lot 298: the grab handles of one mark, stage pixels: the box
   kinds answer eight ( the corners and the middles of the
   selection frame, the ids walk 0 top left, then clockwise ),
   the line kinds answer their two ends ( 9 the start, 10 the
   end of the run ). */
List<Offset> handleCenters(PdfMarkModel m, double sx, double sy) {
  if (m.type == PdfMarkType.line ||
      m.type == PdfMarkType.arrow ||
      m.type == PdfMarkType.arrow2) {
    final pts = m.points.length >= 4
        ? m.points
        : [m.x, m.y, m.x + m.w, m.y + m.h];
    return [
      Offset(pts[0] * sx, pts[1] * sy),
      Offset(pts[2] * sx, pts[3] * sy),
    ];
  }
  final r = Rect.fromLTWH(m.x * sx, m.y * sy, m.w * sx, m.h * sy).inflate(4);
  /* lot 340: the turned frames wear their handles on their
     rotated spots, the squares never turn on the screen */
  Offset turned(Offset o) {
    if (m.rotation == 0) return o;
    final c = Offset(m.x * sx + m.w * sx / 2, m.y * sy + m.h * sy / 2);
    final a = norm360(m.rotation) * math.pi / 180;
    final dx = o.dx - c.dx, dy = o.dy - c.dy;
    return Offset(c.dx + dx * math.cos(a) - dy * math.sin(a),
        c.dy + dx * math.sin(a) + dy * math.cos(a));
  }

  return [
    turned(r.topLeft), /* 0 */
    turned(Offset(r.center.dx, r.top)), /* 1 */
    turned(r.topRight), /* 2 */
    turned(Offset(r.right, r.center.dy)), /* 3 */
    turned(r.bottomRight), /* 4 */
    turned(Offset(r.center.dx, r.bottom)), /* 5 */
    turned(r.bottomLeft), /* 6 */
    turned(Offset(r.left, r.center.dy)), /* 7 */
    /* lot 340: the rotation handle sits above the top middle of
       every framed kind, outside the frame the way the editors
       draw it */
    turned(Offset(r.center.dx, r.top - 16)), /* 8 */
  ];
}

/// Lot 635: the pure hit decision of the select overlay. The
/// handles of the primary mark answer first, then the marks from
/// top to bottom; a blank point claims nothing and the OCR layer
/// below can answer the pointer.
bool marksOverlayClaimsPoint({
  required List<PdfMarkModel> marks,
  required int selected,
  required double sx,
  required double sy,
  required Offset position,
  required bool selectOnly,
}) {
  if (!selectOnly) return true;
  if (!(sx > 0) || !(sy > 0)) return false;
  if (selected >= 0 && selected < marks.length) {
    final primary = marks[selected];
    if (primary.visible && !primary.locked) {
      for (final c in handleCenters(primary, sx, sy)) {
        if ((position - c).distance <= 7) return true;
      }
    }
  }
  final x = position.dx / sx;
  final y = position.dy / sy;
  for (var i = marks.length - 1; i >= 0; i--) {
    if (marks[i].hits(x, y)) return true;
  }
  return false;
}

/// Paints the marks of the page and the live draft of the drag,
/// scaled from the PDF points to the stage pixels.
class _MarksPainter extends CustomPainter {
  _MarksPainter({
    required this.marks,
    required this.selected,
    required this.multi,
    this.draft,
    required this.sx,
    required this.sy,
    this.skipImages = false,
    this.imageFramesOnly = false,
    this.selectOnly = false,
  });

  final List<PdfMarkModel> marks;
  final int selected;

  /// Lot 300: the local indices of the Ctrl-selected marks; they
  /// wear the frame, the primary mark keeps the grab handles.
  final Set<int> multi;
  final PdfMarkModel? draft;
  final double sx;
  final double sy;
  final bool skipImages;
  final bool imageFramesOnly;

  /// Lot 635: in the plain select tool the overlay claims only a
  /// mark or one of its handles, so a blank click reaches the OCR
  /// layer below. Drawing and editing keep the full-page claim.
  final bool selectOnly;

  Size? _paintedSize;

  @override
  void paint(Canvas canvas, Size size) {
    _paintedSize = size;
    for (var i = 0; i < marks.length; i++) {
      final m = marks[i];
      if (!m.visible) continue;
      if (skipImages && m.type == PdfMarkType.image) continue;
      if (imageFramesOnly && m.type != PdfMarkType.image) continue;
      _paintMark(canvas, m, i == selected,
          frame: multi.contains(i), framesOnly: imageFramesOnly);
    }
    if (draft != null && !skipImages && !imageFramesOnly) {
      _paintMark(canvas, draft!, false, live: true);
    }
  }

  void _paintMark(Canvas canvas, PdfMarkModel m, bool isSel,
      {bool live = false, bool frame = false, bool framesOnly = false}) {
    /* lot 351: the paint reads the opacity of the mark, the
       live draft keeps its 0.6 of the gesture */
    final paint = Paint()
      ..color = Color(m.color).withValues(alpha: live ? 0.6 : m.opacity)
      ..strokeWidth = kMarkStroke * sx
      ..style = PaintingStyle.stroke;
    final rect = Rect.fromLTWH(m.x * sx, m.y * sy, m.w * sx, m.h * sy);
    /* lot 340: a turned frame draws inside the turn, the words
       and the shapes follow the handle */
    final turned = m.rotation != 0 && markRotatable(m.type);
    if (turned) {
      final c = rect.center;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(norm360(m.rotation) * math.pi / 180);
      canvas.translate(-c.dx, -c.dy);
    }
    switch (m.type) {
      case PdfMarkType.typewriter:
      case PdfMarkType.stamp:
        if (live && m.type == PdfMarkType.typewriter && m.text.isEmpty) {
          /* lot 295: the draft of the text tool shows the
             transparent box the drag draws */
          canvas.drawRect(rect, paint);
          break;
        }
        /* lot 312: the styled fragments paint as their own spans,
           the runs of an imported annotation wear their bold,
           their oblique, their rules and their superscript; the
           plain words keep the single span of before */
        final runSpans = m.runs.isEmpty
            ? null
            : [
                for (final r in m.runs)
                  TextSpan(
                    text: r.text,
                    style: TextStyle(
                      color: Color(r.color ?? m.color)
                          .withValues(alpha: m.opacity),
                      fontSize: (r.fontSize ?? m.fontSize) *
                          sy *
                          (r.sup ? 0.662 : 1.0),
                      fontWeight:
                          r.bold ? FontWeight.bold : FontWeight.normal,
                      fontStyle:
                          r.italic ? FontStyle.italic : FontStyle.normal,
                      decoration: (r.underline || r.strike)
                          ? TextDecoration.combine([
                              if (r.underline) TextDecoration.underline,
                              if (r.strike) TextDecoration.lineThrough,
                            ])
                          : TextDecoration.none,
                    ),
                  ),
              ];
        final tp = TextPainter(
          text: TextSpan(
            style: TextStyle(
                color: Color(m.color).withValues(alpha: m.opacity),
                fontSize: m.fontSize * sy,
                /* lot 358: the line spacing of the paragraph */
                height: m.lineSpacing),
            children: runSpans ?? [TextSpan(text: m.text)],
          ),
          textDirection: TextDirection.ltr,
          /* lot 358: the justification of the paragraph */
          textAlign: m.align == 1
              ? TextAlign.center
              : m.align == 2
                  ? TextAlign.right
                  : TextAlign.left,
        )..layout(
            /* lot 298: the words wrap inside the width of the box,
               the line breaks of the editor survive the commit */
            maxWidth: m.type == PdfMarkType.typewriter && rect.width > 1
                ? rect.width
                : double.infinity);
        tp.paint(canvas, Offset(m.x * sx, m.y * sy));
        if (m.type == PdfMarkType.stamp) canvas.drawRect(rect, paint);
        break;
      case PdfMarkType.rect:
        /* lot 358: the fill colour of the shape paints under
           the stroke */
        if (m.fillColor != null) {
          final fill = Paint()
            ..color = Color(m.fillColor!)
                .withValues(alpha: m.opacity)
            ..style = PaintingStyle.fill;
          canvas.drawRect(rect, fill);
        }
        canvas.drawRect(rect, paint);
        break;
      case PdfMarkType.ellipse:
        if (m.fillColor != null) {
          final fill = Paint()
            ..color = Color(m.fillColor!)
                .withValues(alpha: m.opacity)
            ..style = PaintingStyle.fill;
          canvas.drawOval(rect, fill);
        }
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
      case PdfMarkType.image:
        /* the JPEG widget of the Stack paints the pixels; the painter
           keeps the selection frame and the hit test of the mark. */
        if (!framesOnly) canvas.drawRect(rect, paint);
        break;
      case PdfMarkType.redact:
        final rp = Paint()
          ..color = const Color(0xff000000)
          ..style = PaintingStyle.fill;
        canvas.drawRect(rect, rp);
        break;
    }
    /* lot 300: the frame of the Ctrl selection, without the grab
       handles ( only the primary mark resizes ) */
    if (frame && !isSel) {
      final f = Paint()
        ..color = const Color(0xff2563eb)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      canvas.drawRect(rect.inflate(4), f);
    }
    if (isSel) {
      final sel = Paint()
        ..color = const Color(0xff2563eb)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      canvas.drawRect(rect.inflate(4), sel);
    }
    if (turned) canvas.restore();
    /* lot 298: the grab handles of the selected mark, the white
       squares of the classic editors. Lot 340: nine around the
       box kinds ( the eight of the frame plus the rotation one ),
       two on the ends of the line kinds, every square sits on
       its turned spot, the bodies never turn on the screen */
    if (isSel && !live) {
      final fill = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      final sel = Paint()
        ..color = const Color(0xff2563eb)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      for (final c in handleCenters(m, sx, sy)) {
        final hr = Rect.fromCenter(center: c, width: 7, height: 7);
        canvas.drawRect(hr, fill);
        canvas.drawRect(hr, sel);
      }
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
  bool hitTest(Offset position) {
    final painted = _paintedSize;
    if (!selectOnly && (painted == null || !painted.contains(position))) {
      return false;
    }
    return marksOverlayClaimsPoint(
      marks: marks,
      selected: selected,
      sx: sx,
      sy: sy,
      position: position,
      selectOnly: selectOnly,
    );
  }

  @override
  bool shouldRepaint(covariant _MarksPainter old) =>
      old.marks != marks ||
      old.selected != selected ||
      old.multi.length != multi.length ||
      !multi.containsAll(old.multi) ||
      old.draft != draft ||
      old.sx != sx ||
      old.sy != sy ||
      old.skipImages != skipImages ||
      old.imageFramesOnly != imageFramesOnly ||
      old.selectOnly != selectOnly;
}
