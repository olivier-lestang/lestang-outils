/* Lot 563: Linux sandbox escape probe contracts.
   * SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final header = File('linux/runner/sandbox/sandbox.h').readAsStringSync();
  final sandbox = File('linux/runner/sandbox/sandbox.cpp').readAsStringSync();
  final smoke =
      File('linux/runner/sandbox/sandbox_smoke.cpp').readAsStringSync();
  final readme = File('linux/runner/sandbox/README.md').readAsStringSync();

  test('the Linux escape probes fail closed', () {
    expect(header, contains('bool ptrace_blocked = false;'));
    expect(header, contains('bool process_vm_writev_blocked = false;'));
    expect(header, contains('bool symlink_outside_write_blocked = false;'));
    expect(sandbox, contains('kSymlinkOutsideWrite'));
    expect(sandbox, contains('ptrace(PTRACE_TRACEME'));
    expect(sandbox, contains('process_vm_writev(getpid()'));
    expect(sandbox, contains('symlink(context->outside_path.c_str()'));
    expect(sandbox, contains('access(context->outside_path.c_str(), F_OK) != 0'));
    expect(smoke, contains('result.ptrace_blocked'));
    expect(smoke, contains('result.process_vm_writev_blocked'));
    expect(smoke, contains('result.symlink_outside_write_blocked'));
    expect(readme, contains('symlink beneath the workdir'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-568'));
    expect(ci.split('    needs: [changes, runners]').length - 1, 8);
  });
}

