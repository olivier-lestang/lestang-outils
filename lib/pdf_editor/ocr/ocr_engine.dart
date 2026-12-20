/* Lot 403: the OCR engine of the editor. The pipeline of the
   lots 335-399 ( the det prep, the det post, the band splitter,
   the rec prep, the argmax, the CTC greedy decode ) lives in the
   C++ core of the lot 402 now: the engine hands the page, the
   yml dictionary and the inference callbacks to the FFI binding
   of ocr_native.dart, the pure Dart twins and their tests are
   gone, the native smoke of the CI audits every piece.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data' show Uint8List;

import 'package:image/image.dart' as img;

import 'ocr_native.dart';
import 'ocr_rec_trace.dart' show traceOcrStage;

/// One detected text box, in the coordinates of the page.
class DetBox {
  DetBox(this.x, this.y, this.w, this.h, this.score);

  /// The left edge.
  final int x;

  /// The top edge.
  final int y;

  /// The width.
  final int w;

  /// The height.
  final int h;

  /// The mean confidence of the words of the box.
  final double score;
}

/// One recognized word, its box in the coordinates of the page.
class OcrWord {
  OcrWord(this.text, this.score, this.box);

  /// The decoded text.
  final String text;

  /// The mean confidence of the steps.
  final double score;

  /// The box in the original page coordinates.
  final DetBox box;
}

/// The result of one page.
class OcrPageResult {
  OcrPageResult({required this.modelsReady, required this.words});

  /// True once the core answered, false never: the engine builds
  /// only when the native core resolves.
  final bool modelsReady;

  /// The recognized words, reading order.
  final List<OcrWord> words;
}

/// Converts one decoded image to packed RGB once. The ordinary recognize path
/// walks this exact conversion and its trace markers; the realignment of
/// lot 518 decodes through the shared image core instead.
Uint8List ocrImageRgb(img.Image page) {
  final w = page.width;
  final h = page.height;
  traceOcrStage('rgb', 'begin', w, h, 0);
  final rgb = Uint8List(w * h * 3);
  var i = 0;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final p = page.getPixel(x, y);
      rgb[i++] = p.r.toInt();
      rgb[i++] = p.g.toInt();
      rgb[i++] = p.b.toInt();
    }
  }
  traceOcrStage('rgb', 'end', w, h, 0);
  return rgb;
}

/// The OCR of one page: the pixels and the yml walk the native
/// core, the onnxruntime answers its two callbacks.
class OcrEngine {
  OcrEngine({required this.infer, required this.yml});

  /// The synchronous inference of the two models.
  final OcrNativeInference infer;

  /// The yml config of the recognition model, the dictionary the
  /// core decodes with.
  final String yml;

  /// True when the native core of the runner resolves.
  bool get coreReady => nativeRecognizeWords() != null;

  /// Recognizes the text of one page image. Throws when the
  /// native core never resolved: the worker refuses its build
  /// first, a silent empty page never walks.
  Future<OcrPageResult> recognize(img.Image page) =>
      recognizeRgb(ocrImageRgb(page), page.width, page.height);

  /// Recognizes packed RGB directly. For realign this is the single resampled
  /// cache; line ids and text are built in this space before reprojection.
  Future<OcrPageResult> recognizeRgb(Uint8List rgb, int w, int h) {
    final native = nativeRecognizeWords();
    if (native == null) {
      throw StateError('the native OCR core never resolved, the '
          'runner of the desktop links it');
    }
    if (w <= 0 || h <= 0 || rgb.length != w * h * 3) {
      throw ArgumentError('the RGB page answers ${rgb.length} bytes for '
          '${w}x$h');
    }
    final words = native(rgb, w, h, yml, infer);
    return Future.value(OcrPageResult(
        modelsReady: true,
        words: [
          for (final nw in words)
            OcrWord(nw.text, nw.score,
                DetBox(nw.x, nw.y, nw.w, nw.h, nw.score)),
        ]));
  }
}
