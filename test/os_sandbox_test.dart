/* Lot 582: the os_sandbox family walks one file. Every original
   file keeps its header, its tests and its assertions
   verbatim below; its top-level declarations walk the
   top level of this file ( the lesson of the lot 581: a
   const demoted to a local of a closure reddens the
   analyze ), a colliding name walks the prefix of the
   original lot of its file. The ceiling pin of the
   living comment walks here too (3 sources, 311-582).
    */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/os_sandbox/os_sandbox.dart';
import 'dart:io';
import 'package:lestang_outils/features/pdf_docinfo/pdf_docinfo.dart';
import 'package:lestang_outils/core/os_sandbox/image_worker_protocol.dart';
import 'package:lestang_outils/core/os_sandbox/src/sandbox_limits.dart';

String _osSandboxSource() {
  var source = File('windows/runner/os_sandbox.cpp').readAsStringSync();
  const fragments = ['core', 'spawn'];
  for (final fragment in fragments) {
    source = source.replaceFirstMapped(
      '#include "os_sandbox/$fragment.inc"\n',
      (_) => File('windows/runner/os_sandbox/$fragment.inc').readAsStringSync(),
    );
  }
  return source;
}

void main() {
  group('os sandbox', () {
    // original file: os_sandbox_test.dart
    /* The pure parts of the OS sandbox module ( lot 181 ): the profiles,
       the seatbelt string of macOS, the bwrap command of Linux and the
       wrap decisions. No process is spawned here.
        */
    const work = '/tmp/sb-work';
    const reads = ['/docs'];
    const exe = '/app/build/lestang_outils.exe';

    test('the seatbelt profile denies by default and locks the network', () {
      const p = SandboxProfile(SandboxKind.macosSeatbelt, work, reads);
      final s = SandboxCommand.seatbelt(p, exe);
      expect(s, contains('(deny default)'));
      expect(s, contains('(deny network*)'));
      expect(s, contains('(subpath "/tmp/sb-work")'));
      expect(s, contains('(subpath "/docs")'));
      expect(s, contains('(literal "/app/build/lestang_outils.exe")'));
      expect(s, contains('file-write*'));
    });

    test('the bwrap command unshares the network and tmpfs the work dir', () {
      const p = SandboxProfile(SandboxKind.linuxBwrap, work, reads);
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
      const mac = SandboxProfile(SandboxKind.macosSeatbelt, work, reads);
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
  });

  group('os sandbox intrusion', () {
    // original file: os_sandbox_intrusion_test.dart
    /* The intrusion tests of the OS sandbox ( lot 243 ): the generated
       commands keep their hardening ( the unshared namespaces, the
       dropped capabilities, the private work dir ), the wrap decisions
       stay fail closed, a real chmod locks a temp dir on the posix CI
       and a hostile PDF is reported by the trust panel, never run.
        */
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
        expect(w, contains('pdf-doc-warn-js'));
        expect(w, contains('pdf-doc-warn-action'));
      });

      test('a launch action keeps its warning', () {
        final i = scanDocInfo('/OpenAction << /S /Launch /F (cmd.exe) >>');
        expect(i.openAction, isTrue);
        expect(riskOf(i), DocRisk.low);
        expect(docWarningKeys(i), contains('pdf-doc-warn-action'));
      });

      test('an additional action is an open action too', () {
        final i = scanDocInfo('/AA << /O << /S /Launch >> >>');
        expect(i.openAction, isTrue);
        expect(docWarningKeys(i), contains('pdf-doc-warn-action'));
      });
    });
  });

  group('os sandbox memory limit', () {
    // original file: os_sandbox_memory_limit_test.dart
    test('null keeps the worker default', () {
      expect(validateSandboxMemoryMb(null), isNull);
    });

    test('memory bounds are explicit', () {
      expect(validateSandboxMemoryMb(64), 64);
      expect(validateSandboxMemoryMb(65536), 65536);
      expect(() => validateSandboxMemoryMb(63), throwsArgumentError);
      expect(() => validateSandboxMemoryMb(65537), throwsArgumentError);
    });

    test('image options reject invalid budgets', () {
      const valid = ImageSandboxOptions();
      valid.validate();
      expect(() => const ImageSandboxOptions(jpegQuality: 0).validate(),
          throwsArgumentError);
      expect(() => const ImageSandboxOptions(maxPixels: 0).validate(),
          throwsArgumentError);
      expect(() => const ImageSandboxOptions(memoryMb: 12).validate(),
          throwsArgumentError);
    });

    test('the native channel refuses an invalid memory argument', () {
      final native = _osSandboxSource();
      expect(native, contains('invalid_arguments'));
      expect(native,
          contains('memoryMb must be an integer between 64 and 65536 MiB'));
      expect(native, contains('std::get_if<int64_t>'));
      expect(native, isNot(contains('static_cast<uint32_t>(*v)')));
    });

    test('the image client keeps the confined decoder only', () {
      final client =
          File('lib/core/os_sandbox/image_worker_client.dart').readAsStringSync();
      expect(client, contains('if (!Platform.isWindows)'));
      expect(client, contains('SandboxKind.none'));
      expect(client, isNot(contains('decodeImage')));
    });

    test('the fit dims of the reduction walk the budgets ( lot 609 )', () {
      /* ADR 0017: reduce, never refuse. The target keeps the ratio,
         never upscales, and lands under both budgets; the floors of
         the scaled sides keep the product under the pixel budget by
         construction. */
      expect(imageWorkerFitDims(12000, 9000, 8192, 67108864), [8192, 6144]);
      expect(imageWorkerFitDims(595, 842, 8192, 67108864), [595, 842]);
      expect(imageWorkerFitDims(400, 300, 100, 10000), [100, 75]);
      expect(imageWorkerFitDims(3000, 100, 100, 10000), [100, 3]);
      final tall = imageWorkerFitDims(100, 30000, 8192, 67108864);
      expect(tall[0] * tall[1] <= 67108864, isTrue);
      expect(tall[1], 8192);
      expect(imageWorkerFitDims(0, 0, 8192, 67108864), [0, 0]);
    });
  });
}
