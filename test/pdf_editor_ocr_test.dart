/* Lot 335: the tests of the pure Dart PP-OCRv6 pipeline of the
   b_ocr button: the prep geometry, the detection boxes, the CTC
   decode, the dictionary and the engine end to end with a fake
   runner. SPDX-License-Identifier: MIT. */
import 'dart:math' show exp;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lestang_outils/pdf_editor/ocr/ocr_ctc.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_det_post.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_dict.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_engine.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_image_prep.dart';

img.Image _solid(int w, int h, int r, int g, int b) {
  final im = img.Image(width: w, height: h);
  final c = img.ColorRgb8(r, g, b);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      im.setPixel(x, y, c);
    }
  }
  return im;
}

class _FakeRunner implements OcrModelRunner {
  @override
  Future<Float32List> runDet(PrepInput input) async {
    final w = input.width;
    final h = input.height;
    final prob = Float32List(w * h);
    for (var y = 100; y < 150; y++) {
      for (var x = 100; x < 200; x++) {
        prob[y * w + x] = 0.9;
      }
    }
    return prob;
  }

  @override
  Future<RecLogits> runRec(PrepInput input) async {
    const steps = 4, classes = 3;
    final data = Float32List(steps * classes);
    data[1] = 5.0; /* step 0 answers class 1, the 'h' of the dict */
    data[2 * classes + 2] = 5.0; /* step 2 answers class 2, the 'i' */
    return (data: data, steps: steps, classes: classes);
  }
}

