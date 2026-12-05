/* The desktop shortcuts of the app ( lot 193, lot 213, lot 214,
   lot 215 ): at the first run on Windows the app writes its own two
   shortcuts on the desktop with PowerShell ( WScript.Shell ), the
   installer of the repo stays a plain zip. Since the lot 213 the
   roles are flipped and since the lot 215 the names follow the
   language of the interface ( appLanguage: the explicit choice of
   the settings, else the system language, an unknown locale answers
   English ): the editor shortcut ( no argument, the editor is the
   main app, the binary is LestangPdfEditor.exe ) wears the red
   editor icon of the roaming folder, the tools shortcut runs with
   --toolbox and keeps the blue icon of the exe. A layout that
   changed once ( the marker of the lot 215, one per language )
   refreshes the shortcuts a single time, deletes the .lnk of the
   older names and of the other language, so the desktop keeps no
   orphan.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'app_language.dart';
import 'launch_modes.dart';

/// Creates the two desktop shortcuts of [exe] when they are missing
/// ( or when their target, their arguments or their icon changed ),
/// returns true when both are in place. A silent no-op on the other
/// platforms: there is no desktop folder to write to. Lot 215: the
/// names read the language of the interface, a switch of the
/// language lands at the next start.
Future<bool> ensureDesktopShortcuts(String exe) async {
  if (!Platform.isWindows) return false;
  final lang = await appLanguage();
  final env = Platform.environment;
  final desktop = desktopDirOf(env);
  if (desktop == null) return false;
  /* lot 213: the refresh of an older layout runs once, the marker
     file tells it is done; a start with the marker in place keeps
     the fast path of the existing .lnk. Lot 214: the refresh also
     deletes the .lnk of the names the lot 214 renamed. Lot 215: the
     marker walks the language, the refresh deletes the .lnk of the
     other language too, so the desktop keeps no orphan */
  final marker = shortcutsMarkerPathOf(env, lang);
  final refresh = marker == null || !File(marker).existsSync();
  if (refresh) {
    for (final gone in [...kLegacyShortcutNames, ...otherLanguageShortcutNames(lang)]) {
      try {
        final lnk = File(lnkPath(desktop, gone));
        if (lnk.existsSync()) lnk.deleteSync();
      } catch (_) {
        /* a shortcut that refuses to leave stays, the new ones land
           next to it anyway */
      }
    }
  }
  final editor = pdfEditorShortcutName(lang);
  var ok = true;
  for (final name in [editor, toolboxShortcutName(lang)]) {
    final lnk = lnkPath(desktop, name);
    if (!refresh && File(lnk).existsSync()) continue;
    /* the editor shortcut wears the red editor icon the runner
       wrote in the roaming folder before the Dart ran, the toolbox
       shortcut keeps the icon of the exe */
    final icon = name == editor ? editorIconRoamingPathOf(env) ?? '' : '';
    ok = await _ensureOne(exe, lnk, name,
            arguments: shortcutArgumentsOf(name), icon: icon) &&
        ok;
  }
  if (ok && refresh && marker != null) {
    try {
      await File(marker).create(recursive: true);
    } catch (_) {
      /* a marker that refuses changes nothing: the script itself
         stays idempotent, the refresh would just run again */
    }
  }
  return ok;
}

Future<bool> _ensureOne(String exe, String lnk, String name,
    {required String arguments, String icon = ''}) async {
  try {
    /* the script answers exit 0 at once when the shortcut already
       sits with its target, its arguments and its icon */
    final r = await Process.run('powershell', [
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      createShortcutScript(
          exe: exe, lnk: lnk, name: name, arguments: arguments, icon: icon),
    ]);
    return r.exitCode == 0;
  } catch (_) {
    /* a machine without PowerShell keeps its manual shortcuts */
    return false;
  }
}
