/* Lot 483: measure the recognition state before changing geometry.
   The native callback carries the crop, attempt and fallback metadata.
   The opt-in Dart trace hashes the exact normalized CHW bytes and logs
   the real output shape and error code. Source contracts, the native
   smoke walks the behavior. SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final header =
      File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
  final smoke =
      File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();
  final binding =
      File('lib/pdf_editor/ocr/ocr_native.dart').readAsStringSync();
  final trace = File('lib/pdf_editor/ocr/ocr_rec_trace.dart')
      .readAsStringSync();
  final worker = File('lib/pdf_editor/ocr/ocr_worker_main.dart')
      .readAsStringSync();
  final ps1 = File('tools/ocr_diag/run.ps1').readAsStringSync();

  test('the callback carries the crop and the fallback state', () {
    expect(header, contains('typedef struct PdfoRecTrace {'));
    expect(header, contains('const PdfoRecTrace* trace);'));
    for (final pin in <String>[
      'trace.x = seg.x;',
      'trace.y = seg.y;',
      'trace.w = seg.w;',
      'trace.h = seg.h;',
      'trace.attempt = attempt;',
      'trace.fallback = (gRecMaxWidth == kRecMaxWidth) ? 1 : 0;',
      '&logits, &logitsLength, &steps, &classes, &trace);',
    ]) {
      expect(core, contains(pin));
    }
  });

  test('the smoke proves the initial attempt and the 320 retry', () {
    for (final pin in <String>[
      'PDFO_CHECK(forty.traceCalls == 1);',
      'PDFO_CHECK(forty.firstTrace.x == words[0].x);',
      'PDFO_CHECK(forty.firstTrace.y == words[0].y);',
      'PDFO_CHECK(forty.firstTrace.w == words[0].w);',
      'PDFO_CHECK(forty.firstTrace.h == words[0].h);',
      'PDFO_CHECK(narrow.traceCalls >= 2);',
      'PDFO_CHECK(narrow.firstTrace.attempt == 0);',
      'PDFO_CHECK(narrow.firstTrace.fallback == 0);',
      'PDFO_CHECK(narrow.secondTrace.attempt == 1);',
      'PDFO_CHECK(narrow.secondTrace.fallback == 1);',
      'PDFO_CHECK(broken.traceCalls == 1);',
    ]) {
      expect(smoke, contains(pin));
    }
  });

  test('the Dart hash is opt in and cannot break inference', () {
    expect(trace, contains('bool _ocrRecTraceEnabled = false;'));
    expect(trace, contains('if (!_ocrRecTraceEnabled) return;'));
    expect(trace, contains('nativeProduct([3, recW, recH, 4]'));
    expect(trace, contains('nativeView(chw.cast<ffi.Uint8>(), count, count)'));
    expect(trace, contains('sha256.convert(bytes)'));
    expect(trace, contains('ocr rec trace: box='));
    expect(trace, contains(r'recW=$recW recH=$recH code=$code steps=$steps'));
    expect(trace, contains(r'attempt=${t.attempt}'));
    expect(trace, contains(r'fallback=${t.fallback} hash=$hash'));
    expect(trace, contains('catch (e)'));
    expect(trace, contains('diagnostics never cross the callback'));
    expect(binding.split('traceOcrRec(').length - 1, 4,
        reason: 'success, missing context, runtime error and malformed '
            'output must all carry the trace');
    expect(
        binding, contains('traceOcrRec(trace, chw, w, h, -2, 0, 0, 0);'));
    expect(
        binding, contains('traceOcrRec(trace, chw, w, h, -3, 0, 0, 0);'));
    expect(
        binding,
        contains(
            'trace, chw, w, h, -6, r.steps, r.classes, r.length);'));
    expect(binding.contains('chw.asTypedList'), isFalse,
        reason: 'the optional hash stays out of the zero-copy binding');
  });

  test('the harness enables the trace explicitly and cleans it up', () {
    expect(
        worker, contains("Platform.environment['OCR_TRACE_REC'] == '1'"));
    expect(worker, contains('setOcrRecTraceEnabled(recTrace);'));
    expect(ps1, contains(r'[switch]$TraceRec'));
    expect(ps1, contains(r'$env:OCR_TRACE_REC = "1"'));
    expect(ps1, contains('  } finally {'));
    expect(
        ps1,
        contains(
            '    Remove-Item Env:OCR_TRACE_REC -ErrorAction SilentlyContinue'));
    final cleanAt = ps1.indexOf('Remove-Item Env:OCR_TRACE_REC');
    final buildAt = ps1.indexOf('& flutter build windows --debug');
    final traceAt = ps1.indexOf(r'$env:OCR_TRACE_REC = "1"');
    expect(cleanAt >= 0 && cleanAt < buildAt, isTrue,
        reason: 'a stale trace variable must be cleared before the build');
    expect(buildAt >= 0 && traceAt > buildAt, isTrue,
        reason: 'the trace environment must not survive a failed build');
  });

  test('the trace leaves geometry and error contracts unchanged', () {
    expect(core, contains('const int kRecFrameCap = 16384;'));
    expect(core, contains('const double ratio = (double)w0 / (double)h0;'));
    expect(core, contains('std::ceil((double)kRecHeight * ratio)'));
    expect(
        core, contains('normalizeRecPixel(rr, gg, bb, out, plane, i);'));
    expect(
        core,
        contains(
            'if (code != 4) return code < 0 && code != -1 ? code : -6;'));
  });
}
