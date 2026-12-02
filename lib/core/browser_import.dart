/* The import of the browser history of the desktop ( lot 145 ):
   Chrome, Edge and Firefox keep the visits in a SQLite database
   ( History / places.sqlite ); the file is copied to the temporary
   folder before the read because the running browser locks its own,
   then the most visited hosts become shortcuts of the application.
   The favicons of the imported tiles arrive by themselves, the tile
   icon already fetches them. Android and iOS keep the history of the
   system to themselves: nothing to import there.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

/* one visited site of a history */
/// One site of an imported browser history: url, title, visit count.
class ImportedSite {
  final String url;
  final String title;
  final int visits;
  const ImportedSite(this.url, this.title, this.visits);
}

/* the history database of one browser, per platform; Firefox keeps
   one places.sqlite per profile, the profile folder is returned and
   the caller scans it */
/// The history database of an installed browser, null when absent.
String? historyFileOf(String browserId) {
  try {
    if (Platform.isWindows) {
      final la = Platform.environment['LocalAppData'];
      final ad = Platform.environment['AppData'];
      if (la != null) {
        switch (browserId) {
          case 'chrome':
            return p.join(la, r'Google\Chrome\User Data\Default\History');
          case 'edge':
            return p.join(la, r'Microsoft\Edge\User Data\Default\History');
        }
      }
      if (ad != null && browserId == 'firefox') {
        return p.join(ad, r'Mozilla\Firefox\Profiles');
      }
    }
    if (Platform.isLinux) {
      final home = Platform.environment['HOME'];
      if (home != null) {
        switch (browserId) {
          case 'chrome':
            return p.join(home, '.config/google-chrome/Default/History');
          case 'edge':
            return p.join(home, '.config/microsoft-edge/Default/History');
          case 'firefox':
            return p.join(home, '.mozilla/firefox');
        }
      }
    }
  } catch (_) {
    /* a platform without its folders stays without history */
  }
  return null;
}

/* the browsers whose history file exists on this machine */
/// The browsers whose history can be imported on this machine.
Future<List<String>> importableHistories() async {
  final out = <String>[];
  for (final id in ['chrome', 'edge', 'firefox']) {
    final f = historyFileOf(id);
    if (f == null) continue;
    if (id == 'firefox') {
      if (_firefoxProfiles(f).isNotEmpty) out.add(id);
    } else if (File(f).existsSync()) {
      out.add(id);
    }
  }
  return out;
}

/* the places.sqlite of every Firefox profile of a profile root */
List<String> _firefoxProfiles(String root) {
  try {
    return Directory(root)
        .listSync()
        .whereType<Directory>()
        .map((d) => p.join(d.path, 'places.sqlite'))
        .where((f) => File(f).existsSync())
        .toList();
  } catch (_) {
    return const [];
  }
}

/* reads one history database: the file is copied to the temporary
   folder first ( the browser locks its own ), then opened read-only;
   Chrome and Edge share the urls table, Firefox reads moz_places */
Future<List<ImportedSite>> readHistoryFile(String dbPath,
    {bool firefox = false, int limit = 200, String? tempDir}) async {
  final tmp =
      tempDir ?? (await getTemporaryDirectory()).path;
  final copy = File(p.join(
      tmp, 'lo-history-${DateTime.now().millisecondsSinceEpoch}.sqlite'));
  await File(dbPath).copy(copy.path);
  try {
    final db = sqlite3.open(copy.path, mode: OpenMode.readOnly);
    try {
      final rows = firefox
          ? db.select(
              'SELECT url, title, visit_count FROM moz_places '
              'WHERE visit_count > 0 AND url LIKE ? '
              'ORDER BY visit_count DESC, last_visit_date DESC LIMIT ?',
              ['http%', limit])
          : db.select(
              'SELECT url, title, visit_count FROM urls '
              "WHERE visit_count > 0 AND url LIKE 'http%' "
              'ORDER BY visit_count DESC LIMIT ?',
              [limit]);
      return [
        for (final r in rows)
          ImportedSite(r['url'] as String, (r['title'] as String?) ?? '',
              (r['visit_count'] as int))
      ];
    } finally {
      db.dispose();
    }
  } finally {
    try {
      await copy.delete();
    } catch (_) {
      /* a temporary copy that refuses to leave stays in the temp
         folder, the cleaner of the system eats it */
    }
  }
}

/* the history of one browser of this machine, every Firefox profile
   merged, the most visited first */
Future<List<ImportedSite>> readBrowserHistory(String browserId,
    {int limit = 200}) async {
  final f = historyFileOf(browserId);
  if (f == null) return const [];
  if (browserId == 'firefox') {
    final all = <ImportedSite>[];
    for (final places in _firefoxProfiles(f)) {
      all.addAll(await readHistoryFile(places, firefox: true, limit: limit));
    }
    all.sort((a, b) => b.visits.compareTo(a.visits));
    return all.length > limit ? all.sublist(0, limit) : all;
  }
  if (!File(f).existsSync()) return const [];
  return readHistoryFile(f, limit: limit);
}
