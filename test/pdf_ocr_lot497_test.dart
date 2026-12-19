/* Lot 497: the OCR boundary carries the capacity of every input buffer.
   The dynamic parity and refusal cases live in pdf_ocr_smoke.cpp and run
   in the native CI, with and without ASan/UBSan. These source contracts
   keep the Dart lookup, the public header and the CI proof aligned.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const List<String> _checked = <String>[
  'pdfo_dict_size_ex',
  'pdfo_dict_entry_ex',
  'pdfo_ctc_decode_ex',
  'pdfo_step_confidence_ex',
  'pdfo_line_confidence_ex',
  'pdfo_boxes_from_map_ex',
  'pdfo_split_band_ex',
  'pdfo_prep_det_ex',
  'pdfo_prep_rec_ex',
  'pdfo_recognize_rgb_ex',
];

void main() {
  final header = File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
  final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync() +
      File('native/pdf_ocr/pdf_ocr_ex.cpp').readAsStringSync();
  final checked = File('native/pdf_ocr/pdf_ocr_checked.h').readAsStringSync();
  final smoke = File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();
  final dart = File('lib/pdf_editor/ocr/ocr_native.dart').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final docs = File('docs/ffi-robustesse.md').readAsStringSync();

  test('the checked exports are published and the legacy ABI remains', () {
    for (final name in _checked) {
      expect(header, contains('PDFO_EXPORT'), reason: name);
      expect(header, contains('$name('), reason: '$name is not declared');
      expect(core, contains('PDFO_EXPORT'), reason: name);
      expect(core, contains('$name('), reason: '$name is not defined');
      expect(ci, contains(name), reason: '$name is not checked in CI');
    }
    for (final legacy in <String>[
      'pdfo_dict_size(',
      'pdfo_ctc_decode(',
      'pdfo_boxes_from_map(',
      'pdfo_recognize_rgb(',
    ]) {
      expect(header, contains(legacy), reason: 'the legacy ABI was removed');
    }
  });

  test('Dart resolves only the checked recognition entry', () {
    expect(dart, contains("'pdfo_recognize_rgb_ex'"));
    expect(dart, isNot(contains("'pdfo_recognize_rgb'")));
    expect(dart, contains('width, height, rgb.length, ymlP,'));
    expect(dart, contains('ymlBytes.length + 1, detFn, _ctxSlot,'));
    expect(dart.split('rgb.length, ymlP,').length - 1, 2,
        reason: 'the first call and the retry must both carry rgbCap');
  });

  test('products and floating to int conversions are checked', () {
    expect(checked, contains('b > ((size_t)-1) / a'),
        reason: 'the multiplication is not checked by division');
    expect(core, contains('pdfoTensorLength(steps, classes, 1, &logitsNeeded)'));
    expect(core, contains('(size_t)probLength != probNeeded'));
    expect(core, contains('pdfoTensorLength(3, rec, kRecHeight, &frameLength)'));
    expect(core, contains('natural > (double)gRecMaxWidth'),
        reason: 'the REC ratio must be clamped before its int conversion');
    expect(core, isNot(contains('logitsLength == steps * classes')));
    expect(core, isNot(contains('int rec = (int)((double)kRecHeight * ratio);')));
  });

  test('the native smoke proves parity and refuses malformed capacities', () {
    for (final proof in <String>[
      'checked step parity',
      'checked line parity',
      'checked recognition score',
      'pdfo_dict_size_ex(unterminated, 4) == -2',
      'pdfo_boxes_from_map_ex(map.data(), INT_MAX, INT_MAX, INT_MAX',
      'pdfo_prep_rec_ex(dummyPixel, extremeW, 1, INT_MAX',
      'checkedDet.calls == callsBeforeRefusal',
      'std::memcmp(checkedFrame.data(), frame.data()',
    ]) {
      expect(smoke, contains(proof), reason: 'missing dynamic proof: $proof');
    }
    expect(ci, contains('-fsanitize=address,undefined'));
    expect(docs, contains('Lot 497'));
    expect(docs, contains('noyau malveillant'),
        reason: 'the residual malicious-native limitation must stay explicit');
  });
}
