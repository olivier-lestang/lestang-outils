/* The annotations of the PDF editor ( lot 172 ): the model of one
   mark lives in pure Dart, no widget and no plugin, the tests read
   it like the page model. A mark carries its kind ( text, rect,
   ellipse, line, highlight, freehand ), the number of the original
   page it belongs to, a box in points of the DISPLAYED page ( x
   and y from the top left corner, the display rotates the page the
   way the organiser shows it ), the strokes of the freehand as a
   flat run of points, the text, the colour and the size of the run.
   The generator writes the content stream of the PDF language: the
   box of the display un-rotates into the media frame of the page
   first, the y axis flips under it ( the PDF counts from the
   bottom ), the text runs in the standard Helvetica ( a base font
   the readers know without embedding, the accents travel in the
   Windows ANSI bytes ), the shapes draw with the operators of the
   page description language. The arrow of the lot 174 runs
   its two ends, the filled triangle of its head closes it.
   The redaction of the lot 176 fills its box in an opaque
   black: the export rasterises its page, the text under it
   never reads again.
   The lot 177 magnetises the runs: the end of a line snaps
   to its nearest ray of 45 degrees and to the frames of the
   neighbour marks, the line keeps its two ends the way the
   arrow always did.
   The lot 186 adds the shapes of the menu: the polygon ( a closed
   run of points ), the cloud ( a scalloped frame around its box ),
   the stamp ( a framed text, the date preset included ), the double
   arrow ( heads on both ends ) and the dashed stroke ( the [4 3] 0 d
   dash array of the page language ).
    */
import 'dart:math' as math;

import 'package:lestang_outils/pdf_format/pdf_fonts.dart';
import 'package:lestang_outils/pdf_editor/model/mark_runs.dart'
    show PdfMarkRun;

/* The lot 173 adds the fonts of the languages of the site: the
   text of a mark splits into runs when the caller gives an
   encoder ( the pure Latin marks keep their single Helvetica
   run, the marks of the other scripts read in the embedded
   fonts, glyph by glyph in the hex strings ). */

/* the tools of the edit bar: select moves the marks on the stage,
   the others place one mark at a time */
enum PdfMarkTool {
  select,
  text,
  rect,
  ellipse,
  line,
  /* the lot 174: the arrow draws from the tail to the head */
  arrow,
  highlight,
  freehand,
  /* the lot 176: the redaction burns an opaque black box */
  redact,
  /* the lot 186: the polygon closes its run of points, the cloud
     scallops around its box, the stamp frames a text, the double
     arrow heads both ends, the pipette reads a colour on the page */
  polygon,
  cloud,
  stamp,
  arrow2,
  pipette,
}

/* the kinds of the marks, one per drawing operator of the stream */
enum PdfMarkType {
  /* lot 310: the typewriter answers the other readers, the real
     text box will come later, the drafts on disk keep the index */
  typewriter,
  rect,
  ellipse,
  line,
  arrow,
  highlight,
  freehand,
  redact,
  /* the lot 186 */
  polygon,
  cloud,
  stamp,
  arrow2,
  /* lot 500: the JPEG of an inserted photo, painted by its native
     Stamp annotation and shown by the overlay. */
  image,
}

/* the width of the strokes of the outlines, in points */
const double kMarkStroke = 1.5;

/* the smallest box a gesture keeps: a tremble of the hand never
   leaves a dot on the page */
const double kMarkMinSize = 3.0;

/* the steps of the freehand: two points closer than this fold into
   one, a slow draw never bloats the stream */
const double kMarkFreehandStep = 2.0;

/* The magnetism of the lines ( lot 177 ): the hand trembles, the
   snap pulls the end of a run back to the ray it aims at. The
   angle walks to the nearest multiple of 45 degrees when the
   drag lives inside the tolerance, the length of the run never
   bends. The caller reads [ x2, y2 ], the start never moves. */
List<double> snappedLineEnd(double x1, double y1, double x2, double y2,
    {double tolerance = 7.0}) {
  final dx = x2 - x1, dy = y2 - y1;
  final run = math.sqrt(dx * dx + dy * dy);
  if (run < 1) return [x2, y2];
  final angle = math.atan2(dy, dx);
  final ray = (angle / (math.pi / 4)).roundToDouble() * (math.pi / 4);
  if ((angle - ray).abs() > tolerance * math.pi / 180) return [x2, y2];
  return [x1 + math.cos(ray) * run, y1 + math.sin(ray) * run];
}

/* The ends also stick to the frames of their neighbours: an end
   that lands near the edge of a mark walks onto it, the aim
   lands on the border of the box it borrows. The caller passes
   the marks of the page on stage, the gap reads in points. */
List<double> snappedPointToMarks(
    double x, double y, Iterable<PdfMarkModel> marks,
    {double gap = 6.0}) {
  var px = x, py = y;
  for (final k in marks) {
    for (final edge in [k.x, k.x + k.w]) {
      if ((x - edge).abs() <= gap) px = edge;
    }
    for (final edge in [k.y, k.y + k.h]) {
      if ((y - edge).abs() <= gap) py = edge;
    }
  }
  return [px, py];
}

