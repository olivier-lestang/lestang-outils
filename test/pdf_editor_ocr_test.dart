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

  test('the detection prep never grows a small page and folds a '
      'big one to the bound ( lot 398 )', () {
    final small = prepDetInput(_solid(100, 50, 255, 255, 255));
    expect(small.ratio, 1.0);
    expect(small.width, 128);
    expect(small.height, 64);
    final big = prepDetInput(_solid(1785, 2526, 255, 255, 255));
    expect(big.width, 1120);
    expect(big.height, 1568);
    expect(big.ratio, closeTo(1568 / 2526, 1e-9));
    /* the recognition keeps the 320 of its training shape, the
       wide lines answer their words through the splitter */
    expect(prepRecInput(_solid(1000, 50, 0, 0, 0)).width, 320);
    expect(prepRecInput(_solid(2400, 40, 0, 0, 0)).width, 320);
  });

  test('the recognition prep answers the frame of the head and '
      'the narrow crops pad dark ( lot 398 )', () {
    final rec = prepRecInput(_solid(200, 40, 0, 0, 0),
        height: 48, maxWidth: 320);
    expect(rec.height, 48);
    /* the crop answers the frame the head knows ( 320 of the
       yml ): the natural 240 px ride at their ratio, the rest
       of the frame pads white, the way the reference pads its
       batches */
    expect(rec.width, 320);
    expect(rec.data.length, 3 * 320 * 48);
    /* the pixel past the natural width reads the dark pad */
    expect(rec.data[48 * 320 - 1],
        closeTo((0.0 - 0.485) / 0.229, 1e-4));
    final wide = prepRecInput(_solid(2000, 40, 0, 0, 0),
        height: 48, maxWidth: 320);
    expect(wide.width, 320);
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
    /* the unclip grows the first box past its raw 4x3 */
    expect(boxes[0].x, lessThan(2));
    expect(boxes[0].w, greaterThan(4));
    expect(boxes[0].score, closeTo(0.9, 1e-6));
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

  test('the yml quotes of the dictionary strip from the entries '
      '( lot 399 )', () {
    /* the yml quotes its digits and punctuation ( a plain 0
       reads as a number to YAML ) and doubles the quote inside:
       the raw parser rode the decode, every digit read wrapped
       in quotes while the bare letters decoded fine */
    const yml = "PostProcess:\n  character_dict:\n  - a\n  - '0'\n"
        "  - '1'\r\n  - ''''\n  - '!'\n  - /\nNext:\n  x: 1";
    expect(parseOcrYmlDict(yml), ['a', '0', '1', "'", '!', '/']);
    expect(ctcGreedyDecode([2, 3, 4, 5], loadRecDict(yml)), "01'!");
  });

  test('the engine recognizes a page with a fake runner ( lot 335 )',
      () async {
    /* lot 398: the 64 x 64 page of the lot 335 grew to 960 x 960
       under the old prep ( the fake paints at 100..199 and its
       prob map died at 4096 on the CI ), the ratio cap keeps the
       320 x 320 and the paint stays inside */
    final page = _solid(320, 320, 0, 0, 0);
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

  test('without models the engine answers honestly ( lot 335 )',
      () async {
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

  test('the line crop answers its words at its gaps ( lot 398 )',
      () {
    /* two words of ink separated by a wide white gap, the height
       rides the unclip margin of a real crop */
    final crop = img.Image(width: 200, height: 60);
    img.fill(crop, color: img.ColorRgb8(255, 255, 255));
    void ink(int x0, int x1) {
      for (var x = x0; x <= x1; x++) {
        for (var y = 20; y <= 40; y++) {
          crop.setPixel(x, y, img.ColorRgb8(0, 0, 0));
        }
      }
    }

    ink(10, 60);
    ink(120, 170);
    final words = splitCropWords(crop);
    expect(words.length, 2);
    expect(words[0].x, 10);
    expect(words[0].image.width, 51);
    /* lot 399 fix: the word crop rides the full height of the line
       crop, the vertical scale of the training */
    expect(words[0].y, 0);
    expect(words[0].image.height, 60);
    expect(words[1].x, 120);
    expect(words[1].image.width, 51);
  });

  test('a narrow gap never cuts and a white crop answers nothing '
      '( lot 398 )', () {
    final crop = img.Image(width: 200, height: 60);
    img.fill(crop, color: img.ColorRgb8(255, 255, 255));
    for (var x = 10; x <= 170; x++) {
      for (var y = 20; y <= 40; y++) {
        crop.setPixel(x, y, img.ColorRgb8(0, 0, 0));
      }
    }
    /* the letter spacing of the word: 3 px under the 4 px gap
       bound of its 21 px glyph band, the word stays whole */
    for (var x = 90; x <= 92; x++) {
      for (var y = 20; y <= 40; y++) {
        crop.setPixel(x, y, img.ColorRgb8(255, 255, 255));
      }
    }
    final words = splitCropWords(crop);
    expect(words.length, 1);
    expect(words[0].image.width, 161);
    final white = img.Image(width: 100, height: 60);
    img.fill(white, color: img.ColorRgb8(255, 255, 255));
    expect(splitCropWords(white), isEmpty);
  });

  test('a word crop rides the full height of the line crop '
      '( lot 399 fix )', () {
    final crop = img.Image(width: 200, height: 60);
    img.fill(crop, color: img.ColorRgb8(255, 255, 255));
    for (var x = 10; x <= 60; x++) {
      for (var y = 20; y <= 40; y++) {
        crop.setPixel(x, y, img.ColorRgb8(0, 0, 0));
      }
    }
    final words = splitCropWords(crop);
    expect(words.length, 1);
    expect(words[0].image.width, 51);
    expect(words[0].y, 0);
    expect(words[0].image.height, 60);
  });

  test('every word crop rides the full line height, whatever the '
      'band of its neighbour ( lot 399 fix )', () {
    final crop = img.Image(width: 200, height: 60);
    img.fill(crop, color: img.ColorRgb8(255, 255, 255));
    /* a tall word, its band is 21 px */
    for (var x = 10; x <= 60; x++) {
      for (var y = 20; y <= 40; y++) {
        crop.setPixel(x, y, img.ColorRgb8(0, 0, 0));
      }
    }
    /* a short word of digits under a tall neighbour */
    for (var x = 120; x <= 150; x++) {
      for (var y = 30; y <= 40; y++) {
        crop.setPixel(x, y, img.ColorRgb8(0, 0, 0));
      }
    }
    final words = splitCropWords(crop);
    expect(words.length, 2);
    expect(words[0].y, 0);
    expect(words[0].image.height, 60);
    expect(words[1].x, 120);
    expect(words[1].y, 0);
    expect(words[1].image.height, 60);
  });

  test('the words pack into chunks of bounded aspect ( lot 399 )',
      () {
    final crop = img.Image(width: 200, height: 60);
    img.fill(crop, color: img.ColorRgb8(255, 255, 255));
    void ink(int x0, int x1) {
      for (var x = x0; x <= x1; x++) {
        for (var y = 30; y <= 40; y++) {
          crop.setPixel(x, y, img.ColorRgb8(0, 0, 0));
        }
      }
    }

    ink(10, 29);
    ink(36, 55);
    ink(62, 81);
    /* three digit words of 20 px, the band is 11 px, the chunk
       bound is 5.5 * 11 = 60 px: the first two pack ( 46 px ),
       the third opens a new chunk */
    final words = splitCropWords(crop);
    expect(words.length, 2);
    expect(words[0].x, 10);
    expect(words[0].image.width, 46);
    expect(words[0].y, 0);
    expect(words[0].image.height, 60);
    expect(words[1].x, 62);
    expect(words[1].image.width, 20);
  });
}
