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

/// The argument that names one card of the toolbox after it
/// ( `--card <id>`, lot 281 ): the entries of the taskbar menu
/// launch the exe with the toolbox argument plus this one, the
/// ids answer the keys of the card registry.
const String kCardArg = '--card';

/// True when the args ask for the standalone PDF editor window.
bool pdfEditorModeOf(List<String> args) => args.contains(kPdfEditorArg);

/// True when the args ask for the confined network worker.
bool netWorkerModeOf(List<String> args) => args.contains(kNetWorkerArg);

/// True when the args ask for a detached editor window ( lot 197 ).
bool newWindowModeOf(List<String> args) => args.contains(kNewWindowArg);

/// True when the args ask for the toolbox window ( lot 213 ).
bool toolboxModeOf(List<String> args) => args.contains(kToolboxArg);

/// The card the args ask for ( `--card <id>`, lot 281 ): the value
/// right after the argument, null when the line ends with it or
/// when the value stays empty.
String? toolboxCardOf(List<String> args) {
  final i = args.indexOf(kCardArg);
  if (i < 0 || i + 1 >= args.length) return null;
  final card = args[i + 1];
  return card.isEmpty ? null : card;
}

/// The payload of the single instance channel of the tools when
/// the second run asks for a card ( lot 281 ): the card argument
/// line alone, the running toolbox reads it back.
String cardHandOverPayload(String card) => '$kCardArg $card';

/// The card a hand over payload carries ( lot 281 ), null when
/// the payload is a file path or a plain focus request. The parser
/// walks hand in hand with [cardHandOverPayload].
String? cardOfHandOverPayload(String payload) {
  const prefix = '$kCardArg ';
  return payload.length > prefix.length && payload.startsWith(prefix)
      ? payload.substring(prefix.length)
      : null;
}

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

/// The title of the editor window in [lang]: French alone reads the
/// French title, every other language falls back to the English one
/// ( lot 215: the systematic fallback of the app walks English
/// first, the native resources of Windows carry the same default ).
String pdfEditorTitle(String lang) =>
    lang == 'fr' ? kPdfEditorTitleFr : kPdfEditorTitleEn;

/// The title of the toolbox window, French then English ( lot 213,
/// lot 214: the toolbox becomes the tools ).
const String kToolboxTitleFr = 'Lestang - Outils';
const String kToolboxTitleEn = 'Lestang - Tools';

/// The title of the toolbox window in [lang]: French alone reads the
/// French title, every other language falls back to the English one
/// ( lot 215 ).
String toolboxTitle(String lang) =>
    lang == 'fr' ? kToolboxTitleFr : kToolboxTitleEn;

/// The label of the shortcut of the editor that opens the toolbox,
/// French then English ( lot 213, lot 214: the tools ).
const String kOpenToolboxFr = 'Ouvrir les outils';
const String kOpenToolboxEn = 'Open the tools';

/// The label of the open-toolbox shortcut in [lang]: French alone
/// reads the French label, every other language falls back to the
/// English one ( lot 215 ).
String openToolboxLabel(String lang) =>
    lang == 'fr' ? kOpenToolboxFr : kOpenToolboxEn;

/// The name of the main desktop shortcut before the lot 213 ( the
/// legacy layouts deleted by the refresh ).
const String kAppShortcutName = 'Lestang Outils';

/// The name of the main desktop shortcut in [lang] ( without the
/// .lnk ): the editor is the main app since the lot 213, the
/// shortcut carries no argument. Lot 215: the shortcut follows the
/// language of the interface ( appLanguage ), French alone reads
/// the French name, every other language falls back to the English
/// one; the name walks the same string as the window title.
String pdfEditorShortcutName(String lang) => pdfEditorTitle(lang);

/// The name of the tools desktop shortcut in [lang] ( without the
/// .lnk, lot 213, lot 214, lot 215: the name follows the language
/// of the interface like the editor one ).
String toolboxShortcutName(String lang) => toolboxTitle(lang);

/// The shortcut names of the language [lang] does not read ( lot
/// 215 ): a refresh deletes the .lnk of the other language, so a
/// switch of the interface language never leaves an orphan on the
/// desktop.
List<String> otherLanguageShortcutNames(String lang) => lang == 'fr'
    ? [pdfEditorShortcutName('en'), toolboxShortcutName('en')]
    : [pdfEditorShortcutName('fr'), toolboxShortcutName('fr')];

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
/// carries the toolbox argument ( lot 213, lot 215: the name of
/// the toolbox answers its two languages ), the editor shortcut
/// carries none ( the editor is the default launch since the
/// lot 213 ).
String shortcutArgumentsOf(String name) =>
    name == toolboxShortcutName('fr') || name == toolboxShortcutName('en')
        ? kToolboxArg
        : '';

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
/// lot 215 are in place for the language [lang] ( the refresh of an
/// older layout or of another language runs once, the next starts
/// keep the fast path; a switch of the interface language changes
/// the marker, the refresh recreates the .lnk under the new names
/// and deletes the ones of the other language ), null without
/// roaming folder.
String? shortcutsMarkerPathOf(Map<String, String> env, String lang) {
  final appdata = env['APPDATA'];
  if (appdata == null || appdata.isEmpty) return null;
  return '$appdata\\Lestang Outils\\shortcuts-215-$lang.txt';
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
  String q(String s) => "'${s.replaceAll("'", "''")}'";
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