/* Lot 340: the framed kinds wear the rotation handle: the box
   kinds answer the nine grab handles of the overlay, the lines,
   the freehand, the polygon, the cloud, the highlight and the
   redaction stay axis aligned ( the redaction covers the ink of
   the page, a tilt would open a gap ). Pure, the tests walk it. */
bool markRotatable(PdfMarkType t) =>
    t == PdfMarkType.rect ||
    t == PdfMarkType.ellipse ||
    t == PdfMarkType.stamp ||
    t == PdfMarkType.typewriter ||
    t == PdfMarkType.image;

/* Lot 340: any angle to its whole degrees 0..359, the handle and
   the file never carry a negative nor a 360. */
int norm360(int deg) => ((deg % 360) + 360) % 360;

/* Lot 340: the magnetism of the rotation handle: the angle walks
   one degree at a time, the multiples of 90 pull the drag inside
   the tolerance the way the ray of 45 magnetised the lines of the
   lot 177. */
int snappedRotation(num deg, {int tolerance = 3}) {
  final d = norm360(deg.round());
  final r = d % 90;
  if (r <= tolerance) return norm360(d - r);
  if (r >= 90 - tolerance) return norm360(d + (90 - r));
  return d;
}

/* Lot 340: one point turned around a centre, whole degrees
   clockwise in the display frame ( y down ): the rotated frame
   reads [ x y ] pairs, the inverse turn answers with the
   negative angle. */
List<double> rotatedPoint(
    double x, double y, int rotation, double cx, double cy) {
  final r = norm360(rotation);
  if (r == 0) return [x, y];
  final a = r * math.pi / 180;
  final c = math.cos(a), s = math.sin(a);
  final dx = x - cx, dy = y - cy;
  return [cx + dx * c - dy * s, cy + dx * s + dy * c];
}

/* Lot 340: the axis aligned box of the turned frame of one mark
   ( display points, [ x0 y0 x1 y1 ] ): the corners walk through
   [rotatedPoint], the box keeps the smallest square that holds
   them. The export hands it to the /Rect of the annotation. */
List<double> markAabb(PdfMarkModel m) {
  final cx = m.x + m.w / 2, cy = m.y + m.h / 2;
  var x0 = cx, x1 = cx, y0 = cy, y1 = cy;
  for (var i = 0; i < 4; i++) {
    final p = rotatedPoint(
        (i & 1) == 1 ? m.x + m.w : m.x,
        (i & 2) == 2 ? m.y + m.h : m.y,
        m.rotation,
        cx,
        cy);
    if (p[0] < x0) x0 = p[0];
    if (p[0] > x1) x1 = p[0];
    if (p[1] < y0) y0 = p[1];
    if (p[1] > y1) y1 = p[1];
  }
  /* the numbers cut at six decimals: the floats of the turns
     never leak their dust into the stream of the file */
  double cut(double v) => (v * 1000000).round() / 1000000;
  return [cut(x0), cut(y0), cut(x1), cut(y1)];
}

/* The scalloped frame of the cloud ( lot 186 ): the perimeter of
   the box walks side by side, every side carries [bumps] semicircle
   bumps pointing outward, the run of points closes on itself. The
   painter and the stream read the same points, the cloud mirrors
   itself in the file. */
List<double> cloudPoints(double x, double y, double w, double h,
    {int bumps = 6, double bump = 6.0}) {
  final pts = <double>[];
  void side(
      double x1, double y1, double x2, double y2, double nx, double ny) {
    for (var i = 0; i < bumps; i++) {
      final t = i / bumps;
      final bx = x1 + (x2 - x1) * t, by = y1 + (y2 - y1) * t;
      final o = bump * math.sin(math.pi * t);
      pts..add(bx + nx * o)..add(by + ny * o);
    }
  }

  side(x, y, x + w, y, 0, -1);
  side(x + w, y, x + w, y + h, 1, 0);
  side(x + w, y + h, x, y + h, 0, 1);
  side(x, y + h, x, y, -1, 0);
  return pts;
}

class PdfMarkModel {
  final PdfMarkType type;

  /* the number of the ORIGINAL page the mark belongs to: the marks
     follow their page through the reorders and the deletions */
  final int page;

  /* the box in points of the displayed page, x and y from the top
     left corner: the text reads its top left corner, the shapes
     read the whole box, the line runs from corner to corner */
  final double x, y, w, h;

  /* the freehand keeps its points flat ( x0, y0, x1, y1 ... ) in
     the same frame as the box, the other kinds leave it empty;
     the polygon of the lot 186 keeps its closed run here too */
  final List<double> points;

  /* the text of the mark, the colour 0xRRGGBB and the size of the
     font in points ( the height of the highlight fades the colour
     itself at the stream ) */
  final String text;
  final int color;
  final double fontSize;

