/* Lot 577: the real Linux runner project builds and packages the production
   worker with the Landlock/seccomp adapter. CI executes the network role through
   RunJob and pins fail-closed refusal of a hostile render role.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final cmake = File('linux/runner/CMakeLists.txt').readAsStringSync();
  final adapter =
      File('linux/runner/sandbox/sandbox_job_backend.cpp').readAsStringSync();
  final callbacks = File('native/worker/job_callback.cpp').readAsStringSync();
  final workerReadme = File('native/worker/README.md').readAsStringSync();
  final linuxReadme =
      File('linux/runner/sandbox/README.md').readAsStringSync();
  final adr = File('docs/adr/0006-linux-production-worker.md').readAsStringSync();

  test('the real Linux runner builds and packages the production worker', () {
    expect(cmake, contains('add_executable(LestangPdfEditorWorker'));
    expect(cmake, contains('sandbox/sandbox.cpp'));
    expect(cmake, contains('sandbox/sandbox_job_backend.cpp'));
    expect(cmake, contains('native/worker/job_network_callback.cpp'));
    expect(
        cmake,
        contains(
            r'add_dependencies(${BINARY_NAME} LestangPdfEditorWorker)'));
    expect(
        cmake,
        contains(
            'install(TARGETS LestangPdfEditorWorker RUNTIME DESTINATION "lib")'));
    expect(ci, contains('bundle/lib/LestangPdfEditorWorker'));
    expect(adapter, contains('RegisterJobBackend('));
    expect(adapter, contains('RunLinuxJobBackend'));
  });

  test('CI executes the confined network role and refuses render', () {
    expect(ci, contains('Build and run the Linux production worker CLI'));
    expect(ci, contains('native_worker_production'));
    expect(ci, contains('--role network'));
    expect(ci,
        contains('ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'));
    expect(ci, contains('--role render'));
    expect(ci, contains(r'[ "$render_rc" -ne 3 ]'));
    expect(ci, contains('role_handler_unavailable'));
    expect(ci, contains('linux/runner/sandbox/sandbox_job_backend.cpp'));
  });

  test('hostile role handlers remain absent', () {
    expect(callbacks,
        contains('{lestang::sandbox::WorkerRole::kRender, nullptr}'));
    expect(callbacks, contains('{lestang::sandbox::WorkerRole::kOcr, nullptr}'));
    expect(callbacks,
        contains('{lestang::sandbox::WorkerRole::kImage, nullptr}'));
    expect(workerReadme, contains('Render, OCR and image handlers remain'));
    expect(linuxReadme, contains('no hostile handler is enabled'));
  });

  test('the documentation and ADR record the production boundary', () {
    expect(workerReadme, contains('Linux production worker target (lot 577)'));
    expect(workerReadme, contains('bundle/lib/LestangPdfEditorWorker'));
    expect(linuxReadme, contains('Runner target and packaging (lot 577)'));
    expect(adr, contains('# ADR 0006'));
    expect(adr, contains('Accepted'));
    expect(adr, contains('role_handler_unavailable'));
    expect(adr, contains('RLIMIT_NPROC'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-578'));
    expect(ci, isNot(contains('311-576')));
    expect(ci.split('    needs: [changes, runners]').length - 1, 8);
  });
}
