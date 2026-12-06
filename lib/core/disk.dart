/* The disk of the machine ( lot 247 ): the size of a folder tree
   and the free space of its filesystem, read through df on the
   posix systems and the WMI on Windows. The sandbox working
   folders of the render pool grow with the tiles, the idle walk
   of the pool prunes them when they cross the cap. The parsers
   stay pure, the test suite walks them.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

/// The warn cap of the sandbox folders ( lot 247 ): above it the
/// idle walk prunes the stale answers and logs the event.
const int kSandboxWarnBytes = 512 * 1024 * 1024;

/// The bytes of the files under [path], the symlinks never
/// followed, the walk gives up past [maxEntries] entries ( a
/// runaway folder never blocks the app ) and a failure answers 0.
Future<int> dirSizeBytes(String path, {int maxEntries = 50000}) async {
  var total = 0;
  var seen = 0;
  try {
    final root = Directory(path);
    if (!root.existsSync()) return 0;
    await for (final e
        in root.list(recursive: true, followLinks: false)) {
      if (++seen > maxEntries) break;
      if (e is File) {
        try {
          total += e.lengthSync();
        } catch (_) {}
      }
    }
  } catch (_) {}
  return total;
}

/// The free bytes of the filesystem that holds [path], null where
/// the system keeps silent.
Future<int?> freeSpaceBytes(String path) async {
  try {
    if (Platform.isWindows) return await _winFree(path);
    return await _posixFree(path);
  } catch (_) {
    return null;
  }
}

Future<int?> _posixFree(String path) async {
  final r = await Process.run('df', ['-k', path]);
  final out = r.stdout is String ? r.stdout as String : '';
  final kb = parseDfAvailKb(out);
  return kb == null ? null : kb * 1024;
}

/// Parses the available kilobytes of the last line of df -k.
int? parseDfAvailKb(String out) {
  final lines = out.trim().split('\n');
  if (lines.length < 2) return null;
  final cols = lines.last.trim().split(RegExp(r'\s+'));
  if (cols.length < 4) return null;
  return int.tryParse(cols[3]);
}

Future<int?> _winFree(String path) async {
  final root = path.length >= 2 && path[1] == ':'
      ? path.substring(0, 2).toUpperCase()
      : 'C:';
  final r = await Process.run('powershell', [
    '-NoProfile',
    '-Command',
    "(Get-CimInstance Win32_LogicalDisk -Filter \"DeviceID='$root'\")"
        '.FreeSpace',
  ]);
  return parseWinFreeSpace(r.stdout is String ? r.stdout as String : '');
}

/// Parses the FreeSpace line of the WMI output.
int? parseWinFreeSpace(String s) {
  final v = int.tryParse(s.trim());
  return (v != null && v >= 0) ? v : null;
}

/// Deletes the files of [dir] older than [maxAge] and returns the
/// bytes freed; the pending answers of the channel never answer
/// ( the prune walks the idle pool alone ).
Future<int> pruneStaleFiles(String dir, Duration maxAge) async {
  var freed = 0;
  final cutoff = DateTime.now().subtract(maxAge);
  try {
    final d = Directory(dir);
    if (!d.existsSync()) return 0;
    for (final e in d.listSync(followLinks: false)) {
      if (e is! File) continue;
      try {
        final stat = e.statSync();
        if (stat.modified.isBefore(cutoff)) {
          freed += stat.size;
          e.deleteSync();
        }
      } catch (_) {}
    }
  } catch (_) {}
  return freed;
}
