/* Lot 582: the pdf_default family walks one file. Every original
   file keeps its header, its tests and its assertions
   verbatim below; its top-level declarations walk the
   top level of this file ( the lesson of the lot 581: a
   const demoted to a local of a closure reddens the
   analyze ), a colliding name walks the prefix of the
   original lot of its file. The ceiling pin of the
   living comment walks here too (2 sources, 311-582).
   SPDX-License-Identifier: MIT. */

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/pdf_default.dart';
import 'package:lestang_outils/features/pdf_default/pdf_default.dart';

// original file: pdf_default_feature_test.dart ( declarations hoisted, lot 582 )
class FakeRegistry implements RegistryReader {
  FakeRegistry(this.values);
  final Map<String, String?> values;
  @override
  Future<String?> readDefaultValue(String keyPath) async =>
      values[keyPath];
}

class FakeNotifier implements SystemNotifier {
  final shown = <List<String>>[];
  @override
  Future<void> showToast(String title, String body) async {
    shown.add([title, body]);
  }
}

class FakeDisks implements DiskTypeReader {
  FakeDisks(this.ssd);
  final bool ssd;
  @override
  Future<bool> isPrimaryDiskSsd() async => ssd;
}

class FakeScheduler implements BootScheduler {
  final scheduled = <String, String>{};
  @override
  Future<bool> isScheduled(String valueName) async =>
      scheduled.containsKey(valueName);
  @override
  Future<void> schedule(String valueName, String command) async {
    scheduled[valueName] = command;
  }
  @override
  Future<void> unschedule(String valueName) async {
    scheduled.remove(valueName);
  }
}

