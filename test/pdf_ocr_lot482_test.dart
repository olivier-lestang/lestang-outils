/* Lot 482: a recognition error is not a narrow model. Only the
   explicit width refusal of code 4 may lower the frame to 320. A
   runtime error crosses the API and a malformed successful output
   answers -6, so the page never hides missing words behind success.
   Source contracts, the native smoke walks the behavior.
   SPDX-License-Identifier: MIT. */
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

  test('only an explicit width refusal takes the 320 fallback', () {
    expect(
        core,
        contains(
            'if (code != 4) return code < 0 && code != -1 ? code : -6;'),
        reason: 'a runtime error can still lower the frame');
    expect(
        RegExp(r'if \(!lineRead\) \{\s*refused = true;').hasMatch(core),
        isFalse,
        reason: 'every invalid output still answers a refused crop');
    expect(
        core,
        contains('if (attempt == 0 && gRecMaxWidth > kRecMaxWidth) {'),
        reason: 'the explicit width refusal no longer retries');
    expect(
        header,
        contains('except -1, reserved for short'),
        reason: 'the C API still lets a callback trigger a buffer retry');
    expect(
        header,
        contains('a partial text never answers success.'),
        reason: 'the C API still promises silent partial text');
  });

  test('the smoke proves one call and no cap drop on an error', () {
    expect(smoke, contains('broken.error = -3;'),
        reason: 'the smoke cannot inject a runtime error');
    expect(smoke, contains('PDFO_CHECK(brokenGot == -3);'),
        reason: 'the runtime error does not cross the API');
    expect(smoke, contains('PDFO_CHECK(broken.calls == 1);'),
        reason: 'the runtime error still retries at 320');
    expect(smoke, contains('malformed.badOutput = 1;'),
        reason: 'the smoke cannot inject a malformed output');
    expect(smoke, contains('PDFO_CHECK(malformedGot == -6);'),
        reason: 'a malformed output has no explicit error');
    expect(smoke, contains('PDFO_CHECK(malformed.calls == 1);'),
        reason: 'a malformed output still retries at 320');
  });

  test('a callback error cannot trigger the Dart buffer retry', () {
    final rec = binding
        .split('int _recTrampoline(')[1]
        .split('NativeRecognizeFn?')[0];
    expect(rec.contains('return -1;'), isFalse,
        reason: 'the recognition callback still answers the reserved -1');
    expect(rec, contains('malformed output'),
        reason: 'a malformed tensor has no diagnostic');
    expect(rec, contains('return -6;'),
        reason: 'a malformed tensor does not have its own error');
    expect(binding, contains('callback -1 to -6'),
        reason: 'the buffer retry contract is not documented');
    expect(smoke, contains('reserved.error = -1;'),
        reason: 'the smoke cannot inject the reserved code');
    expect(smoke, contains('PDFO_CHECK(reservedGot == -6);'),
        reason: 'the reserved code can still trigger a buffer retry');
    expect(smoke, contains('PDFO_CHECK(reserved.calls == 1);'),
        reason: 'the reserved code still retries the inference');
  });

  test('the real fixed width model keeps its compatibility path', () {
    expect(
        smoke,
        contains('if (c && c->maxW > 0 && w > c->maxW) return 4;'),
        reason: 'the fake cannot explicitly refuse a wide frame');
    expect(smoke, contains('narrow.maxW = 320;'),
        reason: 'the fixed 320 head is no longer walked');
    expect(smoke, contains('PDFO_CHECK(wideGot == 1);'),
        reason: 'the fixed 320 head no longer reads its line');
    expect(smoke, contains('dead.maxW = 1;'),
        reason: 'the head that refuses every frame is no longer walked');
  });
}
