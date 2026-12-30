/* Lot 287: from the editing model of the v2 overlay ( PdfMarkModel,
   the display points of the page, y down ) to the native annotation
   of the file ( ISO 32000-1, PDF page coordinates, y up, the /Rect
   order [ left bottom right top ] ) with its standard metadata and
   its appearance stream: the stamper writes the result, every reader
   then lists, selects, moves and edits the object, and the author
   and the dates travel with it. Pure, the tests walk it.
    */

import 'dart:typed_data';

import 'pdf_annot_meta.dart';
import 'mark_runs.dart';
import 'package:lestang_outils/pdf_editor/model/comment_threads.dart' show
    PdfCommentThread;
import 'package:lestang_outils/pdf_editor/model/comment_thread_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart'
    show readAnnotSeats;
import 'pdf_marks.dart';

/* Lot 312: the escape of the styled runs lives in mark_runs.dart,
   the export keeps the same surface for the callers of old ( the
   directive sits with the imports, Dart wants them first ). */
export 'mark_runs.dart' show xmlEscape;

/// 0xAARRGGBB ( the alpha is dropped, the marks wear ARGB ) to
/// the /C array [ r g b ] of the file ( 0..1 ).
List<double> annotRgb(int color) => [
      ((color >> 16) & 0xff) / 255.0,
      ((color >> 8) & 0xff) / 255.0,
      (color & 0xff) / 255.0,
    ];

/// Flips one y from the display frame ( y down ) to the PDF frame
/// ( y up ).
double flipY(double y, double pageH) => pageH - y;

/// The /QuadPoints of one box: four corners in PDF page
/// coordinates ( the text markup annotations ).
List<double> quadOf(double x, double y, double w, double h, double pageH) => [
      x, flipY(y, pageH),
      x + w, flipY(y, pageH),
      x, flipY(y + h, pageH),
      x + w, flipY(y + h, pageH),
    ];

/// The flat run of points flipped to the PDF frame.
List<double> flipPoints(List<double> pts, double pageH) => [
      for (var i = 0; i + 1 < pts.length; i += 2)
        ...[pts[i], flipY(pts[i + 1], pageH)],
    ];

/// The /Rect of a run of points, grown by the stroke so a flat
/// line still owns a box.
List<double> rectOfPoints(List<double> pts, double pageH) {
  var x0 = pts[0], y0 = pts[1], x1 = pts[0], y1 = pts[1];
  for (var i = 2; i + 1 < pts.length; i += 2) {
    if (pts[i] < x0) x0 = pts[i];
    if (pts[i] > x1) x1 = pts[i];
    if (pts[i + 1] < y0) y0 = pts[i + 1];
    if (pts[i + 1] > y1) y1 = pts[i + 1];
  }
  const pad = 2.0;
  return [
    x0 - pad,
    flipY(y1 + pad, pageH),
    x1 + pad,
    flipY(y0 - pad, pageH),
  ];
}

/* Lot 300: the /RC rich contents of a text mark, the XHTML body
   the readers of Foxit and PDF-XChange parse back ( the same
   words as /Contents, wrapped the way they expect ), and the
   /DS default style that travels with it. Lot 312: the escape
   and the walks of the styled runs live in mark_runs.dart, the
   export keeps the same surface for the callers of old. */

/* The point size of the styles writes like Foxit: no trailing
   .0 on a whole number ( 12pt, never 12.0pt ). */
