/* Lot 485: the lot 484 run died with exit 3221226505, but its JSONL
   said only "recognize: refused". These contracts keep the channel
   cause in the client and in the report, without changing the pool
   policy, the timeout, the native ABI or any geometry.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_probe.dart'
    show ocrProbeRecognizeNote;

void main() {
  test('the report note keeps the exact crash or timeout cause', () {
    expect(
        ocrProbeRecognizeNote('worker died, exit 3221226505'),
        'recognize: worker died, exit 3221226505');
    expect(
        ocrProbeRecognizeNote('TimeoutException after 0:02:00'),
        'recognize: TimeoutException after 0:02:00');
    expect(ocrProbeRecognizeNote(null), 'recognize: refused');
    expect(ocrProbeRecognizeNote('  '), 'recognize: refused');
  });

  test('the client stores every null answer cause', () {
    final client =
        File('lib/pdf_editor/ocr/ocr_client.dart').readAsStringSync();
    expect(
        client,
        contains(
            'String? get lastRecognizeError => _lastRecognizeError;'));
    expect(
        client,
        contains(
            'const Duration kOcrCallTimeout = Duration(seconds: 120);'));
    final start = client.indexOf(
        'Future<List<OcrWorkerWord>?> recognize(Uint8List jpeg) async {');
    final end = client.indexOf('Future<void> dispose()', start);
    expect(start >= 0 && end > start, isTrue);
    final body = client.substring(start, end);
    expect(body.contains('_lastRecognizeError = null;'), isTrue);
    expect(body.contains("final rawError = res['error'];"), isTrue);
    expect(body.contains('_lastRecognizeError = error;'), isTrue);
    expect(
        body.contains("_lastRecognizeError = 'malformed response';"),
        isTrue);
    expect(body.contains(r"_lastRecognizeError = '$e';"), isTrue);
    expect(
        body.contains(
            r"designDebugLog('ocr worker: recognize refused: $error');"),
        isTrue);
  });

  test('the channel error is stored before the null return', () {
    final client =
        File('lib/pdf_editor/ocr/ocr_client.dart').readAsStringSync();
    final refusedAt = client.indexOf("if (res['ok'] != true) {");
    final rawAt = client.indexOf("final rawError = res['error'];", refusedAt);
    final storedAt =
        client.indexOf('_lastRecognizeError = error;', rawAt);
    final returnAt = client.indexOf('return null;', storedAt);
    expect(refusedAt >= 0, isTrue);
    expect(rawAt > refusedAt, isTrue);
    expect(storedAt > rawAt, isTrue);
    expect(returnAt > storedAt, isTrue);
  });

  test('the probe writes the client cause into the JSONL note', () {
    final probe =
        File('lib/pdf_editor/ocr/ocr_probe.dart').readAsStringSync();
    final callAt = probe.indexOf('words = await worker.recognize(jpeg);');
    final noteAt = probe.indexOf(
        'note = ocrProbeRecognizeNote(worker.lastRecognizeError);');
    expect(callAt >= 0, isTrue);
    expect(noteAt > callAt, isTrue);
    expect(
        probe.contains(
            "return cause.isEmpty ? 'recognize: refused' : 'recognize: \$cause';"),
        isTrue);
  });
}
