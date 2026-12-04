/* The launch modes of the executable ( lot 193, lot 197, lot 198 ): the main
   app with its side panel, the standalone PDF editor window (
   --pdf-editor, the second desktop shortcut opens it directly,
   without the panel ), the detached editor window spawned by a tab
   dragged out of the strip ( --new-window, lot 197 ) and the
   confined network worker ( --net-worker, lot 195 ). Pure code, the
   test suite walks it. SPDX-License-Identifier: MIT. */

/// The argument that opens the standalone PDF editor window.
const String kPdfEditorArg = '--pdf-editor';

/// The argument that runs the confined network worker ( lot 195 ).
const String kNetWorkerArg = '--net-worker';

/// The argument of a detached editor window ( lot 197 ): the window
/// spawned by dragging a tab out of the strip. It opens on its file
/// only and never joins the editor single instance hand over.
const String kNewWindowArg = '--new-window';

/// True when the args ask for the standalone PDF editor window.
bool pdfEditorModeOf(List<String> args) => args.contains(kPdfEditorArg);

/// True when the args ask for the confined network worker.
bool netWorkerModeOf(List<String> args) => args.contains(kNetWorkerArg);

/// True when the args ask for a detached editor window ( lot 197 ).
bool newWindowModeOf(List<String> args) => args.contains(kNewWindowArg);

/// The args that relaunch the executable as a detached editor window
/// on [path]: the editor mode plus the new window marker plus the
/// file, so the window opens on that document alone.
List<String> editorWindowArgs(String path) =>
    [kPdfEditorArg, kNewWindowArg, path];

/// The args that open the standalone editor window ( lot 198 ): on
/// [path] when the system hands a file over, without a file when the
/// icon of the main app is clicked. Without the new window marker the
/// window joins the editor hand over, so a second click focuses the
/// editor window already open instead of spawning another one.
List<String> editorLaunchArgs(String? path) =>
    path == null ? [kPdfEditorArg] : [kPdfEditorArg, path];

/// The title of the standalone editor window, French then English.
const String kPdfEditorTitleFr = 'Lestang - Éditeur PDF';
const String kPdfEditorTitleEn = 'Lestang - PDF editor';

/// The title of the editor window in [lang] ('fr' by default).
String pdfEditorTitle(String lang) =>
    lang == 'en' ? kPdfEditorTitleEn : kPdfEditorTitleFr;

/// The name of the main desktop shortcut ( without the .lnk ).
const String kAppShortcutName = 'Lestang Outils';

/// The name of the PDF editor desktop shortcut ( without the .lnk ).
const String kPdfEditorShortcutName = 'Lestang - Éditeur PDF';

/// The .lnk path of the shortcut [name] on the desktop [desktopDir].
String lnkPath(String desktopDir, String name) => '$desktopDir\\$name.lnk';

/// The arguments of the shortcut [name]: the editor shortcut carries
/// the editor argument, the main one carries none.
String shortcutArgumentsOf(String name) =>
    name == kPdfEditorShortcutName ? kPdfEditorArg : '';

/// The desktop folder from the environment ( Windows ), null when the
/// environment tells none.
String? desktopDirOf(Map<String, String> env) {
  final home = env['USERPROFILE'];
  if (home == null || home.isEmpty) return null;
  return '$home\\Desktop';
}

/// The PowerShell script that creates one desktop shortcut pointing at
/// [exe] with [arguments], idempotent: the shortcut is ( re )created
/// only when it is missing or when its target changed.
String createShortcutScript(
    {required String exe,
    required String lnk,
    required String name,
    String arguments = ''}) {
  /* single quotes double inside a PowerShell single quoted string */
  String q(String s) => "'" + s.replaceAll("'", "''") + "'";
  final dir = exe.replaceAll(RegExp(r'\\[^\\]+$'), '');
  return """
\$lnk = ${q(lnk)}
\$exe = ${q(exe)}
if (Test-Path \$lnk) {
  \$ws0 = New-Object -ComObject WScript.Shell
  \$sc0 = \$ws0.CreateShortcut(\$lnk)
  if (\$sc0.TargetPath -eq \$exe -and \$sc0.Arguments -eq ${q(arguments)}) { exit 0 }
}
\$ws = New-Object -ComObject WScript.Shell
\$sc = \$ws.CreateShortcut(\$lnk)
\$sc.TargetPath = \$exe
\$sc.Arguments = ${q(arguments)}
\$sc.WorkingDirectory = ${q(dir)}
\$sc.IconLocation = \$exe + ',0'
\$sc.Description = ${q(name)}
\$sc.Save()
""";
}
