/* Lot 489: the measured job ceiling left 3 MiB before a normal 4 MiB
   allocation. Only the OCR Debug worker keeps the machine-scaled eighth
   above the old ceiling. Source contracts only; every other policy, the
   sandbox, the native ABI, the error contract and geometry stay pinned.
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

  final makeAt = native.indexOf('HANDLE MakeJob(bool ocr) {');
  final makeEnd = makeAt >= 0
      ? native.indexOf('// Reads the display name', makeAt)
      : -1;
  final makeJob = makeAt >= 0 && makeEnd > makeAt
      ? native.substring(makeAt, makeEnd)
      : '';
  final spawnAt = native.indexOf('DWORD Spawn(');
  final spawnEnd = spawnAt >= 0
      ? native.indexOf('// Locks a directory', spawnAt)
      : -1;
  final spawn = spawnAt >= 0 && spawnEnd > spawnAt
      ? native.substring(spawnAt, spawnEnd)
      : '';
  final roleAt = spawn.indexOf('/* lot 489: the exact role argument');
  final roleEnd = roleAt >= 0
      ? spawn.indexOf('if (job == nullptr)', roleAt)
      : -1;
  final role = roleAt >= 0 && roleEnd > roleAt
      ? spawn.substring(roleAt, roleEnd)
      : '';

  test('only the exact OCR argument selects the role', () {
    expect(spawnAt >= 0 && spawnEnd > spawnAt, isTrue);
    expect(roleAt >= 0 && roleEnd > roleAt, isTrue);
    final loopAt = role.indexOf('for (const auto &a : args) {');
    final argAt = role.indexOf('if (a == "--ocr-worker") {');
    final callAt = role.indexOf('HANDLE job = MakeJob(ocr);');
    expect(loopAt >= 0, isTrue);
    expect(argAt > loopAt, isTrue);
    expect(callAt > argAt, isTrue);
    expect(role, contains('ocr = true;'));
    expect(role, contains('break;'));
    expect(role.contains('AppendDebugLog'), isFalse);
    expect(role.contains('CommandLine'), isFalse);
  });

  test('OCR Debug alone loses only the old ceiling', () {
    expect(makeAt >= 0 && makeEnd > makeAt, isTrue);
    for (final pin in <String>[
      '#ifdef NDEBUG',
      '(void)ocr;',
      'ULONGLONG capMb = 512ull;',
      'eighth < 256ull ? 256ull',
      'eighth > 1024ull ? 1024ull : eighth',
      'eighth < 1024ull ? 1024ull',
      'eighth > 2048ull ? 2048ull : eighth',
      'if (ocr && eighth > 2048ull) capMb = eighth;',
      'capMb = 1024ull;',
      'ext.JobMemoryLimit = capMb * 1024 * 1024;',
    ]) {
      expect(makeJob, contains(pin));
    }
    final overrideAt =
        makeJob.indexOf('if (ocr && eighth > 2048ull) capMb = eighth;');
    final assignAt = overrideAt >= 0
        ? makeJob.indexOf('ext.JobMemoryLimit =', overrideAt)
        : -1;
    expect(overrideAt >= 0, isTrue);
    expect(assignAt > overrideAt, isTrue);
    expect(makeJob.contains('3974'), isFalse);
  });

  test('the sandbox and the measured diagnostics stay armed', () {
    for (final pin in <String>[
      'JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE',
      'JOB_OBJECT_LIMIT_JOB_MEMORY',
      'QueryInformationJobObject',
      '"jobMemoryLimitMb"',
      '"jobPeakMemoryMb"',
      '"systemCommitMb"',
      '"systemCommitLimitMb"',
    ]) {
      expect(native, contains(pin));
    }
    for (final pin in <String>[
      'PROC_THREAD_ATTRIBUTE_SECURITY_CAPABILITIES',
      'AssignProcessToJobObject(job, pi.hProcess)',
    ]) {
      expect(spawn, contains(pin));
    }
  });

  test('the OCR timeout, score floor and geometry stay pinned', () {
    expect(
        client,
        contains(
            'const Duration kOcrCallTimeout = Duration(seconds: 120);'));
    expect(ocrText, contains('const double kOcrMinScore = 0.5;'));
    for (final pin in <String>[
      'const int kDetCapDefault = 1568;',
      'const int kRecMaxWidth = 320;',
      'const int kRecFrameCap = 16384;',
      'const double ratio = (double)w0 / (double)h0;',
      'std::ceil((double)kRecHeight * ratio)',
      'if (attempt == 0 && gRecMaxWidth > kRecMaxWidth) {',
      'setRecFrameCap(kRecMaxWidth);',
      'trace.fallback = (gRecMaxWidth == kRecMaxWidth) ? 1 : 0;',
    ]) {
      expect(core, contains(pin));
    }
  });

  test('the native ABI and error contract stay pinned', () {
    expect(
        core,
        contains(
            'if (code != 4) return code < 0 && code != -1 ? code : -6;'));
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
