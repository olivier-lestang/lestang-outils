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

/* a white page with two lines of arial text, the real stimulus of
   the models ( the solid rectangles read like the hard negatives
   the training taught the detector to ignore ) */
img.Image _textPage() {
  final page = img.Image(width: 640, height: 480);
  img.fill(page, color: img.ColorRgb8(255, 255, 255));
  img.drawString(page, 'Lestang Outils', font: img.arial48, x: 120, y: 150,
      color: img.ColorRgb8(0, 0, 0));
  img.drawString(page, 'bonjour le monde', font: img.arial48, x: 120, y: 280,
      color: img.ColorRgb8(0, 0, 0));
  return page;
}

/* lot 398: an A4 at 216 dpi, the geometry of the real scans: the
   prep folds it to 1120 x 1568 ( the old bound of 960 starved
   the detector ) and the long line walks the recognition head
   past the old 320 bound, the squashed crops read charpie */
img.Image _widePage() {
  final page = img.Image(width: 1785, height: 2526);
  img.fill(page, color: img.ColorRgb8(255, 255, 255));
  img.drawString(page, 'Lestang Outils bonjour le monde',
      font: img.arial48, x: 140, y: 300, color: img.ColorRgb8(0, 0, 0));
  img.drawString(page,
      'Lestang Outils bonjour le monde de la reconnaissance',
      font: img.arial48, x: 100, y: 700, color: img.ColorRgb8(0, 0, 0));
  /* lot 399: a small line with digits, the geometry of a real scan
     ( ~24 px glyphs on the 216 dpi page ): the engine crop used to
     dilute them to ~22 px of the 48 px frame and the head read the
     digits as quotes */
  img.drawString(page, 'facture 368 19 001870 du 12/01/2019',
      font: img.arial24, x: 100, y: 1100, color: img.ColorRgb8(0, 0, 0));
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
    final bx = (box.x / prep.ratio).round();
    final by = (box.y / prep.ratio).round();
    final bw = (box.w / prep.ratio).round();
    final bh = (box.h / prep.ratio).round();
    /* lot 398: the same margin the engine grows around the band,
       the raw map box clips the glyphs ( the CI measured 40 px of
       crop for 48 px glyphs ) and the head reads half letters */
    final padY = (bh * 0.4).round();
    final padX = (bh * 0.3).round();
    final crop = cropRect(
        page, bx - padX, by - padY, bw + 2 * padX, bh + 2 * padY);
    final recIn = prepRecInput(crop);
    final logits = await runner.runRec(recIn);
    expect(logits.steps, greaterThan(0));
    expect(logits.classes, ocrBaseDictChars + 2);
    expect(logits.data.length, logits.steps * logits.classes);
    /* the arial glyphs are real text: the decode answers words */
    final idx = argmaxPerStep(logits.data, logits.steps, logits.classes);
    final text = ctcGreedyDecode(idx, dict);
    /* lot 398: the failure dumps the geometry the CI saw, the
       annotations are the only readable channel of the runner */
    final detDump = boxes
        .map((b) =>
            '${b.x},${b.y} ${b.w}x${b.h} s${b.score.toStringAsFixed(2)}')
        .join(' | ');
    expect(
        text,
        isNotEmpty,
        reason: 'prep ${prep.width}x${prep.height} crop '
            '${crop.width}x${crop.height} rec ${recIn.width}x'
            '${recIn.height} boxes [$detDump] decoded "$text"');
    /* the engine end to end on the real models */
    final engine = OcrEngine(runner: runner, dict: dict);
    final res = await engine.recognize(page);
    expect(res.modelsReady, isTrue);
    expect(res.words, isNotEmpty,
        reason: 'the engine found no word of the page');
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

  test('the A4 at 216 dpi folds to 1568 and the long line answers '
      'its words ( lot 398 )', () async {
    final det = await File(ocrDetFile.asset).readAsBytes();
    final rec = await File(ocrBaseRecFile.asset).readAsBytes();
    final dict =
        loadRecDict(await File(ocrBaseDictFile.asset).readAsString());
    OcrOnnxRunner runner;
    try {
      runner = OcrOnnxRunner.open(
          detModel: det, recModel: rec, recClasses: ocrBaseDictChars + 2);
    } catch (e) {
      fail('the onnxruntime never opened or the models never loaded '
          '( $e )');
    }
    addTearDown(runner.close);
    final page = _widePage();
    final prep = prepDetInput(page);
    /* the page folds to 1120 x 1568: the pinned export must take
       the geometry, the old smoke never walked past 960 */
    expect(prep.width, 1120);
    expect(prep.height, 1568);
    /* lot 398: the det boxes of the folded page, the failure
       dumps them and every decoded word, the annotations are the
       only readable channel of the runner */
    final prob = await runner.runDet(prep);
    final dets = boxesFromProbMap(prob, prep.width, prep.height);
    final detDump = dets
        .take(14)
        .map((b) =>
            '${b.x},${b.y} ${b.w}x${b.h} s${b.score.toStringAsFixed(2)}')
        .join(' | ');
    final engine = OcrEngine(runner: runner, dict: dict);
    final res = await engine.recognize(page);
    expect(res.modelsReady, isTrue);
    expect(res.words, isNotEmpty,
        reason: 'the detection missed the wide page: [$detDump]');
    final text = res.words.map((w) => w.text).join(' ');
    final wordDump = res.words
        .map((w) =>
            '"${w.text}" ${w.box.w}x${w.box.h} +${w.box.x},${w.box.y} '
            's${w.score.toStringAsFixed(2)}')
        .join(' | ');
    expect(
        text,
        contains('monde'),
        reason: 'words [$wordDump] det [$detDump]');
    expect(text, contains('Lestang'),
        reason: 'the words of the page read $text');
    /* lot 399: the digits of the small line read as digits, not as
       quotes: the word crops ride their ink band now */
    expect(text, contains('001870'),
        reason: 'the digits of the small line read $text '
            'words [$wordDump] det [$detDump]');
    /* the two long lines answer their words, not two charpie
       crops: the first draft fed the whole ~1400 px line to the
       head and the CI read "uu mmmmmmm" of clean arial glyphs */
    expect(res.words.length, greaterThan(4),
        reason: 'the lines answered ${res.words.length} words '
        'only: $text');
    /* the words read at their native ratio, the best one decodes
       above the 0.5 floor of the lot 397 */
    var best = 0.0;
    for (final w in res.words) {
      if (w.score > best) best = w.score;
    }
    expect(best, greaterThan(0.5),
        reason: 'the best word of the page scored $best');
  });
}