  /* the lot 186: a dashed stroke writes the dash array of the page
     language instead of the plain line */
  final bool dashed;

  /* lot 340: the angle of the rotation handle, whole degrees
     0..359 clockwise in the display frame ( y down ). Only the
     framed kinds wear it, the box stays the upright frame of
     the object, the export bakes the angle into the appearance
     of the stamper ( pdfMarkContent walks the tests only ). */
  final int rotation;

  /* lot 351: the opacity of the mark, 0..1: the export writes
     it as /CA on the annotation and as an ExtGState on its
     appearance, the import reads it back, 1.0 answers the plain
     full paint of the marks of the old days */
  final double opacity;
  /* lot 358: the justification of the typewriter ( 0 left,
     1 centre, 2 right, the /Q of the file ), the line height
     of its paragraph ( the /DS of the readers ) and the fill
     colour of the shapes ( 0xRRGGBB, null answers the plain
     stroke of before ) */
  final int align;
  final double lineSpacing;
  final int? fillColor;

  /* lot 500: the JPEG bytes produced by the confined image worker.
     The dimensions describe the encoded JPEG, not the placed box. */
  final List<int>? imageBytes;
  final int imageWidth;
  final int imageHeight;

  /* lot 287: the metadata the export writes on the native
     annotation ( ISO 32000-1 ): the author /T, the creation and
     modification dates /CreationDate and /M ( UTC, the Z form ) */
  final String? author;
  final String? created;
  final String? modified;

  /* lot 312: the styled fragments of the words of the typewriter.
     The plain [text] stays the single truth of the words, the runs
     carry their styles only; an empty list answers the plain
     words of every mark. The inline editor writes plain words: a
     text edit folds the runs back into one plain mark, the runs
     of an imported reader annotation ride along until the words
     change. */
  final List<PdfMarkRun> runs;

  /* lot 419: the uid of the mark, the anchor of its comment
     thread: the store stamps it at the birth ( every road that
     seats a mark on the stage walks through it ), the copies
     carry it so the thread follows its object through the edits,
     the moves and the page turns; -1 answers a mark that never
     sat in a store. The uid never walks into the file. */
  final int uid;

  /* Lot 636: the layer panel attributes. The name rides the
     private /LLayer dictionary, the flags ride the standard /F
     bits of the annotation. Hidden and NoView answer an invisible
     layer, ReadOnly and Locked answer a locked one. */
  final String layerName;
  final int annotFlags;
  bool get visible => (annotFlags & 0x22) == 0;
  bool get locked => (annotFlags & 0xc0) != 0;

  const PdfMarkModel({
    required this.type,
    required this.page,
    this.x = 0,
    this.y = 0,
    this.w = 0,
    this.h = 0,
    this.points = const [],
    this.text = '',
    this.color = 0xffdc2626,
    this.fontSize = 14,
    this.dashed = false,
    this.opacity = 1.0,
    this.align = 0,
    this.lineSpacing = 1.0,
    this.fillColor,
    this.imageBytes,
    this.imageWidth = 0,
    this.imageHeight = 0,
    this.rotation = 0,
    this.author,
    this.created,
    this.modified,
    this.runs = const [],
    this.uid = -1,
    this.layerName = '',
    this.annotFlags = 4,
  });

  PdfMarkModel withBox({
    double? x,
    double? y,
    double? w,
    double? h,
    List<double>? points,
    bool? dashed,
    int? rotation,
  }) =>
      PdfMarkModel(
        type: type,
        page: page,
        x: x ?? this.x,
        y: y ?? this.y,
        w: w ?? this.w,
        h: h ?? this.h,
        points: points ?? this.points,
        text: text,
        color: color,
        fontSize: fontSize,
        dashed: dashed ?? this.dashed,
        opacity: opacity,
        align: align,
        lineSpacing: lineSpacing,
        fillColor: fillColor,
        imageBytes: imageBytes,
        imageWidth: imageWidth,
        imageHeight: imageHeight,
        rotation: rotation ?? this.rotation,
        author: author,
        created: created,
        modified: modified,
        layerName: layerName,
        annotFlags: annotFlags,
        runs: runs,
        uid: uid,
      );

  /* lot 347: the frozen criteria of the Définir par défaut ride a
     mark at its birth, the styled copy keeps everything else, the
     colour, the size of the words and the dash answer the ask.
     Lot 358: the justification, the line spacing, the fill
     colour and the modification date join the ask ( the
     format strip writes them ). */
  PdfMarkModel styled(
          {int? color,
          double? fontSize,
          bool? dashed,
          int? align,
          double? lineSpacing,
          int? fillColor,
          String? modified,
          String? layerName,
          int? annotFlags}) =>
      PdfMarkModel(
        type: type,
        page: page,
        x: x,
        y: y,
        w: w,
        h: h,
        points: points,
        text: text,
        color: color ?? this.color,
        fontSize: fontSize ?? this.fontSize,
        dashed: dashed ?? this.dashed,
        opacity: opacity,
        align: align ?? this.align,
        lineSpacing: lineSpacing ?? this.lineSpacing,
        fillColor: fillColor ?? this.fillColor,
        imageBytes: imageBytes,
        imageWidth: imageWidth,
        imageHeight: imageHeight,
        rotation: rotation,
        author: author,
        created: created,
        modified: modified ?? this.modified,
        layerName: layerName ?? this.layerName,
        annotFlags: annotFlags ?? this.annotFlags,
        runs: runs,
        uid: uid,
      );

