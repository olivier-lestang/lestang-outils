/* The desktop shortcuts of the app ( lot 193 ): at the first run on
   Windows the app writes its own two shortcuts on the desktop with
   PowerShell ( WScript.Shell ), the installer of the repo stays a
   plain zip: "Lestang Outils" opens the main app, "Lestang - Éditeur
   PDF" opens the standalone PDF editor window ( --pdf-editor ).
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'launch_modes.dart';

/// Creates the two desktop shortcuts of [exe] when they are missing
/// ( or when their target changed ), returns true when both are in
/// place. A silent no-op on the other platforms: there is no desktop
/// folder to write to.
Future<bool> ensureDesktopShortcuts(String exe) async {
  if (!Platform.isWindows) return false;
  final desktop = desktopDirOf(Platform.environment);
  if (desktop == null) return false;
  var ok = true;
  for (final name in [kAppShortcutName, kPdfEditorShortcutName]) {
    ok = await _ensureOne(exe, lnkPath(desktop, name), name,
            arguments: shortcutArgumentsOf(name)) &&
        ok;
  }
  return ok;
}

Future<bool> _ensureOne(String exe, String lnk, String name,
    {required String arguments}) async {
  try {
    if (File(lnk).existsSync()) return true;
    final r = await Process.run('powershell', [
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      createShortcutScript(exe: exe, lnk: lnk, name: name, arguments: arguments),
    ]);
    return r.exitCode == 0;
  } catch (_) {
    /* a machine without PowerShell keeps its manual shortcuts */
    return false;
  }
}
