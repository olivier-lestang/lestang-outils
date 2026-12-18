/* Lot 486: the measured lot 484 VM died in TypedListBase.setRange after
   the ORT bad allocation. The crypto chunk copy uses that method. Keep
   the cheap stage markers without implying the frame hash, and make that
   hash a second explicit opt-in. Source contracts only; no geometry or ABI
   change. SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final trace = File('lib/pdf_editor/ocr/ocr_rec_trace.dart')
      .readAsStringSync();
  final worker = File('lib/pdf_editor/ocr/ocr_worker_main.dart')
      .readAsStringSync();
  final ps1 = File('tools/ocr_diag/run.ps1').readAsStringSync();
  final binding =
      File('lib/pdf_editor/ocr/ocr_native.dart').readAsStringSync();
  final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final header =
      File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();

  test('the markers stay cheap unless the frame hash is enabled', () {
    expect(trace, contains('bool _ocrRecTraceHashEnabled = false;'));
    expect(
        trace,
        contains(
            'if (!enabled) _ocrRecTraceHashEnabled = false;'));
    expect(
        trace,
        contains(
            '_ocrRecTraceHashEnabled = enabled && _ocrRecTraceEnabled;'));
    expect(trace, contains('? _hashOcrRecFrame(chw, recW, recH)'));
    expect(trace, contains(": 'off';"));

    final beginAt = trace.indexOf('void traceOcrRecBegin(');
    final endAt = trace.indexOf('void traceOcrRec(', beginAt);
    final helperAt = trace.indexOf('String _hashOcrRecFrame(');
    expect(beginAt >= 0 && endAt > beginAt && helperAt > endAt, isTrue);
    final begin = trace.substring(beginAt, endAt);
    expect(begin.contains('asTypedList'), isFalse);
    expect(begin.contains('sha256'), isFalse);
    final result = trace.substring(endAt, helperAt);
    final guardAt = result.indexOf('_ocrRecTraceHashEnabled');
    final hashCallAt = result.indexOf('_hashOcrRecFrame');
    expect(guardAt >= 0 && guardAt < hashCallAt, isTrue);
    final helper = trace.substring(helperAt);
    expect(helper, contains('ocrRecFrameByteCount(recW, recH)'));
    expect(helper, contains('nativeView(chw.cast<ffi.Uint8>(), count, count)'));
    expect(helper, contains('sha256.convert(bytes)'));
  });

  test('the worker enables the hash after the markers', () {
    expect(
        worker,
        contains(
            "Platform.environment['OCR_TRACE_REC_HASH'] == '1'"));
    expect(worker, contains('final recTraceHash = recTrace &&'));
    expect(worker, contains('setOcrRecTraceHashEnabled(recTraceHash);'));
    expect(worker, contains("'recognition trace enabled, markers only'"));
    final markersAt = worker.indexOf('setOcrRecTraceEnabled(recTrace);');
    final hashAt =
        worker.indexOf('setOcrRecTraceHashEnabled(recTraceHash);');
    expect(markersAt >= 0 && hashAt > markersAt, isTrue,
        reason: 'the hash setter also requires the marker switch');
  });

  test('the harness separates markers from the implied hash opt-in', () {
    expect(ps1, contains(r'[switch]$TraceRecHash'));
    expect(ps1, contains('if (\$TraceRec -or \$TraceRecHash)'));
    expect(ps1, contains(r'$env:OCR_TRACE_REC_HASH = "1"'));
    expect(
        ps1,
        contains(
            'Remove-Item Env:OCR_TRACE_REC, Env:OCR_TRACE_REC_HASH'));
    final buildAt = ps1.indexOf('& flutter build windows --debug');
    final cleanHashAt =
        ps1.indexOf('Remove-Item Env:OCR_TRACE_REC_HASH');
    final traceAt = ps1.indexOf(r'$env:OCR_TRACE_REC = "1"');
    final hashAt = ps1.indexOf(r'$env:OCR_TRACE_REC_HASH = "1"');
    expect(cleanHashAt >= 0 && cleanHashAt < buildAt, isTrue);
    expect(traceAt > buildAt && hashAt > traceAt, isTrue);
  });

  test('the diagnostic leaves geometry and the ABI unchanged', () {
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
    expect(binding.split('traceOcrRec(').length - 1, 4);
  });
}
