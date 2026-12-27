/* Access to the embedded SQLite databases.
   They travel in the assets under assets/db/, the first opening of
   each copies it to the application folder; the copy is refreshed
   whenever its stamped version ( meta table ) differs from the
   manifest of the bundle, assets/db/versions.json, written by the
   tools ( tools/db_versions.py ): the stamped version of a database
   is the fingerprint of its content, so the installed copy follows
   every change of the embedded databases.
   */
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

final Map<String, Database> _dbs = {};

/* The version manifest of the bundled databases: one entry per
   database, the content fingerprint the tools stamped in its meta
   table ( tools/db_versions.py writes both ). Loaded once; a bundle
   without the manifest never refreshes its installed copies. */
Map<String, String>? _dbVersions;

Future<Map<String, String>> _bundledVersions() async {
  final cached = _dbVersions;
  if (cached != null) return cached;
  final out = <String, String>{};
  try {
    final raw = await rootBundle.loadString('assets/db/versions.json');
    for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries) {
      out[e.key] = e.value as String;
    }
  } catch (_) {
    /* no manifest in this bundle: nothing can be proven out of date */
  }
  return _dbVersions = out;
}

/* the openings in flight: the screens load their layers in parallel
   with Future.wait and a dozen callers used to open the same database
   at the same moment; each one saw the installed copy out of date
   and rewrote the same file side by side, the interleaved writes
   broke the copy, the probe of the next launch failed again and the
   map spun on its wheel at every start. One shared future per name
   now carries the whole copy, the parallel callers await it */
final Map<String, Future<Database>> _opening = {};

/// Opens one of the embedded databases: the first time, the asset is
/// copied to disk. The installed copy is refreshed from the asset
/// whenever its stamped version differs from the manifest entry:
/// without this, the database of the first launch would stay forever,
/// even after an application update or a rebuilt database.
Future<Database> openAssetDb(String name) {
  final cached = _dbs[name];
  if (cached != null) return Future.value(cached);
  final inFlight = _opening[name];
  if (inFlight != null) return inFlight;
  final opened = _openAssetDbSlow(name);
  _opening[name] = opened;
  return opened.whenComplete(() => _opening.remove(name));
}

Future<Database> _openAssetDbSlow(String name) async {
  final dir = await getApplicationSupportDirectory();
  final path = p.join(dir.path, name);
  final f = File(path);
  if (f.existsSync()) {
    final expected = (await _bundledVersions())[name];
    var upToDate = false;
    if (expected != null) {
      try {
        final probe = sqlite3.open(path, mode: OpenMode.readOnly);
        final rs =
            probe.select('SELECT value FROM meta WHERE key=?', ['version']);
        upToDate =
            rs.isNotEmpty && (rs.first['value'] as String) == expected;
        probe.dispose();
      } catch (_) {
        upToDate = false;
      }
    } else {
      /* no manifest entry for this database: keep the installed copy */
      upToDate = true;
    }
    if (!upToDate) f.deleteSync();
  }
  if (!f.existsSync()) {
    final bytes = await rootBundle.load('assets/db/$name');
    await f.parent.create(recursive: true);
    await f.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
  }
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  _dbs[name] = db;
  return db;
}

/* the idle trim of the decoded caches: kept as a no-op for API
   compatibility, the feature-specific caches live in the extracted
   modules */
void trimCaches({String? keepMap, String? keepLanguage}) {
  /* no-op: feature caches were extracted */
}