String _pt(double v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

String richContentsOf(String text, double fontSize, int color) =>
    '<?xml version="1.0"?><body '
    'xmlns="http://www.w3.org/1999/xhtml" '
    'xmlns:xfa="http://www.xfa.org/schema/xfa-data/1.0/" '
    'xfa:spec="2.0.2"><p dir="ltr"><span '
    "style=\"text-align:left;font-size:${_pt(fontSize)}pt;"
    'color:#${(color & 0xffffff).toRadixString(16).padLeft(6, '0')}">'
    '${xmlEscape(text)}</span></p></body>';

String defaultStyleOf(double fontSize, int color,
        {double lineSpacing = 1.0}) =>
    "font-family:'Segoe UI',sans-serif; "
    'font-size:${_pt(fontSize)}pt; '
    'color:#${(color & 0xffffff).toRadixString(16).padLeft(6, '0')}'
    /* lot 358: the line height of the paragraph rides the same
       /DS, the import reads it back */
    '${lineSpacing != 1.0 ? ' line-height:${_pt(lineSpacing)}' : ''}';

/* lot 312: the point size of the /DS default style of a reader
   ( Foxit and PDF-XChange stamp it, our own save writes it ):
   the mark reads the size its author chose, a missing or broken
   declaration answers null and the caller keeps its default. */
double? _fsOfDefaultStyle(String? ds) {
  if (ds == null) return null;
  final m = RegExp(r'font-size:\s*([0-9]+(?:\.[0-9]+)?)pt?')
      .firstMatch(ds.toLowerCase());
  final v = m == null ? null : double.tryParse(m[1]!);
  return v == null || v <= 0 ? null : v;
}

/// One native annotation from one mark of the overlay. [pageW] and
/// [pageH] are the size of the page in points ( the worker's open
/// answer ), [meta] the fallback metadata bundle: a mark that
/// already wears its own author and dates keeps them, [subject]
/// the /Subj label of the tool ( the localized name the caller
/// hands, the module stays pure of the glossary ).
PdfAnnot annotFromMark(
  PdfMarkModel m, {
  required double pageW,
  required double pageH,
  AnnotMeta? meta,
  String? subject,
  int rotate = 0,
  List<double> origin = const [0, 0],
  PdfCommentThread? thread,
}) {
  /* Lot 302: the page wears /Rotate: the mark lives in the turned
     display ( the frame the overlay draws on, pdfium already
     applied the turn to the sizes of the worker ), the native
     annotation has to land in the unrotated user space of the
     file. The mark walks back through the inverse quarter turn,
     the sides of the user space swap when the turn is a quarter.
     [pageW] and [pageH] are the DISPLAY sizes. Lot 306: [origin]
     is the low corner of the box the viewer shows ( the CropBox
     the sizes come from ), the pages drawn off the zero corner
     translate their annotations into the true user space. */
  final r = ((rotate % 360) + 360) % 360;
  if (r != 0 && r % 90 == 0 && pageW > 0 && pageH > 0) {
    final userW = r == 90 || r == 270 ? pageH : pageW;
    final userH = r == 90 || r == 270 ? pageW : pageH;
    /* lot 340: the quarter turn of the page walks the frame only,
       the angle of the handle rides as is: the viewer turns the
       appearance of the annot back at the draw */
    return _annotFromMark(
        turnMark(m, (4 - r ~/ 90) % 4, pageW, pageH)
            .withBox(rotation: m.rotation),
        pageW: userW,
        pageH: userH,
        meta: meta,
        subject: subject,
        origin: origin,
        thread: thread);
  }
  return _annotFromMark(m,
      pageW: pageW,
      pageH: pageH,
      meta: meta,
      subject: subject,
      origin: origin,
      thread: thread);
}

PdfAnnot _annotFromMark(
  PdfMarkModel m, {
  required double pageW,
  required double pageH,
  AnnotMeta? meta,
  String? subject,
  List<double> origin = const [0, 0],
  PdfCommentThread? thread,
}) {
  final mt = meta ?? annotMeta();
  final color = annotRgb(m.color);
  /* Lot 306: every x and y below already walked into the frame of
     the PDF ( the y flipped from the bottom ), the corner of the
     box translates them the last step into the true user space:
     the x gains the low x of the box, the y its low y */
  final ox = origin.isNotEmpty ? origin[0] : 0.0;
  final oy = origin.length > 1 ? origin[1] : 0.0;
  List<double> toUser(List<double> flat) => [
        for (var i = 0; i + 1 < flat.length; i += 2)
          ...[flat[i] + ox, flat[i + 1] + oy],
      ];
  /* lot 340: the turned frames answer the axis aligned box of
     their rotated corners as /Rect, the upright frame rides
     inside the appearance of the stamper */
  final turned = m.rotation != 0 && markRotatable(m.type);
  List<double> markRect(PdfMarkModel mk) {
    if (mk.rotation != 0 && markRotatable(mk.type)) {
      final bb = markAabb(mk);
      return toUser(
          [bb[0], flipY(bb[3], pageH), bb[2], flipY(bb[1], pageH)]);
    }
    return toUser([
      mk.x,
      flipY(mk.y + mk.h, pageH),
      mk.x + mk.w,
      flipY(mk.y, pageH),
    ]);
  }

  final rect = markRect(m);
  PdfAnnot base(
    PdfAnnotSubtype st, {
    List<double>? rectOverride,
    String contents = '',
    List<double>? quadPoints,
    List<double>? vertices,
    List<List<double>>? inkList,
    List<double>? line,
    List<String>? lineEnds,
    List<int>? imageBytes,
    int imageWidth = 0,
    int imageHeight = 0,
  }) {
    /* lot 420: the root message of a thread rides the annotation of
       its object ( the standard /Contents, /T, the dates, the
       review state and the lock, the private /LThread ), the words
       of a text box keep their own /Contents and the thread keeps
       its own in the private root */
    final root = thread == null ? null : pdfThreadRootOf(thread);
    return PdfAnnot(
      subtype: st,
      page: m.page,
      rect: rectOverride ?? rect,
      /* the words of the thread root win over the words the mark
         carried while the panel writes into /Contents ( an edited
         comment lands in the file, a stale copy never answers ) */
      contents: root != null && root.inContents ? root.text : contents,
      author: m.author != null && m.author!.isNotEmpty
          ? m.author
          : (mt.author.isEmpty ? null : mt.author),
      modified: m.modified ?? mt.modified,
      created: m.created ?? mt.created,
      nm: root?.nm ?? newAnnotNm(),
      subj: subject,
      layerName: m.layerName.isEmpty ? null : m.layerName,
      richContents: m.type == PdfMarkType.typewriter &&
              (m.text.isNotEmpty || m.runs.isNotEmpty)
          ? (m.runs.isNotEmpty
              /* lot 312: the styled runs answer, one span per
                 fragment; the plain words keep the walk of the
                 lot 300 */
              ? richContentsOfRuns(m.runs, m.fontSize, m.color)
              : richContentsOf(m.text, m.fontSize, m.color))
          : null,
      defaultStyle:
          m.type == PdfMarkType.typewriter ? defaultStyleOf(m.fontSize, m.color,
              lineSpacing: m.lineSpacing) : null,
      /* lot 312: the styled fragments ride along as plain maps
         ( the shape of PdfMarkRun.toMap ), the appearance of the
         stamper draws them run by run */
      runs: m.type == PdfMarkType.typewriter ? runsToMaps(m.runs) : null,
      /* lot 310: the typewriter wears the intent of the readers,
         Foxit and PDF-XChange stamp the same /IT on their own */
      intent: m.type == PdfMarkType.typewriter
          ? 'FreeTextTypewriter'
          : (m.type == PdfMarkType.arrow || m.type == PdfMarkType.arrow2
              ? 'LineArrow'
              : null),
      color: color,
      flags: m.annotFlags | (root != null && root.locked ? 128 : 0),
      stateModel: root == null || root.state == null ? null : kPdfReviewStateModel,
      state: root?.state,
      hasThread: root != null,
      threadRoot: root != null && !root.inContents && root.text.isNotEmpty
          ? root.text
          : null,
      threadMarked: root?.marked ?? false,
      imageBytes: imageBytes,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      rotation: turned ? m.rotation : 0,
      /* lot 351: the opacity of the mark rides as /CA, a full
         paint answers null ( the readers keep their default ) */
      opacity: m.opacity < 1.0 ? m.opacity : null,      /* lot 358: the justification /Q of the typewriter and the
         interior /IC of the shapes ride along */
      align: m.type == PdfMarkType.typewriter && m.align != 0
          ? m.align
          : null,
      interior:
          (m.type == PdfMarkType.rect || m.type == PdfMarkType.ellipse) &&
                  m.fillColor != null
              ? annotRgb(m.fillColor!)
              : null,

      quadPoints: quadPoints,
      vertices: vertices,
      inkList: inkList,
      line: line,
      lineEnds: lineEnds,
    );
  }

  switch (m.type) {
    case PdfMarkType.typewriter:
      final tw = m.w < 40 ? 40.0 : m.w;
      final th = m.h < m.fontSize * 1.35 ? m.fontSize * 1.35 : m.h;
      return base(PdfAnnotSubtype.freeText,
          rectOverride: markRect(m.withBox(w: tw, h: th)),
          /* lot 312: the plain words stay the /Contents, the runs
             answer the styles only, an empty text with runs never
             writes a silent annotation */
          contents: m.text.isNotEmpty ? m.text : plainTextOfRuns(m.runs));
    case PdfMarkType.rect:
      return base(PdfAnnotSubtype.square);
    case PdfMarkType.ellipse:
      return base(PdfAnnotSubtype.circle);
    case PdfMarkType.line:
    case PdfMarkType.arrow:
    case PdfMarkType.arrow2:
      final pts = m.points.length >= 4
          ? m.points
          : [m.x, m.y, m.x + m.w, m.y + m.h];
      return base(
        PdfAnnotSubtype.line,
        rectOverride: toUser(rectOfPoints(pts, pageH)),
        line: toUser(flipPoints(pts, pageH)),
        lineEnds: m.type == PdfMarkType.arrow
            ? ['None', 'OpenArrow']
            : m.type == PdfMarkType.arrow2
                ? ['OpenArrow', 'OpenArrow']
                : null,
      );
    case PdfMarkType.highlight:
      return base(PdfAnnotSubtype.highlight,
          quadPoints: toUser(quadOf(m.x, m.y, m.w, m.h, pageH)));
    case PdfMarkType.redact:
      return base(PdfAnnotSubtype.redact);
    case PdfMarkType.freehand:
      return base(PdfAnnotSubtype.ink,
          inkList: [toUser(flipPoints(m.points, pageH))]);
    case PdfMarkType.polygon:
      return base(PdfAnnotSubtype.polygon,
          vertices: toUser(flipPoints(m.points, pageH)));
    case PdfMarkType.cloud:
      return base(PdfAnnotSubtype.polygon,
          vertices:
              toUser(flipPoints(cloudPoints(m.x, m.y, m.w, m.h), pageH)));
    case PdfMarkType.image:
      return base(PdfAnnotSubtype.stamp, contents: m.text,
          imageBytes: m.imageBytes,
          imageWidth: m.imageWidth,
          imageHeight: m.imageHeight);
    case PdfMarkType.stamp:
      return base(PdfAnnotSubtype.stamp, contents: m.text);
  }
}

/* Lot 298: the inverse of [annotFromMark]: one annotation a
   third party wrote ( PDF-XChange and friends ) walks back into
   the editing model of the overlay, so its objects answer the
   selection, the move, the resize and the info dialog. Null for
   the kinds the overlay does not wear ( links, popups, the text
   markups the editor does not draw ). */
PdfMarkModel? markFromAnnot(PdfAnnot a,
    {required double pageH,
    double pageW = 0,
    int rotate = 0,
    List<double> origin = const [0, 0]}) {
  /* lot 352: the state annots of the review ( /Marked,
     /Accepted ... ) never become marks: no parasite object on
     the page, they stay third party and the save keeps them
     alive. Lot 420: the STATES of a real markup stay on their
     markup ( a highlight judged in Acrobat is a highlight, the
     thread of its comments reads its /State ), only the bare
     /Text state annots stay out */
  if (a.stateModel != null && a.subtype == PdfAnnotSubtype.text) {
    return null;
  }
  /* lot 420: a reply of a thread ( /IRT and /RT, ISO 32000-1,
     12.5.6.2 ) is a message of its thread, never an object of the
     page: the panel shows it inside the thread, the save writes
     it back from there, the stage never draws it twice */
  if (a.replyType != null) return null;
  /* Lot 302: the page wears /Rotate: the raw walk below reads the
     annotation in the unrotated user space, the quarter turn of
     [rotate] brings the result into the display frame of the
     editor. [pageW] and [pageH] are the DISPLAY sizes, the user
     space swaps its sides when the turn is a quarter. Without a
     width ( the old callers and the tests ) the plain flip of the
     axis stands, the pages without rotation read the same. Lot
     306: [origin] walks the corner of the box out first, the
     display frame of the editor starts at its zero corner. */
  final r = ((rotate % 360) + 360) % 360;
  if (r == 0 || pageW <= 0 || r % 90 != 0) {
    return _markFromAnnot(a, pageH: pageH, origin: origin);
  }
  final userW = r == 90 || r == 270 ? pageH : pageW;
  final userH = r == 90 || r == 270 ? pageW : pageH;
  final m = _markFromAnnot(a, pageH: userH, origin: origin);
  if (m == null) return null;
  final turned = turnMark(m, r ~/ 90, userW, userH);
  /* lot 340: the angle of the handle rides as is through the
     quarter turn of the page */
  return turned;
}

PdfMarkModel? _markFromAnnot(PdfAnnot a,
    {required double pageH, List<double> origin = const [0, 0]}) {
  /* Lot 306: the x of the user space drops the low x of the box,
     the y keeps its flip and gains the low y: the walk mirrors
     [annotFromMark], the corner rides on both sides of the y */
  final ox = origin.isNotEmpty ? origin[0] : 0.0;
  final oy = origin.length > 1 ? origin[1] : 0.0;
  List<double> fromUser(List<double> flat) => [
        for (var i = 0; i + 1 < flat.length; i += 2)
          ...[flat[i] - ox, flat[i + 1] + oy],
      ];
  final x = a.rect[0] - ox;
  final y = flipY(a.rect[3], pageH) + oy;
  final w = a.rect[2] - a.rect[0];
  final h = a.rect[3] - a.rect[1];
  /* lot 340: the /Rotation ( ours, the one of Foxit, the /Rotate
     of Adobe ) rides back as the angle of the handle, the
     upright frame solves centred on the box of the file; the
     kinds without a frame keep their plain box, an angle of the
     wild writers never breaks them */
  final framed = a.subtype == PdfAnnotSubtype.freeText ||
      a.subtype == PdfAnnotSubtype.square ||
      a.subtype == PdfAnnotSubtype.circle ||
      a.subtype == PdfAnnotSubtype.stamp;
  final rot = a.rotation == 0 || !framed ? 0 : norm360(a.rotation);
  /* lot 351: the /CA of the third party rides back into the
     mark, the wild values clamp into 0..1 */
  final op = a.opacity == null ? 1.0 : a.opacity!.clamp(0.0, 1.0);
  var fx = x, fy = y, fw = w, fh = h;
  if (rot != 0) {
    final u = unrotatedFrameOf([x, y, x + w, y + h], rot);
    fx = u[0];
    fy = u[1];
    fw = u[2];
    fh = u[3];
  }
  var color = 0xffdc2626;
  final c = a.color;
  if (c != null && c.length == 3) {
    color = 0xff000000 |
        ((c[0].clamp(0, 1) * 255).round() << 16) |
        ((c[1].clamp(0, 1) * 255).round() << 8) |
        (c[2].clamp(0, 1) * 255).round();
  }
  PdfMarkModel base(PdfMarkType type,
      {String text = '',
      List<double> points = const [],
      double fontSize = 14,
      List<PdfMarkRun> runs = const [],
      List<int>? imageBytes,
      int imageWidth = 0,
      int imageHeight = 0}) =>
      PdfMarkModel(
        type: type,
        page: a.page,
        x: fx,
        y: fy,
        w: fw,
        h: fh,
        rotation: rot,
        opacity: op,        align: a.align == null || a.align! < 0 || a.align! > 2
            ? 0
            : a.align!,
        lineSpacing:
            lineHeightOfDefaultStyle(a.defaultStyle) ?? 1.0,
        fillColor: a.interior == null || a.interior!.length != 3
            ? null
            : 0xff000000 |
                ((a.interior![0].clamp(0, 1) * 255).round() << 16) |
                ((a.interior![1].clamp(0, 1) * 255).round() << 8) |
                (a.interior![2].clamp(0, 1) * 255).round(),

        points: points,
        text: text,
        color: color,
        fontSize: fontSize,
        author: a.author,
        created: a.created,
        modified: a.modified,
        layerName: a.layerName ?? '',
        annotFlags: a.flags,
        runs: runs,
        imageBytes: imageBytes,
        imageWidth: imageWidth,
        imageHeight: imageHeight,
      );
  switch (a.subtype) {
    case PdfAnnotSubtype.freeText:
      /* lot 312: the rich contents of the readers walk back into
         the runs ( a broken body answers null, the plain words
         of /Contents keep the text ), the /DS default style
         answers the size of the mark, the words keep the size
         their author chose */
      return base(PdfMarkType.typewriter,
          text: a.contents,
          fontSize: _fsOfDefaultStyle(a.defaultStyle) ?? 14,
          runs: runsFromRichContents(a.richContents) ?? const []);
    case PdfAnnotSubtype.square:
      return base(PdfMarkType.rect);
    case PdfAnnotSubtype.circle:
      return base(PdfMarkType.ellipse);
    case PdfAnnotSubtype.line:
      final l = a.line;
      final pts = l != null && l.length == 4
          ? [
              l[0] - ox,
              flipY(l[1], pageH) + oy,
              l[2] - ox,
              flipY(l[3], pageH) + oy
            ]
          : [x, y + h, x + w, y];
      final le = a.lineEnds;
      final kind = le == null
          ? PdfMarkType.line
          : le.every((e) => e == 'OpenArrow')
              ? PdfMarkType.arrow2
              : le.contains('OpenArrow')
                  ? PdfMarkType.arrow
                  : PdfMarkType.line;
      return base(kind, points: pts);
    case PdfAnnotSubtype.highlight:
      return base(PdfMarkType.highlight, fontSize: a.rect[3] - a.rect[1]);
    case PdfAnnotSubtype.ink:
      final stroke = a.inkList == null || a.inkList!.isEmpty
          ? const <double>[]
          : a.inkList![0];
      return base(PdfMarkType.freehand,
          points: fromUser(flipPoints(stroke, pageH)));
    case PdfAnnotSubtype.polygon:
      return base(PdfMarkType.polygon,
          points: fromUser(flipPoints(a.vertices ?? const [], pageH)));
    case PdfAnnotSubtype.redact:
      return base(PdfMarkType.redact);
    case PdfAnnotSubtype.stamp:
      if (a.imageBytes != null &&
          a.imageBytes!.isNotEmpty &&
          a.imageWidth > 0 &&
          a.imageHeight > 0) {
        return base(PdfMarkType.image,
            imageBytes: a.imageBytes,
            imageWidth: a.imageWidth,
            imageHeight: a.imageHeight);
      }
      return base(PdfMarkType.stamp, text: a.contents);
    default:
      return null;
  }
}

/// The annotations of a whole mark list: [sizes] holds the width and
/// height of every page in points ( the worker's open answer ), a
/// mark whose page has no size is skipped. [author] and [now] are
/// the fallback metadata of the marks that wear none.
List<PdfAnnot> annotsFromMarks(
  List<PdfMarkModel> marks,
  List<List<double>> sizes, {
  String? author,
  DateTime? now,
  String Function(PdfMarkType)? subjectOf,
  List<int>? rotations,
  List<List<double>>? origins,
  List<PdfCommentThread> threads = const [],
}) {
  final meta = annotMeta(author: author, now: now);
  final byUid = <int, PdfCommentThread>{
    for (final t in threads)
      if (t.markUid >= 0) t.markUid: t,
  };
  final out = <PdfAnnot>[];
  for (final m in marks) {
    final i = m.page - 1;
    if (i < 0 || i >= sizes.length || sizes[i].length < 2) continue;
    final t = byUid[m.uid];
    final a = annotFromMark(m,
        pageW: sizes[i][0],
        pageH: sizes[i][1],
        meta: meta,
        subject: subjectOf?.call(m.type),
        /* lot 302: the /Rotate of the page, the save composes the
           quarter turn the viewer applies. Lot 306: the corner of
           the box of the page translates the walk */
        rotate: rotations != null && i < rotations.length ? rotations[i] : 0,
        origin: origins != null && i < origins.length
            ? origins[i]
            : const [0, 0],
        thread: t);
    out.add(a);
    /* lot 420: the replies of the thread follow the object they
       answer, their /IRT walks back to its object number at the
       write ( the names of the update resolve it ) */
    if (t != null && threadWorthSaving(t)) {
      out.addAll(pdfThreadReplyAnnots(t,
          rect: a.rect, subject: subjectOf?.call(m.type)));
    }
  }
  /* lot 420: the threads that own no object of the page ( the
     sticky notes another editor wrote ) write their own /Text
     annotation at their pin */
  for (final t in threads) {
    if (t.markUid >= 0 || !threadWorthSaving(t)) continue;
    final i = t.page - 1;
    if (i < 0 || i >= sizes.length || sizes[i].length < 2) continue;
    final origin = origins != null && i < origins.length
        ? origins[i]
        : const <double>[0, 0];
    final pin = t.pin ?? const <double>[0, 0];
    out.addAll(pdfNoteThreadAnnots(t,
        rect: [
          pin[0] + (origin.isNotEmpty ? origin[0] : 0.0),
          pin[1] + (origin.length > 1 ? origin[1] : 0.0),
        ],
        subject: null));
  }
  return out;
}

/* Lot 298: the import of the annotations the file already carries,
   in a background isolate: every seat of the /Annots arrays of the
   pages ( the objects a third party wrote, PDF-XChange and
   friends ) walks back into the editing model of the overlay, its
   object number rides along so the save drops the old seat before
   it writes the mark back, no duplicate ever lands. The maps keep
   the shape of [markToMap] plus the metadata of the annotation. */
List<Map<String, dynamic>> importAnnotsTask(
    (Uint8List, List<List<double>>, List<int>, List<List<double>>) args) {
  final sizes = args.$2;
  final rots = args.$3;
  final origins = args.$4;
  final out = <Map<String, dynamic>>[];
  for (final seat in readAnnotSeats(args.$1)) {
    final a = seat.value;
    if (a.page < 1 || a.page > sizes.length) continue;
    final s = sizes[a.page - 1];
    if (s.length < 2) continue;
    /* lot 302: the /Rotate of the page rides along, the mark lands
       in the display frame the worker reports */
    final rot =
        a.page - 1 < rots.length ? rots[a.page - 1] : 0;
    /* lot 306: the corner of the box of the page walks out first,
       the display frame of the editor starts at its zero corner */
    final origin = a.page - 1 < origins.length
        ? origins[a.page - 1]
        : const <double>[0, 0];
    final m = markFromAnnot(a,
        pageH: s[1], pageW: s[0], rotate: rot, origin: origin);
    if (m == null) continue;
    out.add({
      'n': seat.key,
      'm': {
        't': m.type.index,
        'p': m.page,
        'x': m.x,
        'y': m.y,
        'w': m.w,
        'h': m.h,
        'pts': m.points,
        'txt': m.text,
        'c': m.color,
        'fs': m.fontSize,
        'd': m.dashed ? 1 : 0,
        'a': m.author,
        'cr': m.created,
        'mo': m.modified,
        'ln': m.layerName,
        'fl': m.annotFlags,
        'rot': m.rotation,
        /* lot 351: the /CA the import read rides to the screen */
        'o': m.opacity,        'al': m.align,
        'lh': m.lineSpacing,
        'fc': m.fillColor,
        /* lot 312: the styled fragments of the typewriter ride as
           plain maps, the isolate of the import hands them to the
           screen */
        'runs': runsToMaps(m.runs),
        'ib': m.imageBytes,
        'iw': m.imageWidth,
        'ih': m.imageHeight,
      },
    });
  }
  return out;
}
