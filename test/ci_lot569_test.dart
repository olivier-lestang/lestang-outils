
/* Lot 569: Linux portable worker self-test contracts.
   * SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final readme = File('native/worker/README.md').readAsStringSync();

  test('the Linux job compiles and runs the portable worker self-test', () {
    expect(ci, contains('Compile and run the portable native worker self-test'));
    expect(ci, contains('native/worker/main.cpp native/worker/job.cpp'));
    expect(
      ci,
      contains('native/worker/job_callback.cpp native/worker/job_io.cpp'));
    expect(ci, contains('./native_worker_self_test --self-test'));
    expect(
      readme,
      contains('The Linux native CI job also compiles and runs'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-570'));
    expect(ci.split('    needs: [changes, runners]').length - 1, 8);
  });
}
