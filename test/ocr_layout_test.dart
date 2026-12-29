import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_layout.dart';

void main() {
  test('PP-Layout keeps aside text and excludes footer images', () {
    final blocks = List<OcrLayoutBlock>.generate(
      23,
      (classId) => OcrLayoutBlock(
        classId: classId,
        score: 0.9,
        left: 0,
        top: 0,
        right: 100,
        bottom: 200,
      ),
    );

    expect(ocrLayoutIsTextBlock(blocks[21]), isFalse);
    expect(ocrLayoutIsTextBlock(blocks[22]), isTrue);
    expect(blocks.where(ocrLayoutIsTextBlock).length, 18);
  });

  test('layout boxes clamp to the page without losing text zones', () {
    final boxes = ocrLayoutNativeBoxes(
      <OcrLayoutBlock>[
        const OcrLayoutBlock(
          classId: 2,
          score: 0.9,
          left: -10.2,
          top: 20.1,
          right: 120.1,
          bottom: 250.8,
        ),
      ],
      100,
      200,
    );

    expect(boxes.length, 1);
    expect(boxes.single.x, 0);
    expect(boxes.single.y, 20);
    expect(boxes.single.w, 100);
    expect(boxes.single.h, 180);
  });
}
