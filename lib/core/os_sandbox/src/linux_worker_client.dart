/* Thin fail-closed client for the native Linux worker channel (lot 578).
   SPDX-License-Identifier: MIT. */
import 'dart:convert';

import 'package:flutter/services.dart';

const MethodChannel linuxWorkerChannel = MethodChannel('linux_worker');

int _launchExitCode(Map<String, dynamic> map) {
  final dynamic value = map['exitCode'];
  return value is num ? value.toInt() : -1;
}

class LinuxWorkerRequest {
  const LinuxWorkerRequest({
    required this.jobId,
    required this.role,
    required this.inputPath,
    required this.outputPath,
    this.memoryMiB = 0,
    this.cpuSeconds = 0,
    this.maxInputBytes = 0,
    this.maxOutputBytes = 0,
    this.maxProcesses = 0,
    this.wallClockSeconds = 0,
    this.buildMode = 'release',
    this.totalRamMiB = 0,
  });

  final String jobId;
  final String role;
  final String inputPath;
  final String outputPath;
  final int memoryMiB;
  final int cpuSeconds;
  final int maxInputBytes;
  final int maxOutputBytes;
  final int maxProcesses;
  final int wallClockSeconds;
  final String buildMode;
  final int totalRamMiB;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'jobId': jobId,
        'role': role,
        'inputPath': inputPath,
        'outputPath': outputPath,
        'memoryMiB': memoryMiB,
        'cpuSeconds': cpuSeconds,
        'maxInputBytes': maxInputBytes,
        'maxOutputBytes': maxOutputBytes,
        'maxProcesses': maxProcesses,
        'wallClockSeconds': wallClockSeconds,
        'buildMode': buildMode,
        'totalRamMiB': totalRamMiB,
      };
}

class LinuxWorkerResult {
  const LinuxWorkerResult({
    required this.exitCode,
    this.errorCode = '',
    this.message = '',
    this.raw = const <String, dynamic>{},
    this.hasStructuredResult = false,
  });

  final int exitCode;
  final String errorCode;
  final String message;
  final Map<String, dynamic> raw;
  final bool hasStructuredResult;

  /// True only for a structured worker success. A missing channel, a launch
  /// error, a timeout or a malformed result never reads as success.
  bool get ok =>
      hasStructuredResult && exitCode == 0 && errorCode.isEmpty;

  factory LinuxWorkerResult.fromJson(Map<String, dynamic> json) {
    final dynamic exitCode = json['exit_code'];
    final dynamic errorCode = json['error_code'];
    if (exitCode is! num || errorCode is! String) {
      return LinuxWorkerResult(
        exitCode: -1,
        errorCode: 'worker_result_invalid',
        message: 'the native worker result has no valid exit_code or error_code',
        raw: json,
      );
    }
    final dynamic message = json['message'];
    return LinuxWorkerResult(
      exitCode: exitCode.toInt(),
      errorCode: errorCode,
      message: message is String ? message : '',
      raw: json,
      hasStructuredResult: true,
    );
  }

  factory LinuxWorkerResult.fromLaunchMap(Map<String, dynamic> map) {
    final dynamic encoded = map['resultJson'];
    if (encoded is String && encoded.isNotEmpty) {
      try {
        final dynamic decoded = jsonDecode(encoded);
        if (decoded is Map<dynamic, dynamic>) {
          return LinuxWorkerResult.fromJson(
              Map<String, dynamic>.from(decoded));
        }
      } catch (_) {
        // The explicit protocol error below keeps the refusal fail-closed.
      }
      return LinuxWorkerResult(
        exitCode: _launchExitCode(map),
        errorCode: 'worker_result_invalid',
        message: 'the native worker returned malformed result JSON',
        raw: map,
      );
    }
    final Object? rawErrorCode = map['errorCode'];
    final Object? rawMessage = map['message'];
    final String errorCode = rawErrorCode is String && rawErrorCode.isNotEmpty
        ? rawErrorCode
        : 'linux_worker_failed';
    final String message = rawMessage is String ? rawMessage : '';
    return LinuxWorkerResult(
      exitCode: _launchExitCode(map),
      errorCode: errorCode,
      message: message,
      raw: map,
    );
  }
}

/// Runs one job through the packaged Linux worker. The executable path is
/// deliberately absent from the request: the native runner resolves it beside
/// its own bundle. Every unavailable channel or malformed answer is an error
/// result, never an in-process fallback.
Future<LinuxWorkerResult> runLinuxWorker(LinuxWorkerRequest request) async {
  try {
    final Map<String, dynamic>? answer =
        await linuxWorkerChannel.invokeMapMethod<String, dynamic>(
            'run', request.toMap());
    if (answer == null) {
      return const LinuxWorkerResult(
        exitCode: -1,
        errorCode: 'linux_worker_channel_failed',
        message: 'the Linux worker channel answered null',
      );
    }
    return LinuxWorkerResult.fromLaunchMap(answer);
  } on MissingPluginException {
    return const LinuxWorkerResult(
      exitCode: -1,
      errorCode: 'linux_worker_unavailable',
      message: 'the Linux worker channel is unavailable',
    );
  } on PlatformException catch (error) {
    return LinuxWorkerResult(
      exitCode: -1,
      errorCode: error.code,
      message: error.message ?? 'the Linux worker channel refused the job',
    );
  } catch (error) {
    return LinuxWorkerResult(
      exitCode: -1,
      errorCode: 'linux_worker_channel_failed',
      message: '$error',
    );
  }
}
