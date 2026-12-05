/* The door the system hands its files through ( lot 178 ): the
   runner of Windows passes the command line of the launch to the
   Dart entry point, a double click of the explorer opens its PDF
   at once. The first run holds the lock of a file of the temp,
   the next runs leave their path in the request file and exit,
   the first run opens it at its next watch. The association
   writes the keys of the registry of the user ( HKCU asks no
   admin password ), the settings of Windows open on the page of
   the defaults, the user signs the choice with their click (
   Windows never lets an app force its own default ).
   SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodChannel;

import 'app_language.dart';

/* the notifier the screens share: a path lands here when the
   system opens a PDF through the app, the root of the app walks
   to the card of the organiser, the organiser takes the path */
final ValueNotifier<String?> pdfHandOver = ValueNotifier<String?>(null);

/* the first argument that names a real PDF file: the flags of the
   debug engine and the calls without a file stay out, a path the
   machine never sees never reaches the organiser */
String? pdfFromArguments(List<String> args) {
  for (final a in args) {
    if (!a.toLowerCase().endsWith('.pdf')) continue;
    try {
      if (!File(a).existsSync()) continue;
    } catch (_) {
      continue;
    }
    return a;
  }
  return null;
}

/* The native hand over of macOS and Android ( lot 179 ): the
   Apple events of the Finder and the ACTION_VIEW intent of
   Android push their file through the channel of the runner,
   the Dart side answers ready once it listens, the files the
   system asked before that follow the same door. */
void attachNativeHandOver() {
  const channel = MethodChannel('lestang/pdf');
  channel.setMethodCallHandler((call) async {
    if (call.method != 'open') return null;
    final arg = call.arguments;
    if (arg is String && arg.isNotEmpty) {
      pdfHandOver.value = arg;
    } else if (arg is List) {
      for (final entry in arg) {
        if (entry is String && entry.isNotEmpty) {
          pdfHandOver.value = entry;
          break;
        }
      }
    }
    return null;
  });
  channel.invokeMethod('ready').then((pending) {
    if (pending is List) {
      for (final entry in pending) {
        if (entry is String && entry.isNotEmpty) {
          pdfHandOver.value = entry;
          break;
        }
      }
    }
  }).catchError((_) {
    /* the platform without the door stays quiet, the app
       opens its files from its own screen */
  });
}

/* The single instance: the first run locks the file until it
   dies, the lock of a dead process releases by itself, the runs
   that follow drop their request in the request file and leave.
   The [channel] names a second door of its own ( lot 197 ): the
   standalone editor windows hand their files over between them on
   '-editor', apart from the main app, and a detached window (
   --new-window ) never claims any of them. The empty channel keeps
   the historical file names. */
class PdfHandOver {
  PdfHandOver([this.channel = '']) {
    final base = Directory.systemTemp.path;
    final sep = Platform.pathSeparator;
    _lockFile = File(base + sep + 'lestang-outils$channel.lock');
    _requestFile = File(base + sep + 'lestang-outils$channel-open.txt');
  }

  /// The suffix of the lock and request files, '' for the main app.
  final String channel;

  late final File _lockFile;
  late final File _requestFile;
  RandomAccessFile? _lock;
  Timer? _watch;

  /* the lock answers true once: the run that meets it hands its
     file over and exits */
  bool claim() {
    RandomAccessFile? raf;
    try {
      raf = _lockFile.openSync(mode: FileMode.write);
      raf.lockSync(FileLock.exclusive);
      _lock = raf;
      return true;
    } catch (_) {
      try {
        raf?.closeSync();
      } catch (_) {
        /* the handle of a machine that fights back never breaks
           the exit of the second run */
      }
      return false;
    }
  }

  /* the request of the second run: the path of its file, an
     empty one when the app alone was called */
  void handOver(String path) {
    try {
      _requestFile.writeAsStringSync(path);
    } catch (_) {
      /* the first run stays alone with its document, the second
         one leaves anyway */
    }
  }

