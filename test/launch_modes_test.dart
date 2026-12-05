/* The pure parts of the launch modes ( lot 193, lot 197, lot 198,
   lot 213, lot 214 ): the arguments of the editor window, of the
   detached window of a dragged out tab, of the net worker and of
   the tools window of the lot 213, the main mode of the executable
   per platform, the renamed titles, the paths and the PowerShell
   script of the two desktop shortcuts of the lot 214. No process
   is spawned here. SPDX-License-Identifier: MIT. */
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
    /* lot 213: the toolbox marker */
    expect(toolboxModeOf(['--toolbox']), isTrue);
    expect(toolboxModeOf(['--toolbox', 'C:/a.pdf']), isTrue);
    expect(toolboxModeOf(['--pdf-editor']), isFalse);
    expect(toolboxModeOf(const []), isFalse);
  });

  test('the roles flip per platform ( lot 213 )', () {
    /* the desktop: the default launch is the editor, --toolbox
       opens the toolbox */
    expect(editorModeOf(const [], isWeb: false, isIOS: false), isTrue);
    expect(editorModeOf(['--pdf-editor'], isWeb: false, isIOS: false), isTrue);
    expect(editorModeOf(['--toolbox'], isWeb: false, isIOS: false), isFalse);
    expect(
        editorModeOf(['--pdf-editor', 'C:/a.pdf'], isWeb: false, isIOS: false),
        isTrue);
    /* iOS shows the editor alone, whatever the args */
    expect(editorModeOf(const [], isWeb: false, isIOS: true), isTrue);
    expect(editorModeOf(['--toolbox'], isWeb: false, isIOS: true), isTrue);
    /* the web keeps its own rule: no argument opens the toolbox */
    expect(editorModeOf(const [], isWeb: true, isIOS: false), isFalse);
    expect(editorModeOf(['--pdf-editor'], isWeb: true, isIOS: false), isTrue);
    expect(editorModeOf(['--toolbox'], isWeb: true, isIOS: false), isFalse);
  });

  test('the args of a detached editor window ( lot 197 )', () {
    expect(editorWindowArgs('C:/docs/a.pdf'),
        [kPdfEditorArg, kNewWindowArg, 'C:/docs/a.pdf']);
    /* the detached window still opens the editor mode */
    expect(pdfEditorModeOf(editorWindowArgs('C:/a.pdf')), isTrue);
    expect(newWindowModeOf(editorWindowArgs('C:/a.pdf')), isTrue);
    expect(
        editorModeOf(editorWindowArgs('C:/a.pdf'), isWeb: false, isIOS: false),
        isTrue);
  });

  test('the args of the editor window opened from the toolbox ( lot 198 )',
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

  test('the args of the tools window opened from the editor ( lot 213 )', () {
    expect(toolboxLaunchArgs(), [kToolboxArg]);
    expect(toolboxModeOf(toolboxLaunchArgs()), isTrue);
    expect(editorModeOf(toolboxLaunchArgs(), isWeb: false, isIOS: false),
        isFalse);
    expect(newWindowModeOf(toolboxLaunchArgs()), isFalse);
  });

  test('the editor and the toolbox have their own titles', () {
    expect(pdfEditorTitle('fr'), kPdfEditorTitleFr);
    expect(pdfEditorTitle('en'), kPdfEditorTitleEn);
    expect(pdfEditorTitle('de'), kPdfEditorTitleFr);
    expect(toolboxTitle('fr'), kToolboxTitleFr);
    expect(toolboxTitle('en'), kToolboxTitleEn);
    expect(openToolboxLabel('fr'), kOpenToolboxFr);
    expect(openToolboxLabel('en'), kOpenToolboxEn);
  });

  test('the shortcut paths and arguments', () {
    expect(lnkPath('C:\\Users\\O\\Desktop', kAppShortcutName),
        'C:\\Users\\O\\Desktop\\Lestang Outils.lnk');
    /* lot 214: the renamed shortcut names */
    expect(lnkPath('C:\\Users\\O\\Desktop', kPdfEditorShortcutName),
        'C:\\Users\\O\\Desktop\\Lestang - Éditeur de PDF.lnk');
    expect(lnkPath('C:\\Users\\O\\Desktop', kToolboxShortcutName),
        'C:\\Users\\O\\Desktop\\Lestang - Outils.lnk');
    /* lot 214: the .lnk of the older names are deleted once */
    expect(kLegacyShortcutNames,
        ['Lestang Outils', 'Lestang - Éditeur PDF', 'Lestang - Boîte à outils']);
    /* lot 213: the editor shortcut carries no argument ( the editor
       is the default launch ), the toolbox shortcut carries --toolbox */
    expect(shortcutArgumentsOf(kAppShortcutName), '');
    expect(shortcutArgumentsOf(kPdfEditorShortcutName), '');
    expect(shortcutArgumentsOf(kToolboxShortcutName), kToolboxArg);
    expect(desktopDirOf({'USERPROFILE': 'C:\\Users\\O'}),
        'C:\\Users\\O\\Desktop');
    expect(desktopDirOf(const {}), isNull);
    /* the red editor icon of the roaming folder ( lot 212 writes it,
       lot 213 points the editor shortcut at it ) */
    expect(editorIconRoamingPathOf({'APPDATA': 'C:\\Users\\O\\AppData\\Roaming'}),
        'C:\\Users\\O\\AppData\\Roaming\\Lestang Outils\\editor_icon.ico');
    expect(editorIconRoamingPathOf(const {}), isNull);
    expect(
        shortcutsMarkerPathOf({'APPDATA': 'C:\\Users\\O\\AppData\\Roaming'}),
        'C:\\Users\\O\\AppData\\Roaming\\Lestang Outils\\shortcuts-214.txt');
    expect(shortcutsMarkerPathOf(const {}), isNull);
  });

  test('the PowerShell script points the shortcut at the exe', () {
    final s = createShortcutScript(
        exe: 'C:\\Apps\\lestang_outils.exe',
        lnk: 'C:\\Users\\O\\Desktop\\Lestang - Éditeur PDF.lnk',
        name: kPdfEditorShortcutName);
    expect(s, contains('WScript.Shell'));
    expect(s, contains(r"'C:\Apps\lestang_outils.exe'"));
    expect(s, contains(r"''")); /* the empty arguments, quoted */
    expect(s, contains(r"'C:\Users\O\Desktop\Lestang - Éditeur PDF.lnk'"));
    expect(s, contains(r"'C:\Apps'"));
    expect(s, contains('.Save()'));
    expect(s, contains('TargetPath'));
    /* idempotent: an unchanged shortcut exits at once */
    expect(s, contains('exit 0'));
    /* without an icon the shortcut wears the icon of the exe */
    expect(s, contains(r"$exe + ',0'"));
    /* a single quote in a path doubles, PowerShell style */
    final q = createShortcutScript(
        exe: "C:\\l'est\\app.exe", lnk: 'L.lnk', name: 'n');
    expect(q, contains(r"'C:\l''est\app.exe'"));
  });

  test('the PowerShell script wears the icon it is given ( lot 213 )', () {
    final s = createShortcutScript(
        exe: 'C:\\Apps\\LestangPdfEditor.exe',
        lnk: 'C:\\Users\\O\\Desktop\\Lestang - Éditeur de PDF.lnk',
        name: kPdfEditorShortcutName,
        icon: 'C:\\Users\\O\\AppData\\Roaming\\Lestang Outils\\editor_icon.ico');
    expect(s, contains(r"'C:\Users\O\AppData\Roaming\Lestang Outils\editor_icon.ico'"));
    /* the icon file wins when it exists, the exe icon otherwise */
    expect(s, contains(r'Test-Path $icon'));
    expect(s, contains(r"\$sc.IconLocation = \$icon"));
    /* the idempotent check compares the icon too */
    expect(s, contains(r'$sc0.IconLocation -eq $icon'));
  });
}
