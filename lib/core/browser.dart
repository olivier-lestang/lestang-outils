/* The browser of the shortcuts: the default browser of the system, or
   a named one launched directly, with its private mode when the
   platform knows it. On the desktop ( Windows, Linux ) the named
   browsers are found in their usual install paths and started
   detached with their flag ( --incognito, --in-private,
   --private-window ); on Android, iOS and the other targets only the
   default browser answers, the system owns the choice there and the
   private mode is not reachable from an intent.
   SPDX-License-Identifier: MIT. */
import 'dart:io' show File, Platform, Process, ProcessStartMode;

import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/* one named browser: the install paths relative to the roots of
   Windows, the command names looked up in the PATH of Linux, and the
   flag of its private mode */
/// One browser the shortcuts can open: its executable paths per platform and its private-mode arguments.
class BrowserChoice {
  final String id;
  final String label;
  final List<String> windowsPaths;
  final List<String> unixNames;
  final List<String> privateArgs;
  const BrowserChoice(this.id, this.label, this.windowsPaths, this.unixNames,
      this.privateArgs);
}

const browserDefault = BrowserChoice('default', 'Default', [], [], []);

/// The browsers the app knows, the most common first.
const browserChoices = <BrowserChoice>[
  browserDefault,
  BrowserChoice(
      'chrome',
      'Chrome',
      [
        r'Google\Chrome\Application\chrome.exe',
      ],
      ['google-chrome', 'google-chrome-stable', 'chromium'],
      ['--incognito']),
  BrowserChoice(
      'edge',
      'Edge',
      [
        r'Microsoft\Edge\Application\msedge.exe',
      ],
      ['microsoft-edge', 'microsoft-edge-stable'],
      ['--in-private']),
  BrowserChoice(
      'firefox',
      'Firefox',
      [
        r'Mozilla Firefox\firefox.exe',
      ],
      ['firefox'],
      ['--private-window']),
];

/// The browser of [id], the default one when unknown.
BrowserChoice browserById(String id) {
  for (final b in browserChoices) {
    if (b.id == id) return b;
  }
  return browserDefault;
}

/* the executable of a named browser on the desktop, null elsewhere or
   when the browser is not installed: the Windows roots come from the
   environment ( ProgramFiles, ProgramFiles(x86), LocalAppData ), the
   Linux names walk the PATH */
/// The installed executable of [b], null when the browser is absent.
String? findBrowserExe(BrowserChoice b) {
  if (b.id == 'default') return null;
  try {
    if (Platform.isWindows) {
      final env = Platform.environment;
      for (final varName
          in ['ProgramFiles', 'ProgramFiles(x86)', 'LocalAppData']) {
        final root = env[varName];
        if (root == null) continue;
        for (final rel in b.windowsPaths) {
          final p = '$root\\$rel';
          if (File(p).existsSync()) return p;
        }
      }
      return null;
    }
    if (Platform.isLinux) {
      final path = Platform.environment['PATH'] ?? '';
      for (final name in b.unixNames) {
        for (final dir in path.split(':')) {
          if (dir.isEmpty) continue;
          final p = '$dir/$name';
          if (File(p).existsSync()) return p;
        }
      }
    }
  } catch (_) {
    /* a platform that does not read its files keeps the default */
  }
  return null;
}

/* the browsers of the machine: the default one always answers, the
   named ones only when their executable exists ( desktop ) */
Future<List<BrowserChoice>> availableBrowsers() async {
  final out = <BrowserChoice>[browserDefault];
  if (!Platform.isWindows && !Platform.isLinux) return out;
  for (final b in browserChoices.skip(1)) {
    if (findBrowserExe(b) != null) out.add(b);
  }
  return out;
}

/* the persisted global settings of the shortcuts */
class BrowserSettings {
  final String browser;
  final bool private;
  /* false: the per-tile setting sleeps for a while, every tile opens
     with the global browser */
  final bool perTile;
  const BrowserSettings(this.browser, this.private, this.perTile);
}

Future<BrowserSettings> readBrowserSettings() async {
  final p = await SharedPreferences.getInstance();
  return BrowserSettings(
    p.getString('navigateur') ?? 'default',
    p.getBool('navigateur-prive') ?? false,
    p.getBool('navigateur-par-tuile') ?? true,
  );
}

/* the default browser of the system through url_launcher */
Future<bool> _launchDefault(Uri u) async {
  if (await canLaunchUrl(u)) {
    await launchUrl(u);
    return true;
  }
  return false;
}

/* opens the url: the named browser with its private flag when the
   desktop knows it, the default browser of the system as soon as the
   named one is missing or the platform keeps the choice to itself */
Future<bool> openInBrowser(String url,
    {String browser = 'default', bool private = false}) async {
  final u = Uri.tryParse(url);
  if (u == null) return false;
  final choice = browserById(browser);
  final exe = findBrowserExe(choice);
  if (exe != null) {
    try {
      await Process.start(
          exe, [...(private ? choice.privateArgs : const []), url],
          mode: ProcessStartMode.detached);
      return true;
    } catch (_) {
      /* a browser that refuses to start falls back to the default */
    }
  }
  return _launchDefault(u);
}