  /* the watch of the first run: the requests land at every half
     second, the watcher opens the file, the empty request brings
     the window back */
  void watch(void Function(String path) onRequest) {
    _watch?.cancel();
    _watch = Timer.periodic(const Duration(milliseconds: 500), (_) {
      String? path;
      try {
        if (_requestFile.existsSync()) {
          path = _requestFile.readAsStringSync();
          _requestFile.deleteSync();
        }
      } catch (_) {
        /* a half written request waits the next pass */
        return;
      }
      if (path != null) onRequest(path);
    });
  }

  void dispose() {
    _watch?.cancel();
    try {
      _lock?.closeSync();
    } catch (_) {
      /* the lock of a closing app releases by itself */
    }
  }
}

/* The association of the lot, per user: the ProgId tells the
   shell what to run on a PDF ( the command carries the path of
   the file at %1 ), the icon comes from the exe itself, the
   capabilities make the app appear in the list of the default
   apps of the settings. The registration never signs the choice
   of the user: Windows keeps the last word, the settings open
   on the page of the defaults for the final click. Lot 215: the
   texts the shell shows ( the display name of the ProgId in the
   "Open with" flyout, the description of the capabilities )
   follow the language of the interface ( appLanguage ), the
   ApplicationName stays the stable brand the registry key of
   the registered applications reads, so a switch of the language
   never orphans an entry. */
/// The display name of the ProgId in [lang]: the "Open with"
/// flyout of the explorer shows it.
String pdfProgIdName(String lang) => lang == 'fr'
    ? 'Document PDF Lestang Outils'
    : 'Lestang Outils PDF document';

/// The description of the capabilities in [lang]: the page of the
/// default apps of the settings shows it.
String pdfCapabilityDescription(String lang) => lang == 'fr'
    ? 'Organiseur et editeur de PDF de Lestang Outils'
    : 'PDF organiser and editor of Lestang Outils';

Future<bool> registerPdfReader() async {
  if (!Platform.isWindows) return false;
  final exe = Platform.resolvedExecutable;
  final lang = await appLanguage();
  const progId = 'LestangOutils.pdf';
  const appName = 'Lestang Outils';
  final runs = <List<String>>[
    ['add', 'HKCU\\Software\\Classes\\' + progId, '/ve', '/t',
        'REG_SZ', '/d', pdfProgIdName(lang), '/f'],
    ['add',
        'HKCU\\Software\\Classes\\' + progId + '\\DefaultIcon',
        '/ve', '/t', 'REG_SZ', '/d', exe + ',0', '/f'],
    ['add',
        'HKCU\\Software\\Classes\\' + progId + '\\shell\\open\\command',
        '/ve', '/t', 'REG_SZ', '/d', '"' + exe + '" "%1"', '/f'],
    ['add', 'HKCU\\Software\\Clestang\\Capabilities', '/v',
        'ApplicationName', '/t', 'REG_SZ', '/d', appName, '/f'],
    ['add', 'HKCU\\Software\\Clestang\\Capabilities', '/v',
        'ApplicationDescription', '/t', 'REG_SZ', '/d',
        pdfCapabilityDescription(lang), '/f'],
    ['add', 'HKCU\\Software\\Clestang\\Capabilities\\FileAssociations',
        '/v', '.pdf', '/t', 'REG_SZ', '/d', progId, '/f'],
    ['add', 'HKCU\\Software\\RegisteredApplications', '/v', appName,
        '/t', 'REG_SZ', '/d', 'Software\\Clestang\\Capabilities', '/f'],
  ];
  for (final args in runs) {
    final r = await Process.run('reg', args);
    if (r.exitCode != 0) return false;
  }
  /* the settings open on the page of the defaults: the user picks
     the app for the PDF files, the pick alone signs the choice */
  try {
    await Process.run(
        'cmd', ['/c', 'start', '', 'ms-settings:defaultapps']);
  } catch (_) {
    /* the keys live without the settings, the user walks there
       on their own */
  }
  return true;
}
