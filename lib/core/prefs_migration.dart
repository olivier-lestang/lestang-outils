/* Lestang Outils, the walk of the preferences of the old
   identity into the new one. SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/* lot 264: the lot 214 gave the exe its own name, the folder of
   the preferences moved with the identity and the data of the old
   folder stayed behind ( the shortcuts, the favicons cache ). The
   gate below reads the old file once and hands the keys the new
   folder misses to the plugin; the app never learns the old
   identity existed. */

/* The folder name of the identity before the lot 214. */
const String kLegacyIdentityFolder = 'lestang_outils';

/* The file the plugin writes its store into. */
const String kPrefsFileName = 'shared_preferences.json';

/* The name of the favicons cache inside the support folder. */
const String kFaviconsFolder = 'favicons';

/* The keys the old file carries and the new store misses: the
   pure half of the walk, the tests read it without a disk. A
   key the new store already owns keeps its own value, the walk
   never writes over it. */
Map<String, Object?> legacyKeysToMove(
    Set<String> present, Map<String, Object?> legacy) {
  final missing = <String, Object?>{};
  for (final key in legacy.keys) {
    if (!present.contains(key)) missing[key] = legacy[key];
  }
  return missing;
}

/* Reads the old identity once, moves the keys the running
   identity misses, then carries the favicons cache over. The
   answer tells whether something walked; a machine that never
   knew the old name, a broken file or a missing folder answer
   false, the startup never learns the walk exists. */
Future<bool> migrateLegacyPrefs(SharedPreferences prefs) async {
  if (!Platform.isWindows) return false;
  try {
    final root = await getApplicationSupportDirectory();
    final legacy = Directory(
        p.join(p.dirname(root.path), kLegacyIdentityFolder));
    if (!await legacy.exists()) return false;
    final file = File(p.join(legacy.path, kPrefsFileName));
    if (!await file.exists()) return false;
    final dynamic decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map<String, dynamic>) return false;
    final toMove = legacyKeysToMove(
        prefs.getKeys(), decoded.cast<String, Object?>());
    for (final key in toMove.keys) {
      final value = toMove[key];
      if (value is String) {
        await prefs.setString(key, value);
      } else if (value is bool) {
        await prefs.setBool(key, value);
      } else if (value is int) {
        await prefs.setInt(key, value);
      } else if (value is double) {
        await prefs.setDouble(key, value);
      } else if (value is List) {
        await prefs.setStringList(
            key, [for (final e in value) e.toString()]);
      }
    }
    await carryLegacyFavicons(root.path, legacy.path);
    return toMove.isNotEmpty;
  } catch (_) {
    /* the walk decorates, a broken old file never blocks */
    return false;
  }
}

/* The favicons of the old identity sit beside its preferences:
   the cache walks to the new folder once, the tiles paint their
   icons without the network. A copy that meets a folder already
   there stays still, the cache of the running identity owns its
   place. */
Future<void> carryLegacyFavicons(String root, String legacy) async {
  try {
    final from = Directory(p.join(legacy, kFaviconsFolder));
    if (!await from.exists()) return;
    final to = Directory(p.join(root, kFaviconsFolder));
    if (await to.exists()) return;
    await to.create(recursive: true);
    await for (final e in from.list()) {
      if (e is File) {
        await e.copy(p.join(to.path, p.basename(e.path)));
      }
    }
  } catch (_) {
    /* an icon that refuses to walk stays behind, the tiles will
       fetch it again */
  }
}
