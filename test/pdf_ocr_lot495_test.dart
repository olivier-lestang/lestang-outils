/* Lot 495: dynamic buffer proofs live in native_buffer_test.dart.
   These contracts keep the OCR and ORT call sites on that scope. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_rec_trace.dart'
    show ocrRecFrameByteCount;

void main() {
  test('the optional rec hash checks its frame byte product', () {
    expect(ocrRecFrameByteCount(320, 48), 3 * 320 * 48 * 4);
    expect(ocrRecFrameByteCount(16384, 48), 3 * 16384 * 48 * 4);
    expect(() => ocrRecFrameByteCount(-1, 48), throwsStateError);
    expect(() => ocrRecFrameByteCount(1 << 30, 1 << 30),
        throwsStateError);
  });

  test('the OCR retry uses the owning scope and bounded counts', () {
    final s = File('lib/pdf_editor/ocr/ocr_native.dart').readAsStringSync();
    expect(s, contains('final scope = NativeBufferScope();'));
    expect(s, contains('wordsP = scope.replace(wordsP, nativeAllocationBytes('));
    expect(s, contains('textP = scope.replace(textP, capText);'));
    expect(s, contains('nativeCapacity('));
    expect(s, contains('scope.close();'));
    expect(s, isNot(contains('malloc.free(wordsP);')));
    expect(s, isNot(contains('malloc.free(textP);')));
  });

  test('ORT checks shapes, bounds strings and releases status', () {
    final s = File('lib/pdf_editor/ocr/ocr_ort.dart').readAsStringSync();
    expect(s, contains('while (n < capacity && p[n] != 0)'));
    expect(s, contains('nativeProduct(shape, kOrtMaxTensorBytes ~/ 4)'));
    expect(s, contains('final expected = nativeProduct(inputShape, length);'));
    expect(s, contains('if (expected != length)'));
    expect(s, contains('nativeProduct([length, 4], kOrtMaxTensorBytes);'));
    expect(s, contains('_releaseStatus(status);'));
    expect(s, contains('if (_closed) return;'));
  });

  test('the runner close is idempotent and input products are checked', () {
    final s = File('lib/pdf_editor/ocr/ocr_onnx.dart').readAsStringSync();
    expect(s, contains('bool _closed = false;'));
    expect(s, contains('if (_closed) return;'));
    expect(s, contains('nativeProduct([3, w, h]'));
    expect(s, contains('nativeProduct('));
    expect(s, isNot(contains('chw, 3 * w * h,')));
  });
}
