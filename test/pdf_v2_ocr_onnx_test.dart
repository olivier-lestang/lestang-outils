/* Lot 338: the smoke test of the onnxruntime runner on the real
   pinned models of assets/ocr: the detection answers a map of the
   geometry of its input, the black band of a white page gives its
   box, the recognition head answers the 18710 classes of the base
   dictionary and the CTC decode walks the logits. The library of
   the platform must sit beside the tests ( the CI downloads the
   .so, Windows wants onnxruntime.dll ), a missing library fails
   with the reason. SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_assets.dart';
import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_ctc.dart';
import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_det_post.dart';
import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_dict.dart';
import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_engine.dart';
import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_image_prep.dart';
import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_onnx.dart';

/* a white page with one black band, the detection must find it */
img.Image _bandedPage() {
  final white = img.ColorRgb8(255, 255, 255);
  final black = img.ColorRgb8(0, 0, 0);
  final page = img.Image(width: 640, height: 480);
  for (var y = 0; y < 480; y++) {
    for (var x = 0; x < 640; x++) {
      final band = x >= 160 && x <= 480 && y >= 200 && y <= 240;
      page.setPixel(x, y, band ? black : white);
    }
  }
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
    final page = _bandedPage();
    final prep = prepDetInput(page);
    final prob = await runner.runDet(prep);
    expect(prob.length, prep.width * prep.height);
    final boxes = boxesFromProbMap(prob, prep.width, prep.height);
    expect(boxes, isNotEmpty,
        reason: 'the detection model missed the black band');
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
    /* the band is no real text: the decode only proves the logits
       walk, the empty answer stays honest */
    ctcGreedyDecode(
        argmaxPerStep(logits.data, logits.steps, logits.classes), dict);
    /* the engine end to end on the real models */
    final engine = OcrEngine(runner: runner, dict: dict);
    final res = await engine.recognize(page);
    expect(res.modelsReady, isTrue);
  });
}
