/* The browser of the shortcuts: the default browser of the system, or
   a named one launched directly, with its private mode when the
   platform knows it. On the desktop ( Windows, Linux ) the named
   browsers are found in their usual install paths and started
   detached with their flag ( --incognito, --inprivate,
   --private-window ), and the private mode of the default browser
   resolves the system choice first ( the UserChoice of the https
   association on Windows, the desktop settings of Linux ); on
   Android, iOS and the other targets only the
   default browser answers, the system owns the choice there and the
   private mode is not reachable from an intent.
   SPDX-License-Identifier: MIT. */
import 'dart:io' show File, Platform, Process, ProcessStartMode;

import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'url_policy.dart';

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
      ['--inprivate']),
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

/* the default browser of the system, when the desktop tells its
   name: the private mode needs the executable, the system choice
   reads the registry of Windows ( the UserChoice of the https
   association ) and the desktop settings of Linux. Null when the
   name stays unknown: the private mode then gives up and the
   default browser opens without its flag */
/// The browser the system answers to https, null when unknown.
Future<BrowserChoice?> defaultBrowser() async {
  try {
    if (Platform.isWindows) {
      final r = await Process.run('reg', const [
        'query',
        r'HKCU\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\https\UserChoice',
        '/v',
        'ProgId',
      ]);
      final m = RegExp(r'Reg_SZ\s+(\S+)', caseSensitive: false)
          .firstMatch('${r.stdout}');
      final progId = (m?.group(1) ?? '').toLowerCase();
      if (progId.contains('firefox')) return browserById('firefox');
      if (progId.contains('edge')) return browserById('edge');
      if (progId.contains('chrome')) return browserById('chrome');
      return null;
    }
    if (Platform.isLinux) {
      final r = await Process.run('xdg-settings',
          const ['get', 'default-web-browser']);
      final name = ('${r.stdout}').toLowerCase();
      if (name.contains('firefox')) return browserById('firefox');
      if (name.contains('edge')) return browserById('edge');
      if (name.contains('chrom')) return browserById('chrome');
      return null;
    }
  } catch (_) {
    /* a platform that cannot tell its default keeps the quiet
       fallback of the system browser */
  }
  return null;
}

/* opens the url: the named browser with its private flag when the
   desktop knows it, the default browser of the system as soon as the
   named one is missing or the platform keeps the choice to itself */
Future<bool> openInBrowser(String url,
    {String browser = 'default', bool private = false}) async {
  /* lot 195: only the web schemes open a browser, the shared policy
     refuses file, javascript, the custom schemes */
  if (!schemeAllowed(url)) return false;
  final u = Uri.tryParse(url);
  if (u == null) return false;
  var choice = browserById(browser);
  /* the private mode of the default browser needs its executable:
   the desktop tells the name of the system choice, the mobile
   platforms own it and keep the flag to themselves */
  if (private && choice.id == 'default') {
    choice = (await defaultBrowser()) ?? choice;
  }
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
