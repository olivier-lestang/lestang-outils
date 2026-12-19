/* Lot 503: protocol, ABI and OCR-space geometry contracts for page realign. */
import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_deskew_geometry.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_deskew_native.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_native.dart'
    show PdfoWordNative;
import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_protocol.dart';

void main() {
  test('the deskew FFI structures keep their native ABI sizes', () {
    expect(ffi.sizeOf<PdfoDeskewOptionsNative>(), 64);
    expect(ffi.sizeOf<PdfoDeskewResultNative>(), 336);
    expect(ffi.sizeOf<PdfoQuadWordNative>(), 80);
    expect(ffi.sizeOf<PdfoWordNative>(), 32);
  });

  test('a worker word round trips its quad and OCR-space line ids', () {
    const word = OcrWorkerWord('facture', 0.95, 1, 2, 30, 12,
        quad: [1, 2, 31, 2, 31, 14, 1, 14], lineId: 4, lineIndex: 2);
    final map = jsonDecode(jsonEncode(word.toMap())) as Map<String, dynamic>;
    final back = OcrWorkerWord.fromMap(map);
    expect(back, isNotNull);
    expect(back!.text, 'facture');
    expect(back.quad, word.quad);
    expect(back.lineId, 4);
    expect(back.lineIndex, 2);
    expect(OcrWorkerWord.fromMap({
      'text': 'x',
      'score': 0.9,
      'x': 0,
      'y': 0,
      'w': 1,
      'h': 1,
      'quad': [1, 2],
    }), isNull);
  });

  test('the realign command, progress and result have separate contracts', () {
    expect(ocrRealignCmd(), {'cmd': 'realign', 'deskewV': 1});
    expect(ocrProgressFileName('tok', 7), 'prg-tok-7.json');
    expect(responseFileName('tok', 7), 'res-tok-7.json');
    expect(OcrRealignProgress.fromMap(
        {'id': 7, 'phase': 'ocr', 'fraction': 0.45})!.fraction, 0.45);
    expect(OcrRealignProgress.fromMap(
        {'id': 7, 'phase': 'ocr', 'fraction': 1.5}), isNull);

    const result = OcrRealignResult(
      applied: true,
      status: 0,
      angleDeg: 1.2,
      correctionDeg: -1.2,
      validZones: 6,
      inlierZones: 5,
      dispersionDeg: 0.1,
      inlierWeightRatio: 0.9,
      words: [OcrWorkerWord('x', 0.9, 1, 2, 3, 4, lineId: 0, lineIndex: 0)],
      text: 'x',
      zones: [
        OcrDeskewZone(
          angleDeg: 1.2,
          varianceDeg2: 0.01,
          weight: 100,
          score: 0.8,
          lineCount: 4,
          valid: true,
          inlier: true,
        ),
      ],
    );
    final map = jsonDecode(jsonEncode(result.toMap())) as Map<String, dynamic>;
    final back = OcrRealignResult.fromMap(map);
    expect(back, isNotNull);
    expect(back!.applied, isTrue);
    expect(back.words.single.lineId, 0);
    expect(back.zones.single.weight, 100);
    expect(back.text, 'x');
  });

  test('reprojection changes geometry but never text or reading order', () {
    final words = ocrAssignLineIds([
      const OcrWorkerWord('second', 0.9, 0, 100, 50, 20),
      const OcrWorkerWord('first', 0.95, 0, 0, 50, 20),
      const OcrWorkerWord('line', 0.92, 60, 0, 40, 20),
    ]);
    expect(words.map((w) => w.text), ['first', 'line', 'second']);
    expect(words.map((w) => w.lineId), [0, 0, 1]);
    expect(words.map((w) => w.lineIndex), [0, 1, 0]);
    final text = ocrPageText(words);
    expect(text, 'first line\nsecond');

    final quads = [
      for (var i = 0; i < words.length; i++)
        const DeskewQuad(1.2, 2.2, 5.8, 2.2, 5.8, 6.1, 1.2, 6.1),
    ];
    final restored = ocrRestoreDeskewedWords(words, quads);
    expect(restored.singleWhere((w) => w.text == 'first').x, 1);
    expect(restored.singleWhere((w) => w.text == 'first').y, 2);
    expect(restored.singleWhere((w) => w.text == 'first').w, 5);
    expect(restored.singleWhere((w) => w.text == 'first').h, 5);
    expect(restored.map((w) => w.lineId), words.map((w) => w.lineId));
    expect(ocrPageText(restored), text);
    expect(() => ocrRestoreDeskewedWords(words, []), throwsStateError);
    expect(
        () => ocrRestoreDeskewedWords(
            [words.first],
            [const DeskewQuad(double.nan, 0, 1, 0, 1, 1, 0, 1)]),
        throwsStateError);
  });

  test('the native cache has one owner and Dart keeps a guarded view', () {
    final cpp = File('native/pdf_ocr/pdf_ocr_deskew_ex.cpp').readAsStringSync();
    final dart =
        File('lib/pdf_editor/ocr/ocr_deskew_native.dart').readAsStringSync();
    expect(cpp, contains('void** outOwner'));
    expect(cpp, contains('*outOwner = cache.release();'));
    expect(cpp, contains('delete static_cast<pdfo_deskew::PageCache*>(pointer);'));
    expect(cpp, isNot(contains('std::malloc(cache.bytes())')));
    expect(dart, contains('nativeView(rgbPointer, cap, cap)'));
    expect(dart, contains('if (!transferred && owner != ffi.nullptr) _free(owner);'));
    expect(dart, contains('if (_disposed) return;'));
  });
}