  PdfMarkModel moved(double dx, double dy) => withBox(
      x: x + dx,
      y: y + dy,
      /* the freehand and the arrow carry their points: the move
         walks them with the box, the ink never stays behind */
      points: points.isEmpty
          ? points
          : [
              for (var i = 0; i < points.length; i++)
                points[i] + (i.isOdd ? dy : dx)
            ]);

  /* the box padded for the hit test: a finger lands fat around a
     thin line, the tap of the user never misses its mark */
  bool hits(double px, double py) {
    if (!visible || locked) return false;
    const pad = 4.0;
    /* lot 340: a turned frame answers after the inverse turn of
       the point around its centre, the tap lands on the ink the
       painter shows whatever the angle */
    if (rotation != 0 && markRotatable(type)) {
      final p = rotatedPoint(px, py, -rotation, x + w / 2, y + h / 2);
      px = p[0];
      py = p[1];
    }
    if (type == PdfMarkType.line ||
        type == PdfMarkType.arrow ||
        type == PdfMarkType.arrow2) {
      /* the line answers inside its box grown by the padding, the
         ends count as much as the middle */
      return px >= x - pad &&
          px <= x + w + pad &&
          py >= y - pad &&
          py <= y + h + pad;
    }
    if (type == PdfMarkType.freehand || type == PdfMarkType.polygon) {
      /* the freehand answers around any of its points, the mark
         owns only the ink it drew */
      for (var i = 0; i + 1 < points.length; i += 2) {
        if ((px - points[i]).abs() <= pad + kMarkStroke &&
            (py - points[i + 1]).abs() <= pad + kMarkStroke) {
          return true;
        }
      }
      return false;
    }
    return px >= x - pad &&
        px <= x + w + pad &&
        py >= y - pad &&
        py <= y + h + pad;
  }

  /* lot 311: the deep copy of the undo snapshots of the page
     operations: the points walk into a fresh list, a snapshot
     never shares a mutable list with the stage */
  PdfMarkModel cloneMark() => PdfMarkModel(
        type: type,
        page: page,
        x: x,
        y: y,
        w: w,
        h: h,
        points: List.of(points),
        text: text,
        color: color,
        fontSize: fontSize,
        dashed: dashed,
        opacity: opacity,
        align: align,
        lineSpacing: lineSpacing,
        fillColor: fillColor,
        imageBytes: imageBytes,
        imageWidth: imageWidth,
        imageHeight: imageHeight,
        rotation: rotation,
        author: author,
        created: created,
        modified: modified,
        layerName: layerName,
        annotFlags: annotFlags,
        runs: List.of(runs),
        uid: uid,
      );

  /* lot 419: the copy that only walks the uid: the store stamps
     the marks the import read from a file ( they never sat in a
     store ), the rest of the mark stays as it read. */
  PdfMarkModel withUid(int uid) => PdfMarkModel(
        type: type,
        page: page,
        x: x,
        y: y,
        w: w,
        h: h,
        points: points,
        text: text,
        color: color,
        fontSize: fontSize,
        dashed: dashed,
        opacity: opacity,
        align: align,
        lineSpacing: lineSpacing,
        fillColor: fillColor,
        imageBytes: imageBytes,
        imageWidth: imageWidth,
        imageHeight: imageHeight,
        rotation: rotation,
        author: author,
        created: created,
        modified: modified,
        layerName: layerName,
        annotFlags: annotFlags,
        runs: runs,
        uid: uid,
      );
}

/* Un-rotates one mark of the display frame back into the base
   frame of the page: the display turns the page by quarter turns
   ( the rotation the organiser set on the tile ), the marks travel
   with it, the export writes the content of the page in the base
   frame. The arguments give the quarter turns ( 0 to 3, clockwise
   as the Pivot button adds them ) and the size of the BASE frame
   ( the media box of the page once the reader turned it back ). */
