/* Lot 503: pure Dart geometry around the native quadrilateral transform.
   Reading order and line ids are never recomputed after the inverse transform.
    */
import 'dart:math' as math;

import 'ocr_deskew_native.dart' show DeskewQuad;
import 'ocr_worker_protocol.dart' show OcrWorkerWord;

/// Reprojects deskewed word boxes with native quadrilaterals. Only the outer
/// box changes; text, score, line id and line index keep their OCR-space value.
List<OcrWorkerWord> ocrRestoreDeskewedWords(
    List<OcrWorkerWord> words, List<DeskewQuad> quads) {
  if (quads.length != words.length) {
    throw StateError('the native transform returned ${quads.length} '
        'quadrilaterals for ${words.length} words');
  }
  return [
    for (var i = 0; i < words.length; i++)
      () {
        final word = words[i];
        final q = quads[i];
        final xs = [q.x0, q.x1, q.x2, q.x3];
        final ys = [q.y0, q.y1, q.y2, q.y3];
        if (xs.any((v) => !v.isFinite) || ys.any((v) => !v.isFinite)) {
          throw StateError('the native transform returned a non-finite '
              'quadrilateral at word $i');
        }
        final left = xs.reduce(math.min).floor();
        final top = ys.reduce(math.min).floor();
        final right = xs.reduce(math.max).ceil();
        final bottom = ys.reduce(math.max).ceil();
        return OcrWorkerWord(
          word.text,
          word.score,
          left,
          top,
          right - left,
          bottom - top,
          quad: [q.x0, q.y0, q.x1, q.y1, q.x2, q.y2, q.x3, q.y3],
          lineId: word.lineId,
          lineIndex: word.lineIndex,
          paragraphBreakBefore: word.paragraphBreakBefore,
        );
      }(),
  ];
}
