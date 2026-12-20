/* Lot 517: the source contracts of the page export reroute. The
   export button of the main application answers the selection of
   the rail, the re-encode of the renders walks the confined image
   worker of the shared module ( the chosen quality, the honest
   budgets, the trailing bytes of a render dropped ), and the pure
   Dart qualityTask of the lot 289 leaves the codebase with the
   package:image import that fed it.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final tasks =
      File('lib/pdf_editor/io/export_tasks.dart').readAsStringSync();
  final screen = File('lib/pdf_editor/screen.dart').readAsStringSync();
  final ocr = File('lib/pdf_editor/screen_ocr.dart').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the pure Dart re-encode of the raster exports is gone', () {
    expect(tasks, isNot(contains('qualityTask')));
    expect(tasks, isNot(contains('package:image')));
    expect(ocr, isNot(contains('qualityTask')));
  });

  test('the assembly tasks of the raster exports stay', () {
    for (final pin in <String>[
      'Future<Uint8List> compressTask(',
      'Future<Uint8List> pdfaTask(',
    ]) {
      expect(tasks, contains(pin));
    }
  });

  test('the export of the pages walks the confined image worker', () {
    for (final pin in <String>[
      'Future<List<Uint8List>?> _exportJpegs(_EditorDoc d, {List<int>? pages}) async {',
      'final walk = pages ?? [for (var p = 1; p <= d.pageCount; p++) p];',
      'ImageSandboxClient.convertFile(src.path,',
      'ImageSandboxOptions(jpegQuality: _quality)',
      'the native core answers the chosen quality',
    ]) {
      expect(ocr, contains(pin));
    }
  });

  test('the export button answers the selection of the rail', () {
    for (final pin in <String>[
      'final picked = <int>[',
      ': await _exportJpegs(d, pages: picked);',
    ]) {
      expect(screen, contains(pin));
    }
  });

  test('the CI keeps the lot proven', () {
    expect(ci, contains('lot-517-page-image-export'));
  });
}
