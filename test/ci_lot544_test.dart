/* Lot 544: best-effort caches and native Linux diagnostics.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('cache restores never gate the build', () {
    expect(
        '        uses: actions/cache@v5\n        continue-on-error: true\n'
            .allMatches(ci)
            .length,
        11);
  });

  test('the native Linux failure tail captures the runner', () {
    expect(ci, contains('df -h || true'));
    expect(ci, contains('df -i || true'));
    expect(ci, contains('free -h || true'));
    expect(ci, contains('native-sandbox-job.txt'));
    expect(ci, contains('resource-limits.txt'));
    expect(ci, contains("grep -ni -B2 -A6 -E 'error|killed|no space|failed|cannot'"));
  });

  test('the branch and ceiling of the lot answer on every push', () {
    expect(ci, contains('lot-544-ci-native-diagnostics'));
    expect(ci, contains('311-555'));
    expect(ci, isNot(contains('311-543')));
  });

  test('the ten-minute CI guards remain', () {
    expect(ci.contains('timeout-minutes: 5'), isFalse);
    expect(RegExp('timeout-minutes: 10').allMatches(ci).length,
        greaterThanOrEqualTo(4));
  });
}

