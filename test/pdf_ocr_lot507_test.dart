/* Lot 507: inclined OCR words keep their quads, line ids and reading order.
   The polygonal hit test excludes the corners of the bounding rectangle,
   while historical rectangular words keep their behavior.
   SPDX-License-Identifier: MIT. */

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_protocol.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/ocr_text_layer.dart';

void main() {
  test('word mapping scales quads and preserves OCR-space line ids', () {
    const word = OcrWorkerWord('incline', 0.9, 10, 20, 30, 40,
        quad: [10, 20, 40, 20, 40, 60, 10, 60],
        lineId: 4,
        lineIndex: 2);
    final page = ocrWordToPage(word, 2);
    expect(page.quad, const [5, 10, 20, 10, 20, 30, 5, 30]);
    expect(page.lineId, 4);
    expect(page.lineIndex, 2);

    final placed = ocrLayerPositions([page], 200, 200, 100, 100);
    expect(placed.single.quad,
        const [10, 20, 40, 20, 40, 60, 10, 60]);
    expect(placed.single.lineId, 4);
    expect(placed.single.lineIndex, 2);
    expect(() => ocrWordToPage(word, 0), throwsArgumentError);
    expect(() => ocrWordToPage(word, double.nan), throwsArgumentError);
    expect(ocrScaleQuad(word.quad, 0, 1), isNull);
    expect(ocrScaleQuad(word.quad, -1, 1), isNull);
    expect(ocrScaleQuad(word.quad, double.infinity, 1), isNull);
    expect(ocrLayerPositions([page], double.nan, 200, 100, 100), isEmpty);
  });

  test('the polygonal hit test includes the boundary and excludes corners', () {
    const diamond = [5.0, 0.0, 10.0, 5.0, 5.0, 10.0, 0.0, 5.0];
    expect(ocrQuadContains(diamond, 5, 5), isTrue);
    expect(ocrQuadContains(diamond, 5, 0), isTrue);
    expect(ocrQuadContains(diamond, 0, 0), isFalse);
    expect(ocrQuadContains(diamond, 11, 5), isFalse);
    expect(ocrQuadContains(null, 5, 5), isFalse);
    expect(ocrQuadContains(const [1, 2], 5, 5), isFalse);
  });

  test('the affine frame maps a rotated quad', () {
    const quad = [0.0, 0.0, 0.0, 10.0, -5.0, 10.0, -5.0, 0.0];
    const word = PageOcrWord('tourne', -5, 0, 5, 10, quad: quad);
    final placed = ocrLayerPositions([word], 100, 100, 100, 100).single;
    final frame = ocrLayerFrame(placed);
    expect(frame.hasQuad, isTrue);
    expect(frame.left, 0);
    expect(frame.top, 0);
    expect(frame.width, closeTo(10, 1e-9));
    expect(frame.height, closeTo(5, 1e-9));
    expect(frame.fontSize, closeTo(3.6, 1e-9));
    expect(frame.angleRad, closeTo(math.pi / 2, 1e-9));
    expect(frame.xAxisX, closeTo(0, 1e-9));
    expect(frame.xAxisY, closeTo(1, 1e-9));
    expect(frame.yAxisX, closeTo(-1, 1e-9));
    expect(frame.yAxisY, closeTo(0, 1e-9));
    expect(frame.left + frame.width * frame.xAxisX, 0);
    expect(frame.top + frame.width * frame.xAxisY, 10);
    expect(frame.left + frame.height * frame.yAxisX, -5);
    expect(frame.top + frame.height * frame.yAxisY, 0);

    const plain = OcrLayerWord(
        PageOcrWord('plat', 1, 2, 3, 4), 1, 2, 3, 4, 5);
    expect(ocrLayerFrame(plain).angleRad, 0);
    expect(ocrLayerFrame(plain).hasQuad, isFalse);
    expect(ocrLayerFrame(plain).fontSize, 5);
    expect(ocrLayerFrame(plain).left, 1);
  });

  test('the affine frame keeps every corner under non-uniform scaling', () {
    const word = PageOcrWord('losange', 0, 0, 100, 100,
        quad: [50, 0, 100, 50, 50, 100, 0, 50]);
    final placed = ocrLayerPositions([word], 200, 100, 100, 100).single;
    final q = placed.quad!;
    final frame = ocrLayerFrame(placed);
    expect(frame.hasQuad, isTrue);
    final corners = [
      [frame.left, frame.top],
      [
        frame.left + frame.width * frame.xAxisX,
        frame.top + frame.width * frame.xAxisY,
      ],
      [
        frame.left + frame.width * frame.xAxisX + frame.height * frame.yAxisX,
        frame.top + frame.width * frame.xAxisY + frame.height * frame.yAxisY,
      ],
      [
        frame.left + frame.height * frame.yAxisX,
        frame.top + frame.height * frame.yAxisY,
      ],
    ];
    for (var i = 0; i < 4; i++) {
      expect(corners[i][0], closeTo(q[2 * i], 1e-9));
      expect(corners[i][1], closeTo(q[2 * i + 1], 1e-9));
    }
  });

  test('complete line ids decide separators instead of inclined geometry', () {
    const words = [
      PageOcrWord('a', 0, 0, 10, 10, lineId: 0, lineIndex: 0),
      PageOcrWord('b', 5, 1, 10, 10, lineId: 1, lineIndex: 0),
      PageOcrWord('c', 20, 1, 10, 10, lineId: 0, lineIndex: 1),
    ];
    final placed = ocrLayerPositions(words, 100, 100, 100, 100);
    expect(ocrLayerStrings(placed), const ['a ', 'b\n', 'c\n']);
    expect(ocrLayerReadingOrder(placed), const [0, 2, 1]);

    final mixed = ocrLayerPositions(const [
      PageOcrWord('a', 0, 0, 10, 10, lineId: 0, lineIndex: 0),
      PageOcrWord('b', 20, 0, 10, 10),
    ], 100, 100, 100, 100);
    expect(ocrLayerStrings(mixed), const ['a ', 'b\n']);
  });

  testWidgets('the gate uses the quad rather than its bounding rectangle',
      (tester) async {
    final taps = <Offset>[];
    const word = PageOcrWord('losange', 0, 0, 100, 100,
        quad: [50, 0, 100, 50, 50, 100, 0, 50]);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Stack(children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTapUp: (d) => taps.add(d.localPosition),
              child: const SizedBox.expand(),
            ),
          ),
          const Positioned.fill(
            child: OcrTextLayer(words: [word], pdfW: 100, pdfH: 100),
          ),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    final layer = tester.getRect(find.byType(OcrTextLayer));

    /* Inside the bounding box, outside the diamond: the background wins. */
    await tester.tapAt(layer.topLeft + const Offset(10, 10));
    await tester.pump();
    expect(taps, hasLength(1));

    /* The centre belongs to the diamond: the text layer claims the tap. */
    await tester.tapAt(layer.center);
    await tester.pump();
    expect(taps, hasLength(1));
    expect(
        find.descendant(
          of: find.byType(OcrTextLayer),
          matching: find.byWidgetPredicate(
              (w) => w is Transform && w.alignment == Alignment.topLeft),
        ),
        findsOneWidget);
  });
}
