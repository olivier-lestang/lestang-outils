/* Lot 481: the output tensor of the runtime is borrowed, never copied.
   The recognition head has a dynamic shape, so its steps and classes
   are known only after Run. Preallocating them would guess the shape
   or run the model twice. The callback now lends pointer + length +
   dims, the C++ core reads that tensor directly, and Dart builds no
   Float32List and no native output buffer. The session releases the
   OrtValue before the next inference, in the finally of the closure
   and on close. SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ort = File('lib/pdf_editor/ocr/ocr_ort.dart').readAsStringSync();
  final onnx = File('lib/pdf_editor/ocr/ocr_onnx.dart').readAsStringSync();
  final native = File('lib/pdf_editor/ocr/ocr_native.dart').readAsStringSync();
  final core =
      File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final header =
      File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
  final smoke = File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

  test('the runtime lends the output instead of copying it', () {
    expect(ort, contains('class OrtTensorPointer'),
        reason: 'the runtime has no borrowed tensor view');
    expect(ort, contains('final borrowed = _readTensorPointer(value);'),
        reason: 'the compatibility reader does not share the shape walk');
    final readAt = ort.indexOf('OrtTensorPointer _readTensorPointer(');
    final readEnd =
        readAt > 0 ? ort.indexOf('/* the scratch slots', readAt) : -1;
    expect(readAt > 0 && readEnd > readAt, isTrue,
        reason: 'the runtime has no pointer shape reader');
    final readBody = ort.substring(readAt, readEnd);
    expect(readBody.contains('_getTensorMutableData(value, data)'), isTrue,
        reason: 'the shape reader does not ask the runtime data pointer');
    expect(readBody.contains('return OrtTensorPointer(pointer, n, shape);'),
        isTrue,
        reason: 'the shape reader does not lend pointer, length and dims');
    expect(readBody.contains('Float32List.fromList'), isFalse,
        reason: 'the pointer shape reader hides a Dart copy');
    expect(readBody.contains('asTypedList'), isFalse,
        reason: 'the pointer shape reader hides a Dart typed view');
    final at = ort.indexOf('OrtTensorPointer runPointerBorrowed(');
    expect(at > 0, isTrue,
        reason: 'the session has no borrowed output entry');
    final body = ort.substring(at);
    expect(body.contains('Float32List.fromList'), isFalse,
        reason: 'the borrowed output still pays a Dart copy');
    expect(body.contains('asTypedList'), isFalse,
        reason: 'the borrowed output still pays a Dart typed view');
    expect(body.contains('setAll('), isFalse,
        reason: 'the borrowed path still copies floats with setAll');
    expect(ort, contains('_borrowedOutput = value;'),
        reason: 'the session does not retain the OrtValue it lends');
  });

  test('the output lives until reuse, the finally and close', () {
    expect(onnx.split('releaseOutputs();').length - 1, 3,
        reason: 'the runner must release before det, before rec and on close');
    expect(ort.split('releaseBorrowed();').length - 1,
        greaterThanOrEqualTo(2),
        reason: 'the session must release before reuse and on close');
    final at = native.lastIndexOf('      } finally {');
    expect(at > 0, isTrue,
        reason: 'the native closure has no finally');
    expect(native.substring(at), contains('infer.releaseOutputs();'),
        reason: 'the native closure leaks the last borrowed output');
    expect(onnx, contains('void releaseOutputs()'),
        reason: 'the two sessions have no common release entry');
  });

  test('the FFI callbacks carry a pointer and a length', () {
    expect(native, contains('ffi.Pointer<ffi.Pointer<ffi.Float>>'),
        reason: 'the callback still receives a buffer instead of a pointer');
    expect(native, contains('out.value = prob.data;'),
        reason: 'the detector pointer is not returned to the core');
    expect(native, contains('outLength.value = prob.length;'),
        reason: 'the detector length is not returned to the core');
    expect(native, contains('out.value = r.data;'),
        reason: 'the reader pointer is not returned to the core');
    expect(native, contains('outLength.value = r.length;'),
        reason: 'the reader length is not returned to the core');
    expect(header, contains('const float** out, int* outLength,'),
        reason: 'the C API still describes an output buffer and its cap');
    for (final gone in <String>[
      'outCap',
      '.setAll(0, prob)',
      '.setAll(0, r.data)',
    ]) {
      expect(native.contains(gone), isFalse,
          reason: 'the old output copy $gone remains in the bridge');
    }
    expect(header.contains('outCap'), isFalse,
        reason: 'the C API still carries an output cap');
  });

  test('the core reads the borrowed maps and logits directly', () {
    expect(core, contains('const float* prob = nullptr;'),
        reason: 'the detector has no borrowed map pointer');
    expect(core, contains('probLength != pW * pH'),
        reason: 'the detector does not validate the borrowed length');
    expect(core, contains('pdfo_boxes_from_map(prob, pW, pH'),
        reason: 'the box postprocess still reads a copied map');
    expect(core, contains('const float* logits = nullptr;'),
        reason: 'the reader has no borrowed logits pointer');
    expect(core, contains('logitsLength == steps * classes'),
        reason: 'the reader does not validate steps times classes');
    for (final gone in <String>[
      'std::vector<float> prob;',
      'std::vector<float> logits;',
      'kRecStepsCap',
      'kRecClassesCap',
      'gRecClassesSeen',
    ]) {
      expect(core.contains(gone), isFalse,
          reason: 'the old native output storage $gone remains');
    }
  });

  test('the smoke lends its tensors and calls forty classes once', () {
    expect(smoke, contains('std::vector<float> out;'),
        reason: 'the fake has no tensor it can lend');
    expect(smoke, contains('if (out) *out = c->out.data();'),
        reason: 'the fake does not lend the pointer of its tensor');
    expect(
        smoke,
        contains('if (outLength) *outLength = (int)c->out.size();'),
        reason: 'the fake does not lend the length of its tensor');
    expect(smoke, contains('static FakeRec fallback;'),
        reason: 'a null recognition context has no static output owner');
    expect(smoke, contains('PDFO_CHECK(forty.calls == 1);'),
        reason: 'the forty class head is not proven to run only once');
    expect(smoke.contains('outCap'), isFalse,
        reason: 'the smoke still sizes the output with a cap');
    expect(smoke.contains('return 100;'), isFalse,
        reason: 'the smoke still refuses a short output buffer');
  });

  test('the copying entries remain only for old callers', () {
    expect(ort, contains('List<OrtTensor> run('),
        reason: 'the Float32List compatibility entry is gone');
    expect(ort, contains('List<OrtTensor> runPointer('),
        reason: 'the copying pointer compatibility entry is gone');
    expect(onnx.contains('.runPointer('), isFalse,
        reason: 'the OCR still walks the copying pointer entry');
    expect(onnx, contains('import \'dart:typed_data\' show Uint8List;'),
        reason: 'the OCR runner still imports Float32List for a copy');
  });
}
