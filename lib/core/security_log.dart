/* SecurityLog ( lot 218 ): the readable twin of the OS event log.
   The Windows event log of the sandbox carried the truth of the
   runs but stays hard to read for a user ( a source never
   registered answers empty messages, the raw strings hide behind
   the Properties of the reader ), and the other desktops own no
   event channel at all. The security log lands in the user data
   of the app, one timestamped line per event ( the deaths of the
   worker, the violations of the sandbox, the give up of the
   respawns, the alert of the integrity of the app ), written in
   the RELEASE too ( render-debug.log answers the debug runs alone
   ), rotated: the file caps at 256 KB, the generation before
   keeps its place under .old, the disk never grows with the
   alerts. A write that fails stays silent, the log never breaks
   the app. Android and iOS keep the event channels alone ( the
   sandbox of the worker lives on the desktops ), the path answers
   null and every call turns into a no-op.
   SPDX-License-Identifier: MIT. */

import 'dart:io';

/// The cap of the security log ( lot 218 ): the write that crosses
/// the cap rotates the file first.
const int kSecurityLogMaxBytes = 256 * 1024;

/// The path of the security log from the environment [env] of the
/// platform [platform] ( windows, macos, linux ), null when the
/// platform owns none ( android, ios ) or the environment tells no
/// home. Pure, the tests drive it by hand.
String? securityLogPathOf(Map<String, String> env, String platform) {
  if (platform == 'windows') {
    final appdata = env['APPDATA'];
    if (appdata == null || appdata.isEmpty) return null;
    return '$appdata\\Lestang Outils\\security.log';
  }
  if (platform == 'macos') {
    final home = env['HOME'];
    if (home == null || home.isEmpty) return null;
    return '$home/Library/Application Support/'
        'Lestang Outils/security.log';
  }
  if (platform == 'linux') {
    final state = env['XDG_STATE_HOME'];
    if (state != null && state.isNotEmpty) {
      return '$state/lestang/security.log';
    }
    final home = env['HOME'];
    if (home == null || home.isEmpty) return null;
    return '$home/.local/state/lestang/security.log';
  }
  return null;
}

/// The path of the security log of the running machine, null when
/// the platform owns none.
String? securityLogPath() {
  try {
    return securityLogPathOf(
        Platform.environment, Platform.operatingSystem);
  } catch (_) {
    return null;
  }
}

/// Appends one [line] stamped with [now] to the log at [path],
/// rotating first when the file crosses the cap. The rotation
/// keeps one generation: the current file becomes the .old, the
/// oldest generation dies. Every failure stays silent, the log
/// never breaks the app.
void appendSecurityLogLine(String path, DateTime now, String line) {
  try {
    final file = File(path);
    if (file.existsSync()) {
      if (file.lengthSync() > kSecurityLogMaxBytes) {
        final old = File('$path.old');
        if (old.existsSync()) old.deleteSync();
        file.renameSync('$path.old');
      }
    } else {
      file.parent.createSync(recursive: true);
    }
    file.writeAsStringSync('${now.toIso8601String()} $line\n',
        mode: FileMode.append, flush: true);
  } catch (_) {
    /* the log never breaks the app */
  }
}

/// One security event of the running machine ( lot 218 ): the line
/// lands in the user data of the app when the platform owns a
/// path, the call stays a silent no-op elsewhere.
void securityLog(String line) {
  final path = securityLogPath();
  if (path == null) return;
  appendSecurityLogLine(path, DateTime.now(), line);
}
