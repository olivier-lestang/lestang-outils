/* The launcher of a sandboxed child process ( lot 181 ): Windows goes
   through the native channel ( Job Object + AppContainer since the
   lot 204 ), macOS and Linux wrap the command with sandbox-exec /
   bwrap, Android and iOS rely on the sandbox of the app itself. The
   child always gets the working directory as its only writable
   place.
    */
import 'dart:io';

import 'sandbox_bundle.dart';
import 'sandbox_channel.dart';
import 'sandbox_command.dart';
import 'sandbox_profile.dart';
import 'sandbox_limits.dart';

class SandboxedProcess {
  SandboxedProcess._({required this.profile, this.process, this.pid});

  final SandboxProfile profile;

  /// The dart handle when the spawn went through Process.start,
  /// null when the native side spawned the child.
  final Process? process;

  /// The pid when the native side spawned the child.
  final int? pid;

  /* lot 191, fail closed: a child without confinement never starts,
     the caller catches the StateError and falls back to the
     in-process path */
  static Future<SandboxedProcess> start(
      SandboxProfile profile, String exe, List<String> args,
      {int? memoryMb, String? windowsBundleSibling}) async {
    final memory = validateSandboxMemoryMb(memoryMb);
    if ((memory != null || windowsBundleSibling != null) &&
        !profile.needsNativeSpawn) {
      throw StateError(
          'native Windows options require the Job Object sandbox');
    }
    if (profile.needsNativeSpawn) {
      /* lot 206quinquier: the confined child reads its bundle as a
         copy inside the profile of its container, the exe of the
         build tree carries no ACE for the container and a child
         spawned from it could not read its own image; without a
         copy there is no child at all ( fail closed, the caller
         keeps its in-process path ) */
      final bundled = windowsBundleSibling == null
          ? await containerBundleExe()
          : await containerBundleSiblingExe(windowsBundleSibling);
      if (bundled == null) {
        /* lot 206quinzecier: the refusal of the bundle carries its
           reason, the catch of the caller logs the exact leg that
           broke */
        throw StateError('no container bundle for the sandboxed child '
            '( ${containerBundleFailure
                ?? 'the preparation answered null without a reason'} )');
      }
      var pid = await spawnInJob(bundled, args, profile.workDir,
          netAccess: profile.netAccess,
          memoryMb: memory);
      if (pid == null) {
        /* lot 206vingtier: a first refusal rides one short retry:
           the exe of a fresh bundle copy sometimes waits the scan
           of an antivirus on its first execution, a locked image
           answers once and never again, the second refusal alone
           fails closed */
        await Future<void>.delayed(const Duration(milliseconds: 400));
        pid = await spawnInJob(bundled, args, profile.workDir,
            netAccess: profile.netAccess,
          memoryMb: memory);
      }
      if (pid != null) {
        return SandboxedProcess._(
            profile: profile, process: null, pid: pid);
      }
      /* the native side refused ( an old build without the channel,
         or the confinement that broke ): no Job Object, no child
         at all, the refusal rides the story of the channel */
      throw StateError('no native sandbox on this machine '
          '( ${spawnFailure ?? 'the channel answered without a reason'} )');
    }
    /* lot 243: the working directory goes private ( 0700 ) before
       the child starts, a same user process of the host cannot
       list the tiles of the render */
    await hardenWorkDir(profile.workDir);
    final cmd = SandboxCommand.wrap(profile, exe, args);
    if (cmd == null &&
        profile.kind != SandboxKind.appSandbox &&
        profile.kind != SandboxKind.none) {
      /* a profile that asks for a wrapper but gets none ( an old
         build without the native channel ) spawns nothing */
      throw StateError('no confinement wrapper for ${profile.kind}');
    }
    final p = await Process.start(
      cmd != null ? cmd.first : exe,
      cmd != null ? cmd.sublist(1) : args,
      workingDirectory: profile.workDir,
    );
    return SandboxedProcess._(profile: profile, process: p);
  }

  Future<void> kill() async {
    if (process != null) {
      process!.kill();
      await process!.exitCode;
    } else if (pid != null) {
      await killSpawned(pid!);
    }
  }
}

/// Locks the working directory of the child to its owner ( 0700 )
/// on the posix machines ( lot 243 ). A failure never blocks the
/// spawn: the sandbox of the profile still owns the writes of the
/// child.
Future<void> hardenWorkDir(String path) async {
  if (!Platform.isLinux && !Platform.isMacOS) return;
  try {
    await Process.run('chmod', ['700', path]);
  } catch (_) {
    /* no chmod on the machine: the default rights stay */
  }
}
