/* Lot 488: private bytes near 2 GiB did not prove which commit counter
   refused a normal native allocation. Measure the job and system commit
   before changing any limit. Source contracts only; the native OCR ABI,
   the error contract and every geometry pin stay unchanged. Lot 489
   intentionally changes only the OCR Debug job ceiling.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final native =
      File('windows/runner/os_sandbox.cpp').readAsStringSync();
  final client =
      File('lib/pdf_editor/ocr/ocr_client.dart').readAsStringSync();
  final core =
      File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final header =
      File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
  final ocrText =
      File('lib/pdf_editor/ocr/ocr_text.dart').readAsStringSync();

  final checkAt =
      native.indexOf('flutter::EncodableMap CheckChild(DWORD pid) {');
  final checkEnd = native.indexOf('// The SHA-256 of a file', checkAt);
  final check = checkAt >= 0 && checkEnd > checkAt
      ? native.substring(checkAt, checkEnd)
      : '';
  final makeAt = native.indexOf('HANDLE MakeJob(bool ocr) {');
  final makeEnd = native.indexOf('// Reads the display name', makeAt);
  final makeJob = makeAt >= 0 && makeEnd > makeAt
      ? native.substring(makeAt, makeEnd)
      : '';
  final watchAt = client.indexOf('Future<void> _checkConfined() async {');
  final watchEnd =
      client.indexOf('Future<void> _die(String error) async {', watchAt);
  final watch = watchAt >= 0 && watchEnd > watchAt
      ? client.substring(watchAt, watchEnd)
      : '';

  test('the job counters are read before the death path closes handles', () {
    expect(checkAt >= 0 && checkEnd > checkAt, isTrue);
    final queryAt = check.indexOf('QueryInformationJobObject');
    final waitAt = check.indexOf('WaitForSingleObject');
    final closeAt = check.indexOf('CloseHandle(it->second.job)');
    expect(queryAt >= 0, isTrue);
    expect(waitAt > queryAt, isTrue);
    expect(closeAt > waitAt, isTrue);
    for (final pin in <String>[
      'JobObjectExtendedLimitInformation',
      'jobInfo.JobMemoryLimit',
      'jobInfo.PeakJobMemoryUsed',
      '"jobMemoryLimitMb"',
      '"jobPeakMemoryMb"',
    ]) {
      expect(check, contains(pin));
    }
  });

  test('the system commit uses the real page size before the wait', () {
    final perfAt =
        check.indexOf('GetPerformanceInfo(&perf, sizeof(perf))');
    final waitAt = check.indexOf('WaitForSingleObject');
    expect(perfAt > 0 && perfAt < waitAt, isTrue);
    for (final pin in <String>[
      'perf.cb = sizeof(perf);',
      'perf.PageSize > 0',
      'perf.CommitTotal',
      'perf.CommitLimit',
      'perf.CommitPeak',
      'static_cast<ULONGLONG>(perf.CommitTotal) * pageSize',
      'static_cast<ULONGLONG>(perf.CommitLimit) * pageSize',
      'static_cast<ULONGLONG>(perf.CommitPeak) * pageSize',
      '"systemCommitMb"',
      '"systemCommitLimitMb"',
      '"systemCommitPeakMb"',
    ]) {
      expect(check, contains(pin));
    }
  });

  test('the sandbox flags and non-OCR limits stay pinned', () {
    expect(makeAt >= 0 && makeEnd > makeAt, isTrue);
    for (final pin in <String>[
      'JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE',
      'JOB_OBJECT_LIMIT_JOB_MEMORY',
      'eighth < 256ull ? 256ull',
      'eighth > 1024ull ? 1024ull : eighth',
      'eighth < 1024ull ? 1024ull',
      'eighth > 2048ull ? 2048ull : eighth',
      'capMb = 1024ull;',
      'ext.JobMemoryLimit = capMb * 1024 * 1024;',
    ]) {
      expect(makeJob, contains(pin));
    }
    expect(native.contains('HANDLE job = MakeJob(ocr);'), isTrue);
    expect(makeJob.contains('--ocr-worker'), isFalse);
    expect(makeJob.contains('3974'), isFalse);
  });

  test('the OCR watchdog logs memory before either early return', () {
    expect(watchAt >= 0 && watchEnd > watchAt, isTrue);
    final guardAt =
        watch.indexOf('if (_pending.isNotEmpty || !alive) {');
    final logAt = watch.indexOf("designDebugLog('ocr worker memory:");
    final deathAt = watch.indexOf('if (!alive) {');
    final confinedAt = watch.indexOf('if (inJob &&');
    expect(guardAt >= 0, isTrue);
    expect(logAt > guardAt, isTrue);
    expect(deathAt > logAt, isTrue);
    expect(confinedAt > deathAt, isTrue);
    for (final pin in <String>[
      r'commitMb=$commitMb',
      r'jobMemoryLimitMb=$jobMemoryLimitMb',
      r'jobPeakMemoryMb=$jobPeakMemoryMb',
      r'systemCommitMb=$systemCommitMb',
      r'systemCommitLimitMb=$systemCommitLimitMb',
      r'systemCommitPeakMb=$systemCommitPeakMb',
      r'alive=$alive',
    ]) {
      expect(watch, contains(pin));
    }
    expect(watch.contains('CommandLine'), isFalse);
    expect(
        client,
        contains(
            'const Duration kOcrCallTimeout = Duration(seconds: 120);'));
  });

  test('the native geometry, ABI and error contracts stay pinned', () {
    for (final pin in <String>[
      'const int kDetCapDefault = 1568;',
      'const int kRecMaxWidth = 320;',
      'const int kRecFrameCap = 16384;',
      'const double ratio = (double)w0 / (double)h0;',
      'std::ceil((double)kRecHeight * ratio)',
      'if (code != 4) return code < 0 && code != -1 ? code : -6;',
      'if (attempt == 0 && gRecMaxWidth > kRecMaxWidth) {',
      'setRecFrameCap(kRecMaxWidth);',
      'trace.fallback = (gRecMaxWidth == kRecMaxWidth) ? 1 : 0;',
    ]) {
      expect(core, contains(pin));
    }
    expect(ocrText, contains('const double kOcrMinScore = 0.5;'));
    for (final pin in <String>[
      'typedef struct PdfoRecTrace {',
      'typedef int (*PdfoRecFn)(void* ctx, const float* chw, int w, int h,',
      'const PdfoRecTrace* trace);',
      'PDFO_EXPORT int pdfo_boxes_from_map(const float* map, int mw, int mh,',
      'PDFO_EXPORT void pdfo_set_rec_max_width(int w);',
      'PDFO_EXPORT void pdfo_set_det_cap(int cap);',
      'PDFO_EXPORT int pdfo_recognize_rgb(const unsigned char* rgb, int w, int h,',
      'PdfoWord* words, int wordsCap,',
      'int* wordsNeeded, int* textNeeded);',
    ]) {
      expect(header, contains(pin));
    }
  });
}
