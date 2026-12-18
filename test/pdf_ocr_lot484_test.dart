/* Lot 484: localize the contract 2048 timeout before changing geometry.
   The first measured trace was enabled but wrote no crop line. These
   source contracts pin cheap begin/end markers around RGB conversion,
   the native page call, detection and recognition, plus worker cleanup.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final binding =
      File('lib/pdf_editor/ocr/ocr_native.dart').readAsStringSync();
  final trace = File('lib/pdf_editor/ocr/ocr_rec_trace.dart')
      .readAsStringSync();
  final engine =
      File('lib/pdf_editor/ocr/ocr_engine.dart').readAsStringSync();
  final probe =
      File('lib/pdf_editor/ocr/ocr_probe.dart').readAsStringSync();
  final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final header =
      File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();

  test('the stage markers are opt in and the rec begin stays cheap', () {
    expect(trace, contains('bool _ocrRecTraceEnabled = false;'));
    expect(trace, contains('void traceOcrStage('));
    expect(trace, contains('void traceOcrRecBegin('));
    expect(trace.split('if (!_ocrRecTraceEnabled) return;').length - 1, 3);
    expect(trace, contains(r'ocr stage trace: stage=$stage phase=$phase'));
    expect(trace, contains('ocr rec begin: box='));
    final beginAt = trace.indexOf('void traceOcrRecBegin(');
    final endAt = trace.indexOf('void traceOcrRec(', beginAt);
    expect(beginAt >= 0 && endAt > beginAt, isTrue);
    final begin = trace.substring(beginAt, endAt);
    expect(begin.contains('sha256'), isFalse,
        reason: 'the begin marker must not pay for a hash');
    expect(begin.contains('asTypedList'), isFalse,
        reason: 'the begin marker must not walk the CHW bytes');
    expect(trace.contains('sha256.convert(bytes)'), isTrue,
        reason: 'the end marker keeps the exact frame hash of lot 483');
  });

  test('the markers surround the work they localize', () {
    final rgbBegin =
        engine.indexOf("traceOcrStage('rgb', 'begin', w, h, 0);");
    final pixel = engine.indexOf('final p = page.getPixel(x, y);');
    final rgbEnd = engine.indexOf("traceOcrStage('rgb', 'end', w, h, 0);");
    final nativeCall =
        engine.indexOf('final words = native(rgb, w, h, yml, infer);');
    expect(rgbBegin >= 0 && rgbBegin < pixel, isTrue);
    expect(pixel < rgbEnd && rgbEnd < nativeCall, isTrue);

    final detBegin =
        binding.indexOf("traceOcrStage('det', 'begin', w, h, 0);");
    final det = binding.indexOf('infer.detSync(chw, w, h);');
    final detEnd =
        binding.indexOf("traceOcrStage('det', 'end', w, h, 0);");
    expect(detBegin >= 0 && detBegin < det, isTrue);
    expect(det < detEnd, isTrue);

    final recBegin = binding.indexOf('traceOcrRecBegin(trace, w, h);');
    final rec = binding.indexOf('infer.recSync(chw, w, h);');
    final recReturn =
        binding.indexOf("traceOcrStage('rec', 'return', w, h, 0);");
    final recEnd = binding.indexOf(
        'traceOcrRec(trace, chw, w, h, 0, r.steps, r.classes, r.length);');
    expect(recBegin >= 0 && recBegin < rec, isTrue);
    expect(rec < recReturn && recReturn < recEnd, isTrue,
        reason: 'the return marker separates inference from the final hash');

    final pageBegin = binding
        .indexOf("traceOcrStage('page', 'begin', width, height, 0);");
    final pageCall = binding.indexOf('var rc = call(rgbP, width, height');
    final pageReturn = binding
        .indexOf("traceOcrStage('page', 'return', width, height, rc);");
    expect(pageBegin >= 0 && pageBegin < pageCall, isTrue);
    expect(pageCall < pageReturn, isTrue);
    expect(binding, contains("traceOcrStage('page', 'retry'"));
  });

  test('every started probe worker is disposed in a finally', () {
    final loopAt = probe.indexOf('for (final cap in cfg.caps) {');
    expect(loopAt >= 0, isTrue);
    final loop = probe.substring(loopAt);
    final startAt = loop.indexOf(
        'worker = await OcrWorkerClient.start(pack: cfg.pack, detCap: cap);');
    final walkAt = loop.indexOf(
        'await ocrProbeCap(cfg, doc, client, worker, out, cap);');
    final finallyAt = loop.indexOf('} finally {');
    final disposeAt = loop.indexOf('await started.dispose();');
    expect(loop, contains('OcrWorkerClient? worker;'));
    expect(startAt >= 0 && startAt < walkAt, isTrue);
    expect(walkAt < finallyAt && finallyAt < disposeAt, isTrue);
    expect(loop.contains('await worker.dispose();'), isFalse,
        reason: 'dispose only in the try leaks a worker on an exception');
    expect(loop, contains('final started = worker;'));
    expect(loop, contains('if (started != null)'));
  });

  test('the diagnostic leaves geometry and the lot 483 ABI unchanged', () {
    for (final pin in <String>[
      'const int kRecFrameCap = 16384;',
      'const int kDetCapDefault = 1568;',
      'const double ratio = (double)w0 / (double)h0;',
      'std::ceil((double)kRecHeight * ratio)',
      'normalizeRecPixel(rr, gg, bb, out, plane, i);',
      'trace.fallback = (gRecMaxWidth == kRecMaxWidth) ? 1 : 0;',
      'if (code != 4) return code < 0 && code != -1 ? code : -6;',
    ]) {
      expect(core, contains(pin));
    }
    expect(header, contains('typedef struct PdfoRecTrace {'));
    expect(header, contains('const PdfoRecTrace* trace);'));
    expect(RegExp(r'PDFO_EXPORT[^\n]*Trace').hasMatch(header), isFalse);
    expect(binding.contains('chw.asTypedList'), isFalse);
    expect(binding.split('traceOcrRec(').length - 1, 4,
        reason: 'lot 483 keeps its four result traces');
  });
}
