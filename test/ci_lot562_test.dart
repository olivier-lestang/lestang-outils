
/* Lot 562: Linux CPU deadline contracts.
   * SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final job = File('native/worker/job.h').readAsStringSync();
  final sandbox = File('linux/runner/sandbox/sandbox.cpp').readAsStringSync();
  final backend =
      File('linux/runner/sandbox/sandbox_job_backend.cpp').readAsStringSync();
  final smoke =
      File('linux/runner/sandbox/sandbox_job_smoke.cpp').readAsStringSync();
  final adr =
      File('docs/adr/0004-linux-cpu-deadline.md').readAsStringSync();

  test('the Linux CPU deadline fails closed', () {
    expect(job, contains('kExitCpuTimeout = 8'));
    expect(sandbox, contains('RLIMIT_CPU'));
    expect(sandbox, contains('cpu_limit.rlim_max = cpu_limit.rlim_cur + 1;'));
    expect(sandbox, contains('cpu_seconds is too large for RLIMIT_CPU'));
    expect(backend, contains('exit_code == 128 + SIGXCPU'));
    expect(backend, contains('kExitCpuTimeout'));
    expect(backend, contains('"cpu_timeout"'));
    expect(smoke, contains('Pin("cpu_timeout_enforced"'));
    expect(smoke, contains('Pin("quick_cpu_not_timeout"'));
    expect(smoke, contains('linux-cpu-timeout-smoke'));
    expect(adr, contains('cpu_seconds'));
    expect(adr, contains('cpu_timeout'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-570'));
    expect(ci.split('    needs: [changes, runners]').length - 1, 8);
  });
}
