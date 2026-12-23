
/* Lot 568: fail-closed hostile role handler self-test contracts.
   * SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final workerMain = File('native/worker/main.cpp').readAsStringSync();
  final readme = File('native/worker/README.md').readAsStringSync();
  final adr = File('docs/adr/0005-windows-worker-self-test.md').readAsStringSync();

  test('the standalone self-test pins hostile role handler refusal', () {
    expect(workerMain, contains('hostile_handlers_absent'));
    expect(workerMain, contains('role_handler_unavailable'));
    expect(workerMain, contains('callbacks_ok'));
    expect(
      ci,
      contains('native/worker/job_callback.cpp native/worker/job_io.cpp'));
    expect(
      readme,
      contains('The standalone self-test also pins that render, OCR and image'));
    expect(ci, contains('ilammy/msvc-dev-cmd@v1'));
    expect(ci, contains('WORKER_DIRECT_MSVC'));
    expect(ci, contains('Build and run the Windows native worker self-test with MSVC directly'));
    expect(ci, contains('cl /nologo /std:c++17 /EHsc /W4 /WX /wd4100'));
    expect(readme, contains('If CMake is unavailable'));
    expect(adr, contains('No production backend or role handler is registered'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-570'));
    expect(ci.split('    needs: [changes, runners]').length - 1, 8);
  });
}
