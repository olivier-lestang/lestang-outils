/* Lot 546: Linux production sandbox, resource limits and hostile callback.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the Linux address-space policy keeps the Windows reference', () {
    final policy =
        File('native/common/resource_limits.h').readAsStringSync();
    final smoke =
        File('native/common/resource_limits_smoke.cpp').readAsStringSync();

    expect(policy, contains('ResolveLinuxAddressSpaceMiB'));
    expect(policy, contains('WindowsReferenceMemoryMiB'));
    expect(policy, contains('2 * base + 1024'));
    expect(smoke, contains('Linux below Windows is refused'));
    expect(smoke, contains('Linux explicit headroom is accepted'));
  });

  test('the Linux launcher enforces memory and one process without NPROC', () {
    final sandbox =
        File('linux/runner/sandbox/sandbox.cpp').readAsStringSync();

    expect(sandbox, contains('RLIMIT_AS'));
    expect(sandbox, contains('ApplyProcessSeccomp'));
    expect(sandbox, contains('CLONE_THREAD'));
    expect(sandbox, contains('__NR_clone3'));
    expect(sandbox, contains('ENOSYS'));
    expect(sandbox, contains('process_limit_unavailable'));
    expect(sandbox, isNot(contains('RLIMIT_NPROC')));
  });

  test('the production adapter and role handlers fail closed', () {
    final adapter = File('linux/runner/sandbox/sandbox_job_backend.cpp')
        .readAsStringSync();
    final callback =
        File('native/worker/job_callback.cpp').readAsStringSync();
    final network =
        File('native/worker/job_network_callback.cpp').readAsStringSync();
    final job = File('native/worker/job.cpp').readAsStringSync();

    expect(adapter, contains('RegisterJobBackend'));
    expect(adapter, contains('ResolveLinuxAddressSpaceMiB'));
    expect(adapter, contains('RunSandboxedWithLimits'));
    expect(callback, contains('role_handler_unavailable'));
    expect(callback, isNot(contains('CopyJobInputToOutput(request)')));
    expect(network, contains('pdfc_sha256'));
    expect(network, contains('RegisterJobCallbackHandler'));
    expect(job, contains('RegisterJobBackend'));
    expect(job, contains('sandbox_backend_unavailable'));
  });

  test('the Linux job smoke proves hostile limits and SHA-256', () {
    final smoke =
        File('linux/runner/sandbox/sandbox_job_smoke.cpp').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();

    expect(smoke, contains('fork_refused'));
    expect(smoke, contains('thread_allowed'));
    expect(smoke, contains('memory_enforced'));
    expect(smoke, contains('production_sha256_verified'));
    expect(smoke, contains('13fb8f70230cdd5ce310182b44fc27aac2fc5e4b05656cfcbdc55aa79a00381d'));
    expect(ci, contains('sandbox_job_backend.cpp'));
    expect(ci, contains('job_network_callback.cpp'));
    expect(ci, contains('job_io.cpp'));
    expect(ci, contains('native/pdf_crypt/pdf_crypt_native.cpp'));
    expect(ci, contains('-pthread'));
  });

  test('temporary capability probes are removed', () {
    expect(File('.github/workflows/sandbox-probe.yml').existsSync(), isFalse);
    expect(File('.github/workflows/sandbox-probe-wsl.yml').existsSync(), isFalse);
  });

  test('the branch and ceiling of the lot answer on every push', () {
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    expect(ci, contains('lot-546-linux-production-sandbox'));
    expect(ci, contains('311-553'));
    expect(ci, isNot(contains('311-545')));
  });

  test('the ten-minute CI guards remain', () {
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    expect(ci.contains('timeout-minutes: 5'), isFalse);
    expect(RegExp('timeout-minutes: 10').allMatches(ci).length,
        greaterThanOrEqualTo(4));
  });
}