void main() {
  test('the detection prep letterboxes and normalizes ( lot 335 )', () {
    final page = _solid(100, 50, 255, 255, 255);
    final prep = prepDetInput(page, maxSide: 64, multiple: 32);
    expect(prep.width, 64);
    expect(prep.height, 32);
    expect(prep.ratio, closeTo(0.64, 1e-9));
    expect(prep.data.length, 3 * 64 * 32);
    /* a white pixel normalizes to ( 1 - mean ) / std, per channel */
    expect(prep.data[0], closeTo((1.0 - 0.485) / 0.229, 1e-4));
    expect(prep.data[64 * 32], closeTo((1.0 - 0.456) / 0.224, 1e-4));
    expect(prep.data[2 * 64 * 32], closeTo((1.0 - 0.406) / 0.225, 1e-4));
  });

  test('the recognition prep keeps the aspect and the bound '
      '( lot 335 )', () {
    final rec = prepRecInput(_solid(200, 40, 0, 0, 0),
        height: 48, maxWidth: 320);
    expect(rec.height, 48);
    expect(rec.width, 240);
    expect(rec.data.length, 3 * 240 * 48);
    final wide = prepRecInput(_solid(2000, 40, 0, 0, 0),
        height: 48, maxWidth: 320);
    expect(wide.width, 320);
    /* lot 398: the default bound follows the lines of a page, a
       50 to 1 crop keeps its ratio at 48 px */
    expect(prepRecInput(_solid(2000, 40, 0, 0, 0)).width, 1280);
  });

  test('the probability map answers its boxes in reading order '
      '( lot 335 )', () {
    const w = 12, h = 12;
    final map = Float32List(w * h);
    for (var y = 3; y <= 5; y++) {
      for (var x = 2; x <= 5; x++) {
        map[y * w + x] = 0.9;
      }
    }
    for (var y = 8; y <= 10; y++) {
      for (var x = 8; x <= 10; x++) {
        map[y * w + x] = 0.8;
      }
    }
    map[0] = 0.9; /* a 1x1 component drops below the min side */
    final boxes = boxesFromProbMap(map, w, h);
    expect(boxes.length, 2);
    expect(boxes[0].y, lessThan(boxes[1].y));
    /* the unclip grows the first box past its raw 4x3, on
       EVERY side ( the d / 2 of the lot 335 halved it ) */
    expect(boxes[0].x, lessThan(2));
    expect(boxes[0].w, greaterThan(4));
    expect(boxes[0].h, greaterThan(6));
    expect(boxes[0].score, closeTo(0.9, 1e-6));
  });

  test('one component answers one box per text line ( lot 398 )', () {
    const w = 24, h = 12;
    final map = Float32List(w * h);
    void fill(int y0, int y1, int x0, int x1) {
      for (var y = y0; y <= y1; y++) {
        for (var x = x0; x <= x1; x++) {
          map[y * w + x] = 0.9;
        }
      }
    }
    fill(2, 4, 2, 20);
    for (var y = 5; y <= 6; y++) {
      map[y * w + 2] = 0.9; /* a stem joins the two lines */
    }
    fill(7, 9, 2, 20);
    final boxes = boxesFromProbMap(map, w, h);
    /* the stem answers one pixel a row, the thin cut never glues
       the two lines into one box */
    expect(boxes.length, 2);
    expect(boxes[0].y, lessThan(boxes[1].y));
    expect(boxes[0].h, greaterThan(5));
    expect(boxes[0].score, closeTo(0.9, 1e-6));
  });

  test('the wide gap of a table splits the chunks of a band '
      '( lot 398 )', () {
    const w = 44, h = 10;
    final map = Float32List(w * h);
    for (var y = 0; y <= 2; y++) {
      for (var x = 2; x <= 42; x++) {
        map[y * w + x] = 0.9; /* the header spans the table */
      }
    }
    for (var y = 4; y <= 6; y++) {
      for (var x = 2; x <= 12; x++) {
        map[y * w + x] = 0.9;
      }
      for (var x = 30; x <= 40; x++) {
        map[y * w + x] = 0.9;
      }
    }
    final boxes = boxesFromProbMap(map, w, h);
    /* one component: the header joins the two cells. The empty
       cut separates the bands, the 17 empty columns between the
       cells split the second one: the header, then the two cells
       of the same line, left to right */
    expect(boxes.length, 3);
    expect(boxes[0].w, greaterThan(30));
    expect(boxes[1].x, lessThan(boxes[2].x));
    expect(boxes[1].w, lessThan(20));
    expect(boxes[2].w, lessThan(20));
  });

  test('the word spaces of a line never split ( lot 398 )', () {
    const w = 30, h = 8;
    final map = Float32List(w * h);
    for (var x = 2; x <= 25; x++) {
      map[1 * w + x] = 0.9; /* a thin row bleeds over the gap */
    }
    for (var y = 2; y <= 4; y++) {
      for (final span in [
        [2, 12],
        [15, 25]
      ]) {
        for (var x = span[0]; x <= span[1]; x++) {
          map[y * w + x] = 0.9;
        }
      }
    }
    final boxes = boxesFromProbMap(map, w, h);
    /* the bleed keeps the two words one component, the two empty
       columns under the gap cut never split the band */
    expect(boxes.length, 1);
    expect(boxes[0].w, greaterThan(23));
  });

  test('the crop trims to its ink ( lot 398 )', () {
    final src = _solid(100, 60, 255, 255, 255);
    /* black ink in the middle, margins everywhere */
    for (var y = 20; y <= 40; y++) {
      for (var x = 30; x <= 60; x++) {
        src.setPixel(x, y, img.ColorRgb8(0, 0, 0));
      }
    }
    final t = trimToInk(src);
    expect(t.width, 31);
    expect(t.height, 21);
    /* a crop without ink answers itself */
    final blank = trimToInk(_solid(40, 30, 255, 255, 255));
    expect(blank.width, 40);
  });

  test('the CTC decode collapses the repeats and drops the blank '
      '( lot 335 )', () {
    const dict = ['a', 'b', 'c'];
    expect(ctcGreedyDecode([1, 1, 0, 2, 2, 3], dict), 'abc');
    expect(ctcGreedyDecode([1, 0, 1], dict), 'aa');
    expect(ctcGreedyDecode([0, 0], dict), '');
    expect(ctcGreedyDecode([9], dict), '');
    expect(
        argmaxPerStep(Float32List.fromList([0, 5, 1, 3, 0, 0]), 2, 3),
        [1, 0]);
    expect(maxSoftmax(Float32List.fromList([0, 2]), 2),
        closeTo(1 / (1 + exp(-2)), 1e-6));
  });

  test('the yml dictionary parses and the space closes it ( lot 337 )',
      () {
    const yml = 'PostProcess:\n  character_dict:\n  - a\n  - b\r\n'
        '  - c\nNext:\n  x: 1';
    expect(parseOcrYmlDict(yml), ['a', 'b', 'c']);
    expect(loadRecDict(yml), ['a', 'b', 'c', ' ']);
    expect(ctcGreedyDecode([1, 4], loadRecDict(yml)), 'a ');
  });

  test('the engine recognizes a page with a fake runner ( lot 335 )', () async {
    final page = _solid(64, 64, 0, 0, 0);
    final engine =
        OcrEngine(runner: _FakeRunner(), dict: const ['h', 'i']);
    expect(engine.modelsReady, isTrue);
    final res = await engine.recognize(page);
    expect(res.modelsReady, isTrue);
    expect(res.words.length, 1);
    expect(res.words[0].text, 'hi');
    expect(res.words[0].score, greaterThan(0.5));
    expect(res.words[0].box.w, greaterThan(0));
  });

  test('without models the engine answers honestly ( lot 335 )', () async {
    final engine = OcrEngine(runner: null, dict: const ['h']);
    expect(engine.modelsReady, isFalse);
    final res = await engine.recognize(_solid(32, 32, 0, 0, 0));
    expect(res.modelsReady, isFalse);
    expect(res.words, isEmpty);
  });

  test('a row of probabilities keeps its max, a row of logits '
      'takes the softmax ( lot 397 )', () {
    const classes = 5;
    final probs = Float32List(classes);
    probs[0] = 0.02;
    probs[1] = 0.9;
    probs[2] = 0.02;
    probs[3] = 0.03;
    probs[4] = 0.03;
    expect(stepConfidence(probs, classes), closeTo(0.9, 1e-6));
    /* the softmax of a row that was already normalized answers a
       hundredth: the bug of the lot 335 */
    expect(maxSoftmax(probs, classes), lessThan(0.45));
    final logits = Float32List(classes);
    logits[1] = 12.0;
    expect(stepConfidence(logits, classes), greaterThan(0.99));
  });
}
