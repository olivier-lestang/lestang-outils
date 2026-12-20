/* Lot 515: the source contracts of the pure import plan and of the
   rerouted import. The pins keep the boundary honest: the plan
   owns the quality, the ICC seat and the dynamic ceiling of the
   cahier des charges, the editor screen owns no codec logic
   anymore, the argv of the worker carries the ceiling and the
   native core shrinks only ( the ceiling never upscales ).
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/image_convert/image_convert_plan.dart';

void main() {
  final plan =
      File('lib/image_convert/image_convert_plan.dart').readAsStringSync();
  final protocol =
      File('lib/core/os_sandbox/image_worker_protocol.dart').readAsStringSync();
  final workerClient = File('lib/core/os_sandbox/image_worker_client.dart')
      .readAsStringSync();
  final worker =
      File('lib/core/os_sandbox/image_worker_main.dart').readAsStringSync();
  final screen = File('lib/pdf_editor/screen.dart').readAsStringSync();
  final screenIo = File('lib/pdf_editor/screen_io.dart').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the plan pins the validated import defaults', () {
    expect(kImportJpegQuality, 90);
    expect(kImportDpi, 300);
    expect(kImportFallbackMaxSide, 3507);
    for (final pin in <String>[
      'const int kImportJpegQuality = 90;',
      'const int kImportDpi = 300;',
      'const int kImportFallbackMaxSide = 3507;',
      'the ICC profile kept',
      'the native core never upscales',
    ]) {
      expect(plan, contains(pin));
    }
  });

  test('the A4 measure answers the published pixels', () {
    // 595.28 x 841.89 pt at 300 dpi answers 2480 x 3507, the floor.
    expect(importPixelsFromPoints(595.28), 2480);
    expect(importPixelsFromPoints(841.89), 3507);
    expect(() => importPixelsFromPoints(0), throwsArgumentError);
  });

  test('the ceiling follows the pages of the document', () {
    // The A4 portrait page answers its height.
    final a4 = importPlanForPointSizes([
      [595.28, 841.89]
    ]);
    expect(a4.quality, 90);
    expect(a4.keepIcc, true);
    expect(a4.maxSide, 3507);
    // The A3 landscape vector page: 1190.55 pt answers 4960 px.
    final a3 = importPlanForPointSizes([
      [1190.55, 841.89]
    ]);
    expect(a3.maxSide, 4960);
    // The greatest side of the document wins.
    final mixed = importPlanForPointSizes([
      [595.28, 841.89],
      [1190.55, 841.89],
    ]);
    expect(mixed.maxSide, 4960);
    // A broken size never lowers the ceiling.
    final broken = importPlanForPointSizes([
      [595.28, 841.89],
      [0, 0],
      [300],
    ]);
    expect(broken.maxSide, 3507);
    // An empty document answers the A4 fallback.
    expect(importPlanForPointSizes(const []).maxSide, kImportFallbackMaxSide);
    // The pixel walk answers the same ceiling.
    expect(
        importMaxSide(const [
          ImageImportPagePixels(2480, 3507),
          ImageImportPagePixels(4000, 3000),
        ]),
        4000);
  });

  test('the worker protocol carries the ceiling', () {
    for (final pin in <String>[
      'this.convertMaxSide = 0,',
      'final int convertMaxSide;',
      "throw ArgumentError.value(convertMaxSide, 'convertMaxSide');",
    ]) {
      expect(protocol, contains(pin));
    }
    // The argv hands the ceiling to the worker behind the quality.
    final qualityAt = workerClient.indexOf(r'${options.jpegQuality}');
    final ceilingAt = workerClient.indexOf(r'${options.convertMaxSide}');
    expect(qualityAt, greaterThanOrEqualTo(0));
    expect(ceilingAt, greaterThan(qualityAt));
  });

  test('the worker applies the plan through the native core', () {
    expect(worker, contains('final convertMaxSide = option(7, 0);'));
    expect(worker, contains('maxSide: convertMaxSide'));
    expect(worker, contains("'image worker convertMaxSide'"));
    expect(
        worker,
        contains('Lot 515: the argv carries one more entry, the import '
            'ceiling of the pure plan'));
  });

  test('the import of the editor walks the plan', () {
    expect(
        screen,
        contains(
            "import 'package:lestang_outils/image_convert/image_convert_plan.dart';"));
    expect(screen, contains('image_worker_protocol.dart'));
    // Both import walks of the editor ask the plan.
    expect(screenIo.split('importPlanForPointSizes(d.sizes)').length, 3);
    for (final pin in <String>[
      'jpegQuality: plan.quality',
      'convertMaxSide: plan.maxSide',
    ]) {
      expect(screenIo, contains(pin));
    }
    // No codec number stays in the screen.
    expect(screenIo, isNot(contains('jpegQuality: 85')));
    expect(screenIo, isNot(contains('jpegQuality: 90')));
  });

  test('the CI keeps the lot proven', () {
    expect(ci, contains('lot-515-import-plan'));
  });
}
