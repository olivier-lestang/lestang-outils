/* The launch modes of the executable ( lot 193, lot 197, lot 198,
   lot 213, lot 214 ): lot 213 flips the roles, the PDF editor is the
   main app on Windows, macOS, Linux and Android ( the default
   launch, no argument ), the toolbox runs with --toolbox, and the
   web keeps its own rule ( no argument opens the toolbox, iOS shows
   the editor alone ). Lot 214 renames the two apps: the binary is
   LestangPdfEditor everywhere ( the CMake of Windows and of Linux
   and the PRODUCT_NAME of macOS carry the stem ), the editor shows
   "Lestang - Éditeur de PDF" / "Lestang - PDF Editor", the toolbox
   becomes the tools, "Lestang - Outils" / "Lestang - Tools". The
   standalone editor window keeps its --pdf-editor argument ( the
   second desktop shortcut and the file association name it ), the
   detached editor window spawned by a tab dragged out of the strip
   keeps --new-window ( lot 197 ) and the confined network worker
   keeps --net-worker ( lot 195 ).
   Pure code, the test suite walks it. SPDX-License-Identifier: MIT. */

/// The argument that opens the standalone PDF editor window.
const String kPdfEditorArg = '--pdf-editor';

/// The argument that runs the confined network worker ( lot 195 ).
const String kNetWorkerArg = '--net-worker';

/// The argument of a detached editor window ( lot 197 ): the window
/// spawned by dragging a tab out of the strip. It opens on its file
/// only and never joins the editor single instance hand over.
const String kNewWindowArg = '--new-window';

/// The argument that opens the toolbox window ( lot 213 ): the
/// roles flipped, the editor is the main app ( the default launch ),
/// the toolbox is the secondary one.
const String kToolboxArg = '--toolbox';

/// True when the args ask for the standalone PDF editor window.
bool pdfEditorModeOf(List<String> args) => args.contains(kPdfEditorArg);

/// True when the args ask for the confined network worker.
bool netWorkerModeOf(List<String> args) => args.contains(kNetWorkerArg);

/// True when the args ask for a detached editor window ( lot 197 ).
bool newWindowModeOf(List<String> args) => args.contains(kNewWindowArg);

/// True when the args ask for the toolbox window ( lot 213 ).
bool toolboxModeOf(List<String> args) => args.contains(kToolboxArg);

/// The main mode of the executable ( lot 213 ): the PDF editor is
/// the main app on Windows, macOS, Linux and Android, so the
/// default launch ( no argument, or --pdf-editor ) opens it and
/// --toolbox opens the toolbox. The web keeps its own rule ( no
/// argument opens the toolbox, --pdf-editor the editor ) and iOS
/// shows the editor alone.
bool editorModeOf(List<String> args,
    {required bool isWeb, required bool isIOS}) {
  if (isWeb) return pdfEditorModeOf(args);
  if (isIOS) return true;
  return !toolboxModeOf(args);
}

/// The args that relaunch the executable as a detached editor window
/// on [path]: the editor mode plus the new window marker plus the
/// file, so the window opens on that document alone.
List<String> editorWindowArgs(String path) =>
    [kPdfEditorArg, kNewWindowArg, path];

/// The args that open the standalone editor window ( lot 198 ): on
/// [path] when the system hands a file over, without a file when the
/// icon of the app is clicked. Without the new window marker the
/// window joins the editor hand over, so a second click focuses the
/// editor window already open instead of spawning another one.
List<String> editorLaunchArgs(String? path) =>
    path == null ? [kPdfEditorArg] : [kPdfEditorArg, path];

/// The args that open the tools window ( lot 213, lot 214 ): the
/// executable with the toolbox argument, the blue identity of the
/// tools role on every desktop ( on macOS the spawn walks the tools
/// launcher bundle, like the editor walks its own ).
List<String> toolboxLaunchArgs() => [kToolboxArg];

/// The title of the standalone editor window, French then English
/// ( lot 214: "Éditeur de PDF" and the tools rename ).
const String kPdfEditorTitleFr = 'Lestang - Éditeur de PDF';
const String kPdfEditorTitleEn = 'Lestang - PDF Editor';

/// The title of the editor window in [lang] ('fr' by default).
String pdfEditorTitle(String lang) =>
    lang == 'en' ? kPdfEditorTitleEn : kPdfEditorTitleFr;

/// The title of the toolbox window, French then English ( lot 213,
/// lot 214: the toolbox becomes the tools ).
const String kToolboxTitleFr = 'Lestang - Outils';
const String kToolboxTitleEn = 'Lestang - Tools';

/// The title of the toolbox window in [lang] ('fr' by default).
String toolboxTitle(String lang) =>
    lang == 'en' ? kToolboxTitleEn : kToolboxTitleFr;

