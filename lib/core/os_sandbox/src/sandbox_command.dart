/* The OS command that wraps an executable inside the sandbox of the
   platform ( lot 181 ): sandbox-exec on macOS, bubblewrap on Linux,
   nothing on Windows ( the native channel spawns the child inside a
   Job Object ) and on Android / iOS ( the app sandbox already covers
   the child ). Pure functions, the test suite walks them without a
   process. SPDX-License-Identifier: MIT. */
import 'sandbox_profile.dart';

class SandboxCommand {
  SandboxCommand._();

  /// The full command line, or null when the platform needs the
  /// native spawn ( Windows ) or runs plain ( app sandbox, none ).
  static List<String>? wrap(
      SandboxProfile p, String exe, List<String> args) {
    switch (p.kind) {
      case SandboxKind.macosSeatbelt:
      case SandboxKind.macosSeatbeltNet:
        return [
          '/usr/bin/sandbox-exec',
          '-p',
          seatbelt(p, exe),
          exe,
          ...args,
        ];
      case SandboxKind.linuxBwrap:
      case SandboxKind.linuxBwrapNet:
        return bwrap(p, exe, args);
      case SandboxKind.windowsJob:
      case SandboxKind.windowsNetJob:
      case SandboxKind.appSandbox:
      case SandboxKind.none:
        return null;
    }
  }

  /// The seatbelt profile of macOS: deny everything by default, let
  /// the child read its own bundle and the input folders, write only
  /// in its working directory, no network at all ( lot 195: a profile
  /// with netAccess allows network* instead ).
  static String seatbelt(SandboxProfile p, String exe) {
    String sub(String dir) => '(subpath ' + quote(dir) + ')';
    final reads = <String>[
      for (final d in p.readDirs) sub(d),
      sub('/usr/lib'),
      sub('/System/Library'),
      '(literal ' + quote(exe) + ')',
    ];
    return '(version 1)(deny default)(allow process-fork)'
        '(allow process-exec (literal ' + quote(exe) + '))'
        '(allow file-read* ' + reads.join(' ') + ')'
        '(allow file-write* ' + sub(p.workDir) + ')'
        + (p.netAccess ? '(allow network*)' : '(deny network*)');
  }

  /// The bubblewrap command of Linux: no network namespace ( lot
  /// 195: a profile with netAccess keeps the network ), a fresh pid
  /// namespace, the system read only, the working directory as the
  /// only writable tmpfs. Lot 243 hardens further: the ipc and uts
  /// namespaces unshare too, every capability drops and the child
  /// dies with its parent.
  static List<String> bwrap(
      SandboxProfile p, String exe, List<String> args) {
    final cmd = <String>[
      'bwrap',
      if (!p.netAccess) '--unshare-net',
      '--unshare-pid',
      '--unshare-ipc',
      '--unshare-uts',
      '--cap-drop', 'ALL',
      '--die-with-parent',
      '--ro-bind', '/usr', '/usr',
      '--ro-bind', '/lib', '/lib',
      '--proc', '/proc',
      '--dev', '/dev',
      '--tmpfs', p.workDir,
    ];
    for (final d in p.readDirs) {
      cmd.addAll(['--ro-bind', d, d]);
    }
    cmd.addAll(['--', exe, ...args]);
    return cmd;
  }

  /// Quotes a path for the seatbelt profile, the odd characters
  /// become spaces ( the paths of the app hold none ).
  static String quote(String s) =>
      '"' + s.replaceAll(RegExp(r'[\\"]'), ' ') + '"';
}
