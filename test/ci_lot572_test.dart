/* Lot 572: native network handler self-test contracts.
   * SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final launcher = File('native/worker/main.cpp').readAsStringSync();
  final windows =
      File('windows/worker/CMakeLists.txt').readAsStringSync();
  final network =
      File('native/worker/job_network_callback.cpp').readAsStringSync();
  final readme = File('native/worker/README.md').readAsStringSync();

  test('the portable self-test exercises the network handler', () {
    expect(launcher,
        contains('network_request.role = lestang::sandbox::WorkerRole::kNetwork;'));
    expect(launcher, contains('network_request.limits.max_input_bytes = 3;'));
    expect(launcher, contains('network_request.limits.max_output_bytes = 64;'));
    expect(launcher,
        contains('ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'));
    expect(launcher,
        contains('std::remove(network_request.input_path.c_str())'));
    expect(launcher, contains('std::remove(network_request.output_path.c_str())'));
    expect(launcher, contains('"network_handler":%s'));
    expect(network, contains('NetworkHashCallback'));
    expect(network, contains('pdfc_sha256'));
    expect(ci, contains('native/worker/job_network_callback.cpp'));
    expect(ci, contains('native\\worker\\job_network_callback.cpp'));
    expect(windows, contains('native/worker/job_network_callback.cpp'));
    expect(readme, contains('synthetic bounded input and output files'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-574'));
    expect(ci.split('    needs: [changes, runners]').length - 1, 8);
  });
}
