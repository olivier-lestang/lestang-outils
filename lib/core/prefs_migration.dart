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

/* lot 266: the repair of the walk. The keys of the old file wear
   the prefix of the plugin ( 'flutter.raccourcis' ) but the store
   of the running identity speaks WITHOUT it ( the cache of the
   plugin strips the prefix at its load, getKeys() answers bare
   names ): the first walk compared a prefixed world to a bare
   one, never found its sister, then posed the legacy keys through
   the plugin under their prefixed name, and the plugin prefixes
   again: 'flutter.raccourcis' landed as 'flutter.flutter.raccourcis'
   in the file. A doubled key loads back as 'flutter.raccourcis' in
   the cache, an invisible phantom: the grid reads the bare key and
   the old list never showed, the lists never merged. The repair
   walks three times: the compare strips, the lists the store
   already owns MERGE with their legacy sisters ( the shortcuts of
   the two identities become one list, the fusion Olivier asked ),
   and the phantoms of the old walk leave the store. */

/* The folder name of the identity before the lot 214. */
const String kLegacyIdentityFolder = 'lestang_outils';

/* The file the plugin writes its store into. */
const String kPrefsFileName = 'shared_preferences.json';

/* The name of the favicons cache inside the support folder. */
const String kFaviconsFolder = 'favicons';

/* The prefix the plugin wears on every key of its file ( lot 266:
   the store of the running identity answers bare names, the walk
   strips before it compares and before it poses ). */
const String kPrefsPrefix = 'flutter.';

/* Strips the prefix of the plugin from [key], a key that never
   wore it comes back unchanged. Pure and tested. */
String stripPrefsPrefix(String key) => key.startsWith(kPrefsPrefix)
    ? key.substring(kPrefsPrefix.length)
    : key;

/* The cache keys that still wear the prefix name the doubled keys
   of the old walk ( a cache never holds a prefixed name on its
   own, the plugin strips at its load ): the sweep of the lot 266
   collects them. Pure and tested. */
List<String> phantomPrefixedKeys(Iterable<String> keys) =>
    [for (final k in keys) if (k.startsWith(kPrefsPrefix)) k];

/* Two lists of the same key walk into one ( lot 266: the old
   identity and the new one both collected shortcuts ): the owned
   order first, the legacy twins that differ follow, the exact
   twins never walk twice. Pure and tested. */
List<String> mergedStringList(List<String> owned, List<String> legacy) {
  final out = List<String>.of(owned);
  final seen = Set<String>.of(owned);
  for (final e in legacy) {
    if (seen.add(e)) out.add(e);
  }
  return out;
}

/* The keys the old file carries and the new store misses: the pure
   half of the walk, the tests read it without a disk. A key the
   new store already owns keeps its own value, the walk never
   writes over it ( the lists merge apart, below ). The keys of
   the answer come BARE ( lot 266 ), ready for the store of the
   running identity. */
Map<String, Object?> legacyKeysToMove(
    Set<String> present, Map<String, Object?> legacy) {
  final missing = <String, Object?>{};
  for (final key in legacy.keys) {
    final bare = stripPrefsPrefix(key);
    if (!present.contains(bare)) missing[bare] = legacy[key];
  }
  return missing;
}

/* Reads the old identity once, moves the keys the running
   identity misses, merges the lists it already owns, sweeps the
   phantoms of the old walk, then carries the favicons cache over.
   The answer tells whether something walked; a machine that never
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
    final legacyMap = decoded.cast<String, Object?>();
    var walked = false;
    /* the keys the store misses walk first, under their bare
       name ( lot 266 ) */
    final toMove = legacyKeysToMove(prefs.getKeys(), legacyMap);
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
    if (toMove.isNotEmpty) walked = true;
    /* lot 266: a list the store already owns merges with its
       legacy sister ( the shortcuts of the two identities become
       one list ), the values of another type keep the rule of the
       264: an owned key never hears the walk */
    for (final key in legacyMap.keys) {
      final bare = stripPrefsPrefix(key);
      if (toMove.containsKey(bare)) continue;
      final legacyValue = legacyMap[key];
      if (legacyValue is! List) continue;
      final owned = prefs.getStringList(bare);
      if (owned == null) continue;
      final legacyList = [for (final e in legacyValue) e.toString()];
      final merged = mergedStringList(owned, legacyList);
      if (merged.length != owned.length) {
        await prefs.setStringList(bare, merged);
        walked = true;
      }
    }
    /* lot 266: the phantoms of the old walk leave ( a cache key
       that still wears the prefix names a doubled key in the
       file, the remove of the plugin walks it out ) */
    for (final phantom in phantomPrefixedKeys(prefs.getKeys())) {
      await prefs.remove(phantom);
      walked = true;
    }
    await carryLegacyFavicons(root.path, legacy.path);
    return walked;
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
