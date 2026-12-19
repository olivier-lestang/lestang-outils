/* Lot 416: the sandbox sweeps the folders of the runs that died.
   Every run of the render pool opens its own working folder
   ( lestang-render-xxxx ) inside the container profile and deletes it
   when it closes: a run that was KILLED ( a crash, the stop of a
   flutter run, a machine that sleeps and loses the child ) leaves its
   folder behind, and that folder carries the CLEAR copies of the
   documents the user opened in that run ( files/doc-N.pdf ).
   The measurement of the 15/12: 181 folders, 460 clear copies,
   5.8 GB, and no reader left to open a single one of them.
   The sweep walks once, when a pool starts, and touches only the
   folders whose last sign of life is old: a live run refreshes an
   "alive" stamp every minute, and the folder of a build that never
   wrote one falls back on its own modification time.
   Lot 417: the helper leaves the render channel for core/os_sandbox. The
   network worker opens a working folder the very same way and its client
   now keeps the same stamp, so one sweep answers for both families and
   core reads the helper without importing a render file ( 14 folders
   lestang-net- were still waiting on the machine of the 15/12 ).
   Lot 430: the OCR worker ( lestang-ocr- ) is the third family. Its
   client has the very shape of the network one ( a temp folder, the
   hardening, a watchdog of three seconds ) and 19 of its folders were
   waiting, the oldest from the 11/12, without a single stamp.
   SPDX-License-Identifier: MIT. */

import 'dart:io';

/// The name of the stamp a live run keeps fresh inside its folder.
const String kSandboxAliveFile = 'alive';

/// The prefixes of the working folders this app opens inside the
/// container profile: the render pool ( lestang-render- ) and the
/// network worker ( lestang-net-, lot 417 ) and the OCR worker (
/// lestang-ocr-, lot 430 ). Every one of them keeps a stamp now.
const List<String> kSandboxFolderPrefixes = <String>[
  'lestang-render-',
  'lestang-net-',
  'lestang-ocr-',
  'lestang-image-',
];

/// The age past which a folder without a fresh stamp belongs to a run
/// that died. A live run stamps itself every minute, so thirty minutes
/// is six missed beats: the margin covers a machine that slept.
const Duration kSandboxDeadAfter = Duration(minutes: 30);

/// Writes the stamp of a live run. Best effort: a folder the sandbox
/// refuses to write ( a DACL that answers no ) keeps the modification
/// time of its contents as its only sign of life, which is what
/// [lastSignOfLifeOf] reads anyway.
void markSandboxAlive(String workDir, {DateTime? at}) {
  try {
    File('$workDir${Platform.pathSeparator}$kSandboxAliveFile')
        .writeAsStringSync((at ?? DateTime.now()).toIso8601String());
  } catch (_) {
    /* the modification time alone answers the sweep */
  }
}

/// The last sign of life of one working folder: the stamp of its live
/// run when it carries one, its own modification time otherwise ( the
/// folder moves every time the child writes an answer ).
DateTime lastSignOfLifeOf(Directory dir) {
  var t = DateTime.fromMillisecondsSinceEpoch(0);
  try {
    t = dir.statSync().modified;
  } catch (_) {
    return t;
  }
  try {
    final f = File('${dir.path}${Platform.pathSeparator}$kSandboxAliveFile');
    if (f.existsSync()) {
      final at = DateTime.tryParse(f.readAsStringSync().trim());
      if (at != null && at.isAfter(t)) t = at;
    }
  } catch (_) {
    /* the modification time alone */
  }
  return t;
}

/// What one sweep reclaimed.
class SandboxSweepReport {
  /// The folders the sweep deleted.
  int folders = 0;

  /// The files those folders carried.
  int files = 0;

  /// Their bytes.
  int bytes = 0;

  /// The folders the sweep kept ( a live run, or a young one ).
  final List<String> kept = <String>[];

  /// The folders it could not delete, with the reason.
  final List<String> failed = <String>[];

  /// The megabytes reclaimed, the unit of the log line.
  int get megabytes => bytes ~/ (1024 * 1024);

  @override
  String toString() => 'folders=$folders files=$files bytes=$bytes '
      'kept=${kept.length} failed=${failed.length}';
}

/// Deletes the working folders of the runs that died under [basePath].
///
/// [keep] names the folders of the runs that are alive RIGHT NOW ( the
/// shards of the pool that just started ): they are never touched,
/// whatever their stamp says. [now] and [signOfLife] are the seams the
/// tests hand; the app leaves them alone.
Future<SandboxSweepReport> sweepDeadSandboxDirs({
  required String basePath,
  Set<String> keep = const <String>{},
  Duration deadAfter = kSandboxDeadAfter,
  DateTime? now,
  DateTime Function(Directory dir)? signOfLife,
  void Function(String message)? log,
}) async {
  final report = SandboxSweepReport();
  final at = now ?? DateTime.now();
  final life = signOfLife ?? lastSignOfLifeOf;
  List<FileSystemEntity> entries;
  try {
    entries = Directory(basePath).listSync(followLinks: false);
  } catch (e) {
    log?.call('lot 417: the sweep could not read $basePath ( $e )');
    return report;
  }
  final keepPaths = <String>{for (final k in keep) Directory(k).absolute.path};
  for (final e in entries) {
    if (e is! Directory) continue;
    final name = e.path.split(Platform.pathSeparator).last;
    if (!kSandboxFolderPrefixes.any(name.startsWith)) continue;
    if (keepPaths.contains(e.absolute.path)) {
      report.kept.add(e.path);
      continue;
    }
    if (at.difference(life(e)) < deadAfter) {
      report.kept.add(e.path);
      continue;
    }
    var files = 0;
    var bytes = 0;
    try {
      for (final f in e.listSync(recursive: true, followLinks: false)) {
        if (f is File) {
          files++;
          try {
            bytes += f.lengthSync();
          } catch (_) {
            /* a file that leaves mid walk takes no byte */
          }
        }
      }
    } catch (_) {
      /* a folder the walk refuses still leaves */
    }
    try {
      e.deleteSync(recursive: true);
      report.folders++;
      report.files += files;
      report.bytes += bytes;
    } catch (err) {
      report.failed.add('${e.path}: $err');
    }
    /* the start of a pool stays smooth: one folder per turn */
    await Future<void>.delayed(Duration.zero);
  }
  log?.call('lot 417: the sweep of $basePath dropped ${report.folders} '
      'dead folder(s), ${report.files} file(s), ${report.megabytes} MB, '
      'kept ${report.kept.length}');
  for (final f in report.failed) {
    log?.call('lot 417: the sweep could not drop $f');
  }
  return report;
}
