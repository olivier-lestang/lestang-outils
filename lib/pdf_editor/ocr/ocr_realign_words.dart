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

  /* Assign lines after the forward transform, in the page points of
     the deskewed raster. PageOcrWord keeps double geometry and quads:
     the worker protocol's integer pixel boxes are not a lossless
     intermediate for this pure geometry step. */
  return _ocrAssignPageLines(placed);
}

List<List<PageOcrWord>> _ocrPageLineBands(List<PageOcrWord> words) {
  final sorted = [...words]..sort((a, b) {
      final ca = a.y + a.h / 2.0;
      final cb = b.y + b.h / 2.0;
      if (ca != cb) return ca.compareTo(cb);
      return a.x.compareTo(b.x);
    });
  final bands = <List<PageOcrWord>>[];
  for (final w in sorted) {
    final c = w.y + w.h / 2.0;
    if (bands.isNotEmpty) {
      final head = bands.last.first;
      final ref = head.y + head.h / 2.0;
      final tol = (w.h > head.h ? w.h : head.h) / 2.0;
      if ((c - ref).abs() <= tol) {
        bands.last.add(w);
        continue;
      }
    }
    bands.add([w]);
  }
  for (final band in bands) {
    band.sort((a, b) => a.x.compareTo(b.x));
  }
  return bands;
}

bool _ocrPageParagraphBreakBetweenLines(
    List<PageOcrWord> previous, List<PageOcrWord> next) {
  final marked = next.first.paragraphBreakBefore;
  if (marked != null) return marked;
  var previousBottom = previous.first.y + previous.first.h;
  var nextTop = next.first.y;
  var height = (previous.first.h > next.first.h
      ? previous.first.h
      : next.first.h);
  for (final w in previous) {
    final bottom = w.y + w.h;
    if (bottom > previousBottom) previousBottom = bottom;
    if (w.h > height) height = w.h;
  }
  for (final w in next) {
    if (w.y < nextTop) nextTop = w.y;
    if (w.h > height) height = w.h;
  }
  return nextTop - previousBottom > height;
}

List<PageOcrWord> _ocrAssignPageLines(List<PageOcrWord> words) {
  final bands = _ocrPageLineBands(words);
  final out = <PageOcrWord>[];
  for (var lineId = 0; lineId < bands.length; lineId++) {
    final band = bands[lineId];
    final paragraphBreak = lineId == 0
        ? false
        : _ocrPageParagraphBreakBetweenLines(bands[lineId - 1], band);
    for (var lineIndex = 0; lineIndex < band.length; lineIndex++) {
      final w = band[lineIndex];
      out.add(PageOcrWord(
        w.text,
        w.x,
        w.y,
        w.w,
        w.h,
        quad: w.quad,
        lineId: lineId,
        lineIndex: lineIndex,
        paragraphBreakBefore: paragraphBreak,
      ));
    }
  }
  return out;
}
