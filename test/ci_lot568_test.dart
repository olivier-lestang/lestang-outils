/* Lot 568: fail-closed hostile role handler self-test contracts.
   * SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final workerMain = File('native/worker/main.cpp').readAsStringSync();
  final readme = File('native/worker/README.md').readAsStringSync();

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
    expect(ci, contains('Add the Flutter-bundled CMake to PATH'));
    expect(ci, contains('bin/cache/cmake/bin'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-568'));
    expect(ci.split('    needs: [changes, runners]').length - 1, 8);
  });
}
