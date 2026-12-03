/* The profile of an OS level sandbox ( lot 181 ): one child process
   of the app runs inside a confinement decided by the operating
   system itself, not by Dart. SPDX-License-Identifier: MIT. */
import 'dart:io' show Platform;

/// The confinement mechanism the platform offers.
enum SandboxKind {
  /// Windows: a Job Object with UI limits and a low integrity token,
  /// spawned by the native channel os_sandbox.
  windowsJob,

  /// macOS: sandbox-exec with a generated seatbelt profile.
  macosSeatbelt,

  /// Linux: bubblewrap ( bwrap ) when it is installed.
  linuxBwrap,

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
  const SandboxProfile(this.kind, this.workDir, this.readDirs);

  final SandboxKind kind;

  /// The only writable place of the child.
  final String workDir;

  /// Extra readable directories ( the folder of the input files ).
  final List<String> readDirs;

  /// The profile of the current platform.
  static SandboxProfile forCurrent({
    required String workDir,
    List<String> readDirs = const [],
  }) {
    if (Platform.isWindows) {
      return SandboxProfile(SandboxKind.windowsJob, workDir, readDirs);
    }
    if (Platform.isMacOS) {
      return SandboxProfile(SandboxKind.macosSeatbelt, workDir, readDirs);
    }
    if (Platform.isLinux) {
      return SandboxProfile(SandboxKind.linuxBwrap, workDir, readDirs);
    }
    if (Platform.isAndroid || Platform.isIOS) {
      return SandboxProfile(SandboxKind.appSandbox, workDir, readDirs);
    }
    return SandboxProfile(SandboxKind.none, workDir, readDirs);
  }

  /// True when the spawn has to go through the native channel (
  /// Windows spawns inside the Job Object, Dart cannot do it ).
  bool get needsNativeSpawn => kind == SandboxKind.windowsJob;
}
