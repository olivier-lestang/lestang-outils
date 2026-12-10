/* Lot 338b: the tests of the protocol of the confined OCR
   worker: the sidecar names, the commands and the words of the
   answer walk the same JSON shapes as the worker. Pure code, no
   process spawns here ( the confined child answers the runs of
   the machine of Olivier, the CI keeps its Linux runner without
   the spawn ). SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_worker_protocol.dart';

void main() {
  test('the sidecar of a request carries the session and the id',
      () {
    expect(ocrRequestPayloadName('ab12', 7), 'req-ab12-7.bin');
    expect(
        ocrRequestPayloadName('cd34', 12), 'req-cd34-12.bin');
  });

  test('the commands answer their shape', () {
    expect(ocrStartCmd(), {'cmd': 'start'});
    expect(ocrRecognizeCmd(), {'cmd': 'recognize'});
  });

  test('a word walks to its map and back', () {
    final w = const OcrWorkerWord('abc', 0.9, 10, 20, 30, 40);
    final m = w.toMap();
    expect(m['text'], 'abc');
    expect(m['score'], 0.9);
    expect(m['x'], 10);
    expect(m['y'], 20);
    expect(m['w'], 30);
    expect(m['h'], 40);
    final back = OcrWorkerWord.fromMap(m);
    expect(back, isNotNull);
    final b = back!;
    expect(b.text, 'abc');
    expect(b.score, 0.9);
    expect(b.x, 10);
    expect(b.y, 20);
    expect(b.w, 30);
    expect(b.h, 40);
  });

  test('a broken word answers null, never a crash', () {
    expect(OcrWorkerWord.fromMap({'text': 'x'}), isNull);
    expect(
        OcrWorkerWord.fromMap({
          'text': 'x',
          'score': 0.5,
          'x': 1,
          'y': 2,
          'w': 3,
          'h': 'four',
        }),
        isNull);
  });
}
