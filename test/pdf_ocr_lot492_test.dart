/* Lot 492: the contract of the OCR boundary, read on the sources, on
   the model of the ribbon test of the lot 473. The CI runner carries
   no native OCR, so the wrapping, the caps and the guards are checked
   here rather than by a call.
   SPDX-License-Identifier: MIT. */
import 'dart:io' show File;

import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync();

void main() {
  final cpp = _read('native/pdf_ocr/pdf_ocr_native.cpp') +
      _read('native/pdf_ocr/pdf_ocr_ex.cpp');
  final head = _read('native/pdf_ocr/pdf_ocr_native.h');
  final dart = _read('lib/pdf_editor/ocr/ocr_native.dart');
  final ci = _read('.github/workflows/ci.yml');

  test('every export wraps its body in try / catch', () {
    final chunks = cpp.split(RegExp(r'^PDFO_EXPORT', multiLine: true));
    final exports = chunks.skip(1).toList();
    expect(exports.length, 25);
    for (final c in exports) {
      if (c.contains('pdfo_last_error(void)')) continue;
      expect(c, contains('pdfoClearError();'));
      expect(c, contains('try {'));
      expect(c, contains('catch (const std::exception& e)'));
      expect(c, contains('catch (...)'));
    }
  });

  test('the header and the CI list the error accessor', () {
    expect(head, contains('PDFO_EXPORT const char* pdfo_last_error(void);'));
    expect(ci, contains('pdfo_recognize_rgb pdfo_last_error; do'));
    expect(ci, contains('pdfo_recognize_rgb pdfo_last_error) do @findstr'));
  });

  test('the core refuses a short buffer before any copy', () {
    final body = cpp.substring(cpp.indexOf('pdfo_recognize_rgb'));
    final open = body.indexOf('{');
    final copy = body.indexOf('std::memcpy(words');
    expect(copy, greaterThan(open));
    final beforeCopy = body.substring(open, copy);
    expect(beforeCopy, contains('return -1;'));
    expect(beforeCopy, contains('wordsCap'));
    expect(beforeCopy, contains('textCap'));
  });

  test('Dart checks every native count against its capacity', () {
    expect(dart, contains('nativeCount(rc, capWords)'));
    expect(dart, contains('nativeView(textP, off + len, capText)'));
    expect(dart, contains('pdfo_last_error'));
    expect(dart, contains('wordsP.elementAt(i).ref'));
  });

  test('every bare asTypedList of the binding is whitelisted', () {
    /* length and capacity are the same Dart constant: no native count
       feeds these two views, so they stay bare on purpose. */
    const whitelisted = <String>[
      'rgbP.asTypedList(rgb.length)',
      'ymlP.asTypedList(ymlBytes.length + 1)',
    ];
    final lines = dart.split('\n').where((l) => l.contains('asTypedList('));
    expect(lines.length, 2);
    for (final l in lines) {
      expect(whitelisted.any((w) => l.contains(w)), true,
          reason: 'unguarded asTypedList: $l');
    }
  });
}
