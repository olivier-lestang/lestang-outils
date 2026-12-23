/* Pure contract tests for the Linux worker channel client (lot 578).
   SPDX-License-Identifier: MIT. */
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/os_sandbox/src/linux_worker_client.dart';

void main() {
  test('the request carries the job contract without an executable path', () {
    const request = LinuxWorkerRequest(
      jobId: 'job-578',
      role: 'network',
      inputPath: '/tmp/input.bin',
      outputPath: '/tmp/output.bin',
      memoryMiB: 1024,
      wallClockSeconds: 30,
    );
    final map = request.toMap();
    expect(map['jobId'], 'job-578');
    expect(map['role'], 'network');
    expect(map['memoryMiB'], 1024);
    expect(map['wallClockSeconds'], 30);
    expect(map.containsKey('workerPath'), isFalse);
    expect(map.containsKey('exe'), isFalse);
  });

  test('a structured success decodes without a Dart fallback', () {
    final result = LinuxWorkerResult.fromLaunchMap(<String, dynamic>{
      'exitCode': 0,
      'hasResult': true,
      'resultJson': jsonEncode(<String, dynamic>{
        'event': 'worker_result',
        'exit_code': 0,
        'error_code': '',
        'message': '',
      }),
    });
    expect(result.ok, isTrue);
    expect(result.hasStructuredResult, isTrue);
    expect(result.exitCode, 0);
  });

  test('a structured refusal stays a refusal', () {
    final result = LinuxWorkerResult.fromLaunchMap(<String, dynamic>{
      'exitCode': 3,
      'hasResult': true,
      'resultJson': jsonEncode(<String, dynamic>{
        'event': 'worker_result',
        'exit_code': 3,
        'error_code': 'role_handler_unavailable',
        'message': 'no native handler is registered for this role',
      }),
    });
    expect(result.ok, isFalse);
    expect(result.errorCode, 'role_handler_unavailable');
  });

  test('launch and protocol errors never read as success', () {
    final timeout = LinuxWorkerResult.fromLaunchMap(<String, dynamic>{
      'exitCode': 7,
      'timedOut': true,
      'hasResult': false,
      'resultJson': '',
      'errorCode': 'job_timeout',
      'message': 'deadline exceeded',
    });
    expect(timeout.ok, isFalse);
    expect(timeout.errorCode, 'job_timeout');

    final malformed = LinuxWorkerResult.fromLaunchMap(<String, dynamic>{
      'exitCode': 0,
      'hasResult': true,
      'resultJson': '{not json',
      'errorCode': '',
    });
    expect(malformed.ok, isFalse);
    expect(malformed.errorCode, 'worker_result_invalid');
  });
}
