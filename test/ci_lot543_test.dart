/* Lot 543: native path filters and independent CI roots.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('native C++ sources wake every platform filter', () {
    expect(ci, contains(
        "macos:\n              - 'macos/**'\n              - 'native/**'"));
    expect(ci, contains(
        "macostest:\n              - 'lib/**'\n              - 'test/**'\n              - 'macos/**'\n              - 'native/**'"));
    expect(ci, contains(
        "windows:\n              - 'windows/**'\n              - 'native/**'"));
  });

  test('the path filter and the probe are independent roots', () {
    expect(ci, isNot(contains('    needs: changes\n')));
    expect(ci, isNot(contains('    needs: runners\n')));
    expect('    needs: [changes, runners]\n'.allMatches(ci).length, 8);
  });

  test('the branch and ceiling of the lot answer on every push', () {
    expect(ci, contains('lot-543-ci-native-filters'));
    expect(ci, contains('311-553'));
    expect(ci, isNot(contains('311-542')));
  });

  test('the ten-minute CI guards remain', () {
    expect(ci.contains('timeout-minutes: 5'), isFalse);
    expect(RegExp('timeout-minutes: 10').allMatches(ci).length,
        greaterThanOrEqualTo(4));
  });
}

