/* Lot 564: native worker self-test limit contracts.
   * SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final launcher = File('native/worker/main.cpp').readAsStringSync();

  test('the worker self-test exercises CLI and request limits', () {
    expect(launcher, contains('ParseNonNegative("0", &parsed)'));
    expect(launcher, contains('ParseNonNegative("1048576", &parsed)'));
    expect(launcher, contains('ParseNonNegative("-1", &parsed)'));
    expect(launcher, contains('ParseNonNegative("12x", &parsed)'));
    expect(launcher, contains('ParseNonNegative("", &parsed)'));
    expect(launcher, contains('self_test_request.limits.cpu_seconds = -1;'));
    expect(
        launcher, contains('self_test_request.limits.wall_clock_seconds = -1;'));
    expect(
        launcher, contains('self_test_request.limits.max_output_bytes = -1;'));
    expect(launcher, contains('ValidateJobRequest('));
    expect(launcher, contains('"cli_limits":%s'));
    expect(launcher, contains('"resource_limits":%s'));
    expect(ci, contains('./native_worker_self_test --self-test'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-568'));
    expect(ci.split('    needs: [changes, runners]').length - 1, 8);
  });
}