PdfMarkModel unrotateMark(PdfMarkModel m, int quarterTurns, double baseW,
    double baseH) {
  final q = quarterTurns % 4;
  if (q == 0) return m;

  /* the four corners of the box walk back to the base frame, the
     new box keeps the smallest square that holds them: the turns
     stay right angles, the box never tilts */
  double x1 = 0, y1 = 0, x2 = 0, y2 = 0;
  for (var i = 0; i < 4; i++) {
    final cx = (i & 1) == 1 ? m.x + m.w : m.x;
    final cy = (i & 2) == 2 ? m.y + m.h : m.y;
    final p = _displayToBase(cx, cy, q, baseW, baseH);
    if (i == 0) {
      x1 = x2 = p[0];
      y1 = y2 = p[1];
    } else {
      if (p[0] < x1) x1 = p[0];
      if (p[0] > x2) x2 = p[0];
      if (p[1] < y1) y1 = p[1];
      if (p[1] > y2) y2 = p[1];
    }
  }

  final points = <double>[];
  for (var i = 0; i + 1 < m.points.length; i += 2) {
    final p =
        _displayToBase(m.points[i], m.points[i + 1], q, baseW, baseH);
    points..add(p[0])..add(p[1]);
  }

  return PdfMarkModel(
    type: m.type,
    page: m.page,
    x: x1,
    y: y1,
    w: x2 - x1,
    h: y2 - y1,
    points: points,
    text: m.text,
    color: m.color,
    fontSize: m.fontSize,
    dashed: m.dashed,
    opacity: m.opacity,
    align: m.align,
    lineSpacing: m.lineSpacing,
    fillColor: m.fillColor,
    imageBytes: m.imageBytes,
    imageWidth: m.imageWidth,
    imageHeight: m.imageHeight,
    rotation: m.rotation,
    author: m.author,
    created: m.created,
    modified: m.modified,
    layerName: m.layerName,
    annotFlags: m.annotFlags,
    runs: m.runs,
    uid: m.uid,
  );
}

/* one point of the display frame back to the base frame: the three
   turns read as the mirror of the three ways a pixel moves when
   the page turns clockwise ( a quarter, a half, three quarters ) */
List<double> _displayToBase(double x, double y, int q, double baseW,
    double baseH) {
  switch (q) {
    case 1:
      /* the page turned one quarter clockwise: the top of the base
         shows at the left of the display */
      return [y, baseH - x];
    case 2:
      return [baseW - x, baseH - y];
    default:
      /* three quarters clockwise: the top of the base shows at
         the right of the display */
      return [baseW - y, x];
  }
}

/* Writes the content stream of the marks of one page: the marks
   arrive in the frame of the BASE page ( x and y from the top left
   corner of the media frame, the caller un-rotated them ), the
   stream writes in the true frame of the PDF ( y from the bottom ),
   the operator names follow the page description language. The
   resources of the stream ( the font LsF and the soft state LsGs )
   live in the stamper, one place for every page. */
