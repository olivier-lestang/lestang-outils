import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/core/os_sandbox/image_worker_protocol.dart';
import 'package:lestang_outils/core/os_sandbox/src/sandbox_limits.dart';

void main() {
  test('null keeps the worker default', () {
    expect(validateSandboxMemoryMb(null), isNull);
  });

  test('memory bounds are explicit', () {
    expect(validateSandboxMemoryMb(64), 64);
    expect(validateSandboxMemoryMb(65536), 65536);
    expect(() => validateSandboxMemoryMb(63), throwsArgumentError);
    expect(() => validateSandboxMemoryMb(65537), throwsArgumentError);
  });

  test('image options reject invalid budgets', () {
    const valid = ImageSandboxOptions();
    valid.validate();
    expect(() => const ImageSandboxOptions(jpegQuality: 0).validate(),
        throwsArgumentError);
    expect(() => const ImageSandboxOptions(maxPixels: 0).validate(),
        throwsArgumentError);
    expect(() => const ImageSandboxOptions(memoryMb: 12).validate(),
        throwsArgumentError);
  });

  test('the native channel refuses an invalid memory argument', () {
    final native = File('windows/runner/os_sandbox.cpp').readAsStringSync();
    expect(native, contains('invalid_arguments'));
    expect(native,
        contains('memoryMb must be an integer between 64 and 65536 MiB'));
    expect(native, contains('std::get_if<int64_t>'));
    expect(native, isNot(contains('static_cast<uint32_t>(*v)')));
  });

  test('the image client keeps the confined decoder only', () {
    final client =
        File('lib/core/os_sandbox/image_worker_client.dart').readAsStringSync();
    expect(client, contains('if (!Platform.isWindows)'));
    expect(client, contains('SandboxKind.none'));
    expect(client, isNot(contains('decodeImage')));
  });
}
