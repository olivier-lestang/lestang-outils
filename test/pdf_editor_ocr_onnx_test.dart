/* Lot 338: the smoke test of the onnxruntime runner on the real
   pinned models of assets/ocr: the detection answers a map of the
   geometry of its input, the arial text of a white page gives its
   boxes, the recognition head answers the 18710 classes of the
   base dictionary and the CTC decode reads the glyphs back. The
   library of the platform must sit beside the tests ( the CI
   downloads the .so, Windows wants onnxruntime.dll ), a missing
   library fails with the reason. SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lestang_outils/pdf_editor/ocr/ocr_assets.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_ctc.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_det_post.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_dict.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_engine.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_image_prep.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_onnx.dart';
import 'package:lestang_outils/pdf_editor/ocr/ppocrv6.dart';

/* a white page with three lines of arial text, the real stimulus
   of the models ( the solid rectangles read like the hard
   negatives the training taught the detector to ignore ). The
   lot 398 adds a body-size line: the detection input walks at
   1568 now, a line the 960 of the lot 337 starved had to answer */
img.Image _textPage() {
  final page = img.Image(width: 640, height: 480);
  img.fill(page, color: img.ColorRgb8(255, 255, 255));
  img.drawString(page, 'Lestang Outils', font: img.arial48, x: 120, y: 150,
      color: img.ColorRgb8(0, 0, 0));
  img.drawString(page, 'bonjour le monde', font: img.arial48, x: 120, y: 280,
      color: img.ColorRgb8(0, 0, 0));
  img.drawString(page, 'petite ligne du contrat', font: img.arial14, x: 120,
      y: 420, color: img.ColorRgb8(0, 0, 0));
  return page;
}

void main() {
  test('the pinned models run on the onnxruntime ( lot 338 )',
      () async {
    final det = await File(ocrDetFile.asset).readAsBytes();
    expect(ocrSha256Of(det), ocrDetFile.sha256);
    final rec = await File(ocrBaseRecFile.asset).readAsBytes();
    expect(ocrSha256Of(rec), ocrBaseRecFile.sha256);
    final dict =
        loadRecDict(await File(ocrBaseDictFile.asset).readAsString());
    expect(dict.length, ocrBaseDictChars + 1);
    OcrOnnxRunner runner;
    try {
      runner = OcrOnnxRunner.open(
          detModel: det, recModel: rec, recClasses: ocrBaseDictChars + 2);
    } catch (e) {
      fail('the onnxruntime never opened or the models never loaded '
          '( $e ): the library must sit beside the tests, the CI '
          'answers OCR_ORT_LIB, Windows wants onnxruntime.dll');
    }
    addTearDown(runner.close);
    final page = _textPage();
    final prep = prepDetInput(page);
    final prob = await runner.runDet(prep);
    expect(prob.length, prep.width * prep.height);
    /* the peak of the map rides the annotations on a flat answer:
       the model must see the text */
    var peak = 0.0;
    for (final v in prob) {
      if (v > peak) peak = v;
    }
    expect(peak, greaterThan(ppocrv6DetBoxThreshold),
        reason: 'the map peaks at $peak only, the det outputs answer '
        '${runner.detOutputNames}');
    final boxes = boxesFromProbMap(prob, prep.width, prep.height);
    expect(boxes, isNotEmpty,
        reason: 'the detection model missed the text ( peak $peak )');
    /* the first box maps back to the page, its crop walks the
       recognition head */
    final box = boxes[0];
    final crop = cropRect(
        page,
        (box.x / prep.ratio).round(),
        (box.y / prep.ratio).round(),
        (box.w / prep.ratio).round(),
        (box.h / prep.ratio).round());
    final recIn = prepRecInput(crop);
    final logits = await runner.runRec(recIn);
    expect(logits.steps, greaterThan(0));
    expect(logits.classes, ocrBaseDictChars + 2);
    expect(logits.data.length, logits.steps * logits.classes);
    /* the arial glyphs are real text: the decode answers words */
    final idx = argmaxPerStep(logits.data, logits.steps, logits.classes);
    final text = ctcGreedyDecode(idx, dict);
    expect(text, isNotEmpty,
        reason: 'the recognition head decoded nothing of the crop');
    /* the engine end to end on the real models */
    final engine = OcrEngine(runner: runner, dict: dict);
    final res = await engine.recognize(page);
    expect(res.modelsReady, isTrue);
    expect(res.words, isNotEmpty,
        reason: 'the engine found no word of the page');
    /* lot 398: the three lines of the page answer their words, the
       small print among them */
    expect(res.words.length, greaterThanOrEqualTo(3),
        reason: 'the lines of the page answered too few words');
    /* lot 397: the scores of the walk tell the cut: a clean print
       answers 0.9+, junk decodes under the 0.5 floor. The smoke
       never read the scores before, a pipeline that decodes
       garbage walked green */
    var best = res.words.first.score;
    for (final w in res.words) {
      if (w.score > best) best = w.score;
    }
    expect(best, greaterThan(0.5),
        reason: 'the best word of the page scores $best only');
  });
}
