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

  test('the corpus manifest starts without unreviewed hostile fixtures', () {
    final manifest = File('test/corpus/manifest.json').readAsStringSync();
    expect(manifest, contains('"version": 1'));
    expect(manifest, contains('"jobs": []'));
  });
}