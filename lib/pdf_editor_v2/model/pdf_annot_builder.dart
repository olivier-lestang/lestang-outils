/* The builder of the annotations from the selection of the text
   ( lot 239 ): one /Highlight per line of the span. The line rects
   of selection.dart live in PDF page coordinates ( y up ) as
   [ left, top, right, bottom ], the /Rect of the annotation wants
   [ left, bottom, right, top ]: the reorder happens here, pure and
   tested.
   SPDX-License-Identifier: MIT. */
import 'package:lestang_outils/features/pdf_reading/domain/page_text.dart';
import 'package:lestang_outils/features/pdf_reading/domain/selection.dart';

import 'package:lestang_outils/pdf_format/pdf_annots.dart';

/// The PDF date ( D:YYYYMMDDHHmmSS, UTC ) of [d], for /M.
String pdfAnnotDate(DateTime d) {
  final u = d.toUtc();
  String two(int v) => v.toString().padLeft(2, '0');
  return 'D:${u.year.toString().padLeft(4, '0')}${two(u.month)}'
      '${two(u.day)}${two(u.hour)}${two(u.minute)}${two(u.second)}';
}

/// The PDF date of [d] in UTC, the Z form of ISO 32000
/// ( D:YYYYMMDDHHmmSSZ ): the annotations of the app carry UTC,
/// every reader converts to the local zone of its machine.
String pdfAnnotDateUtc(DateTime d) {
  final u = d.toUtc();
  String two(int v) => v.toString().padLeft(2, '0');
  final y = u.year.toString().padLeft(4, '0');
  return 'D:$y${two(u.month)}${two(u.day)}${two(u.hour)}'
      '${two(u.minute)}${two(u.second)}Z';
}

/// One /Highlight annotation per line of the selection, the classic
/// yellow, the print flag set ( the readers print it ).
List<PdfAnnot> selectionToHighlightAnnots(List<TextWord> span,
    {required int page, String? author, DateTime? now}) {
  final modified = pdfAnnotDate(now ?? DateTime.now());
  return [
    for (final r in spanLineRects(span))
      PdfAnnot(
        subtype: PdfAnnotSubtype.highlight,
        page: page,
        rect: [r[0], r[3], r[2], r[1]], /* l t r b to l b r t */
        author: author,
        modified: modified,
        color: const [1, 1, 0],
      ),
  ];
}

/// One sticky note ( /Text ) anchored at [x], [y] ( PDF page
/// coordinates, y up, the lot 240 ): the readers draw its icon in
/// the square of [size] points, the contents open on the click.
PdfAnnot noteAnnotAt(int page, double x, double y,
    {String contents = '', String? author, DateTime? now,
    double size = 18}) {
  final modified = pdfAnnotDate(now ?? DateTime.now());
  return PdfAnnot(
    subtype: PdfAnnotSubtype.text,
    page: page,
    rect: [x, y, x + size, y + size],
    contents: contents,
    author: author,
    modified: modified,
    color: const [1, 1, 0],
  );
}
