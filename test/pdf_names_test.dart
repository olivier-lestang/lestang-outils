/* Lot 303: the names a dictionary wears. The save of the lot 302
   broke the pages its update touched: the parser read every name
   as a plain String, the writer could not tell /Type /Page from a
   literal string, and the rewritten page dictionaries came back
   with /Type ( Page ) and /ProcSet [ ( PDF ) ( Text ) ( ImageC )
   ]. Foxit and PDF-XChange shrug, pdfium refuses the whole page
   dictionary ( the bisect of lot 254 named the culprit ), the
   pages answered white. The names answer their own type now: this
   walk stamps an annotation on a page full of names and proves
   the update writes every one of them back with its slash, and
   that a foreign writer that strings a subtype still reads.
   Pure Dart, no engine.
   SPDX-License-Identifier: MIT. */

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart';

/// One tiny classic PDF ( a catalog, one page ), the offsets of
/// its xref table computed the way the writers do. The page
/// dictionary carries names everywhere: the /Type, the /ProcSet
/// array, a nested /Group. [annotWithString] adds an annotation
/// whose /Subtype a foreign writer wrote as a literal string.
/// [stringTypes] writes the page the way the save of the lot 302
/// left its pages: /Type and /ProcSet as literal strings.
Uint8List _tinyPdf({bool annotWithString = false,
    bool stringTypes = false}) {
  final objs = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [ 3 0 R ] /Count 1 >>',
    stringTypes
        ? '<< /Type (Page) /Parent 2 0 R /MediaBox [ 0 0 612 792 ] '
            '/ProcSet [ (PDF) (Text) (ImageC) ] >>'
        : annotWithString
            ? '<< /Type /Page /Parent 2 0 R /MediaBox [ 0 0 612 792 ] '
                '/Group << /S /Transparency /CS /DeviceRGB >> '
                '/ProcSet [ /PDF /Text /ImageC ] /Annots [ 4 0 R ] >>'
            : '<< /Type /Page /Parent 2 0 R /MediaBox [ 0 0 612 792 ] '
                '/Group << /S /Transparency /CS /DeviceRGB >> '
                '/ProcSet [ /PDF /Text /ImageC ] >>',
    annotWithString
        ? '<< /Type /Annot /Subtype (Square) /Rect [ 10 40 40 80 ] /F 4 >>'
        : '',
  ];
  objs.removeWhere((o) => o.isEmpty);
  final body = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objs.length; i++) {
    offsets.add(body.length);
    body.write('${i + 1} 0 obj ${objs[i]} endobj\n');
  }
  final xrefAt = body.length;
  body.write('xref\n0 ${objs.length + 1}\n0000000000 65535 f \n');
  for (final o in offsets) {
    body.write('${o.toString().padLeft(10, '0')} 00000 n \n');
  }
  body.write('trailer << /Size ${objs.length + 1} /Root 1 0 R >>\n'
      'startxref\n$xrefAt\n%%EOF\n');
  return Uint8List.fromList(body.toString().codeUnits);
}

void main() {
  test('the rewritten page keeps its names, no string falls out',
      () {
    final src = _tinyPdf();
    final stamped = stampAnnots(src, [
      const PdfAnnot(
          subtype: PdfAnnotSubtype.square,
          page: 1,
          rect: [10, 40, 40, 80],
          author: 'Test'),
    ]);
    final text = String.fromCharCodes(stamped);
    /* the names stay names in the update, the slash of every one
       of them answers, the pages pdfium read stay readable */
    expect(text.contains('/Type /Page'), isTrue);
    expect(text.contains('/Type (Page)'), isFalse);
    expect(text.contains('/ProcSet [ /PDF /Text /ImageC ]'), isTrue);
    expect(text.contains('(PDF)'), isFalse);
    expect(text.contains('(Text)'), isFalse);
    expect(text.contains('(ImageC)'), isFalse);
    expect(
        text.contains('/Group << /S /Transparency /CS /DeviceRGB >>'),
        isTrue);
    expect(text.contains('(Transparency)'), isFalse);
    /* the annot reads back through the name type */
    final back = readAnnots(stamped);
    expect(back.length, 1);
    expect(back.first.subtype, PdfAnnotSubtype.square);
    expect(back.first.author, 'Test');
  });

  test('the string subtype of a foreign writer still reads', () {
    /* the tolerance of the repair of lot 255: PDF-XChange wrote
       /Subtype ( Square ), the reader answers the plain string
       the same */
    final seats = readAnnotSeats(_tinyPdf(annotWithString: true));
    expect(seats.length, 1);
    expect(seats.first.value.subtype, PdfAnnotSubtype.square);
  });

  test('a source the save of the lot 302 broke reads healed', () {
    /* the file the old save left behind: /Type (Page) in the
       middle of the page dictionary, /ProcSet in strings ( the
       shape of the real KIP save ). The stamper reads it
       repaired before it parses, its update rewrites the page
       with true names, and the healed bytes ride along: the
       second save heals the file */
    final src = _tinyPdf(stringTypes: true);
    final stamped = stampAnnots(src, [
      const PdfAnnot(
          subtype: PdfAnnotSubtype.square,
          page: 1,
          rect: [10, 40, 40, 80],
          author: 'Test'),
    ]);
    final text = String.fromCharCodes(stamped);
    expect(text.contains('(Page)'), isFalse);
    expect(text.contains('(PDF)'), isFalse);
    expect(text.contains('/Type /Page'), isTrue);
    expect(text.contains('/ProcSet [ /PDF'), isTrue);
    final back = readAnnots(stamped);
    expect(back.length, 1);
    expect(back.first.subtype, PdfAnnotSubtype.square);
  });
}