String pdfMarkContent(List<PdfMarkModel> marks,
    {required double pageW, required double pageH,
    PdfTextEncoder? encoder}) {
  final out = StringBuffer();
  for (final m in marks) {
    /* the lot 186: the dashed stroke writes its dash array before
       the path and clears it after, the plain stroke stays plain */
    final dash = m.dashed ? '[4 3] 0 d ' : '';
    final dashEnd = m.dashed ? '[] 0 d ' : '';
    switch (m.type) {
      case PdfMarkType.typewriter:
        _writeText(out, m, pageH, encoder);
        break;
      case PdfMarkType.rect:
        /* the rectangle reads the box, the outline runs around it */
        out.write('${_rgbStroke(m.color)}${_n(kMarkStroke)} w $dash'
            '${_n(m.x)} ${_n(pageH - m.y - m.h)} '
            '${_n(m.w)} ${_n(m.h)} re S $dashEnd\n');
        break;
      case PdfMarkType.ellipse:
        /* the ellipse draws four Bézier arcs around the box, the
           constant 0.5523 keeps the arcs round ( the circle magic
           number of the vector tools ) */
        final cx = m.x + m.w / 2, cy = pageH - m.y - m.h / 2;
        final rx = m.w / 2, ry = m.h / 2;
        final kx = rx * 0.5523, ky = ry * 0.5523;
        out.write('${_rgbStroke(m.color)}${_n(kMarkStroke)} w $dash'
            '${_n(cx - rx)} ${_n(cy)} m '
            '${_n(cx - rx)} ${_n(cy + ky)} '
            '${_n(cx - kx)} ${_n(cy + ry)} '
            '${_n(cx)} ${_n(cy + ry)} c '
            '${_n(cx + kx)} ${_n(cy + ry)} '
            '${_n(cx + rx)} ${_n(cy + ky)} '
            '${_n(cx + rx)} ${_n(cy)} c '
            '${_n(cx + rx)} ${_n(cy - ky)} '
            '${_n(cx + kx)} ${_n(cy - ry)} '
            '${_n(cx)} ${_n(cy - ry)} c '
            '${_n(cx - kx)} ${_n(cy - ry)} '
            '${_n(cx - rx)} ${_n(cy - ky)} '
            '${_n(cx - rx)} ${_n(cy)} c S${m.dashed ? ' [] 0 d' : ''}\n');
        break;
      case PdfMarkType.line:
        /* the line runs its two ends when the drag kept them (
           the snap of the lot 177 walks its points ), the plain
           box keeps its old diagonal */
        if (m.points.length >= 4) {
          out.write('${_rgbStroke(m.color)}${_n(kMarkStroke)} w 1 J $dash'
              '${_n(m.points[0])} ${_n(pageH - m.points[1])} m '
              '${_n(m.points[2])} ${_n(pageH - m.points[3])} l S $dashEnd\n');
        } else {
          /* the line runs from the top left corner of the box to the
             bottom right one, the round caps close it politely */
          out.write('${_rgbStroke(m.color)}${_n(kMarkStroke)} w 1 J $dash'
              '${_n(m.x)} ${_n(pageH - m.y - m.h)} m '
              '${_n(m.x + m.w)} ${_n(pageH - m.y)} l S $dashEnd\n');
        }
        break;
      case PdfMarkType.arrow:
        /* the arrow ( lot 174 ) runs its two ends tail to head,
           the filled triangle of the head closes the run, the
           points travel through the un-rotation like the ink */
        if (m.points.length < 4) break;
        final ax = m.points[2] - m.points[0];
        final ay = m.points[3] - m.points[1];
        final run = math.sqrt(ax * ax + ay * ay);
        if (run < 1) break;
        const head = 10.0;
        final ux = ax / run, uy = ay / run;
        final bx = m.points[2] - ux * head, by = m.points[3] - uy * head;
        final nx = -uy * head * 0.4, ny = ux * head * 0.4;
        out.write('${_rgbStroke(m.color)}${_rgbFill(m.color)}'
            '${_n(kMarkStroke)} w 1 J $dash'
            '${_n(m.points[0])} ${_n(pageH - m.points[1])} m '
            '${_n(m.points[2])} ${_n(pageH - m.points[3])} l S $dashEnd'
            '${_n(m.points[2])} ${_n(pageH - m.points[3])} m '
            '${_n(bx + nx)} ${_n(pageH - by - ny)} l '
            '${_n(bx - nx)} ${_n(pageH - by + ny)} l '
            'f\n');
        break;
      case PdfMarkType.arrow2:
        /* the double arrow ( lot 186 ): the same run with a filled
           head on BOTH ends */
        if (m.points.length < 4) break;
        final ax = m.points[2] - m.points[0];
        final ay = m.points[3] - m.points[1];
        final run = math.sqrt(ax * ax + ay * ay);
        if (run < 1) break;
        const head = 10.0;
        final ux = ax / run, uy = ay / run;
        /* the head at the tip, pointing along the run */
        var bx = m.points[2] - ux * head, by = m.points[3] - uy * head;
        var nx = -uy * head * 0.4, ny = ux * head * 0.4;
        final headTip = '${_n(bx + nx)} ${_n(pageH - by - ny)} l '
            '${_n(bx - nx)} ${_n(pageH - by + ny)} l f ';
        /* the head at the tail, pointing against the run */
        bx = m.points[0] + ux * head;
        by = m.points[1] + uy * head;
        final headTail = '${_n(bx - nx)} ${_n(pageH - by + ny)} l '
            '${_n(bx + nx)} ${_n(pageH - by - ny)} l f ';
        out.write('${_rgbStroke(m.color)}${_rgbFill(m.color)}'
            '${_n(kMarkStroke)} w 1 J $dash'
            '${_n(m.points[0])} ${_n(pageH - m.points[1])} m '
            '${_n(m.points[2])} ${_n(pageH - m.points[3])} l S $dashEnd'
            '${_n(m.points[2])} ${_n(pageH - m.points[3])} m $headTip'
            '${_n(m.points[0])} ${_n(pageH - m.points[1])} m $headTail\n');
        break;
      case PdfMarkType.highlight:
        /* the highlight paints a soft wash over the text: the
           state LsGs multiplies the pixels under it, the colour
           keeps the reading possible */
        out.write('q /LsGs gs ${_rgbFill(m.color)} '
            '${_n(m.x)} ${_n(pageH - m.y - m.h)} '
            '${_n(m.w)} ${_n(m.h)} re f Q\n');
        break;
      case PdfMarkType.freehand:
      case PdfMarkType.polygon:
        /* the freehand joins its points, the round caps and joins
           keep the line smooth at every corner; the polygon of the
           lot 186 closes its run with h before the stroke */
        if (m.points.length < 4) break;
        final close = m.type == PdfMarkType.polygon ? 'h ' : '';
        out.write('${_rgbStroke(m.color)}${_n(kMarkStroke)} w 1 J 1 j $dash'
            '${_n(m.points[0])} ${_n(pageH - m.points[1])} m ');
        for (var i = 2; i + 1 < m.points.length; i += 2) {
          out.write('${_n(m.points[i])} '
              '${_n(pageH - m.points[i + 1])} l ');
        }
        out.write('${close}S $dashEnd\n');
        break;
      case PdfMarkType.cloud:
        /* the cloud ( lot 186 ) draws the same scalloped run as the
           painter, closed on itself */
        final pts = cloudPoints(m.x, m.y, m.w, m.h);
        out.write('${_rgbStroke(m.color)}${_n(kMarkStroke)} w 1 J 1 j $dash'
            '${_n(pts[0])} ${_n(pageH - pts[1])} m ');
        for (var i = 2; i + 1 < pts.length; i += 2) {
          out.write('${_n(pts[i])} ${_n(pageH - pts[i + 1])} l ');
        }
        out.write('h S $dashEnd\n');
        break;
      case PdfMarkType.stamp:
        /* the stamp ( lot 186 ): the frame around the box and the
           text inside it, written by the same text operator as the
           plain text marks */
        out.write('${_rgbStroke(m.color)}${_n(kMarkStroke)} w $dash'
            '${_n(m.x)} ${_n(pageH - m.y - m.h)} '
            '${_n(m.w)} ${_n(m.h)} re S $dashEnd\n');
        if (m.text.isNotEmpty) {
          _writeText(
              out,
              PdfMarkModel(
                  type: PdfMarkType.typewriter,
                  page: m.page,
                  x: m.x + 4,
                  y: m.y + (m.h - m.fontSize) / 2,
                  text: m.text,
                  color: m.color,
                  fontSize: m.fontSize),
              pageH,
              encoder);
        }
        break;
      case PdfMarkType.image:
        /* the native Stamp annotation paints the JPEG; the legacy
           page content stream stays without a second decoder. */
        break;
      case PdfMarkType.redact:
        /* the redaction ( lot 176 ) paints its box in an opaque
           black: no wash, no soft state, the export rasterises
           its page and the text under it never reads again */
        out.write('0 0 0 rg '
            '${_n(m.x)} ${_n(pageH - m.y - m.h)} '
            '${_n(m.w)} ${_n(m.h)} re f\n');
        break;
    }
  }
  return out.toString();
}

