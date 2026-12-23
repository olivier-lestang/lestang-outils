/* Lot 560: Linux wall-clock deadline contracts.
   * SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final limits = File('native/common/resource_limits.h').readAsStringSync();
  final launcher = File('native/worker/main.cpp').readAsStringSync();
  final sandbox = File('linux/runner/sandbox/sandbox.cpp').readAsStringSync();
  final backend =
      File('linux/runner/sandbox/sandbox_job_backend.cpp').readAsStringSync();
  final smoke =
      File('linux/runner/sandbox/sandbox_job_smoke.cpp').readAsStringSync();
  final adr =
      File('docs/adr/0002-linux-wall-clock-deadline.md').readAsStringSync();

  test('the Linux wall-clock deadline fails closed', () {
    expect(limits, contains('std::int64_t wall_clock_seconds = 0;'));
    expect(launcher, contains('--wall-clock-seconds'));
    expect(sandbox, contains('waitpid(pid, status, WNOHANG)'));
    expect(sandbox, contains('kill(pid, SIGKILL)'));
    expect(sandbox, contains('WTERMSIG(*status) == SIGKILL'));
    expect(backend, contains(
        'execution_limits.wall_clock_seconds = request.limits.wall_clock_seconds;'));
    expect(backend, contains('if (timed_out)'));
    expect(backend, contains('"job_timeout"'));
    expect(smoke, contains('Pin("wall_clock_timeout_enforced"'));
    expect(smoke, contains('Pin("quick_wall_clock_not_timeout"'));
    expect(adr, contains('wall_clock_seconds'));
    expect(adr, contains('job_timeout'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-568'));
    expect('    needs: [changes, runners]\n'.allMatches(ci).length, 8);
  });
}

