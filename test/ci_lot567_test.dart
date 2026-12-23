/* Lot 567: Windows portable worker self-test contracts.
   * SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final cmake = File('windows/worker/CMakeLists.txt').readAsStringSync();
  final readme = File('native/worker/README.md').readAsStringSync();

  test('the Windows job builds and runs the portable worker self-test', () {
    expect(ci, contains(r'cmake -S windows\worker -B worker-build'));
    expect(ci, contains('--target LestangPdfEditorWorker'));
    expect(ci, contains(r'worker-build\worker\LestangPdfEditorWorker.exe --self-test'));
    expect(cmake, contains('add_executable(LestangPdfEditorWorker'));
    expect(cmake, contains(r'${CMAKE_CURRENT_SOURCE_DIR}/../../native/worker/main.cpp'));
    expect(cmake, contains(r'${CMAKE_CURRENT_SOURCE_DIR}/../../native/worker/job.cpp'));
    expect(cmake, contains(r'${CMAKE_CURRENT_SOURCE_DIR}/../../native/worker/job_callback.cpp'));
    expect(cmake, contains(r'${CMAKE_CURRENT_SOURCE_DIR}/../../native/worker/job_io.cpp'));
    expect(cmake, contains(r'${CMAKE_CURRENT_SOURCE_DIR}/../../native/pdf_crypt/pdf_crypt_native.cpp'));
    // Lot 572 links the existing network handler into this target.
    expect(cmake, contains('native/worker/job_network_callback.cpp'));
    expect(readme, contains('Windows self-test target'));
    expect(readme, contains('No Windows production backend or role handler is registered'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-574'));
    expect(ci.split('    needs: [changes, runners]').length - 1, 8);
  });
}