/* The text of one mark: the font and the size of the run, the
   colour of the fill, the lines of the text walk down from the
   corner, the accents travel in the Windows ANSI bytes ( the base
   fonts read one byte per glyph, the ligatures of the French read
   as their CP1252 code ). The encoder of the lot 173 splits the
   lines into runs: the pure Latin lines keep their single
   Helvetica run ( the stream reads the same as before ), the
   lines of the other scripts walk their runs one after another (
   every run picks its font, the glyphs travel in the hex strings,
   the position walks behind each run the width of its glyphs ). */
void _writeText(StringBuffer out, PdfMarkModel m, double pageH,
    PdfTextEncoder? encoder) {
  if (m.text.isEmpty) return;
  final lines = encoder == null
      ? [for (final line in m.text.split('\n')) PdfTextLine(
          [if (line.isNotEmpty)
            PdfTextPiece.helvetica(line, 0)])]
      : encoder.encode(m.text);
  /* the lines walk down from the top of the box, the leading keeps
     a third of the size between them */
  final leading = m.fontSize * 1.35;
  final baseline =
      pageH - m.y - m.fontSize * 0.8;
  out.write('BT /LsF ${_n(m.fontSize)} Tf ${_rgbFill(m.color)} '
      '${_n(leading)} TL '
      '${_n(m.x)} ${_n(baseline)} Td\n');
  /* the font of the seat starts as the Helvetica of the header: a
     run only writes its font when the previous run changed it */
  var seat = 'LsF';
  for (var i = 0; i < lines.length; i++) {
    var lead = '';
    if (i > 0) {
      if (lines[i].pieces.isEmpty) {
        /* the empty lines keep their seat: the line break walks
           down even when nothing draws */
        out.write('T*\n');
        continue;
      }
      lead = 'T* ';
    }
    for (final piece in lines[i].pieces) {
      if (piece.fontKey == null) {
        if (seat != 'LsF') {
          out.write('/LsF ${_n(m.fontSize)} Tf ');
          seat = 'LsF';
        }
        out.write('$lead(${_pdfText(piece.latin)}) Tj\n');
        lead = '';
      } else {
        final name = pdfFontResourceName(piece.fontKey!);
        if (seat != name) {
          out.write('/$name ${_n(m.fontSize)} Tf ');
          seat = name;
        }
        out.write('$lead${_hexGids(piece.gids)} Tj\n');
        lead = '';
      }
    }
  }
  out.write('ET\n');
}

/* the glyphs of one run as the hex string of the stream: every
   glyph reads as its four hex digits, the Identity-H mapping of
   the embedded fonts walks the ids as they are */
String _hexGids(List<int> gids) {
  final out = StringBuffer('<');
  for (final gid in gids) {
    out.write(gid.toRadixString(16).padLeft(4, '0'));
  }
  out.write('>');
  return out.toString();
}

/* one text to the literal string of the stream: the reserved
   characters escape, the letters outside the plain ASCII turn
   into their Windows ANSI byte in octal, the marks never break
   the syntax of the page */
