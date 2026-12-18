/* Lot 442: the frame of the recognition takes the natural width of
   the printed line, PROVEN by the source itself. The lot 402 pinned
   the 320 of its training and packed the words of a line into chunks
   of bounded aspect, so the head read a full line of an invoice
   through a frame three times too narrow and a table cell through a
   frame that carried pieces of its neighbours. resize_norm_img of
   Paddle builds the frame the other way: the height 48, the width
   the ratio of the line asks for, the line never cut. The crop of a
   box is now the box itself, the unclip already carries the margin
   of the polygon, and a head that refuses a wide frame drops the
   whole process on the 320 of the lot 402 instead of answering -4.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final header =
      File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
  final smoke =
      File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

  test('the frame of the head takes the natural width of the line '
      '( lot 442 )', () {
    expect(
        core,
        contains(
            'const int kRecFrameCap = 16384;'),
        reason: 'the cap of the frame of the head is gone');
    expect(
        core,
        contains(
            'const int need = 3 * rec * kRecHeight;'),
        reason: 'the frame pads a fixed width again');
    expect(
        core,
        contains(
            'if ((int)recFrame.size() < frameNeed) {'),
        reason: 'the frame of the line never grows to its width');
    expect(
        core,
        contains(
            'const size_t plane = (size_t)rec * kRecHeight;'),
        reason: 'the plane of the frame is not the frame');
    expect(
        core,
        contains(
            'refused = true;'),
        reason: 'a refusal of the head no longer leaves the segment');
    expect(
        core,
        contains('logitsLength == steps * classes'),
        reason: 'the reader still guesses the steps of a wide frame '
            'instead of reading the real shape of the runtime');
    expect(
        core,
        isNot(contains(
            'const int padY = dartRound(oh * 0.4);')),
        reason: 'the crop grows a SECOND time over the unclip');
    expect(
        core,
        isNot(contains(
            'kRecChunkRatio')),
        reason: 'the aspect of the lot 399 still cuts the line');
  });

  test('a head that refuses the width falls back on the 320 '
      '( lot 442 )', () {
    expect(
        core,
        contains(
            'int gRecMaxWidth = kRecFrameCap;'),
        reason: 'the knob of the frame is gone');
    expect(
        core,
        contains(
            'setRecFrameCap(kRecMaxWidth);'),
        reason: 'a refusal never drops the process on the old frame');
    expect(
        core,
        contains(
            'if (attempt == 0 && gRecMaxWidth > kRecMaxWidth) {'),
        reason: 'the fallback does not retry the box');
    expect(
        core,
        contains(
            'outWords.resize(wordsMark);'),
        reason: 'the wide attempt keeps the words it wrote');
    expect(
        core,
        contains(
            '(double)gRecMaxWidth * bandH / kRecHeight'),
        reason: 'the splitter ignores the width of the frame');
    expect(
        core,
        contains(
            'PDFO_EXPORT void pdfo_set_rec_max_width(int w) {'),
        reason: 'the setter of the frame is not exported');
    expect(
        core,
        contains(
            'PDFO_EXPORT int pdfo_rec_max_width(void) {'),
        reason: 'the getter of the frame is not exported');
    expect(
        smoke,
        contains(
            'if (c && c->maxW > 0 && w > c->maxW) return 4;'),
        reason: 'the smoke cannot refuse a wide frame');
    expect(
        smoke,
        contains(
            'PDFO_CHECK(recW == 8000);'),
        reason: 'the smoke never checks the cap of the frame');
  });

  test('the header names the frame of the line ( lot 442 )', () {
    expect(
        header,
        contains(
            'the frame IS the line'),
        reason: 'the C API of the frame does not say it is the line');
    expect(
        header,
        contains(
            'PDFO_EXPORT void pdfo_set_rec_max_width(int w);'),
        reason: 'the C API hides the knob of the frame');
    expect(
        header,
        contains(
            'costs its words, never the page'),
        reason: 'the header still promises -4 for a refused crop');
  });
}
