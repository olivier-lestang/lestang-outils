/* The pure parts of the OS sandbox module ( lot 181 ): the profiles,
   the seatbelt string of macOS, the bwrap command of Linux and the
   wrap decisions. No process is spawned here.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/os_sandbox/os_sandbox.dart';

void main() {
  const work = '/tmp/sb-work';
  const reads = ['/docs'];
  const exe = '/app/build/lestang_outils.exe';

  test('the seatbelt profile denies by default and locks the network', () {
    final p = const SandboxProfile(SandboxKind.macosSeatbelt, work, reads);
    final s = SandboxCommand.seatbelt(p, exe);
    expect(s, contains('(deny default)'));
    expect(s, contains('(deny network*)'));
    expect(s, contains('(subpath "/tmp/sb-work")'));
    expect(s, contains('(subpath "/docs")'));
    expect(s, contains('(literal "/app/build/lestang_outils.exe")'));
    expect(s, contains('file-write*'));
  });

  test('the bwrap command unshares the network and tmpfs the work dir', () {
    final p = const SandboxProfile(SandboxKind.linuxBwrap, work, reads);
    final c = SandboxCommand.bwrap(p, exe, ['--pdf-worker', work]);
    expect(c.first, 'bwrap');
    expect(c, contains('--unshare-net'));
    expect(c, contains('--tmpfs'));
    expect(c, contains(work));
    expect(c, contains('--'));
    /* the exe and its args stay behind the -- separator */
    expect(c.sublist(c.indexOf('--') + 1), [exe, '--pdf-worker', work]);
  });

  test('macOS wraps with sandbox-exec, Windows and the app sandbox do not', () {
    final mac = const SandboxProfile(SandboxKind.macosSeatbelt, work, reads);
    final w = SandboxCommand.wrap(mac, exe, ['a']);
    expect(w, isNotNull);
    expect(w!.first, '/usr/bin/sandbox-exec');
    expect(w.last, 'a');
    expect(SandboxCommand.wrap(
        const SandboxProfile(SandboxKind.windowsJob, work, reads), exe, []),
        isNull);
    expect(SandboxCommand.wrap(
        const SandboxProfile(SandboxKind.appSandbox, work, reads), exe, []),
        isNull);
    expect(
        const SandboxProfile(SandboxKind.windowsJob, work, reads)
            .needsNativeSpawn,
        isTrue);
    expect(
        const SandboxProfile(SandboxKind.appSandbox, work, reads)
            .needsNativeSpawn,
        isFalse);
  });
}
