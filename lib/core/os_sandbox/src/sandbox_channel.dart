/* The native channel of the sandbox ( lot 181 ): on Windows the Dart
   side cannot create a Job Object, the runner does it and spawns the
   child with a low integrity token. On the other platforms the
   channel is absent and the caller spawns a plain process.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/services.dart';

const MethodChannel osSandboxChannel = MethodChannel('os_sandbox');

/// Spawns exe inside the Windows Job Object, returns its pid, or
/// null when the native side is absent ( other platforms ).
Future<int?> spawnInJob(
    String exe, List<String> args, String workDir) async {
  try {
    final r = await osSandboxChannel.invokeMethod<Map>('spawn', {
      'exe': exe,
      'args': args,
      'workDir': workDir,
    });
    final pid = r?['pid'];
    return pid is int ? pid : null;
  } catch (_) {
    return null;
  }
}

/// Kills a process spawned by spawnInJob.
Future<bool> killSpawned(int pid) async {
  try {
    final r = await osSandboxChannel.invokeMethod<bool>('kill', {
      'pid': pid,
    });
    return r == true;
  } catch (_) {
    return false;
  }
}
