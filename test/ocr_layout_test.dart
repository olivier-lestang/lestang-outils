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

  test('paragraph title and text drive merge priority, page numbers stay neutral',
      () {
    const title = OcrLayoutBlock(
      classId: 0,
      score: 0.9,
      left: 10,
      top: 100,
      right: 90,
      bottom: 120,
    );
    const text = OcrLayoutBlock(
      classId: 2,
      score: 0.9,
      left: 10,
      top: 200,
      right: 90,
      bottom: 260,
    );
    const pageNumber = OcrLayoutBlock(
      classId: 2,
      score: 0.9,
      left: 40,
      top: 1140,
      right: 60,
      bottom: 1160,
    );
    const footerText = OcrLayoutBlock(
      classId: 15,
      score: 0.9,
      left: 10,
      top: 1100,
      right: 90,
      bottom: 1180,
    );

    expect(ocrLayoutIsPageNumberBlock(pageNumber, 100, 1200), isTrue);
    expect(ocrLayoutIsPageNumberBlock(footerText, 100, 1200), isFalse);
    expect(
      ocrLayoutMergePriority(title, 100, 1200),
      greaterThan(ocrLayoutMergePriority(text, 100, 1200)),
    );
    expect(ocrLayoutMergePriority(pageNumber, 100, 1200), 0);

    final boxes = ocrLayoutNativeBoxes(
      <OcrLayoutBlock>[title, text, pageNumber],
      100,
      1200,
    );
    expect(boxes[0].priority, greaterThan(boxes[1].priority));
    expect(boxes[1].priority, greaterThan(boxes[2].priority));
    expect(boxes[2].priority, 0);
  });
}
