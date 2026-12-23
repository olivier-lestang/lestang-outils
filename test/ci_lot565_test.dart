/* Lot 565: macOS native worker callback linkage.
   * SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final project =
      File('macos/Runner.xcodeproj/project.pbxproj').readAsStringSync();
  final job = File('native/worker/job.cpp').readAsStringSync();
  final readme = File('native/worker/README.md').readAsStringSync();

  test('the macOS helper links the existing native callback sources', () {
    expect(project, contains('path = ../native/worker/job_callback.cpp;'));
    expect(project, contains('path = ../native/worker/job_io.cpp;'));
    expect(
        project, contains('path = ../native/worker/job_network_callback.cpp;'));
    expect(project, contains('job_callback.cpp in Sources'));
    expect(project, contains('job_io.cpp in Sources'));
    expect(project, contains('job_network_callback.cpp in Sources'));
    expect(project, isNot(contains('sandbox-exec')));
    expect(job, contains('{SandboxBackend::kMacOSAppSandbox, nullptr}'));
    expect(readme, contains('No macOS production backend is registered'));
    expect(readme, contains('render, OCR and image handlers'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-568'));
    expect(ci.split('    needs: [changes, runners]').length - 1, 8);
  });
}

