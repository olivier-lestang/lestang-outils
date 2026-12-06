/* The byte budget LRU of the rendered tiles ( lot 231 ). The
   scroll of the continuous view asks the same pages again and
   again: the cache keeps the tiles of the session in memory (
   the JPEG bytes alone, the textures belong to the gpu ), the
   budget answers the ram of the machine and the eviction walks
   the age of the tiles, the page the user left last leaves
   first. Pure Dart without any engine import, the test suite
   walks the eviction without a worker.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

/// The LRU of the tiles under one byte budget ( lot 231 ). The
/// keys walk their full render signature ( the path, the page, the
/// scale, the rotation ), a read refreshes the age of its tile,
/// the eviction drops the OLDEST entry until the newcomer fits.
class TileLru {
  TileLru({this.budgetBytes = 96 * 1024 * 1024});

  /// The bytes the cache holds at most: the facade reads the ram
  /// of the machine and answers its budget ( the machines of
  /// little memory keep a small cache, the big ones hold the
  /// whole scroll of a session ).
  final int budgetBytes;

  /* the map of Dart keeps the order of the insertion: the first
     key owns the oldest tile, a read removes and re-adds its key
     and moves it to the young end */
  final Map<String, Uint8List> _tiles = {};
  int _bytes = 0;

  /// The count of the tiles held.
  int get length => _tiles.length;

  /// The bytes held right now.
  int get totalBytes => _bytes;

  /// Reads one tile and refreshes its age, null when the cache
  /// never saw the key.
  Uint8List? get(String key) {
    final t = _tiles.remove(key);
    if (t == null) return null;
    _tiles[key] = t;
    return t;
  }

  /// Adds one tile: a tile bigger than the whole budget never
  /// enters ( one giant tile would evict the cache for nothing ),
  /// the eviction drops the oldest tiles until the newcomer fits.
  void put(String key, Uint8List bytes) {
    if (bytes.lengthInBytes > budgetBytes) return;
    final old = _tiles.remove(key);
    if (old != null) _bytes -= old.lengthInBytes;
    while (_bytes + bytes.lengthInBytes > budgetBytes &&
        _tiles.isNotEmpty) {
      final oldestKey = _tiles.keys.first;
      final oldest = _tiles.remove(oldestKey);
      if (oldest != null) _bytes -= oldest.lengthInBytes;
    }
    _tiles[key] = bytes;
    _bytes += bytes.lengthInBytes;
  }

  /// Drops every tile whose key answers the test, the bytes leave
  /// with them ( the close of a document walks its prefix ).
  void removeWhere(bool Function(String key) test) {
    final gone = _tiles.keys.where(test).toList();
    for (final k in gone) {
      final t = _tiles.remove(k);
      if (t != null) _bytes -= t.lengthInBytes;
    }
  }

  /// Evicts the oldest tiles until the cache holds [maxBytes] at
  /// most ( lot 244: the memory watch trims under pressure, the
  /// page the user left last leaves first ).
  void trimTo(int maxBytes) {
    while (_bytes > maxBytes && _tiles.isNotEmpty) {
      final oldestKey = _tiles.keys.first;
      final oldest = _tiles.remove(oldestKey);
      if (oldest != null) _bytes -= oldest.lengthInBytes;
    }
  }

  /// Empties the cache.
  void clear() {
    _tiles.clear();
    _bytes = 0;
  }
}
