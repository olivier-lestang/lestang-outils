/* Lot 335: the OCR engine of the editor, the pure Dart pipeline
   around the two PP-OCRv6 small models: the detection feeds the
   boxes, the recognition feeds the CTC decode. The model runner
   ( the ONNX runtime ) lands with the lot 335b, until then the
   engine answers modelsReady false and never fakes a word.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'package:image/image.dart';

import 'ocr_ctc.dart';
import 'ocr_det_post.dart';
import 'ocr_image_prep.dart';

/// The logits of one recognition batch, row major
/// [steps][classes].
typedef RecLogits = ({Float32List data, int steps, int classes});

/// The two models behind one interface: the lot 335b injects the
/// ONNX runtime, the tests inject a fake.
abstract class OcrModelRunner {
  /// The probability map of the detection model, row major
  /// [h][w] with the geometry of [input].
  Future<Float32List> runDet(PrepInput input);

  /// The logits of the recognition model over the crop of [input].
  Future<RecLogits> runRec(PrepInput input);
}

/// One recognized word, its box in the coordinates of the page.
class OcrWord {
  OcrWord(this.text, this.score, this.box);

  /// The decoded text.
  final String text;

  /// The mean confidence of the steps ( probabilities or
  /// logits, the stepConfidence of the lot 397 ).
  final double score;

  /// The box in the original page coordinates.
  final DetBox box;
}

/// The result of one page.
class OcrPageResult {
  OcrPageResult({required this.modelsReady, required this.words});

  /// False until the models and the dictionary are bundled.
  final bool modelsReady;

  /// The recognized words, reading order.
  final List<OcrWord> words;
}

/// The pipeline: prep, detection, boxes, crops, recognition, CTC.
class OcrEngine {
  OcrEngine({this.runner, this.dict});

  /// The model runner, null until the lot 335b.
  final OcrModelRunner? runner;

  /// The character dictionary, null until the lot 335b.
  final List<String>? dict;

  /// True when the runner and the dictionary both answer.
  bool get modelsReady =>
      runner != null && dict != null && dict!.isNotEmpty;

  /// Recognizes the text of one page image.
  Future<OcrPageResult> recognize(Image page) async {
    final r = runner;
    final d = dict;
    if (r == null || d == null || d.isEmpty) {
      return OcrPageResult(modelsReady: false, words: const []);
    }
    final det = prepDetInput(page);
    final prob = await r.runDet(det);
    final boxes = boxesFromProbMap(prob, det.width, det.height);
    final words = <OcrWord>[];
    for (final b in boxes) {
      final ox = (b.x / det.ratio).round();
      final oy = (b.y / det.ratio).round();
      final ow = (b.w / det.ratio).round();
      final oh = (b.h / det.ratio).round();
      /* lot 398: the band the detector marks covers the core of
         the glyphs, the unclip of a wide box grows the height
         barely ( the CI measured a 39 px crop for 48 px glyphs ):
         without a margin the recognition reads half letters and
         decodes charpie. The crop grows by 40 % of the band
         height above and below, 30 % on the sides */
      final padY = (oh * 0.4).round();
      final padX = (oh * 0.3).round();
      final px = ox - padX;
      final py = oy - padY;
      final crop =
          cropRect(page, px, py, ow + 2 * padX, oh + 2 * padY);
      /* lot 398: the head only knows the ratio of its training
         ( 320 over 48 ): the crop answers its words and every
         word walks the head at its native ratio */
      for (final seg in splitCropWords(crop)) {
        final rec = prepRecInput(seg.image);
        final logits = await r.runRec(rec);
        final idx =
            argmaxPerStep(logits.data, logits.steps, logits.classes);
        final text = ctcGreedyDecode(idx, d);
        if (text.isEmpty) continue;
        var sum = 0.0;
        for (var s = 0; s < logits.steps; s++) {
          final row = Float32List.sublistView(
              logits.data, s * logits.classes, (s + 1) * logits.classes);
          sum += stepConfidence(row, logits.classes);
        }
        words.add(OcrWord(
            text,
            sum / logits.steps,
            DetBox(px + seg.x, py + seg.y, seg.image.width, seg.image.height,
                b.score)));
      }
    }
    return OcrPageResult(modelsReady: true, words: words);
  }
}
