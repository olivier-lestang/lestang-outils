/* The profile of an OS level sandbox ( lot 181 ): one child process
   of the app runs inside a confinement decided by the operating
   system itself, not by Dart. SPDX-License-Identifier: MIT. */
import 'dart:io' show Platform;

/// The confinement mechanism the platform offers.
enum SandboxKind {
  /// Windows ( lot 204 ): an AppContainer without any capability (
  /// no network at all, low integrity by nature of the container )
  /// inside a Job Object with UI limits, spawned by the native
  /// channel os_sandbox.
  windowsJob,

  /// Windows with network access ( lot 195 + 204, the net worker ):
  /// the same AppContainer with the internetClient capability alone
  /// ( outbound connections, no listening socket, no private
  /// network ).
  windowsNetJob,

  /// macOS: sandbox-exec with a generated seatbelt profile.
  macosSeatbelt,

  /// macOS with network access ( lot 195 ): same profile but
  /// network* is allowed.
  macosSeatbeltNet,

  /// Linux: bubblewrap ( bwrap ) when it is installed.
  linuxBwrap,

  /// Linux with network access ( lot 195 ): same bwrap command
  /// without --unshare-net.
  linuxBwrapNet,

  /// Android and iOS: the app already runs in its own OS sandbox (
  /// dedicated uid, scoped storage ), a child process inherits it.
  appSandbox,

  /// Nothing available: the process runs plain, the caller decides
  /// whether it accepts it.
  none,
}

/// One sandbox profile: the kind of confinement, the working
/// directory the child may write to, the directories it may read.
class SandboxProfile {
  const SandboxProfile(this.kind, this.workDir, this.readDirs,
      {this.netAccess = false});

  final SandboxKind kind;

  /// The only writable place of the child.
  final String workDir;

  /// Extra readable directories ( the folder of the input files ).
  final List<String> readDirs;

  /// True when the child may use the network ( lot 195, the net
  /// worker ): the default keeps the network locked.
  final bool netAccess;

  /// The profile of the current platform.
  static SandboxProfile forCurrent({
    required String workDir,
    List<String> readDirs = const [],
    bool netAccess = false,
  }) {
    if (Platform.isWindows) {
      return SandboxProfile(
          netAccess ? SandboxKind.windowsNetJob : SandboxKind.windowsJob,
          workDir,
          readDirs,
          netAccess: netAccess);
    }
    if (Platform.isMacOS) {
      return SandboxProfile(
          netAccess ? SandboxKind.macosSeatbeltNet : SandboxKind.macosSeatbelt,
          workDir,
          readDirs,
          netAccess: netAccess);
    }
    if (Platform.isLinux) {
      return SandboxProfile(
          netAccess ? SandboxKind.linuxBwrapNet : SandboxKind.linuxBwrap,
          workDir,
          readDirs,
          netAccess: netAccess);
    }
    if (Platform.isAndroid || Platform.isIOS) {
      return SandboxProfile(SandboxKind.appSandbox, workDir, readDirs);
    }
    return SandboxProfile(SandboxKind.none, workDir, readDirs);
  }

  /// True when the spawn has to go through the native channel (
  /// Windows spawns inside the Job Object, Dart cannot do it ).
  bool get needsNativeSpawn =>
      kind == SandboxKind.windowsJob || kind == SandboxKind.windowsNetJob;
}
