/* The native channel of the sandbox ( lot 181 ): on Windows the Dart
   side cannot create a Job Object, the runner does it and spawns the
   child with a low integrity token. On the other platforms the
   channel is absent and the caller spawns a plain process.
   The lot 191 adds the watch of the confinement: hardenDir locks the
   working folder to the current user, checkChild reads the job and
   the integrity level of a spawned child. The lot 192 adds selfCheck
   ( the Authenticode signature and the SHA-256 of the exe ) and
   logSecurity ( one line in the Windows event log ).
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

/// Locks a directory ( and its content ) to the current user, SYSTEM
/// and Administrators ( lot 191 ): the DACL is rebuilt, a low
/// integrity process of another app can no longer write in the
/// working folder of the sandbox. False where the channel is absent.
Future<bool> hardenSandboxDir(String path) async {
  try {
    final r = await osSandboxChannel.invokeMethod<bool>('hardenDir', {
      'path': path,
    });
    return r == true;
  } catch (_) {
    return false;
  }
}

/// Reads the confinement of a spawned child ( lot 191 ): inJob tells
/// whether the process still belongs to the Job Object, integrity is
/// its token integrity level ( 0x1000 = low ). Null where the
/// channel is absent.
Future<Map<String, dynamic>?> checkSpawnedConfined(int pid) async {
  try {
    final r = await osSandboxChannel.invokeMethod<Map>('checkChild', {
      'pid': pid,
    });
    return r?.cast<String, dynamic>();
  } catch (_) {
    return null;
  }
}

/// The self check of the runner ( lot 192 ): signed ( the Authenticode
/// signature verified ), sha256 ( the hash of the exe ), status ( the
/// WinVerifyTrust status ). Null where the channel is absent.
Future<Map<String, dynamic>?> selfCheckNative() async {
  try {
    final r = await osSandboxChannel.invokeMethod<Map>('selfCheck');
    return r?.cast<String, dynamic>();
  } catch (_) {
    return null;
  }
}

/// One security event in the Windows event log ( lot 192 ), a silent
/// no-op where the channel is absent.
Future<void> logSecurityEvent(String message) async {
  try {
    await osSandboxChannel.invokeMethod('logSecurity', {
      'message': message,
    });
  } catch (_) {
    /* the log never blocks the app */
  }
}
