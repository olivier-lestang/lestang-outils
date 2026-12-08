/* Lot 287: from the editing model of the v2 overlay ( PdfMarkModel,
   the display points of the page, y down ) to the native annotation
   of the file ( ISO 32000-1, PDF page coordinates, y up, the /Rect
   order [ left bottom right top ] ) with its standard metadata and
   its appearance stream: the stamper writes the result, every reader
   then lists, selects, moves and edits the object, and the author
   and the dates travel with it. Pure, the tests walk it.
   SPDX-License-Identifier: MIT. */

import 'pdf_annot_meta.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'pdf_marks.dart';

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

/// One native annotation from one mark of the overlay. [pageW] and
/// [pageH] are the size of the page in points ( the worker's open
/// answer ), [meta] the fallback metadata bundle: a mark that
/// already wears its own author and dates keeps them.
PdfAnnot annotFromMark(
  PdfMarkModel m, {
  required double pageW,
  required double pageH,
  AnnotMeta? meta,
}) {
  final mt = meta ?? annotMeta();
  final color = annotRgb(m.color);
  final rect = [
    m.x,
    flipY(m.y + m.h, pageH),
    m.x + m.w,
    flipY(m.y, pageH),
  ];
  PdfAnnot base(
    PdfAnnotSubtype st, {
    List<double>? rectOverride,
    String contents = '',
    List<double>? quadPoints,
    List<double>? vertices,
    List<List<double>>? inkList,
    List<double>? line,
    List<String>? lineEnds,
  }) {
    return PdfAnnot(
      subtype: st,
      page: m.page,
      rect: rectOverride ?? rect,
      contents: contents,
      author: m.author != null && m.author!.isNotEmpty
          ? m.author
          : (mt.author.isEmpty ? null : mt.author),
      modified: m.modified ?? mt.modified,
      created: m.created ?? mt.created,
      nm: newAnnotNm(),
      color: color,
      flags: 4,
      quadPoints: quadPoints,
      vertices: vertices,
      inkList: inkList,
      line: line,
      lineEnds: lineEnds,
    );
  }

  switch (m.type) {
    case PdfMarkType.text:
      final tw = m.w < 40 ? 40 : m.w;
      final th = m.h < m.fontSize * 1.35 ? m.fontSize * 1.35 : m.h;
      return base(PdfAnnotSubtype.freeText,
          rectOverride: [
            m.x,
            flipY(m.y + th, pageH),
            m.x + tw,
            flipY(m.y, pageH),
          ],
          contents: m.text);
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
        rectOverride: rectOfPoints(pts, pageH),
        line: flipPoints(pts, pageH),
        lineEnds: m.type == PdfMarkType.arrow
            ? ['None', 'OpenArrow']
            : m.type == PdfMarkType.arrow2
                ? ['OpenArrow', 'OpenArrow']
                : null,
      );
    case PdfMarkType.highlight:
      return base(PdfAnnotSubtype.highlight,
          quadPoints: quadOf(m.x, m.y, m.w, m.h, pageH));
    case PdfMarkType.redact:
      return base(PdfAnnotSubtype.redact);
    case PdfMarkType.freehand:
      return base(PdfAnnotSubtype.ink,
          inkList: [flipPoints(m.points, pageH)]);
    case PdfMarkType.polygon:
      return base(PdfAnnotSubtype.polygon,
          vertices: flipPoints(m.points, pageH));
    case PdfMarkType.cloud:
      return base(PdfAnnotSubtype.polygon,
          vertices: flipPoints(cloudPoints(m.x, m.y, m.w, m.h), pageH));
    case PdfMarkType.stamp:
      return base(PdfAnnotSubtype.stamp, contents: m.text);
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
}) {
  final meta = annotMeta(author: author, now: now);
  final out = <PdfAnnot>[];
  for (final m in marks) {
    final i = m.page - 1;
    if (i < 0 || i >= sizes.length || sizes[i].length < 2) continue;
    out.add(annotFromMark(m,
        pageW: sizes[i][0], pageH: sizes[i][1], meta: meta));
  }
  return out;
}
