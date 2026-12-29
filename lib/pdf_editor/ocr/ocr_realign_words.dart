/* Pure geometry for the selectable OCR layer after a page realign.
   The native worker owns the pixels and returns its forward affine matrix;
   this file only moves existing word quadrilaterals into the new page. */
import 'dart:math' as math;

import 'ocr_text.dart';
import 'ocr_worker_protocol.dart';

bool _ocrRealignPositive(double value) => value.isFinite && value > 0;

List<double> _ocrRealignSourceQuad(PageOcrWord word) {
  final quad = word.quad;
  if (quad != null &&
      quad.length == 8 &&
      quad.every((value) => value.isFinite)) {
    return quad;
  }
  return <double>[
    word.x,
    word.y,
    word.x + word.w,
    word.y,
    word.x + word.w,
    word.y + word.h,
    word.x,
    word.y + word.h,
  ];
}

/// Moves [words] from the source page to the applied deskewed page of
/// [result]. Text and paragraph markers are preserved; line identifiers are
/// rebuilt in the new OCR-space geometry. An unapplied result or a missing
/// matrix leaves the list untouched.
List<PageOcrWord> ocrRealignWords(
    List<PageOcrWord> words, OcrRealignResult result) {
  final transform = result.toDeskewed;
  if (words.isEmpty || !result.applied || transform == null) return words;
  if (transform.length != 6 || transform.any((value) => !value.isFinite)) {
    throw ArgumentError.value(
        transform, 'toDeskewed', 'expected six finite affine values');
  }
  final sourceSX = result.sourceWidth / result.sourcePageWidthPt;
  final sourceSY = result.sourceHeight / result.sourcePageHeightPt;
  final outputSX = result.outputPageWidthPt / result.outputWidth;
  final outputSY = result.outputPageHeightPt / result.outputHeight;
  if (!_ocrRealignPositive(sourceSX) ||
      !_ocrRealignPositive(sourceSY) ||
      !_ocrRealignPositive(outputSX) ||
      !_ocrRealignPositive(outputSY)) {
    throw ArgumentError.value(result, 'result', 'invalid realign geometry');
  }

  List<double> transformPoint(double x, double y) => <double>[
        transform[0] * x + transform[1] * y + transform[2],
        transform[3] * x + transform[4] * y + transform[5],
      ];

  final placed = <PageOcrWord>[];
  for (final word in words) {
    if (word.text.isEmpty ||
        !word.x.isFinite ||
        !word.y.isFinite ||
        !_ocrRealignPositive(word.w) ||
        !_ocrRealignPositive(word.h)) {
      continue;
    }
    final source = _ocrRealignSourceQuad(word);
    final output = <double>[];
    for (var i = 0; i < 8; i += 2) {
      final point = transformPoint(
          source[i] * sourceSX, source[i + 1] * sourceSY);
      final x = point[0] * outputSX;
      final y = point[1] * outputSY;
      if (!x.isFinite || !y.isFinite) {
        throw StateError('the realign transform returned a non-finite word');
      }
      output.add(x);
      output.add(y);
    }
    final xs = <double>[output[0], output[2], output[4], output[6]];
    final ys = <double>[output[1], output[3], output[5], output[7]];
    final left = xs.reduce(math.min);
    final right = xs.reduce(math.max);
    final top = ys.reduce(math.min);
    final bottom = ys.reduce(math.max);
    if (!_ocrRealignPositive(right - left) ||
        !_ocrRealignPositive(bottom - top)) {
      continue;
    }
    placed.add(PageOcrWord(
      word.text,
      left,
      top,
      right - left,
      bottom - top,
      quad: output,
      lineId: word.lineId,
      lineIndex: word.lineIndex,
      paragraphBreakBefore: word.paragraphBreakBefore,
    ));
  }

  /* Assign lines after the forward transform. The helper deliberately
     ignores quads for paragraph detection here: these quads describe the
     new OCR-space page, not an inverse-transform artifact. */
  final workerWords = <OcrWorkerWord>[
    for (final word in placed)
      OcrWorkerWord(word.text, 1.0, word.x, word.y, word.w, word.h,
          quad: word.quad),
  ];
  return <PageOcrWord>[
    for (final word in ocrAssignLineIds(workerWords))
      PageOcrWord(
        word.text,
        word.x,
        word.y,
        word.w,
        word.h,
        quad: word.quad,
        lineId: word.lineId,
        lineIndex: word.lineIndex,
        paragraphBreakBefore: word.paragraphBreakBefore,
      ),
  ];
}
