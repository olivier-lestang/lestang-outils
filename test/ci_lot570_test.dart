/* Lot 570: worker self-test resource limit validation contracts.
   * SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final workerMain = File('native/worker/main.cpp').readAsStringSync();
  final readme = File('native/worker/README.md').readAsStringSync();

  test('the standalone self-test covers the remaining limit validation', () {
    expect(workerMain, contains('cli_overflow_refused'));
    expect(workerMain, contains('negative_input_refused'));
    expect(workerMain, contains('negative_process_refused'));
    expect(workerMain, contains('low_memory_refused'));
    expect(workerMain, contains('high_memory_refused'));
    expect(workerMain, contains('negative_ram_refused'));
    expect(workerMain, contains('negative_output_refused'));
    expect(readme, contains('CLI overflow'));
    expect(
      readme,
      contains('input size, process count, memory range and total RAM'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-571'));
    expect(ci.split('    needs: [changes, runners]').length - 1, 8);
  });
}
