/* Lot 287: the bridge between the marks of the editor ( the
   display frame, y down ) and the native annotations of the file
   ( the page frame, y up ). Every mark leaves as a real /Annot
   object with its appearance stream, so the other readers list it
   in their comment panel, select it, move it and edit it like
   their own objects, and it carries the metadata of ISO 32000-1
   table 169: the author /T, the dates /CreationDate and /M in UTC
   ( the Z form ), the unique name /NM, the subject /Subj, the
   colour /C, the print flag /F 4. Pure Dart, the tests walk it.
   SPDX-License-Identifier: MIT. */

import 'pdf_annot_builder.dart';
import 'pdf_annots.dart';
import 'pdf_marks.dart';

/// The /C array of one mark colour ( 0xRRGGBB ).
List<double> markColorRgb(int color) => [
      ((color >> 16) & 0xff) / 255.0,
      ((color >> 8) & 0xff) / 255.0,
      (color & 0xff) / 255.0,
    ];

/// The /Subj of the annotation of one mark type.
String markSubject(PdfMarkType t) {
  switch (t) {
    case PdfMarkType.text:
      return 'FreeText';
    case PdfMarkType.rect:
      return 'Rectangle';
    case PdfMarkType.ellipse:
      return 'Ellipse';
    case PdfMarkType.line:
      return 'Line';
    case PdfMarkType.arrow:
      return 'Arrow';
    case PdfMarkType.arrow2:
      return 'Double arrow';
    case PdfMarkType.highlight:
      return 'Highlight';
    case PdfMarkType.freehand:
      return 'Ink';
    case PdfMarkType.redact:
      return 'Redaction';
    case PdfMarkType.polygon:
      return 'Polygon';
    case PdfMarkType.cloud:
      return 'Cloud';
    case PdfMarkType.stamp:
      return 'Stamp';
  }
}

/// One y of the display frame ( y down ) to the page frame ( y up ).
double _up(double y, double pageH) => pageH - y;

/// The common dictionary of one mark annotation: the metadata of
/// the standard rides on every object.
PdfAnnot _base(
  PdfMarkModel m,
  PdfAnnotSubtype subtype,
  List<double> rect, {
  required String author,
  required String created,
  required String modified,
  String contents = '',
  List<double>? quadPoints,
  List<double>? vertices,
  List<List<double>>? inkList,
  List<double>? line,
  List<String>? lineEnds,
  List<double>? interior,
  double opacity = 1,
}) =>
    PdfAnnot(
      subtype: subtype,
      page: m.page,
      rect: rect,
      contents: contents,
      author: author,
      modified: modified,
      created: created,
      nm: newAnnotNm(),
      subj: markSubject(m.type),
      color: markColorRgb(m.color),
      flags: 4,
      quadPoints: quadPoints,
      vertices: vertices,
      inkList: inkList,
      line: line,
      lineEnds: lineEnds,
      interior: interior,
      opacity: opacity,
    );

/// One mark as a native annotation of a page [pageH] points high.
/// The box of the mark ( display frame, y down ) flips into the
/// /Rect ( page frame, y up, [ left bottom right top ] ).
PdfAnnot markToAnnot(
  PdfMarkModel m, {
  required double pageH,
  String? author,
  DateTime? now,
}) {
  final created = m.created ?? pdfAnnotDateUtc(now ?? DateTime.now());
  final modified = m.modified ?? created;
  final who = author ?? m.author ?? '';
  final rect = [
    m.x,
    _up(m.y + m.h, pageH),
    m.x + m.w,
    _up(m.y, pageH),
  ];
  switch (m.type) {
    case PdfMarkType.text:
      return _base(m, PdfAnnotSubtype.freeText, rect,
          author: who, created: created, modified: modified,
          contents: m.text);
    case PdfMarkType.rect:
      return _base(m, PdfAnnotSubtype.square, rect,
          author: who, created: created, modified: modified);
    case PdfMarkType.ellipse:
      return _base(m, PdfAnnotSubtype.circle, rect,
          author: who, created: created, modified: modified);
    case PdfMarkType.line:
    case PdfMarkType.arrow:
    case PdfMarkType.arrow2:
      final p = m.points.length >= 4
          ? m.points
          : [m.x, m.y, m.x + m.w, m.y + m.h];
      final line = [p[0], _up(p[1], pageH), p[2], _up(p[3], pageH)];
      List<String>? ends;
      if (m.type == PdfMarkType.arrow) ends = ['None', 'OpenArrow'];
      if (m.type == PdfMarkType.arrow2) {
        ends = ['OpenArrow', 'OpenArrow'];
      }
      return _base(m, PdfAnnotSubtype.line, rect,
          author: who, created: created, modified: modified,
          line: line, lineEnds: ends);
    case PdfMarkType.highlight:
      final qp = [
        m.x, _up(m.y, pageH),
        m.x + m.w, _up(m.y, pageH),
        m.x, _up(m.y + m.h, pageH),
        m.x + m.w, _up(m.y + m.h, pageH),
      ];
      return _base(m, PdfAnnotSubtype.highlight, rect,
          author: who, created: created, modified: modified,
          quadPoints: qp, opacity: 0.45);
    case PdfMarkType.freehand:
    case PdfMarkType.polygon:
      final up = <double>[];
      for (var i = 0; i + 1 < m.points.length; i += 2) {
        up..add(m.points[i])..add(_up(m.points[i + 1], pageH));
      }
      if (m.type == PdfMarkType.freehand) {
        return _base(m, PdfAnnotSubtype.ink, rect,
            author: who, created: created, modified: modified,
            inkList: [up]);
      }
      return _base(m, PdfAnnotSubtype.polygon, rect,
          author: who, created: created, modified: modified,
          vertices: up);
    case PdfMarkType.cloud:
      final pts = cloudPoints(m.x, m.y, m.w, m.h);
      final up = <double>[];
      for (var i = 0; i + 1 < pts.length; i += 2) {
        up..add(pts[i])..add(_up(pts[i + 1], pageH));
      }
      return _base(m, PdfAnnotSubtype.polygon, rect,
          author: who, created: created, modified: modified,
          vertices: up);
    case PdfMarkType.stamp:
      return _base(m, PdfAnnotSubtype.stamp, rect,
          author: who, created: created, modified: modified,
          contents: m.text);
    case PdfMarkType.redact:
      return _base(m, PdfAnnotSubtype.redact, rect,
          author: who, created: created, modified: modified,
          interior: [0, 0, 0]);
  }
}

/// Every mark as native annotations: [sizes] holds the width and
/// height of every page in points ( the answer of the worker's
/// open ), a mark whose page has no size is skipped.
List<PdfAnnot> marksToAnnots(
  List<PdfMarkModel> marks,
  List<List<double>> sizes, {
  String? author,
  DateTime? now,
}) {
  final out = <PdfAnnot>[];
  for (final m in marks) {
    final i = m.page - 1;
    if (i < 0 || i >= sizes.length || sizes[i].length < 2) continue;
    out.add(markToAnnot(m, pageH: sizes[i][1], author: author, now: now));
  }
  return out;
}