/// The label of the shortcut of the editor that opens the toolbox,
/// French then English ( lot 213, lot 214: the tools ).
const String kOpenToolboxFr = 'Ouvrir les outils';
const String kOpenToolboxEn = 'Open the tools';

/// The label of the open-toolbox shortcut in [lang] ('fr' by default).
String openToolboxLabel(String lang) =>
    lang == 'en' ? kOpenToolboxEn : kOpenToolboxFr;

/// The name of the main desktop shortcut ( without the .lnk ).
const String kAppShortcutName = 'Lestang Outils';

/// The name of the PDF editor desktop shortcut ( without the .lnk ):
/// the editor is the main app since the lot 213, the shortcut
/// carries no argument ( lot 214: the renamed title ).
const String kPdfEditorShortcutName = 'Lestang - Éditeur de PDF';

/// The name of the tools desktop shortcut ( without the .lnk,
/// lot 213, lot 214: the toolbox becomes the tools ).
const String kToolboxShortcutName = 'Lestang - Outils';

/// The shortcut names of the layouts before the lot 214: the refresh
/// of the lot 214 deletes their .lnk once, so the desktop keeps no
/// orphan of an older name.
const List<String> kLegacyShortcutNames = [
  'Lestang Outils',
  'Lestang - Éditeur PDF',
  'Lestang - Boîte à outils',
];

/// The .lnk path of the shortcut [name] on the desktop [desktopDir].
String lnkPath(String desktopDir, String name) => '$desktopDir\\$name.lnk';

/// The arguments of the shortcut [name]: the toolbox shortcut
/// carries the toolbox argument ( lot 213 ), the editor shortcut
/// carries none ( the editor is the default launch since the
/// lot 213 ).
String shortcutArgumentsOf(String name) =>
    name == kToolboxShortcutName ? kToolboxArg : '';

/// The desktop folder from the environment ( Windows ), null when the
/// environment tells none.
String? desktopDirOf(Map<String, String> env) {
  final home = env['USERPROFILE'];
  if (home == null || home.isEmpty) return null;
  return '$home\\Desktop';
}

/// The path of the red editor icon inside the roaming folder of the
/// user on Windows ( lot 212: the runner writes it there before the
/// Dart runs, lot 213: the editor shortcut points at it ), null when
/// the environment tells no roaming folder.
String? editorIconRoamingPathOf(Map<String, String> env) {
  final appdata = env['APPDATA'];
  if (appdata == null || appdata.isEmpty) return null;
  return '$appdata\\Lestang Outils\\editor_icon.ico';
}

/// The marker file that tells the shortcuts of the layout of the
/// lot 214 are in place ( the refresh of an older layout runs once,
/// the next starts keep the fast path ), null without roaming folder.
String? shortcutsMarkerPathOf(Map<String, String> env) {
  final appdata = env['APPDATA'];
  if (appdata == null || appdata.isEmpty) return null;
  return '$appdata\\Lestang Outils\\shortcuts-214.txt';
}

/// The PowerShell script that creates one desktop shortcut pointing at
/// [exe] with [arguments] and the icon [icon] ( the icon of the exe
/// itself when [icon] is empty or missing ), idempotent: the shortcut
/// is ( re )created only when it is missing or when its target, its
/// arguments or its icon changed.
String createShortcutScript(
    {required String exe,
    required String lnk,
    required String name,
    String arguments = '',
    String icon = ''}) {
  /* single quotes double inside a PowerShell single quoted string */
  String q(String s) => "'" + s.replaceAll("'", "''") + "'";
  final dir = exe.replaceAll(RegExp(r'\\[^\\]+$'), '');
  return """
\$lnk = ${q(lnk)}
\$exe = ${q(exe)}
\$icon = ${q(icon)}
if (-not (\$icon -and (Test-Path \$icon))) { \$icon = \$exe + ',0' }
if (Test-Path \$lnk) {
  \$ws0 = New-Object -ComObject WScript.Shell
  \$sc0 = \$ws0.CreateShortcut(\$lnk)
  if (\$sc0.TargetPath -eq \$exe -and \$sc0.Arguments -eq ${q(arguments)} -and \$sc0.IconLocation -eq \$icon) { exit 0 }
}
\$ws = New-Object -ComObject WScript.Shell
\$sc = \$ws.CreateShortcut(\$lnk)
\$sc.TargetPath = \$exe
\$sc.Arguments = ${q(arguments)}
\$sc.WorkingDirectory = ${q(dir)}
\$sc.IconLocation = \$icon
\$sc.Description = ${q(name)}
\$sc.Save()
""";
}
