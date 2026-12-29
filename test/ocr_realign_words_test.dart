import 'dart:typed_data' show Uint8List;

import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_words.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

OcrRealignResult _realignResult(
    {required List<double> forward,
    int outputWidth = 100,
    int outputHeight = 200,
    double outputPageWidth = 100,
    double outputPageHeight = 200}) {
  return OcrRealignResult(
    applied: true,
    status: 0,
    angleDeg: 1,
    correctionDeg: -1,
    validZones: 6,
    inlierZones: 6,
    dispersionDeg: 0,
    inlierWeightRatio: 1,
    sourceWidth: 100,
    sourceHeight: 200,
    outputWidth: outputWidth,
    outputHeight: outputHeight,
    sourcePageWidthPt: 100,
    sourcePageHeightPt: 200,
    outputPageWidthPt: outputPageWidth,
    outputPageHeightPt: outputPageHeight,
    dpi: 72,
    jpegBytes: Uint8List.fromList(<int>[0xff, 0xd8, 0xff, 0xd9]),
    toDeskewed: forward,
    toOriginal: <double>[0, 1, 0, -1, 0, 200],
  );
}

void main() {
  test('realign moves the word quad into the output page', () {
    final result = _realignResult(
      forward: <double>[0, -1, 200, 1, 0, 0],
      outputWidth: 200,
      outputHeight: 100,
      outputPageWidth: 200,
      outputPageHeight: 100,
    );
    final words = ocrRealignWords(<PageOcrWord>[
      const PageOcrWord('mot', 10, 20, 30, 10),
    ], result);

    expect(words, hasLength(1));
    expect(words.single.text, 'mot');
    expect(words.single.x, 170);
    expect(words.single.y, 10);
    expect(words.single.w, 10);
    expect(words.single.h, 30);
    expect(words.single.quad,
        <double>[180, 10, 180, 40, 170, 40, 170, 10]);
    expect(words.single.lineId, 0);
    expect(words.single.lineIndex, 0);
  });

  test('realigned lines do not invent a paragraph break from their quad',
      () {
    final result = _realignResult(
        forward: <double>[1, 0, 0, 0, 1, 0]);
    final words = ocrRealignWords(<PageOcrWord>[
      const PageOcrWord('first', 10, 0, 30, 20),
      const PageOcrWord('second', 10, 30, 30, 20),
    ], result);

    expect(words.map((word) => word.text), <String>['first', 'second']);
    expect(words[1].lineId, 1);
    expect(words[1].paragraphBreakBefore, isFalse);
  });

  test('realign matrices round trip without OCR text fields', () {
    final result = _realignResult(
        forward: <double>[0, -1, 200, 1, 0, 0]);
    final map = result.toMap();
    // The JSON answer carries the JPEG as a sidecar; the client injects
    // those bytes before decoding, just like the production road.
    map['jpegBytes'] = result.jpegBytes;
    final back = OcrRealignResult.fromMap(map);

    expect(back, isNotNull);
    expect(back!.toDeskewed, result.toDeskewed);
    expect(back.toOriginal, result.toOriginal);
    expect(map.containsKey('words'), isFalse);
    expect(map.containsKey('text'), isFalse);

    map['toDeskewed'] = <double>[1, 2];
    expect(OcrRealignResult.fromMap(map), isNull);
  });
}
