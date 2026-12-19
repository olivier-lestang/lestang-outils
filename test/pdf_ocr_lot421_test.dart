/* Lot 421: the exports of the OCR core, PROVEN by the source itself.
   The runner links native/pdf_ocr/pdf_ocr_native.cpp into its own
   executable, where DynamicLibrary.process() reads the EXPORT TABLE
   of the image. A symbol the linker keeps internal answers null, the
   worker refuses its engine and the whole recognition dies on the
   first click: that is exactly what happened between the lot 403 and
   the 15/12, three design logs said 'the native OCR core never
   resolved' while the export library of the built runner carried 81
   pdfc_* names and not one pdfo_*. The crypt core has walked the same
   road ( native/pdf_crypt/pdf_crypt_native.h, lot 410 ): its header
   spells PDFC_EXPORT on every export, the OCR header spelled nothing
   but extern "C", which gives the linkage and never the export.
   This file pins the pair with no compiler and no shared library: the
   header publishes PDFO_EXPORT for both platforms, the declarations
   carry it, the definitions of the .cpp carry it too, and the
   names of the C API never drift. SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The C API of the core, the list the Dart binding and the smoke pin.
const List<String> _exports = <String>[
  'pdfo_dict_size',
  'pdfo_dict_entry',
  'pdfo_ctc_decode',
  'pdfo_step_confidence',
  'pdfo_boxes_from_map',
  'pdfo_split_band',
  'pdfo_prep_det',
  'pdfo_prep_rec',
  'pdfo_recognize_rgb',
  'pdfo_set_rec_max_width',
  'pdfo_rec_max_width',
  'pdfo_set_det_cap',
  'pdfo_det_cap',
  'pdfo_line_confidence',
  'pdfo_last_error',
  'pdfo_dict_size_ex', // lot 497
  'pdfo_dict_entry_ex', // lot 497
  'pdfo_ctc_decode_ex', // lot 497
  'pdfo_step_confidence_ex', // lot 497
  'pdfo_line_confidence_ex', // lot 497
  'pdfo_boxes_from_map_ex', // lot 497
  'pdfo_split_band_ex', // lot 497
  'pdfo_prep_det_ex', // lot 497
  'pdfo_prep_rec_ex', // lot 497
  'pdfo_recognize_rgb_ex', // lot 497
];

/// The names prefixed by the export macro of [src]: the regex walks
/// the macro, skips what separates it from the name ( a return type,
/// spaces, a newline ) and stops at the parenthesis of the arguments.
Set<String> _exportedIn(String src) => RegExp(
        r'PDFO_EXPORT[^(]*\b(pdfo_\w+)\s*\(')
    .allMatches(src)
    .map((RegExpMatch m) => m.group(1)!)
    .toSet();

void main() {
  final header =
      File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
  final core =
      (File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync() +
      File('native/pdf_ocr/pdf_ocr_ex.cpp').readAsStringSync());

  test('the header spells the export macro of both platforms ( lot 421 )',
      () {
    /* the Windows half is the one that failed: extern "C" alone
       leaves the symbol inside the image and GetProcAddress on the
       main module answers null. The Linux half is the visibility
       clause the ENABLE_EXPORTS of the runner honours. */
    expect(header, contains('__declspec(dllexport)'),
        reason: 'the Windows half of PDFO_EXPORT is gone: the runner '
            'exports nothing and DynamicLibrary.process() answers null');
    expect(header, contains('__attribute__((visibility("default")))'),
        reason: 'the Linux half of PDFO_EXPORT is gone: the runner '
            'exports nothing and DynamicLibrary.process() answers null');
    expect(header, contains('#define PDFO_EXPORT'),
        reason: 'the macro itself is gone, the declarations below read it');
  });

  test('the header publishes every export of the C API ( lot 421 )', () {
    expect(_exportedIn(header).toList()..sort(), _exports.toList()..sort(),
        reason: 'an export the header publishes without PDFO_EXPORT is a '
            'symbol the runner never exports');
  });

  test('the core defines every export under the same macro ( lot 421 )',
      () {
    /* the declaration carries the attribute to the definition on
       MSVC, but the pair stays readable, auditable and symmetric */
    expect(_exportedIn(core).toList()..sort(), _exports.toList()..sort(),
        reason: 'the definition of an export lost its PDFO_EXPORT');
    final bare = RegExp(r'^(?:int|double)\s+pdfo_', multiLine: true)
        .allMatches(core)
        .map((RegExpMatch m) => m.group(0)!)
        .toList();
    expect(bare, isEmpty,
        reason: 'a definition without the macro keeps the symbol '
            'internal, the runner then exports $bare for nothing');
  });

  test('the C API keeps its twenty-five names ( lots 421 to 497 )', () {
    /* every name is a contract: the Dart binding looks up
       pdfo_recognize_rgb, the smoke calls the other thirteen. A rename
       without its callers is a dead lot, the count is the alarm. */
    expect(_exports.length, 25); // lot 497: ten capacity-checked _ex variants
    expect(_exportedIn(header).length, _exports.length);
  });
}