String _pdfText(String s) {
  final out = StringBuffer();
  for (final code in s.runes) {
    if (code == 0x28 || code == 0x29 || code == 0x5c) {
      out.write('\\${String.fromCharCode(code)}');
    } else if (code >= 0x20 && code <= 0x7e) {
      out.write(String.fromCharCode(code));
    } else {
      final byte = _cp1252(code);
      if (byte >= 0) {
        out.write('\\${byte.toRadixString(8).padLeft(3, '0')}');
      }
      /* the letters outside the Windows ANSI page drop: the
         stream never writes a glyph the base font cannot show */
    }
  }
  return out.toString();
}

/* one character to its Windows ANSI byte: the shared map lives in
   the fonts of the lot 173, the stream keeps its single source */
int _cp1252(int code) => pdfCp1252(code);

/* the colour of the fill: three numbers from 0 to 1, the operator
   rg of the page language */
String _rgbFill(int color) =>
    '${_c((color >> 16) & 0xff)} ${_c((color >> 8) & 0xff)} '
    '${_c(color & 0xff)} rg ';

/* the colour of the stroke: the operator RG */
String _rgbStroke(int color) =>
    '${_c((color >> 16) & 0xff)} ${_c((color >> 8) & 0xff)} '
    '${_c(color & 0xff)} RG ';

/* three decimals read clean in the stream, the eye never tells
   the difference at the screen */
double _c(int v) => (v / 255.0 * 1000).round() / 1000;

/* Lot 302: the quarter turn of a flat x y list in a w x h space,
   the display frame of the editor ( y runs down ): k = 1 turns the
   space a quarter clockwise ( the /Rotate 90 of a page ), k = 2 a
   half turn, k = 3 a quarter anticlockwise. The points run in
   pairs, the odd lengths read unchanged. */
List<double> turnPoints(List<double> pts, int k, double w, double h) {
  final n = ((k % 4) + 4) % 4;
  if (n == 0 || pts.length < 2) return pts;
  final out = List<double>.filled(pts.length, 0);
  for (var i = 0; i + 1 < pts.length; i += 2) {
    final x = pts[i];
    final y = pts[i + 1];
    if (n == 1) {
      out[i] = h - y;
      out[i + 1] = x;
    } else if (n == 2) {
      out[i] = w - x;
      out[i + 1] = h - y;
    } else {
      out[i] = y;
      out[i + 1] = w - x;
    }
  }
  return out;
}

/* Lot 302: the same turn for a whole mark: the box walks through
   the turn of its two opposite corners ( the axis aligned result
   keeps its sides on the grid ), the freehand, the polygon and
   the line keep the turn of every point. The metadata, the text,
   the colour and the dash ride along unchanged: only the geometry
   of the display moves. */
PdfMarkModel turnMark(PdfMarkModel m, int k, double w, double h) {
  final n = ((k % 4) + 4) % 4;
  if (n == 0) return m;
  final c = turnPoints([m.x, m.y, m.x + m.w, m.y + m.h], n, w, h);
  final x0 = c[0] < c[2] ? c[0] : c[2];
  final x1 = c[0] < c[2] ? c[2] : c[0];
  final y0 = c[1] < c[3] ? c[1] : c[3];
  final y1 = c[1] < c[3] ? c[3] : c[1];
  return PdfMarkModel(
    type: m.type,
    page: m.page,
    x: x0,
    y: y0,
    w: x1 - x0,
    h: y1 - y0,
    points: turnPoints(m.points, n, w, h),
    text: m.text,
    color: m.color,
    fontSize: m.fontSize,
    dashed: m.dashed,
    opacity: m.opacity,
    align: m.align,
    lineSpacing: m.lineSpacing,
    fillColor: m.fillColor,
    imageBytes: m.imageBytes,
    imageWidth: m.imageWidth,
    imageHeight: m.imageHeight,
    rotation: m.rotation,
    author: m.author,
    created: m.created,
    modified: m.modified,
    layerName: m.layerName,
    annotFlags: m.annotFlags,
    runs: m.runs,
    uid: m.uid,
  );
}

/* lot 353: the four opacity steps of the ribbon button, one tap
   walks the next step, the cycle closes on the full paint */
const List<double> kOpacitySteps = [1.0, 0.75, 0.5, 0.25];

/// The next opacity of the cycle of the ribbon ( pure, the
/// store and the tests share it ): a wild imported value walks
/// back to the full paint first.
double nextOpacity(double v) {
  final i = kOpacitySteps.indexOf(v);
  return kOpacitySteps[(i + 1) % kOpacitySteps.length];
}

/* one number of the stream: two decimals read clean, the whole
   numbers drop their tail, the stream stays short */
String _n(double v) {
  final r = (v * 100).round() / 100.0;
  /* the whole numbers drop the tail of the double: the stream
     reads "10" where Dart answers "10.0" */
  return r == r.truncate() ? r.truncate().toString() : r.toString();
}
