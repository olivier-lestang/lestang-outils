/* Lot 487: the first hot dump captured a headless render or network worker,
   not the OCR worker. Require --ocr-worker in both selection modes and keep
   raw command lines out of the report. Source contracts only.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final capture =
      File('tools/ocr_diag/capture_hang.ps1').readAsStringSync();
  final client =
      File('lib/pdf_editor/ocr/ocr_client.dart').readAsStringSync();

  test('both selection modes require the OCR worker argument', () {
    expect(capture, contains('function Test-OcrWorkerCommandLine'));
    expect(
        capture,
        contains(r'(^|[\s"])--ocr-worker(?=$|[\s"])'));

    final explicitAt = capture.indexOf(r'if ($TargetProcessId -gt 0) {');
    final automaticAt = capture.indexOf('} else {', explicitAt);
    final targetEnd =
        capture.indexOf(r'if ($null -eq $target) {', automaticAt);
    expect(explicitAt >= 0 && automaticAt > explicitAt, isTrue);
    expect(targetEnd > automaticAt, isTrue);

    final explicit = capture.substring(explicitAt, automaticAt);
    final automatic = capture.substring(automaticAt, targetEnd);
    expect(
        explicit,
        contains(
            r'Test-OcrWorkerCommandLine ([string]$process.CommandLine)'));
    expect(
        automatic,
        contains(
            r'Test-OcrWorkerCommandLine ([string]$_.CommandLine)'));
    expect(explicit, contains('not an OCR worker'));
  });

  test('the report names the role without a raw command line', () {
    final reportAt = capture.indexOf(r'$lines = @()');
    expect(reportAt >= 0, isTrue);
    final report = capture.substring(reportAt);
    expect(report, contains('Role: OCR worker (--ocr-worker)'));
    expect(report, contains(r'Selection: $selectionMode'));
    expect(report.contains('CommandLine'), isFalse);
    expect(report, contains('Protect-Line'));
  });

  test('the OCR client supplies the argument required by the collector', () {
    expect(
        client,
        contains('final argv = [kOcrWorkerArg, workDir.path, token];'));
    expect(client, contains('Platform.resolvedExecutable, argv);'));
  });
}
