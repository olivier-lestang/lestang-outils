/* Lot 480: the ceilings of the reader, lifted. Lot 481: the output
   ceilings removed altogether.
   The ordre of Olivier ( "s'il faut relever des plafonds voire les
   supprimer, fais-le ou augmente-les enormement" ) met the frame cap
   of 2048, which cut a printed line, and the output caps of 512 steps
   and 20000 classes, which sized a buffer the runtime could size
   itself. The frame stays at 16384 as the guard of a degenerate crop.
   The runtime now owns the output tensor and the core borrows its
   pointer, its length and its real shape: no steps cap, no classes
   cap, no dictionary sized retry and no output copy.
   These tests walk the SOURCE of the core and of its smoke, the way
   the lots 442 to 479 do: the C++ cannot run here, the contracts are
   the strings of the code. SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final core =
      File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final smoke = File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

  test('the frame of the reader no longer cuts a printed line', () {
    expect(core, contains('const int kRecFrameCap = 16384;'),
        reason: 'the frame of the reader still stops at the 2048 of the '
            'lot 442, so a line of 2480 pixels is cut into three frames '
            'before it is read');
    expect(core.contains('const int kRecFrameCap = 2048;'), isFalse,
        reason: 'the old cap stays in the source of the core');
    expect(core, contains('Paddle has no such cap'),
        reason: 'the core does not say why the cap is that high');
  });

  test('the steps and classes caps are gone', () {
    expect(core, contains('const float* logits = nullptr;'),
        reason: 'the reader still allocates its own logits buffer');
    expect(core, contains('logitsLength == steps * classes'),
        reason: 'the reader does not validate the real shape it borrowed');
    for (final gone in <String>[
      'kRecStepsCap',
      'kRecClassesCap',
      'gRecClassesSeen',
      'stepCap',
      'classCap',
      'capTry',
    ]) {
      expect(core.contains(gone), isFalse,
          reason: 'the old output cap $gone is still in the core');
    }
  });

  test('the core borrows both outputs instead of copying them', () {
    expect(core, contains('const float* prob = nullptr;'),
        reason: 'the detector still owns a probability map vector');
    expect(
        core,
        contains('&logits, &logitsLength, &steps, &classes, &trace);'),
        reason: 'the reader callback does not lend its pointer, shape '
            'and lot 483 trace metadata');
    expect(
        core,
        contains(
            'pdfo_line_confidence(idx.data(), steps, logits, classes);'),
        reason: 'the score still reads a copied logits vector');
    for (final gone in <String>[
      'std::vector<float> prob;',
      'std::vector<float> logits;',
      'prob.resize',
      'logits.resize',
      'prob.data()',
      'logits.data()',
    ]) {
      expect(core.contains(gone), isFalse,
          reason: 'the native output copy $gone is still in the core');
    }
  });

  test('the smoke proves a line of 4000 pixels in ONE segment', () {
    expect(smoke, contains('PDFO_CHECK(recW == 8000);'),
        reason: 'the smoke never checks that the frame of a line of 4000 '
            'pixels is the natural one, 48 * 4000 / 24');
    expect(smoke.contains('PDFO_CHECK(recW == 2048);'), isFalse,
        reason: 'the smoke still expects the frame to be cut at 2048');
    expect(
        smoke,
        contains('PDFO_CHECK(segs[0].x == 0 && segs[0].w == 4000 && '
            'segs[0].y == 0 &&'),
        reason: 'the smoke never checks that the splitter hands the whole '
            'line of 4000 pixels as one segment');
    expect(smoke, contains('std::vector<unsigned char> longStrip'),
        reason: 'the strip of the whole width is gone from the smoke');
  });

  test('the smoke proves a head of forty classes in ONE call', () {
    expect(smoke, contains('forty.classes = 40;'),
        reason: 'no fake head answers more classes than the dictionary of '
            'its yml, so the borrowed shape is never walked');
    expect(smoke, contains('out[s * n + k] = k < 8 ? rows[s][k] : 0.0f;'),
        reason: 'the fake head writes its rows at a stride of eight, so a '
            'head of forty classes writes outside its row');
    expect(smoke, contains('int classes = 8;'),
        reason: 'the fake head has no class count of its own');
    expect(smoke, contains('PDFO_CHECK(forty.calls == 1);'),
        reason: 'the smoke never proves that the wide head runs only once');
    expect(smoke, contains('pdfo_set_rec_max_width(20000);'),
        reason: 'the smoke never checks that the setter clamps the frame '
            'to its cap');
    expect(smoke, contains('PDFO_CHECK(pdfo_rec_max_width() == 16384);'),
        reason: 'the smoke never reads the new default of the frame');
    expect(smoke.contains('outCap'), isFalse,
        reason: 'the smoke still refuses an output because a cap is short');
  });

  test('the numbers of the lot, recomputed', () {
    /* the frame of a line: 48 pixels of height times its aspect, never
       under 320, never over the cap */
    int frameOf(int w, int h) {
      final natural = (48 * w / h).floor();
      return natural < 320 ? 320 : (natural > 16384 ? 16384 : natural);
    }

    /* the chunk of a line in the splitter: the cap times the height of
       the line over 48 */
    int chunkOf(int height) => 16384 * height ~/ 48;

    expect(frameOf(2480, 25), 4761,
        reason: 'a printed line of an A4 at 300 dpi fits in one frame of '
            '4761 columns now, where the 2048 of the lot 442 cut it');
    expect(frameOf(4000, 24), 8000,
        reason: 'the frame of the widest raster of the application is not '
            'the natural one');
    expect(frameOf(81, 21), 320,
        reason: 'the 320 of the lot 467 stops being the floor');
    expect(chunkOf(25), greaterThanOrEqualTo(2480),
        reason: 'a line of 2480 pixels is cut again');
    expect(chunkOf(12), greaterThanOrEqualTo(4000),
        reason: 'the frame cap no longer covers a raster of 4000 pixels '
            'down to a glyph of 12 pixels');
    expect(frameOf(4000, 1), 16384,
        reason: 'the cap no longer guards a degenerate crop of one pixel '
            'of height, which would ask 192000 columns');
  });
}
