/* Lestang Outils, the union store of the preferences ( lot 267 ):
   the two windows of the app are two processes ( the lot 213 ) and
   the stock windows store keeps one snapshot per process, every
   write rewrote the WHOLE file from its own snapshot: the last
   writer erased the keys the other process posed between its
   loads. This store reads the file of the disk again before EVERY
   write and carries every key it does not own: the file becomes
   the single truth, the snapshots never meet again. Windows only,
   the other platforms keep their stock store.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

/* The prefix the plugin wears on every key of its file. The store
   of the lot 267 speaks the language of the file ( the keys arrive
   already dressed ), the prefix only serves the contract of the
   interface: getAll answers the keys that wear it, clear takes
   them alone. */
const String _kPrefix = 'flutter.';

/* The pure half of the union, the tests walk it without a disk: a
   change applied to a map of the disk. A null value removes the
   key, every other key survives, the disk map is never touched (
   the answer is a new map ). */
Map<String, Object?> applyUnionChange(
    Map<String, Object?> disk, String key, Object? value) {
  final out = Map<String, Object?>.from(disk);
  if (value == null) {
    out.remove(key);
  } else {
    out[key] = value;
  }
  return out;
}

/* The pure half of clear ( the contract of the interface: clear
   only takes the keys that start with the prefix ), the keys of
   another world stay on the disk. */
Map<String, Object?> applyUnionClear(Map<String, Object?> disk) {
  final out = Map<String, Object?>.from(disk);
  out.removeWhere((k, _) => k.startsWith(_kPrefix));
  return out;
}

/* The windows file store that unions with the disk on every write.
   It replaces the stock file store BEFORE the first read of the
   preferences ( installUnionPrefsStore ), the plugin never loads
   its own snapshot again, every write lands on the truth of the
   disk and carries the keys of the other process. */
class UnionDiskStore extends SharedPreferencesStorePlatform {
  String? _path;

  Future<String?> _filePath() async {
    final known = _path;
    if (known != null) return known;
    try {
      final root = await getApplicationSupportDirectory();
      _path = p.join(root.path, 'shared_preferences.json');
    } catch (_) {
      /* a store without a home answers an empty world, the first
         write builds nothing, the caller walks its own fallback */
    }
    return _path;
  }

  /* The truth of the disk, an absent or broken file answers an
     empty world ( the migration of the lot 264 rebuilds the
     broken file, the first write builds the absent one ). */
  Future<Map<String, Object?>> _read() async {
    final path = await _filePath();
    if (path == null) return <String, Object?>{};
    try {
      final decoded = jsonDecode(await File(path).readAsString());
      if (decoded is Map) {
        final out = <String, Object?>{};
        decoded.forEach((k, v) => out[k.toString()] = v as Object?);
        return out;
      }
    } catch (_) {
      /* a half written file answers an empty world, the keys of
         the other process come back at the next read */
    }
    return <String, Object?>{};
  }

  Future<bool> _write(Map<String, Object?> data) async {
    final path = await _filePath();
    if (path == null) return false;
    try {
      final f = File(path);
      await f.parent.create(recursive: true);
      await f.writeAsString(jsonEncode(data), flush: true);
      return true;
    } catch (_) {
      /* a refused write answers false, the caller knows the value
         did not land */
      return false;
    }
  }

  @override
  Future<Map<String, Object>> getAll() async {
    final disk = await _read();
    final out = <String, Object>{};
    for (final e in disk.entries) {
      final v = e.value;
      if (e.key.startsWith(_kPrefix) && v != null) out[e.key] = v;
    }
    return out;
  }

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    final disk = await _read();
    return _write(applyUnionChange(disk, key, value));
  }

  @override
  Future<bool> remove(String key) async {
    final disk = await _read();
    return _write(applyUnionChange(disk, key, null));
  }

  @override
  Future<bool> clear() async {
    return _write(applyUnionClear(await _read()));
  }

  /* The parameter walks of the newer plugin land on the same union
     ( the app reads and clears with its default prefix, the
     answers keep the contract of the base ). */
  @override
  Future<Map<String, Object>> getAllWithParameters(
      GetAllParameters parameters) {
    return getAll();
  }

  @override
  Future<bool> clearWithParameters(ClearParameters parameters) {
    return clear();
  }
}

/* Installs the union store on Windows, before the first read of
   the preferences ( the plugin loads its values once, the store
   must stand before that load ). The worker branches of main()
   exit before the call, they never touch the store. The other
   platforms keep their stock store: the toolbox of the lot 213
   spawns its own process on every desktop, the file union answers
   the windows file store alone for now. */
void installUnionPrefsStore() {
  if (Platform.isWindows) {
    SharedPreferencesStorePlatform.instance = UnionDiskStore();
  }
}
