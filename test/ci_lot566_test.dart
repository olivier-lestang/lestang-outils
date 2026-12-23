
/* Lot 566: Mingw portable worker compile contracts.
   * SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final readme = File('native/worker/README.md').readAsStringSync();

  test('the Mingw job cross-compiles the portable worker contract', () {
    expect(ci, contains('for source in native/worker/main.cpp native/worker/job.cpp'));
    expect(ci, contains('native/worker/job_callback.cpp native/worker/job_io.cpp'));
    expect(ci, contains('native/worker/job_network_callback.cpp; do'));
    expect(ci, contains('x86_64-w64-mingw32-g++ -std=c++17 -Wall -Wextra -DNOMINMAX'));
    expect(ci, contains(r'-c "$source" -o "$object"'));
    expect(readme, contains('compile-only alignment check'));
    expect(readme, contains('register a Windows production backend'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-570'));
    expect(ci.split('    needs: [changes, runners]').length - 1, 8);
  });
}
