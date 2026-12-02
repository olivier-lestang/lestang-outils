/* The import of the bookmarks of the desktop browser ( lot 152, the
   history of lot 145 went away ): Chrome and Edge keep their
   favourites in a JSON file ( Bookmarks, the roots bookmark_bar,
   other and synced walk recursively ), Firefox keeps them in the
   moz_bookmarks table of places.sqlite. The SQLite file is copied to
   the temporary folder before the read because the running browser
   locks its own; the JSON file answers a plain read. The bookmarks
   become shortcuts of the application, the favicons of the imported
   tiles arrive by themselves, the tile icon already fetches them.
   Android and iOS keep the bookmarks of the system to themselves:
   nothing to import there.
   SPDX-License-Identifier: MIT. */
import 'dart:convert' show jsonDecode, utf8;
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

/* one bookmark of a browser: the title of the folder, the address */
/// One bookmark of an imported browser: url and title.
class ImportedSite {
  final String url;
  final String title;
  const ImportedSite(this.url, this.title);
}

/* the bookmark store of one browser, per platform; Firefox keeps one
   places.sqlite per profile, the profile folder is returned and the
   caller scans it */
/// The bookmark store of an installed browser, null when absent.
String? bookmarkFileOf(String browserId) {
  try {
    if (Platform.isWindows) {
      final la = Platform.environment['LocalAppData'];
      final ad = Platform.environment['AppData'];
      if (la != null) {
        switch (browserId) {
          case 'chrome':
            return p.join(
                la, r'Google\Chrome\User Data\Default\Bookmarks');
          case 'edge':
            return p.join(
                la, r'Microsoft\Edge\User Data\Default\Bookmarks');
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
            return p.join(
                home, '.config/google-chrome/Default/Bookmarks');
          case 'edge':
            return p.join(
                home, '.config/microsoft-edge/Default/Bookmarks');
          case 'firefox':
            return p.join(home, '.mozilla/firefox');
        }
      }
    }
  } catch (_) {
    /* a platform without its folders stays without bookmarks */
  }
  return null;
}

/* the browsers whose bookmark store exists on this machine */
/// The browsers whose bookmarks can be imported on this machine.
Future<List<String>> importableBookmarks() async {
  final out = <String>[];
  for (final id in ['chrome', 'edge', 'firefox']) {
    final f = bookmarkFileOf(id);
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

/* the bookmarks of a Chrome or Edge JSON file: the three roots walk
   recursively, the folders keep their children, the leaf without an
   address stays out; the file answers a plain read, the browser
   writes it again at every change but never holds it locked */
Future<List<ImportedSite>> readBookmarkJson(
    String path, {
  int limit = 200,
}) async {
  final raw = utf8.decode(await File(path).readAsBytes(),
      allowMalformed: true);
  final decoded = jsonDecode(raw);
  if (decoded is! Map<String, dynamic>) return const [];
  final roots = decoded['roots'];
  if (roots is! Map<String, dynamic>) return const [];
  final out = <ImportedSite>[];
  void walk(dynamic node) {
    if (out.length >= limit) return;
    if (node is! Map) return;
    final type = node['type'];
    final url = node['url'];
    if (type == 'url' && url is String && url.startsWith('http')) {
      out.add(ImportedSite(url, (node['name'] as String?) ?? ''));
      return;
    }
    final children = node['children'];
    if (children is List) {
      for (final child in children) {
        walk(child);
      }
    }
  }

  for (final root in roots.values) {
    walk(root);
  }
  return out;
}

/* reads the bookmarks of one places.sqlite: the file is copied to the
   temporary folder first ( the browser locks its own ), then opened
   read-only; the leaves of moz_bookmarks ( type 1 ) carry the id of
   their place, the folders ( type 2 ) never show */
Future<List<ImportedSite>> readBookmarkSqlite(String dbPath,
    {int limit = 200, String? tempDir}) async {
  final tmp =
      tempDir ?? (await getTemporaryDirectory()).path;
  final copy = File(p.join(
      tmp, 'lo-bookmarks-${DateTime.now().millisecondsSinceEpoch}.sqlite'));
  await File(dbPath).copy(copy.path);
  try {
    final db = sqlite3.open(copy.path, mode: OpenMode.readOnly);
    try {
      final rows = db.select(
          'SELECT p.url, b.title FROM moz_bookmarks b '
          'JOIN moz_places p ON p.id = b.fk '
          "WHERE b.type = 1 AND p.url LIKE 'http%' "
          'ORDER BY b.parent, b.position LIMIT ?',
          [limit]);
      return [
        for (final r in rows)
          ImportedSite(
              r['url'] as String, (r['title'] as String?) ?? '')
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

/* the bookmarks of one browser of this machine, every Firefox profile
   merged, the order of the folders keeps itself */
Future<List<ImportedSite>> readBrowserBookmarks(String browserId,
    {int limit = 200}) async {
  final f = bookmarkFileOf(browserId);
  if (f == null) return const [];
  if (browserId == 'firefox') {
    final all = <ImportedSite>[];
    for (final places in _firefoxProfiles(f)) {
      all.addAll(await readBookmarkSqlite(places, limit: limit));
    }
    return all.length > limit ? all.sublist(0, limit) : all;
  }
  if (!File(f).existsSync()) return const [];
  return readBookmarkJson(f, limit: limit);
}
