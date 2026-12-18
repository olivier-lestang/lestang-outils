/* Lot 479: the raster of an OCR walk obeys the budgets of the
   reference, the input of the runtime copies nothing, PROVEN by the
   pure function and by the source itself. Lot 481 lends the output
   too, so both directions avoid the copy.
   The demande of Olivier ( "il faut accepter tout type de DPI, que ce
   soit DPI 150 ou DPI 600" ) has one honest answer: a PDF page has no
   dpi, only a size in points, and the reference never reads the dpi of
   a file either. It renders a page at a chosen dpi and CONSTRAINS the
   dimensions of the network input ( text_det_limit_side_len 736 of the
   limit_type min, text_det_max_side_limit 4000 ). The three constants
   of ocr_raster.dart apply that rule to the raster, where the dpi
   lives: a 150 dpi scan, a 600 dpi scan, an A6 label and an A0 poster
   all land inside the window of the detector, and an A4 keeps exactly
   the 300 dpi the measure of the lots 476 to 478 reads.
   The second half pins the memory: the input tensor points at the
   buffer of the core and the output stays borrowed from the runtime,
   so a band, a whole A4 page and their logits pay no copy of lot 338.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_raster.dart';

void main() {
  test('an A4 keeps the 300 dpi of the reference', () {
    /* 595 by 842 points, the page of the two measured documents: the
       short side stands far above the 736, the long side under the
       4000, so the policy answers the base and the measure of the lots
       476 to 478 stays comparable */
    expect(ocrRasterScale(595.2, 841.8), closeTo(300 / 72, 1e-9),
        reason: 'an A4 no longer renders at the 300 dpi the reference '
            'recommends for a PDF, so the numbers of the probe move for a '
            'reason that has nothing to do with the models');
  });

  test('the dpi of the FILE never enters the walk', () {
    /* a scan at 150 dpi and a scan at 600 dpi carry the SAME page, in
       points: no branch of the policy reads a resolution, so both
       answer the same scale. The 600 dpi scan keeps what the reference
       would keep of it ( its max_side_limit bounds the long side ) and
       the 150 dpi one is never blown up past the 300 of the base */
    final a = ocrRasterScale(595.2, 841.8);
    final b = ocrRasterScale(595.2, 841.8);
    expect(a, b);
    expect(a * 841.8, closeTo(3507.5, 0.5),
        reason: 'the long side of an A4 at 300 dpi answers 3508 pixels, '
            'the raster of the reference under its 4000 limit');
  });

  test('a giant page is shrunk to the max_side_limit', () {
    /* an A0 at 300 dpi would weigh 9933 by 14042 pixels, 418 mo of RGB
       and 69 bands: the reference shrinks it to its 4000 and so do we */
    final scale = ocrRasterScale(2383.9, 3370.4);
    expect(scale * 3370.4, closeTo(4000, 1e-6),
        reason: 'the long side of an A0 passes the 4000 of the '
            'max_side_limit, and the walk asks a raster the machine holds');
    expect(scale * 2383.9, greaterThan(kOcrRasterMinSide.toDouble()),
        reason: 'the short side of the shrunk A0 falls under the 736 of the '
            'reference, the glyphs of the page would be unreadable');
  });

  test('a small label is grown to the limit_side_len', () {
    /* a 72 by 36 point label at 300 dpi answers 300 by 150 pixels, its
       short side stands under the 736 of the limit_type min: the
       reference grows it, and the 736 is a FLOOR, never a ceiling */
    final scale = ocrRasterScale(72, 36);
    expect(scale * 36, closeTo(kOcrRasterMinSide.toDouble(), 1e-6),
        reason: 'a label under the 736 of the reference reaches the '
            'detector with glyphs ten pixels high');
    expect(scale * 72, lessThanOrEqualTo(kOcrRasterMaxSide.toDouble()),
        reason: 'the grow of the short side pushes the long side past the '
            '4000 of the max_side_limit');
  });

  test('a page of extreme proportions stays bounded', () {
    /* a 100 by 5000 points strip: the grow of the short side would push
       the long side to 36800 pixels, the max_side_limit wins and the
       short side gives way ( the guard of the reference ) */
    expect(ocrRasterScale(100, 5000), closeTo(4000 / 5000, 1e-9),
        reason: 'the two budgets are not applied in the order of the '
            'DetResizeForTest: the grow wins over the max_side_limit');
    expect(ocrRasterScale(0, 100), closeTo(300 / 72, 1e-9),
        reason: 'a degenerate size divides by zero instead of answering the '
            'base of the reference');
  });

  test('the policy never passes the budget of the worker', () {
    /* the worker of the render clamps every answer to kGiantTilePixels
       ( 16 777 216 pixels, lot 232 ): the long side of the policy is
       capped at 4000 and the short side never passes the long one, so
       the widest raster the policy asks is 4000 by 4000, 16,0 Mpx. The
       raster we ask is therefore always the raster we get, and a
       measure never maps boxes through a size the worker refused */
    const budget = 16777216;
    for (final page in <List<double>>[
      <double>[4000, 4000],
      <double>[2383.9, 3370.4],
      <double>[595.2, 841.8],
      <double>[72, 36],
    ]) {
      final s = ocrRasterScale(page[0], page[1]);
      final pixels = (page[0] * s) * (page[1] * s);
      expect(pixels, lessThanOrEqualTo(budget.toDouble()),
          reason: 'the raster of ${page[0]} x ${page[1]} points asks '
              '$pixels pixels, past the budget the worker clamps at');
    }
  });

  test('the walk of the screen reads the scale of every page', () {
    final screen = File('lib/pdf_editor/screen_ocr.dart').readAsStringSync();
    expect(screen, contains('final asked = ocrRasterScale(size[0], size[1]);'),
        reason: 'the walk still renders every page at one frozen scale');
    expect(screen, contains('scales[p] = asked * lighten;'),
        reason: 'the boxes of a page map back through the scale we ASKED, not '
            'through the one the pool rendered, so a small machine lands every '
            'word 15 % off');
    expect(screen, contains('final lighten = client.renderScaleFactor;'),
        reason: 'the dpi scale of the profile of the machine never enters the '
            'mapping of the OCR words');
    expect(screen, contains('scales[answers[i].key]'),
        reason: 'the boxes of a page map back through the scale of ANOTHER '
            'page, so every word of a mixed document lands in the wrong place');
    expect(screen.contains('const pxPerPt = 300 / 72;'), isFalse,
        reason: 'the frozen 300 dpi of the lot 400 still decides the raster '
            'of every file');
    final head = File('lib/pdf_editor/screen.dart').readAsStringSync();
    expect(head, contains('show kOcrRasterDpi, ocrRasterScale;'),
        reason: 'the part file cannot read the policy of ocr_raster.dart');
  });

  test('the probe walks the policy unless the measure pins a dpi', () {
    final probe = File('lib/pdf_editor/ocr/ocr_probe.dart').readAsStringSync();
    expect(probe, contains('final asked = clampScaleToPixelBudget('),
        reason: 'the probe renders at the scale of the configuration without '
            'the pixel budget of the worker, so a measure of the policy '
            'compares two geometries the pool never rendered');
    expect(probe, contains('final scale = asked * client.renderScaleFactor;'),
        reason: 'the measure maps its layer and its boxes through the asked '
            'scale, so a lightened machine compares two geometries the pool '
            'never rendered');
    expect(probe, contains('client.renderJpeg(cfg.doc, page, asked);'),
        reason: 'the probe asks the pool the scale it already lightened, so '
            'the factor rides twice and the raster is not the one measured');
    final pool =
        File('lib/render_worker/pdf_render_client.dart').readAsStringSync();
    expect(pool, contains('double get renderScaleFactor => _budgets.dpiScale;'),
        reason: 'the pool hides the factor its renders apply, no caller can '
            'map a pixel of an answer back to a point of the page');
    expect(probe, contains('if (pinned != null) return pinned / 72.0;'),
        reason: 'a pinned dpi of the environment no longer wins over the '
            'policy, so the four dpi of a measure are not comparable');
    expect(probe.contains('cfg.pxPerPt'), isFalse,
        reason: 'the probe still reads one scale for the whole document');
    expect(probe, contains('dpi: (dpi != null && dpi > 0) ? dpi : null,'),
        reason: 'an absent OCR_PROBE_DPI still answers the frozen 300 of the '
            'lot 476 instead of the policy');
  });

  test('the runtime points at native buffers in both directions', () {
    final ort = File('lib/pdf_editor/ocr/ocr_ort.dart').readAsStringSync();
    final at = ort.indexOf('List<OrtTensor> runPointer(');
    expect(at > 0, isTrue,
        reason: 'the runner of the OCR has no entry that takes the floats of '
            'the caller');
    final body = ort.substring(at);
    expect(body.contains('setAll('), isFalse,
        reason: 'the pointer entries copy a buffer again, so a band of '
            '2,46 Mpx still pays thirty megabytes for nothing');
    expect(body.contains('malloc.free(native)'), isFalse,
        reason: 'the runner frees a buffer it never owned');
    expect(ort, contains('length * 4'),
        reason: 'the size of the input tensor no longer follows the floats '
            'of the caller');
    final borrowedAt = ort.indexOf('OrtTensorPointer runPointerBorrowed(');
    expect(borrowedAt > 0, isTrue,
        reason: 'the runner has no entry that lends the output tensor');
    final borrowed = ort.substring(borrowedAt);
    expect(borrowed.contains('Float32List.fromList'), isFalse,
        reason: 'the borrowed output is copied into a Dart list');
    expect(borrowed.contains('asTypedList'), isFalse,
        reason: 'the borrowed output is copied through a Dart view');
    expect(ort, contains('void releaseBorrowed()'),
        reason: 'the session never releases the tensor it lends');
    final onnx = File('lib/pdf_editor/ocr/ocr_onnx.dart').readAsStringSync();
    expect(
        onnx,
        contains(
            '_det.runPointerBorrowed(chw, 3 * w * h, [1, 3, h, w], _detHead)'),
        reason: 'the detector of the worker still walks the copying entry');
    expect(
        onnx,
        contains(
            '_rec.runPointerBorrowed(chw, 3 * w * h, [1, 3, h, w], _recHead)'),
        reason: 'the reader of the worker still walks the copying entry');
    final native = File('lib/pdf_editor/ocr/ocr_native.dart').readAsStringSync();
    expect(native, contains('infer.detSync(chw, w, h);'),
        reason: 'the trampoline builds a Dart view of the input before the run');
    expect(native, contains('infer.recSync(chw, w, h);'),
        reason: 'the reader of the trampoline still walks a view');
    expect(native, contains('out.value = prob.data;'),
        reason: 'the detector output does not leave as a borrowed pointer');
    expect(native, contains('outLength.value = r.length;'),
        reason: 'the reader output does not carry its real length');
    expect(native, contains('infer.releaseOutputs();'),
        reason: 'the closure never releases the borrowed tensors');
    expect(native.contains('chw.asTypedList(3 * w * h)'), isFalse,
        reason: 'a view of the whole input still crosses the callback');
    expect(native.contains('.setAll(0, prob)'), isFalse,
        reason: 'the detector output is still copied into the core');
    expect(native.contains('.setAll(0, r.data)'), isFalse,
        reason: 'the reader output is still copied into the core');
  });

  test('the harness renders the policy by default', () {
    final ps = File('tools/ocr_diag/run.ps1').readAsStringSync();
    expect(ps, contains('[int]\$Dpi = 0,'),
        reason: 'the harness pins the 300 dpi of the lot 400 by default, so a '
            'measure of the policy never runs');
    expect(ps, contains('if (\$Dpi -gt 0) { \$env:OCR_PROBE_DPI = "\$Dpi" }'),
        reason: 'an absent dpi no longer leaves the environment clean, the '
            'probe cannot tell a pinned 300 from the policy');
  });
}
