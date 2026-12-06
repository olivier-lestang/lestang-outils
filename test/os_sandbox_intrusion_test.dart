/* The intrusion tests of the OS sandbox ( lot 243 ): the generated
   commands keep their hardening ( the unshared namespaces, the
   dropped capabilities, the private work dir ), the wrap decisions
   stay fail closed, a real chmod locks a temp dir on the posix CI
   and a hostile PDF is reported by the trust panel, never run.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/os_sandbox/os_sandbox.dart';
import 'package:lestang_outils/features/pdf_docinfo/pdf_docinfo.dart';

void main() {
  const work = '/tmp/sb-work';
  const reads = ['/docs'];
  const exe = '/app/build/lestang_outils';

  group('the bwrap hardening ( lot 243 )', () {
    test('the namespaces unshare and every capability drops', () {
      const p = SandboxProfile(SandboxKind.linuxBwrap, work, reads);
      final c = SandboxCommand.bwrap(p, exe, ['--pdf-worker', work]);
      expect(c, contains('--unshare-net'));
      expect(c, contains('--unshare-pid'));
      expect(c, contains('--unshare-ipc'));
      expect(c, contains('--unshare-uts'));
      expect(c, contains('--cap-drop'));
      expect(c, contains('ALL'));
      expect(c, contains('--die-with-parent'));
      expect(c, contains('--tmpfs'));
      expect(c, contains(work));
      /* the exe and its args stay behind the -- separator */
      expect(c.sublist(c.indexOf('--') + 1), [exe, '--pdf-worker', work]);
    });

    test('a net profile keeps the network but drops the rest', () {
      const p = SandboxProfile(SandboxKind.linuxBwrapNet, work, reads,
          netAccess: true);
      final c = SandboxCommand.bwrap(p, exe, []);
      expect(c, isNot(contains('--unshare-net')));
      expect(c, contains('--unshare-ipc'));
      expect(c, contains('--cap-drop'));
      expect(c, contains('--die-with-parent'));
    });
  });

  group('the seatbelt stays deny by default', () {
    test('no network, the write stays in the work dir alone', () {
      const p = SandboxProfile(SandboxKind.macosSeatbelt, work, reads);
      final s = SandboxCommand.seatbelt(p, exe);
      expect(s, contains('(deny default)'));
      expect(s, contains('(deny network*)'));
      expect(s, isNot(contains('(allow network*')));
      expect(s, contains('file-write* (subpath "$work")'));
    });
  });

  group('the wrap decisions stay fail closed', () {
    test('windows needs the native spawn, the app sandbox wraps null', () {
      expect(
          SandboxCommand.wrap(
              const SandboxProfile(SandboxKind.windowsJob, work, reads),
              exe, []),
          isNull);
      expect(
          const SandboxProfile(SandboxKind.windowsJob, work, reads)
              .needsNativeSpawn,
          isTrue);
      expect(
          SandboxCommand.wrap(
              const SandboxProfile(SandboxKind.appSandbox, work, reads),
              exe, []),
          isNull);
      final w = SandboxCommand.wrap(
          const SandboxProfile(SandboxKind.linuxBwrap, work, reads),
          exe, ['a']);
      expect(w, isNotNull);
      expect(w!.first, 'bwrap');
    });
  });

  group('hardenWorkDir', () {
    test('a temp dir goes private on posix, skipped elsewhere', () async {
      if (!Platform.isLinux && !Platform.isMacOS) return;
      final dir = await Directory.systemTemp.createTemp('sb-harden');
      try {
        await hardenWorkDir(dir.path);
        /* Dart has no octal literal: 0777 and 0700 would read as
           the decimals 777 and 700 ( the CI caught the pair ), the
           chmod of hardenWorkDir keeps its own octal parsing, the
           mask below reads 511 ( 0777 ) and the right answer 448
           ( 0700 ) */
        final mode = FileStat.statSync(dir.path).mode & 511;
        expect(mode, 448);
      } finally {
        await dir.delete(recursive: true);
      }
    });
  });

  group('a hostile PDF is reported, never executed', () {
    test('a JavaScript open action reads high risk with warnings', () {
      const raw = '%PDF-1.7\n'
          '1 0 obj << /Type /Catalog /OpenAction 2 0 R >> endobj\n'
          '2 0 obj << /S /JavaScript '
          '/JS (app.launchURL("https://evil.example")) >> endobj\n';
      final i = scanDocInfo(raw);
      expect(i.javascript, isTrue);
      expect(i.openAction, isTrue);
      expect(riskOf(i), DocRisk.high);
      final w = docWarningKeys(i);
      expect(w, contains('pdf-doc-avert-js'));
      expect(w, contains('pdf-doc-avert-action'));
    });

    test('a launch action keeps its warning', () {
      final i = scanDocInfo('/OpenAction << /S /Launch /F (cmd.exe) >>');
      expect(i.openAction, isTrue);
      expect(riskOf(i), DocRisk.low);
      expect(docWarningKeys(i), contains('pdf-doc-avert-action'));
    });

    test('an additional action is an open action too', () {
      final i = scanDocInfo('/AA << /O << /S /Launch >> >>');
      expect(i.openAction, isTrue);
      expect(docWarningKeys(i), contains('pdf-doc-avert-action'));
    });
  });
}
