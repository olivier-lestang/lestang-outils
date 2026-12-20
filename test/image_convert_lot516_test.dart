/* Lot 516: the source contracts of the conversion tool. The pins
   keep the boundary honest: the tool owns no codec and no FFI, the
   sandbox carries the target format on its argv, the answer rides
   with the trailing weight of the input, and the registry welcomes
   the card.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final protocol = File('lib/core/os_sandbox/image_worker_protocol.dart')
      .readAsStringSync();
  final client = File('lib/core/os_sandbox/image_worker_client.dart')
      .readAsStringSync();
  final worker = File('lib/core/os_sandbox/image_worker_main.dart')
      .readAsStringSync();
  final screen = File('lib/features/tools/image_convert.dart')
      .readAsStringSync();
  final registry = File('lib/core/card_registry.dart').readAsStringSync();
  final maind = File('lib/main.dart').readAsStringSync();
  final frArb = File('lib/core/l10n/fr.arb').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the protocol names the targets and the answer', () {
    for (final pin in <String>[
      'const int kImageWorkerJpeg = 1;',
      'const Set<int> kImageWorkerTargets = <int>{1, 2, 3, 4, 10};',
      'String imageWorkerExtOf(int format)',
      'class ImageConvertAnswer {',
      'this.targetFormat = 1,',
    ]) {
      expect(protocol, contains(pin));
    }
    expect(protocol, contains('final int trailingBytes;'));
  });

  test('the client walks one sandbox for both roads', () {
    expect(
        client,
        contains(
            'static Future<ImageConvertAnswer> convertFile(String path,'));
    expect(client,
        contains("throw ArgumentError.value(options.targetFormat, 'targetFormat');"));
    expect(client, contains(r'img-$token.$ext'));
    final ceilingAt = client.indexOf(r'${options.convertMaxSide}');
    final targetAt = client.indexOf(r'${options.targetFormat}');
    expect(ceilingAt, greaterThanOrEqualTo(0));
    expect(targetAt, greaterThan(ceilingAt));
  });

  test('the worker converts to the asked format', () {
    for (final pin in <String>[
      'final targetFormat = option(8, 1);',
      'targetFormat: targetFormat,',
      "'image worker targetFormat'",
      'imageWorkerExtOf(targetFormat)',
      "'trailing': info.trailingBytes,",
      r"'file': 'img-$token.$ext',",
    ]) {
      expect(worker, contains(pin));
    }
  });

  test('the tool owns no codec and no ffi', () {
    expect(screen, isNot(contains('dart:ffi')));
    expect(screen, isNot(contains('DynamicLibrary')));
    expect(screen, isNot(contains('imgc_convert')));
    for (final pin in <String>[
      'imgcFmtJxl',
      'imgcFmtAvif',
      'openFiles(',
      'ImageSandboxClient.convertFile(',
      'imageWorkerExtOf(',
      'min: 10,',
      'max: 100,',
      "t('imgc-pick')",
      "t('imgc-convert')",
      "t('imgc-trailing')",
      'imageWorkerExtOf(_target)',
    ]) {
      expect(screen, contains(pin));
    }
  });

  test('the registry and the window welcome the card', () {
    expect(registry, contains("'image-convert',"));
    expect(registry, contains("'image-convert']"));
    expect(maind, contains("import 'package:lestang_outils/features/tools/image_convert.dart';"));
    expect(maind, contains("case 'image-convert':"));
    expect(maind, contains('return ImageConvertScreen(translator);'));
    expect(maind, contains("'image-convert' => const Icon(Icons.image),"));
  });

  test('the glossary carries the words of the tool', () {
    for (final pin in <String>[
      '"image-convert": "Conversion d’images"',
      '"imgc-pick": "Choisir des images…"',
      '"imgc-folder": "Dossier de sortie…"',
      '"imgc-format": "Format de sortie"',
      '"imgc-quality": "Qualité"',
      '"imgc-convert": "Convertir"',
      '"imgc-none": "Aucune image choisie."',
      '"imgc-running": "Conversion en cours…"',
      '"imgc-trailing": "octets traînants éliminés : {n}"',
      '"imgc-done": "converti"',
    ]) {
      expect(frArb, contains(pin));
    }
  });

  test('the CI keeps the lot proven', () {
    expect(ci, contains('lot-516-image-convert-tool'));
  });
}
