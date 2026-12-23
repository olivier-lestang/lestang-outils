/* Lot 582: the pdf_image family walks one file. Every original
   file keeps its header, its tests and its assertions
   verbatim below; its top-level declarations walk the
   top level of this file ( the lesson of the lot 581: a
   const demoted to a local of a closure reddens the
   analyze ), a colliding name walks the prefix of the
   original lot of its file. The ceiling pin of the
   living comment walks here too (2 sources, 311-582).
   SPDX-License-Identifier: MIT. */

import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_mark_annots.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart';
import 'package:lestang_outils/pdf_format/pdf_image_page.dart';

// original file: pdf_image_mark_test.dart ( declarations hoisted, lot 582 )
Uint8List _onePage() {
  final bodies = <int, String>{
    1: '<< /Type /Catalog /Pages 2 0 R >>',
    2: '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    3: '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] '
        '/Contents 4 0 R /Annots [5 0 R] >>',
    4: '<< /Length 3 >>\nstream\nBT\nendstream',
    5: '<< /Type /Annot /Subtype /Text /Rect [10 10 50 30] '
        '/Contents (old note) /F 4 >>',
  };
  var out = '%PDF-1.4\n';
  final offsets = <int, int>{};
  for (final e in bodies.entries) {
    offsets[e.key] = out.length;
    out += '${e.key} 0 obj\n${e.value}\nendobj\n';
  }
  final xrefAt = out.length;
  out += 'xref\n0 6\n0000000000 65535 f \n';
  for (var n = 1; n <= 5; n++) {
    out += '${offsets[n]!.toString().padLeft(10, '0')} 00000 n \n';
  }
  out += 'trailer\n<< /Size 6 /Root 1 0 R >>\n';
  out += 'startxref\n$xrefAt\n%%EOF\n';
  return Uint8List.fromList(latin1.encode(out));
}

void main() {
  group('pdf image mark', () {
    // original file: pdf_image_mark_test.dart
    /* Lot 500: synthetic JPEG bytes through the image Stamp model,
       its appearance and the incremental PDF reader. No photo and no
       external decoder is needed by these tests. */
    final jpeg = <int>[0xff, 0xd8, 0xff, 0xd9];

    test('the image mark converts to and from a Stamp', () {
      final mark = PdfMarkModel(
        type: PdfMarkType.image,
        page: 1,
        x: 20,
        y: 10,
        w: 100,
        h: 50,
        imageBytes: jpeg,
        imageWidth: 2,
        imageHeight: 1,
      );
      final annot = annotFromMark(mark, pageW: 200, pageH: 100);
      expect(annot.subtype, PdfAnnotSubtype.stamp);
      expect(annot.imageBytes, jpeg);
      expect(annot.imageWidth, 2);
      final back = markFromAnnot(annot, pageH: 100);
      expect(back, isNotNull);
      expect(back!.type, PdfMarkType.image);
      expect(back.imageBytes, jpeg);
      expect(back.imageWidth, 2);
      expect(back.imageHeight, 1);
    });

    test('the appearance and the image object stay linked', () {
      final annot = PdfAnnot(
        subtype: PdfAnnotSubtype.stamp,
        page: 1,
        rect: [20, 40, 120, 90],
        imageBytes: jpeg,
        imageWidth: 2,
        imageHeight: 1,
      );
      final ap = buildAppearanceObject(annot, imageNum: 42);
      expect(ap, contains('/Im0 42 0 R'));
      expect(ap, contains('/Im0 Do'));
      final image = buildImageObject(annot);
      expect(image, contains('/Subtype /Image'));
      expect(image, contains('/Filter [/ASCIIHexDecode /DCTDecode]'));
      expect(image, contains('ffd8ffd9>'));
      final body = annotObjectToPdf(annot,
          pageNum: 3, apNum: 41, imageNum: 42);
      expect(body, contains('/LImageRef 42 0 R'));
      expect(body, contains('/LImageW 2 /LImageH 1'));
    });

    test('the incremental reader rebuilds the JPEG without the appearance', () {
      final src = _onePage();
      final out = stampAnnots(src, [
        PdfAnnot(
          subtype: PdfAnnotSubtype.stamp,
          page: 1,
          rect: [20, 40, 120, 90],
          imageBytes: jpeg,
          imageWidth: 2,
          imageHeight: 1,
        ),
      ]);
      final tail = latin1.decode(out.sublist(src.length));
      expect(tail, contains('/Subtype /Image'));
      expect(tail, contains('/LImageRef'));
      final annots = readAnnots(out);
      final image = annots.lastWhere((a) => a.imageBytes != null);
      expect(image.imageBytes, jpeg);
      expect(image.imageWidth, 2);
      expect(image.imageHeight, 1);
      final mark = markFromAnnot(image, pageH: 100);
      expect(mark!.type, PdfMarkType.image);
      expect(mark.imageBytes, jpeg);
    });

    test('the annotation map keeps the image fields', () {
      final annot = PdfAnnot(
        subtype: PdfAnnotSubtype.stamp,
        page: 1,
        rect: [0, 0, 10, 10],
        imageBytes: jpeg,
        imageWidth: 2,
        imageHeight: 1,
      );
      final back = PdfAnnot.fromMap(annot.toMap());
      expect(back!.imageBytes, jpeg);
      expect(back.imageWidth, 2);
      expect(back.imageHeight, 1);
    });
  });

  group('pdf image page', () {
    // original file: pdf_image_page_test.dart
    test('A4 fit preserves the image ratio', () {
      final g = fitPdfImagePage(2000, 1000);
      expect(g.pageWidth, greaterThan(g.pageHeight));
      expect(g.drawWidth / g.drawHeight, closeTo(2.0, 0.01));
      expect(g.x, greaterThan(0));
      expect(g.y, greaterThan(0));
    });

    test('one page PDF embeds the JPEG as DCTDecode', () {
      final jpeg = Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]);
      final pdf = buildPdfImagePage(jpeg, 2, 1);
      final text = latin1.decode(pdf);
      expect(text, contains('%PDF-1.4'));
      expect(text, contains('/Filter /DCTDecode'));
      expect(text, contains('/Width 2 /Height 1'));
      expect(text, contains('%%EOF'));
    });

    test('invalid dimensions are refused', () {
      expect(() => fitPdfImagePage(0, 10), throwsArgumentError);
    });
  });
}
