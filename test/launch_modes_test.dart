/* The pure parts of the launch modes ( lot 193, lot 197, lot 198 ): the
   arguments of the standalone PDF editor window, of the detached
   window of a dragged out tab and of the net worker, the title of
   the editor window, the paths and the PowerShell script of the two
   desktop shortcuts. No process is spawned here.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/launch_modes.dart';

void main() {
  test('the arguments select the modes', () {
    expect(pdfEditorModeOf(['--pdf-editor']), isTrue);
    expect(pdfEditorModeOf(['--pdf-editor', 'C:/a.pdf']), isTrue);
    expect(pdfEditorModeOf(['C:/a.pdf']), isFalse);
    expect(pdfEditorModeOf(const []), isFalse);
    expect(netWorkerModeOf(['--net-worker', '/tmp/w', 'tok']), isTrue);
    expect(netWorkerModeOf(['--pdf-editor']), isFalse);
    /* lot 197: the detached window marker */
    expect(newWindowModeOf(['--pdf-editor', '--new-window', 'C:/a.pdf']),
        isTrue);
    expect(newWindowModeOf(['--pdf-editor', 'C:/a.pdf']), isFalse);
    expect(newWindowModeOf(const []), isFalse);
  });

  test('the args of a detached editor window ( lot 197 )', () {
    expect(editorWindowArgs('C:/docs/a.pdf'),
        [kPdfEditorArg, kNewWindowArg, 'C:/docs/a.pdf']);
    /* the detached window still opens the editor mode */
    expect(pdfEditorModeOf(editorWindowArgs('C:/a.pdf')), isTrue);
    expect(newWindowModeOf(editorWindowArgs('C:/a.pdf')), isTrue);
  });

  test('the args of the editor window opened from the main app ( lot 198 )',
      () {
    /* the icon click spawns the editor without a file: the window
       joins the editor hand over, a second click focuses it */
    expect(editorLaunchArgs(null), [kPdfEditorArg]);
    expect(newWindowModeOf(editorLaunchArgs(null)), isFalse);
    /* a file the system hands over rides along */
    expect(editorLaunchArgs('C:/docs/a.pdf'), [kPdfEditorArg, 'C:/docs/a.pdf']);
    expect(pdfEditorModeOf(editorLaunchArgs('C:/a.pdf')), isTrue);
    expect(newWindowModeOf(editorLaunchArgs('C:/a.pdf')), isFalse);
  });

  test('the editor window has its own title', () {
    expect(pdfEditorTitle('fr'), kPdfEditorTitleFr);
    expect(pdfEditorTitle('en'), kPdfEditorTitleEn);
    expect(pdfEditorTitle('de'), kPdfEditorTitleFr);
  });

  test('the shortcut paths and arguments', () {
    expect(lnkPath('C:\\Users\\O\\Desktop', kAppShortcutName),
        'C:\\Users\\O\\Desktop\\Lestang Outils.lnk');
    expect(lnkPath('C:\\Users\\O\\Desktop', kPdfEditorShortcutName),
        'C:\\Users\\O\\Desktop\\Lestang - Éditeur PDF.lnk');
    expect(shortcutArgumentsOf(kAppShortcutName), '');
    expect(shortcutArgumentsOf(kPdfEditorShortcutName), kPdfEditorArg);
    expect(desktopDirOf({'USERPROFILE': 'C:\\Users\\O'}),
        'C:\\Users\\O\\Desktop');
    expect(desktopDirOf(const {}), isNull);
  });

  test('the PowerShell script points the shortcut at the exe', () {
    final s = createShortcutScript(
        exe: 'C:\\Apps\\lestang_outils.exe',
        lnk: 'C:\\Users\\O\\Desktop\\Lestang - Éditeur PDF.lnk',
        name: kPdfEditorShortcutName,
        arguments: kPdfEditorArg);
    expect(s, contains('WScript.Shell'));
    expect(s, contains(r"'C:\Apps\lestang_outils.exe'"));
    expect(s, contains(r"'--pdf-editor'"));
    expect(s, contains(r"'C:\Users\O\Desktop\Lestang - Éditeur PDF.lnk'"));
    expect(s, contains(r"'C:\Apps'"));
    expect(s, contains('.Save()'));
    expect(s, contains('TargetPath'));
    /* idempotent: an unchanged shortcut exits at once */
    expect(s, contains('exit 0'));
    /* a single quote in a path doubles, PowerShell style */
    final q = createShortcutScript(
        exe: "C:\\l'est\\app.exe", lnk: 'L.lnk', name: 'n');
    expect(q, contains(r"'C:\l''est\app.exe'"));
  });
}
