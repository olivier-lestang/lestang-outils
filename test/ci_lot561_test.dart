
/* Lot 561: Linux output file-size limit contracts.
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
  final jobIo = File('native/worker/job_io.cpp').readAsStringSync();
  final adr =
      File('docs/adr/0003-linux-output-size-limit.md').readAsStringSync();

  test('the Linux output size limit fails closed', () {
    expect(limits, contains('std::int64_t max_output_bytes = 0;'));
    expect(limits, contains('limits.max_output_bytes < 0'));
    expect(launcher, contains('--max-output-bytes'));
    expect(jobIo, contains('kDefaultMaxOutputBytes'));
    expect(sandbox, contains('RLIMIT_FSIZE'));
    expect(sandbox, contains('max_output_bytes is too large for RLIMIT_FSIZE'));
    expect(backend, contains('kExitOutputTooLarge'));
    expect(backend, contains('"output_too_large"'));
    expect(backend, contains('JobOutputLimitBytes(request)'));
    expect(smoke, contains('Pin("output_limit_enforced"'));
    expect(adr, contains('max_output_bytes'));
    expect(adr, contains('output_too_large'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-570'));
    expect(ci.split('    needs: [changes, runners]').length - 1, 8);
  });
}