void main() {
  group('pdf default', () {
    // original file: pdf_default_test.dart
    /* The hand over of the system files ( lot 178 ): the filter of
       the arguments and the single instance read like the models of
       the core, the keys of the registry stay on the machine of the
       user ( reg.exe answers there ).
       SPDX-License-Identifier: MIT. */
    test('the argument filter keeps the real PDF alone', () {
      final base = Directory.systemTemp.path;
      final pdf =
          File('$base${Platform.pathSeparator}lot178-teste.pdf');
      pdf.writeAsStringSync('pdf');
      try {
        /* the flags of the engine stay out, a missing file never
           reaches the organiser, the case of the extension never
           blocks the pass */
        expect(pdfFromArguments(['--flavor', pdf.path]), pdf.path);
        expect(pdfFromArguments(['--flavor']), null);
        expect(
            pdfFromArguments(
                [pdf.path.replaceFirst('teste', 'inconnu')]),
            null);
        /* the case of the extension never blocks the pass: an upper
           case .PDF is a real PDF when the file exists under this name */
        final upper =
            File('$base${Platform.pathSeparator}lot178-teste2.PDF');
        upper.writeAsStringSync('pdf');
        try {
          expect(pdfFromArguments([upper.path]), upper.path);
        } finally {
          upper.deleteSync();
        }
        /* a path mangled in every case exists on the machines whose file
           system keeps no case ( Windows, the default volume of macOS ),
           Linux and a case sensitive volume answer null: the machine
           itself answers the question, never the name of the platform */
        final caseBlind = File(pdf.path.toUpperCase()).existsSync();
        if (caseBlind) {
          expect(pdfFromArguments([pdf.path.toUpperCase()]),
              pdf.path.toUpperCase());
        } else {
          expect(pdfFromArguments([pdf.path.toUpperCase()]), null);
        }
      } finally {
        pdf.deleteSync();
      }
    });

    test('the first run claims the lock, the second one hands over',
        () async {
      /* the locks of the files answer per handle on Windows alone */
      if (!Platform.isWindows) return;
      final first = PdfHandOver();
      final second = PdfHandOver();
      expect(first.claim(), true);
      /* the second run meets the lock of the first one */
      expect(second.claim(), false);
      var seen = '';
      first.watch((path) => seen = path);
      second.handOver('C:\\exemple.pdf');
      /* the watch reads at every half second */
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      expect(seen, 'C:\\exemple.pdf');
      first.dispose();
      second.dispose();
    }, timeout: const Timeout(Duration(seconds: 5)));

    test('the association texts follow the interface language ( lot 215 )',
        () {
      /* the display name of the ProgId ( the "Open with" flyout )
         and the description of the capabilities read the language of
         the interface: French in French, English everywhere else */
      expect(pdfProgIdName('fr'), 'Document PDF Lestang Outils');
      expect(pdfProgIdName('en'), 'Lestang Outils PDF document');
      expect(pdfCapabilityDescription('fr'),
          'Organiseur et editeur de PDF de Lestang Outils');
      expect(pdfCapabilityDescription('en'),
          'PDF organiser and editor of Lestang Outils');
    });
  });

  group('pdf default feature', () {
    // original file: pdf_default_feature_test.dart
    /* Tests of the default PDF viewer feature ( lot 185 ): the domain
       functions and the use cases driven by fakes, no registry, no
       PowerShell, no waiting.
       SPDX-License-Identifier: MIT. */
    test('parseRegQueryValue reads the REG_SZ line of a reg query', () {
      const out = '\r\n'
          'HKEY_CURRENT_USER\\Software\\Classes\\.pdf\r\n'
          '    (Default)    REG_SZ    LestangOutils.pdf\r\n'
          '\r\n';
      expect(parseRegQueryValue(out), 'LestangOutils.pdf');
      expect(parseRegQueryValue('no value here'), isNull);
      expect(parseRegQueryValue('    (Default)    REG_SZ    \r\n'), isNull);
    });

    test('commandMatches ignores the quotes and the case', () {
      expect(commandMatches(r'"C:\Apps\Lestang.exe" "%1"',
          r'c:\apps\lestang.exe'), isTrue);
      expect(commandMatches(r'"C:\Other\viewer.exe" "%1"',
          r'C:\Apps\Lestang.exe'), isFalse);
    });

    test('the boot delay is one minute on SSD, two on HDD', () {
      expect(bootDelaySeconds(ssd: true), 60);
      expect(bootDelaySeconds(ssd: false), 120);
    });

    test('the Run command quotes the exe with the boot argument', () {
      expect(bootRunCommand(r'C:\Apps\lestang_outils.exe'),
          r'"C:\Apps\lestang_outils.exe" --pdf-default-check');
    });

    test('the toast script embeds the escaped texts', () {
      final s = toastPowerShellScript('Titre <A>', 'Corps & co');
      expect(s, contains('Titre &lt;A&gt;'));
      expect(s, contains('Corps &amp; co'));
      expect(s, contains('ToastNotification'));
    });

    test('the use case decides from the two registry keys', () async {
      const exe = r'C:\Apps\lestang_outils.exe';
      final ok = CheckPdfDefaultUseCase(FakeRegistry({
        kPdfExtensionKey: kPdfProgId,
        kPdfOpenCommandKey: '"$exe" "%1"',
      }));
      expect(await ok(exe), PdfDefaultState.isDefault);
      final other = CheckPdfDefaultUseCase(FakeRegistry({
        kPdfExtensionKey: 'AcroExch.Document',
        kPdfOpenCommandKey: '"C:\\Acrobat\\Acrobat.exe" "%1"',
      }));
      expect(await other(exe), PdfDefaultState.notDefault);
      final stale = CheckPdfDefaultUseCase(FakeRegistry({
        kPdfExtensionKey: kPdfProgId,
        kPdfOpenCommandKey: '"C:\\Old\\lestang_outils.exe" "%1"',
      }));
      expect(await stale(exe), PdfDefaultState.notDefault);
      final empty = CheckPdfDefaultUseCase(FakeRegistry({}));
      expect(await empty(exe), PdfDefaultState.unknown);
    });

    test('the runner sleeps the disk delay and toasts when not default',
        () async {
      final notifier = FakeNotifier();
      final runner = BootCheckRunner(
        check: CheckPdfDefaultUseCase(FakeRegistry({
          kPdfExtensionKey: 'Other.Viewer',
          kPdfOpenCommandKey: 'x',
        })),
        notifier: notifier,
        disks: FakeDisks(false),
        sleep: (d) async {
          expect(d, const Duration(seconds: 120));
        },
      );
      await runner.run('C:\\lestang_outils.exe',
          toastTitle: kBootToastTitle, toastBody: kBootToastBody);
      expect(notifier.shown, [
        [kBootToastTitle, kBootToastBody]
      ]);
    });

    test('the runner stays silent when the app is the default', () async {
      final notifier = FakeNotifier();
      const exe = 'C:\\lestang_outils.exe';
      final runner = BootCheckRunner(
        check: CheckPdfDefaultUseCase(FakeRegistry({
          kPdfExtensionKey: kPdfProgId,
          kPdfOpenCommandKey: '"$exe" "%1"',
        })),
        notifier: notifier,
        disks: FakeDisks(true),
        sleep: (d) async {},
      );
      await runner.run(exe, toastTitle: 't', toastBody: 'b');
      expect(notifier.shown, isEmpty);
    });

    test('the schedule writes and removes the Run value', () async {
      final sched = FakeScheduler();
      final uc = BootCheckSchedule(sched);
      expect(await uc.isEnabled(), isFalse);
      await uc.enable('C:\\lestang_outils.exe');
      expect(await uc.isEnabled(), isTrue);
      expect(sched.scheduled[kBootRunValue],
          r'"C:\lestang_outils.exe" --pdf-default-check');
      await uc.disable();
      expect(await uc.isEnabled(), isFalse);
    });
  });
}
