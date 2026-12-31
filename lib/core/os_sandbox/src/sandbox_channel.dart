/* The native channel of the sandbox ( lot 181 ): on Windows the Dart
   side cannot create a Job Object nor an AppContainer, the runner
   does both and spawns the child inside ( lot 204 ). On the other
   platforms the channel is absent and the caller spawns a plain
   process wrapped by its OS sandbox command.
   The lot 191 adds the watch of the confinement: hardenDir locks the
   working folder to the current user, checkChild reads the job and
   the integrity level of a spawned child. The lot 192 adds selfCheck
   ( the Authenticode signature and the SHA-256 of the exe ) and
   logSecurity ( one line in the Windows event log ). The lot 204
   adds containerWorkDir ( the profile folder of the AppContainer,
   the only user path a child reaches ) and the net flag of the
   spawn ( the internetClient capability of the network worker ).
   The lot 206 adds the alive flag of checkChild ( a dead child is
   no escape ), the lot 206bis adds machineRam ( the ram of the
   machine, the budgets of the app walk with it ).
    */
import 'package:flutter/services.dart';

import 'sandbox_limits.dart';

const MethodChannel osSandboxChannel = MethodChannel('os_sandbox');

/// lot 206vingtier: the last refusal of the native spawn: the legs
/// of the confinement name their broken call and its system code,
/// the log of the run reads them instead of a bare null ( the
/// exception of the channel carries the reason of the C++ ).
String? spawnFailure;

/// Spawns exe inside the Windows Job Object and AppContainer ( lot
/// 204 ), with [netAccess] true only for the network worker: the
/// child then carries the internetClient capability ( outbound
/// connections alone ). Returns its pid, or null when the native
/// side is absent ( other platforms ) or refused the confinement.
String? duplicateHandleFailure;

Future<int?> spawnInJob(
    String exe, List<String> args, String workDir,
    {bool netAccess = false, int? memoryMb}) async {
  final memory = validateSandboxMemoryMb(memoryMb);
  spawnFailure = null;
  try {
    final r = await osSandboxChannel.invokeMethod<Map>('spawn', {
      'exe': exe,
      'args': args,
      'workDir': workDir,
      'net': netAccess,
      'memoryMb': ?memory,
    });
    final pid = r?['pid'];
    if (pid is! int) {
      spawnFailure = 'the channel answered no pid';
    }
    return pid is int ? pid : null;
  } catch (e) {
    /* lot 206vingtier: the refusal rides the story of the channel,
       the message carries the leg and the code of the native call */
    spawnFailure = '$e';
    return null;
  }
}

/// Duplicate one parent section handle into a child this runner spawned.
/// The native side checks its own child table, so a pid outside that table is
/// refused. The child owns the returned handle and closes it after mapping.
Future<int?> duplicateSpawnedHandle(int pid, int handle) async {
  duplicateHandleFailure = null;
  if (pid <= 0 || handle <= 0) {
    duplicateHandleFailure = 'the pid and handle must be positive';
    return null;
  }
  try {
    final r = await osSandboxChannel.invokeMethod<Map>('duplicateHandle', {
      'pid': pid,
      'handle': handle,
    });
    final duplicated = r?['handle'];
    if (duplicated is! int || duplicated <= 0) {
      duplicateHandleFailure = 'the channel answered no child handle';
      return null;
    }
    return duplicated;
  } catch (e) {
    duplicateHandleFailure = '$e';
    return null;
  }
}

/// lot 206quinzecier: the last refusal of the container folder: the
/// message of the channel carries the stage and the code of the
/// native call, the debug log of the run reads them instead of a
/// bare null.
String? containerWorkDirFailure;

/// The base directory of the confined children on Windows ( lot
/// 204 ): the AppContainer profile folder, the only place of the
/// user profile a child reaches. The working folders must live
/// inside it, null elsewhere ( the callers stay on the system temp
/// and the spawn then fails closed ).
Future<String?> containerWorkDir() async {
  containerWorkDirFailure = null;
  try {
    final r = await osSandboxChannel.invokeMethod<String>('containerTemp');
    if (r is String && r.isNotEmpty) return r;
    containerWorkDirFailure = 'the channel answered no folder';
    return null;
  } catch (e) {
    containerWorkDirFailure = '$e';
    return null;
  }
}

/// The physical ram of the machine in MB ( lot 206bis ): the
/// budgets of the app walk with it ( the tile budget of the zoom,
/// the floor of its cache ), a small machine never pays the
/// sharpness of a big one. Null where the channel is absent or the
/// system refuses to answer, the callers keep their small default.
Future<int?> machineRamMb() async {
  try {
    final r = await osSandboxChannel.invokeMethod<int>('machineRam');
    return (r is int && r > 0) ? r : null;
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

/// Locks a directory ( and its content ) to the current user, SYSTEM,
/// Administrators and the confinement container ( lot 191 + 204 ):
/// the DACL is rebuilt, a low integrity process of another app can
/// no longer write in the working folder of the sandbox. False where
/// the channel is absent.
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

/// Reads the DACL of a folder as its SDDL text ( lot
/// 206vingtdeuxier ): the log of the run shows the REAL descriptor
/// of the working folder, the ACE of the confinement container
/// stands in it or does not, a child refused at the write of its
/// own folder ( code 5 ) answers with a proof instead of a guess.
/// Null where the channel is absent or the folder unreadable.
Future<String?> readDirAcl(String path) async {
  try {
    final r = await osSandboxChannel.invokeMethod<String>('dirAcl', {
      'path': path,
    });
    return (r is String && r.isNotEmpty) ? r : null;
  } catch (_) {
    return null;
  }
}

/// Reads the confinement of a spawned child ( lot 191 + 204 ):
/// inJob tells whether the process still belongs to the Job Object,
/// integrity is its token integrity level ( 0x1000 = low ),
/// appContainer tells whether its token carries the AppContainer of
/// the lot 204 ( the flag is absent on the builds before the lot
/// 204, a missing key never reads as a violation; since the lot 204
/// the confined child keeps the medium integrity of its parent, the
/// caller treats the container as the wall ). Null where the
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
