/* Lot 542: source contracts for the native sandbox foundation.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the common native policy and its smoke test are present', () {
    final policy = File('native/common/resource_limits.h').readAsStringSync();
    final smoke =
        File('native/common/resource_limits_smoke.cpp').readAsStringSync();

    expect(policy, contains('WindowsReferenceMemoryMiB'));
    expect(policy, contains('IsMemoryCompatibilityOk'));
    expect(policy, contains('kWindowsReleaseFallbackMiB = 512'));
    expect(policy, contains('kWindowsDebugFallbackMiB = 1024'));
    expect(smoke, contains('OCR debug can exceed the ordinary ceiling'));
    expect(smoke, contains('platform below Windows is refused'));
  });

  test('the ADR and architecture boundaries are documented', () {
    final adr = File('docs/adr/0001-native-sandbox.md').readAsStringSync();
    final architecture =
        File('docs/ARCHITECTURE-SANDBOX.md').readAsStringSync();

    expect(adr, contains('Status: Proposed'));
    expect(adr, contains('sandbox-exec'));
    expect(adr, contains('fails closed'));
    expect(architecture, contains('native/common'));
    expect(architecture, contains('UTC ISO 8601'));
  });

  test('the measurement writer keeps build, origin, and UTC fields', () {
    final measurement =
        File('native/common/worker_measurement.h').readAsStringSync();
    final smoke =
        File('native/common/resource_limits_smoke.cpp').readAsStringSync();

    expect(measurement, contains('FormatUtcTimestamp'));
    expect(measurement, contains('timestamp_utc'));
    expect(measurement, contains('physical_host'));
    expect(measurement, contains('BuildModeName'));
    expect(measurement, contains('ValidateJobMeasurement'));
    expect(smoke, contains('epoch timestamp is UTC'));
    expect(smoke, contains('hostile identifiers are refused'));
  });

  test('the sandbox fleet keeps PC priority with an ARM64 native fallback', () {
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    expect(ci, contains('CI_ROUTE'));
    expect(ci, contains(r'linux=["self-hosted","Linux","X64"]'));
    expect(ci, contains(r'native_linux=["self-hosted","Linux","X64"]'));
    expect(ci, contains(r'native_linux_arm64=["self-hosted","LinuxVM"]'));
    expect(ci, contains(r'windows=["self-hosted","Windows"]'));
    expect(ci, contains(r'macos=["self-hosted","macOS"]'));
    expect(ci, isNot(contains('sandbox_route')));
    expect(ci, isNot(contains("echo 'linux=[\"self-hosted\",\"LinuxVM\"]'")));
    expect(ci, isNot(contains("echo 'linux=[\"self-hosted\",\"macOS\"]'")));
  });

  test('the shared WSL caches are serialized and diagnosed', () {
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final flutterAction =
        File('.github/actions/flutter/action.yaml').readAsStringSync();
    expect(ci, contains('flock'));
    expect(ci, contains('lestang-outils-pub-get.lock'));
    expect(ci, contains('pub.txt'));
    expect(ci, contains('cache-path:'));
    expect(ci, contains('RUNNER_TOOL_CACHE'));
    expect(ci, contains('bin/internal/shared.sh'));
    expect(flutterAction, contains('lestang-outils-flutter-sdk.lock'));
    expect(flutterAction, contains('flock'));
  });

  test('the corpus manifest starts without unreviewed hostile fixtures', () {
    final manifest = File('test/corpus/manifest.json').readAsStringSync();
    expect(manifest, contains('"version": 1'));
    expect(manifest, contains('"jobs": []'));
  });

  test('the Linux backend and its escape smoke are wired into CI', () {
    final sandbox = File('linux/runner/sandbox/sandbox.cpp').readAsStringSync();
    final smoke =
        File('linux/runner/sandbox/sandbox_smoke.cpp').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();

    expect(sandbox, contains('LANDLOCK_CREATE_RULESET_VERSION'));
    expect(sandbox, contains('SECCOMP_MODE_FILTER'));
    expect(sandbox, contains('PR_SET_NO_NEW_PRIVS'));
    expect(sandbox, contains('RLIMIT_CPU'));
    expect(sandbox, contains('process_limit_unavailable'));
    expect(smoke, contains('landlock_seccomp'));
    expect(smoke, contains('outside_write_blocked'));
    expect(smoke, contains('inside_write_allowed'));
    expect(ci, contains('native_sandbox_smoke'));
    expect(ci, contains('linux/runner/sandbox/sandbox.cpp'));
  });

  test('the Linux job smoke proves a real callback and exit propagation', () {
    final jobSmoke =
        File('linux/runner/sandbox/sandbox_job_smoke.cpp').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final callback =
        File('native/worker/job_callback.cpp').readAsStringSync();
    final io = File('native/worker/job_io.cpp').readAsStringSync();
    final job = File('native/worker/job.cpp').readAsStringSync();

    expect(jobSmoke, contains('RunSandboxed'));
    expect(jobSmoke, contains('CopyFileJob'));
    expect(jobSmoke, contains('RunJobCallback'));
    expect(jobSmoke, contains('RunSandboxedWithLimits'));
    expect(jobSmoke, contains('input_limit_enforced'));
    expect(jobSmoke, contains('cpu_limit_enforced'));
    expect(jobSmoke, contains('process_limit_refused'));
    expect(callback, contains('ValidateJobRequest'));
    expect(callback, contains('role_handler_unavailable'));
    expect(io, contains('kExitInputTooLarge'));
    expect(job, contains('sandbox_backend_unavailable'));
    expect(job, isNot(contains('RunJobCallback')));
    expect(jobSmoke, contains('output_verified'));
    expect(jobSmoke, contains('exit_code_propagated'));
    expect(ci, contains('native_sandbox_job_smoke'));
    expect(ci, contains('linux/runner/sandbox/sandbox_job_smoke.cpp'));
    expect(ci, contains('native/worker/job_callback.cpp'));
  });


  test('the worker authorizes explicit backends without opening input', () {
    final header = File('native/worker/job.h').readAsStringSync();
    final job = File('native/worker/job.cpp').readAsStringSync();
    final smoke = File('native/worker/job_smoke.cpp').readAsStringSync();

    expect(header, contains('AuthorizeJobBackend'));
    expect(job, contains('memory_limit_unavailable'));
    expect(job, contains('process_limit_unavailable'));
    expect(smoke, contains('explicit backend authorization'));
  });

  test('the CI timeout floor is ten minutes', () {
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final lot534 = File('test/ci_lot534_test.dart').readAsStringSync();
    expect(ci.contains('timeout-minutes: 5'), isFalse);
    expect(RegExp('timeout-minutes: 10').allMatches(ci).length,
        greaterThanOrEqualTo(4));
    expect(lot534,
        contains("expect(ci, contains('        timeout-minutes: 10'));"));
  });
}