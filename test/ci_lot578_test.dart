/* Lot 578: the packaged Linux worker has a native launcher, a Flutter channel,
   a bounded structured result protocol and a real Linux build check. Hostile
   role handlers and every Dart fallback stay disabled.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final cmake = File('linux/runner/CMakeLists.txt').readAsStringSync();
  final app = File('linux/runner/my_application.cc').readAsStringSync();
  final launcher =
      File('linux/runner/worker_launcher.cpp').readAsStringSync();
  final workerMain = File('native/worker/main.cpp').readAsStringSync();
  final callbacks = File('native/worker/job_callback.cpp').readAsStringSync();
  final client =
      File('lib/core/os_sandbox/src/linux_worker_client.dart').readAsStringSync();
  final workerReadme = File('native/worker/README.md').readAsStringSync();
  final linuxReadme =
      File('linux/runner/sandbox/README.md').readAsStringSync();
  final architecture = File('docs/ARCHITECTURE-SANDBOX.md').readAsStringSync();
  final adr = File('docs/adr/0007-linux-worker-launcher.md').readAsStringSync();

  test('the runner launches only the packaged worker through a native channel',
      () {
    expect(cmake, contains('"worker_launcher.cpp"'));
    expect(cmake, contains('native/worker/job.cpp'));
    expect(cmake, contains('install(TARGETS LestangPdfEditorWorker'));
    expect(app, contains('fl_method_channel_new'));
    expect(app, contains('"linux_worker"'));
    expect(app, contains('PackagedLinuxWorkerPath'));
    expect(app, contains('RunLinuxWorker'));
    expect(app, contains('extern "C" gpointer LinuxWorkerRunThread'));
    expect(app, contains('reinterpret_cast<GThreadFunc>'));
    expect(app, contains('g_thread_try_new'));
    expect(launcher, contains('execve('));
    expect(launcher, contains('setpgid'));
    expect(launcher, contains('KillProcessGroup'));
    expect(launcher, contains('getenv("TMPDIR")'));
  });

  test('the result protocol and watchdog fail closed', () {
    expect(launcher, contains('worker_unavailable'));
    expect(launcher, contains('worker_result_missing'));
    expect(launcher, contains('worker_result_invalid'));
    expect(launcher, contains('job_timeout'));
    expect(launcher, contains('failure.timed_out = true'));
    expect(launcher, contains('kMaxLinuxWorkerResultBytes'));
    expect(launcher, contains('O_NOFOLLOW'));
    expect(workerMain, contains('--result-json'));
    expect(workerMain, contains('worker_result'));
    expect(workerMain, contains('result_write_failed'));
  });

  test('the Dart client is thin and has no process or in-process fallback', () {
    expect(client, contains("MethodChannel('linux_worker')"));
    expect(client, contains('runLinuxWorker'));
    expect(client, isNot(contains('Process.start')));
    expect(client, isNot(contains('workerPath')));
    expect(client, contains('linux_worker_unavailable'));
  });

  test('CI runs native launcher smokes and the real Flutter Linux build', () {
    expect(ci, contains('Build and run the Linux worker launcher smoke'));
    expect(ci, contains('linux_worker_launcher_smoke'));
    expect(ci, contains('flutter build linux --debug --no-pub'));
    expect(ci, contains('ninja-build g++'));
    expect(ci, contains('Install Linux runner build dependencies'));
    expect(ci, contains('packages+=(libgtk-3-dev)'));
    expect(ci, contains('packages+=(pkg-config)'));
    expect(ci, contains('packages+=(libsecret-1-dev)'));
    expect(ci, contains('packages+=(libnotify-dev)'));
    expect(ci, contains('LestangPdfEditorWorker'));
    expect(ci, contains('if: matrix.shard == 0'));
    expect(ci, contains('flutter clean'));
    expect(ci, contains('flutter pub get --offline'));
    expect(ci, contains('rm -rf build/linux'));
    expect(ci, contains('df -h .'));
    expect(ci, contains('Use runner temporary storage on Linux'));
    expect(ci, contains(r'TMPDIR=$RUNNER_TEMP/tmp'));
  });

  test('hostile handlers remain absent and the ADR records the boundary', () {
    expect(callbacks,
        contains('{lestang::sandbox::WorkerRole::kRender, nullptr}'));
    expect(callbacks, contains('{lestang::sandbox::WorkerRole::kOcr, nullptr}'));
    expect(callbacks,
        contains('{lestang::sandbox::WorkerRole::kImage, nullptr}'));
    expect(workerReadme, contains('Linux worker launcher (lot 578)'));
    expect(linuxReadme, contains('Runner launcher and Flutter channel (lot 578)'));
    expect(architecture, contains('linux_worker'));
    expect(adr, contains('# ADR 0007'));
    expect(adr, contains('Accepted'));
    expect(adr, contains('RLIMIT_NPROC'));
    expect(adr, contains('role_handler_unavailable'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-578'));
    expect(ci, isNot(contains('311-577')));
    expect(ci.split('    needs: [changes, runners]').length - 1, 8);
  });
}
