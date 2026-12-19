import 'package:test/test.dart';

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
}
