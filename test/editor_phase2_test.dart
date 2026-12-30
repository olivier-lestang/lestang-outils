/* Lot 635: the interactive phase of the PDF editor. The suite walks
   the pure hit decisions, the redaction filter of the OCR selection
   layer and the wiring of the secure save road. The pull request CI
   runs this file in shard 3 of the plan; the integration fixes stay covered here. */
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/marks_overlay.dart'
    show marksOverlayClaimsPoint;
import 'package:lestang_outils/pdf_editor/ui/viewer/ocr_text_layer.dart'
    show ocrWordsOutsideRedactions;
import 'package:lestang_outils/pdf_format/pdf_stamper.dart' show pdfJpegSize;

Uint8List _phase2Jpeg(int width, int height) => Uint8List.fromList(<int>[
      0xff, 0xd8,
      0xff, 0xc0, 0x00, 0x11, 0x08,
      (height >> 8) & 0xff, height & 0xff,
      (width >> 8) & 0xff, width & 0xff,
      0x03,
      0x01, 0x11, 0x00,
      0x02, 0x11, 0x00,
      0x03, 0x11, 0x00,
      0xff, 0xd9,
    ]);

void main() {
  group('lot 635 editor phase 2', () {
    test('a redacted OCR word leaves the selection entirely', () {
      const words = <PageOcrWord>[
        PageOcrWord('secret', 10, 10, 40, 12),
        PageOcrWord('visible', 10, 40, 40, 12),
        PageOcrWord('partial', 45, 10, 20, 12),
      ];
      final visible = ocrWordsOutsideRedactions(
          words, const [Rect.fromLTWH(0, 0, 60, 25)]);
      expect(visible.map((w) => w.text), ['visible']);
      /* touching an edge does not cover a word; overlapping it does */
      expect(
          ocrWordsOutsideRedactions(
                  words, const [Rect.fromLTWH(50, 10, 10, 12)])
              .map((w) => w.text),
          ['secret', 'visible']);
    });

    test('the select overlay claims marks and handles but not blank page', () {
      final mark = const PdfMarkModel(
          type: PdfMarkType.rect, page: 1, x: 10, y: 10, w: 20, h: 20);
      bool claims(Offset position, {bool selectOnly = true}) =>
          marksOverlayClaimsPoint(
            marks: [mark],
            selected: 0,
            sx: 1,
            sy: 1,
            position: position,
            selectOnly: selectOnly,
          );
      expect(claims(const Offset(15, 15)), isTrue);
      expect(claims(const Offset(100, 100)), isFalse);
      /* the rotation handle sits above the frame and still answers */
      expect(claims(const Offset(20, -10)), isTrue);
      expect(claims(const Offset(100, 100), selectOnly: false), isTrue);
    });

    test('invisible and locked marks do not claim the select overlay', () {
      final invisible = PdfMarkModel(
          type: PdfMarkType.rect,
          page: 1,
          x: 10,
          y: 10,
          w: 20,
          h: 20,
          annotFlags: 0x22);
      final locked = PdfMarkModel(
          type: PdfMarkType.rect,
          page: 1,
          x: 10,
          y: 10,
          w: 20,
          h: 20,
          annotFlags: 0xc0);
      for (final mark in [invisible, locked]) {
        expect(
            marksOverlayClaimsPoint(
              marks: [mark],
              selected: 0,
              sx: 1,
              sy: 1,
              position: const Offset(15, 15),
              selectOnly: true,
            ),
            isFalse);
      }
    });

    test('the public JPEG probe names replacement dimensions', () {
      expect(pdfJpegSize(_phase2Jpeg(4, 2)), [4, 2]);
      expect(pdfJpegSize(Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9])),
          isNull);
    });

    test('the page stack and the secure save road stay wired', () {
      final page = File('lib/pdf_editor/screen_impl.dart').readAsStringSync();
      expect(RegExp('OcrTextLayer\\(').allMatches(page).length, 1);
      expect(page, contains('redactions: ['));
      final io = File('lib/pdf_editor/screen_io.dart').readAsStringSync();
      expect(io, contains('lestang-v2-edit-redact-'));
      expect(io, contains('replacePdfPagesWithJpegTask'));
      expect(io, contains('saveRewriteTask'));
      final actions =
          File('lib/pdf_editor/screen_actions.dart').readAsStringSync();
      expect(actions, contains('final incremental = policy.incremental;'));
      expect(actions, contains('if (redacting && policy.incremental)'));
      final view = File('lib/pdf_editor/screen_view.dart').readAsStringSync();
      expect(view, contains('await _bytesForMarks(d)'));
      final ocr = File('lib/pdf_editor/screen_ocr.dart').readAsStringSync();
      expect(ocr, contains('await _bytesForMarks(d)'));
    });
  });
}
