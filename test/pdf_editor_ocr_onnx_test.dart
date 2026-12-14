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

/* the page of the walk of a real document ( lot 398 ): 1568 x
   1176 answers the detection input of an A4 at 216 dpi, the text
   rides at its natural size, no upscale. Two headline lines in
   arial48 and one body-size line in arial24, the small print the
   960 of the lot 337 starved had to answer */
img.Image _textPage() {
  final page = img.Image(width: 1568, height: 1176);
  img.fill(page, color: img.ColorRgb8(255, 255, 255));
  img.drawString(page, 'Lestang Outils', font: img.arial48, x: 294,
      y: 380, color: img.ColorRgb8(0, 0, 0));
  img.drawString(page, 'bonjour le monde', font: img.arial48, x: 294,
      y: 640, color: img.ColorRgb8(0, 0, 0));
  img.drawString(page, 'petite ligne du contrat', font: img.arial24,
      x: 294, y: 950, color: img.ColorRgb8(0, 0, 0));
  return _softened(page);
}

/* lot 398: the scan rides soft edges, the bitmap fonts answer
   hard 1-bit glyphs and the head reads the antialiased lines of
   the real documents: the resample round trip softens the page
   like a scan */
img.Image _softened(img.Image page) {
  final up = img.copyResize(page,
      width: page.width * 3,
      height: page.height * 3,
      interpolation: img.Interpolation.linear);
  return img.copyResize(up,
      width: page.width,
      height: page.height,
      interpolation: img.Interpolation.average);
}

/* lot 398: the head answers a clean line alone, three sizes of
   font, direct and softened: the diagnostics of the geometry, it
   rides the reasons when a step reddens */
Future<String> _sweep(OcrOnnxRunner runner, List<String> dict) async {
  final out = StringBuffer();
  for (final f in [img.arial14, img.arial24, img.arial48]) {
    for (final soft in [false, true]) {
      var page = img.Image(width: 900, height: 140);
      img.fill(page, color: img.ColorRgb8(255, 255, 255));
      img.drawString(page, 'bonjour le monde', font: f, x: 30, y: 30,
          color: img.ColorRgb8(0, 0, 0));
      if (soft) page = _softened(page);
      final line = trimToInk(page);
      final logits = await runner.runRec(prepRecInput(line));
      final t = ctcGreedyDecode(
          argmaxPerStep(logits.data, logits.steps, logits.classes), dict);
      out.write(' [${line.width}x${line.height} ');
      out.write(soft ? 'soft "' : 'direct "');
      out.write('$t]');
    }
  }
  return out.toString();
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
    /* lot 398: the walk of every box tells the story of the page,
       its rectangle, its score and what the recognition read of
       it ( the diagnostics of the walk of the new geometry ) */
    final walk = StringBuffer();
    var text = '';
    var seen = 0;
    for (final box in boxes) {
      if (seen >= 24) break;
      seen++;
      final crop = trimToInk(cropRect(
        page,
        (box.x / prep.ratio).round(),
        (box.y / prep.ratio).round(),
        (box.w / prep.ratio).round(),
        (box.h / prep.ratio).round()));
      final recIn = prepRecInput(crop);
      final logits = await runner.runRec(recIn);
      expect(logits.steps, greaterThan(0));
      expect(logits.classes, ocrBaseDictChars + 2);
      expect(logits.data.length, logits.steps * logits.classes);
      final t = ctcGreedyDecode(
          argmaxPerStep(logits.data, logits.steps, logits.classes),
          dict);
      walk.write(' [${box.x},${box.y} ${box.w}x${box.h} '
          '${box.score.toStringAsFixed(2)} "$t]');
      if (text.isEmpty) text = t;
    }
    expect(text, isNotEmpty,
        reason: 'the recognition head decoded nothing of any crop, '
        'the walk reads:$walk, the head alone '
        'reads:${await _sweep(runner, dict)}');
    /* the engine end to end on the real models */
    final engine = OcrEngine(runner: runner, dict: dict);
    final res = await engine.recognize(page);
    expect(res.modelsReady, isTrue);
    expect(res.words, isNotEmpty,
        reason: 'the engine found no word of the page, the walk '
        'reads:$walk');
    /* lot 398: the three lines of the page answer their words, the
       small print among them */
    expect(res.words.length, greaterThanOrEqualTo(3),
        reason: 'the lines of the page answered too few words '
        '(${res.words.length} of ${boxes.length} boxes), the walk '
        'reads:$walk, the head alone reads:'
        '${await _sweep(runner, dict)}');
    /* lot 397: the scores of the walk tell the cut: a clean print
       answers 0.9+, junk decodes under the 0.5 floor */
    var best = res.words.first.score;
    for (final w in res.words) {
      if (w.score > best) best = w.score;
    }
    expect(best, greaterThan(0.5),
        reason: 'the best word of the page scores $best only, the '
        'walk reads:$walk');
  });
}
