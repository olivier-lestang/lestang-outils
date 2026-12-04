/* Tests of the default PDF viewer feature ( lot 185 ): the domain
   functions and the use cases driven by fakes, no registry, no
   PowerShell, no waiting.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_default/pdf_default.dart';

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
    final exe = 'C:\\lestang_outils.exe';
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
}
