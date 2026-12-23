/* Lot 571: Windows common resource and measurement smoke contracts.
   * SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final readme = File('native/worker/README.md').readAsStringSync();

  test('the Windows native job compiles and runs the common resource smoke', () {
    expect(ci, contains('Compile and run the common resource smoke with MSVC'));
    expect(ci, contains('resource_limits_smoke.cpp'));
    expect(ci, contains('resource_limits_smoke.exe'));
    expect(ci, contains('resource-limits-msvc.txt'));
    expect(
      readme,
      contains('The Windows native-msvc job also compiles and runs'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-578'));
    expect(ci.split('    needs: [changes, runners]').length - 1, 8);
  });
}
