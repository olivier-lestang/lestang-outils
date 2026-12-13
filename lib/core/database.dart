/* Access to the embedded SQLite databases: one database per domain,
   the conjugations of each language ( conjugation_xx.db ), the maps
   and the countries ( geo.db ), the Chinese vocabulary ( hsk.db ),
   the Czech dictionary attestations ( kott.db, Kott 1878-1893 ).
   They travel in the assets under assets/db/, the first opening of
   each copies it to the application folder; the copy is refreshed
   whenever its stamped version ( meta table ) differs from the
   manifest of the bundle, assets/db/versions.json, written by the
   tools ( tools/db_versions.py ): the stamped version of a database
   is the fingerprint of its content, so the installed copy follows
   every change of the embedded databases.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:lestang_outils/features/conjugation/engines.dart';
import 'package:lestang_outils/core/workers.dart';

final Map<String, Database> _dbs = {};
final Map<String, ConjugTables> _conjCache = {};

/* the geometry and the points decoded once, kept for the whole run:
   the six megabytes of the three maps stay in memory, the version of
   a base only changes with the application itself */
final Map<String, GeoLayer> _layerCache = {};
final Map<String, List<NamedPoint>> _pointCache = {};

/* The code keys of the maps are English ( lot 294 ). The shipped
   assets/db/geo.db still stores the legacy French keys of its map and
   layer columns, so a lookup that comes back empty retries once with
   the legacy pair below; a base rebuilt by tools/build_db.py ( which
   now writes the English keys ) answers on the first query and the
   fallback never fires. */
const Map<String, String> legacyDbMapKeys = {
  'world': 'monde',
  'european-union': 'union',
};

const Map<String, String> legacyDbLayerKeys = {
  'rivers': 'fleuves',
  'fr-rivers': 'fleuves',
  'main-rivers': 'grands-fleuves',
  'outline': 'contour',
  'neighbours': 'voisins',
  'departments': 'departements',
  'municipalities': 'communes',
  'motorways': 'autoroutes',
  'fr-motorways': 'autoroutes',
  'national-roads': 'nationales',
  'fr-national-roads': 'nationales',
  'departmental-roads': 'departementales',
  'fr-departmental-roads': 'departementales',
  'raw-neighbour-roads': 'routes-voisins-brutes',
  'borders': 'frontieres',
  'countries': 'pays',
  'members-10m': 'membres-10m',
  'members-50m': 'membres-50m',
  'members-110m': 'membres-110m',
  'others-10m': 'autres-10m',
  'others-50m': 'autres-50m',
  'others-110m': 'autres-110m',
  'eez': 'zee',
  'lgv-stations': 'lgv-gares',
  'city-transports': 'villes-transports',
  'cities': 'villes',
  'big-cities': 'grandes-villes',
  'capitals': 'capitales',
  'prefecture-seats': 'chefs-lieux',
  'eroute-names': 'noms-eroutes',
};

/* The bundled base of the lot 294 build still carries the plain
   membres/autres layers of before the lot 176 ( one scale alone ):
   the members-* and others-* queries answer through this second
   fallback until the next rebuild writes the three scales
   ( lot 295 ). */
const Map<String, String> legacyDbLayerKeysAlt = {
  'members-10m': 'membres',
  'members-50m': 'membres',
  'members-110m': 'membres',
  'others-10m': 'autres',
  'others-50m': 'autres',
  'others-110m': 'autres',
};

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
/// Opens one of the embedded databases of assets/db, the heavy layers decode in a background isolate.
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

/* ---------------- conjugation ---------------- */

/* the ids of the attribution sources bundled in assets/db/sources.json
   ( written by tools/workbench.py export ): loaded once, shared by the
   nine languages */
Set<int>? _sourceIds;

Future<Set<int>> _bundledSourceIds() async {
  final cached = _sourceIds;
  if (cached != null) return cached;
  final raw = await rootBundle.loadString('assets/db/sources.json');
  return _sourceIds = {
    for (final s in jsonDecode(raw) as List<dynamic>)
      (s as Map)['id'] as int
  };
}

/// Loads the four compact strings of a language from its own database
/// then decodes them once.
/// The conjugation tables of one language, cached after the first read.
Future<ConjugTables> conjugationTables(String language) async {
  final cache = _conjCache[language];
  if (cache != null) return cache;
  final db = await openAssetDb('conjugation_$language.db');
  /* every source id cited by the definitions must exist in the
     bundled sources.json: a database that cites an unknown source
     blocks rather than letting a wrong attribution reach the draw */
  final known = await _bundledSourceIds();
  final unknown = [
    for (final r in db.select(
        'SELECT DISTINCT source_id FROM definitions'
        ' WHERE source_id IS NOT NULL'))
      if (!known.contains(r['source_id'] as int)) r['source_id'] as int
  ];
  if (unknown.isNotEmpty) {
    throw StateError('conjugation_$language.db cites source ids absent '
        'from assets/db/sources.json: $unknown');
  }
  String raw(String kind) {
    final rs = db.select('SELECT value FROM payload WHERE kind=?', [kind]);
    return rs.isEmpty ? '' : rs.first['value'] as String;
  }
  final tpl = raw('tpl');
  final verbs = raw('verbs');
  final defs = raw('defs');
  final vsrc = raw('vsrc');
  /* the two pools of the random draw, read from the normalized
     tables of the workshop: the verbs that carry a meaning of a
     source other than the Wiktionaries ( the source name contains
     neither Wiktionary nor Wiktionnaire ), then every verb that has
     a definition; cs only knows the Wiktionary, its first pool
     stays empty and the draw falls back on the second; ro carries
     the Dictionarul Academiei ( 1913-1949 ), its first pool is the
     verbs of the Academia */
  Set<String> verbsOf(String sql) => {
        for (final r in db.select(sql)) r['verb'] as String
      };
  final historic = verbsOf(
      'SELECT DISTINCT d.verb FROM definitions d JOIN sources s'
      ' ON s.id = d.source_id WHERE s.name NOT LIKE \'%Wiktionary%\''
      ' AND s.name NOT LIKE \'%Wiktionnaire%\'');
  final defined =
      verbsOf('SELECT DISTINCT verb FROM definitions');
  /* the Czech attestations of Kott ( 1878-1893 ) live in their own
     database, like the geography in geo.db: the conjugation databases
     keep an identical schema ( the workshop verify enforces it ).
     The badge of the conjugation screen reads the attested headword,
     the draw widens the historic pool of the Czech language with the
     attested verbs: they carry the meaning of a dictionary of the
     domain, the same title as the other historic pools */
  final kott = <String, String>{};
  if (language == 'cs') {
    final kdb = await openAssetDb('kott.db');
    for (final r in kdb.select('SELECT verb, kott FROM kott')) {
      kott[r['verb'] as String] = r['kott'] as String;
    }
    historic.addAll(kott.keys);
  }
  /* the four raw strings parse in a background isolate: the tables of
     a language build in one pass and the interface never freezes,
     the status bar counts the worker while it runs */
  AppWorkers.spawned++;
  try {
    final set = await _parseConjugation(language, tpl, verbs, defs, vsrc,
        historic.toList(), defined.toList(), kott);
    _conjCache[language] = set;
    return set;
  } finally {
    AppWorkers.spawned--;
  }
}

/* the parsing runs in its own function: a closure sent to an isolate
   carries its whole context, the one of conjugationTables holds the
   sqlite database and its native finalizer, which never crosses the
   boundary of an isolate; this scope only knows plain data, so the
   message stays clean and the isolate accepts it */
Future<ConjugTables> _parseConjugation(String language, String tpl,
    String verbs, String defs, String vsrc, List<String> historic,
    List<String> defined, Map<String, String> kott) {
  return Isolate.run(() => ConjugTables.from(language, tpl, verbs, defs,
      vsrc, historic: historic, defined: defined, kott: kott));
}

/* ---------------- geography ---------------- */

/// A geometry feature: label + Float32 points (x, y, x, y...).
/// One decoded feature of a map layer ( a polygon, a line ).
class GeoFeature {
  final String label;
  final Float32List points;
  /* the frame of the points: the hit test of the pointer reads it
     before the ray casting, an early exit skips the rings that lie
     far away, and the self-crossing rings no longer answer outside
     of their true extent */
  final Rect bounds;
  GeoFeature(this.label, this.points) : bounds = _bounds(points);

  static Rect _bounds(Float32List pts) {
    if (pts.isEmpty) return Rect.zero;
    var x0 = pts[0], y0 = pts[1], x1 = x0, y1 = y0;
    for (var i = 2; i + 1 < pts.length; i += 2) {
      final x = pts[i], y = pts[i + 1];
      if (x < x0) x0 = x;
      if (y < y0) y0 = y;
      if (x > x1) x1 = x;
      if (y > y1) y1 = y;
    }
    return Rect.fromLTRB(x0, y0, x1, y1);
  }
}

/// A complete layer of a map.
/// A decoded layer of a map, the cache of the database.
class GeoLayer {
  final List<GeoFeature> features;
  GeoLayer(this.features);
}

/// A named point: name, position in the plane, free-form info.
/// A named point of a map layer ( a city, a station ).
class NamedPoint {
  final String name;
  final double x;
  final double y;
  final String info;
  NamedPoint(this.name, this.x, this.y, this.info);
}

/* a raw geometry row, ready to cross the boundary of the isolate */
class _RawGeo {
  final String label;
  final int n;
  final Uint8List geom;
  const _RawGeo(this.label, this.n, this.geom);
}

/* decodes one blob: the header ( n ) then n pairs of float32; an
   aligned copy avoids reading from byte 0 of the whole buffer, which
   used to shift every coordinate and leave the maps empty */
GeoFeature _decodeGeo(_RawGeo r) {
  final chunk = Uint8List.sublistView(r.geom, 4, 4 + r.n * 8);
  final copy = Uint8List.fromList(chunk);
  return GeoFeature(r.label, Float32List.view(copy.buffer, 0, r.n * 2));
}

/// The decoded layer [layerName] of [map], from the cache or from the database.
Future<GeoLayer> layer(String map, String layerName) async {
  /* the decoded layers stay in memory once loaded: the geometry of
     the three maps weighs about six megabytes decoded, reloading a
     card used to decode everything again on every visit */
  final cacheKey = '$map/$layerName';
  final cached = _layerCache[cacheKey];
  if (cached != null) return cached;
  final db = await openAssetDb('geo.db');
  var rs = db.select(
      'SELECT label, n, geom FROM features WHERE map=? AND layer=?',
      [map, layerName]);
  /* an empty answer retries once with the legacy keys of the shipped
     base ( lot 294 ): a rebuilt base answers on the first query */
  if (rs.isEmpty) {
    final legacyMap = legacyDbMapKeys[map];
    final legacyLayer = legacyDbLayerKeys[layerName];
    if (legacyMap != null || legacyLayer != null) {
      rs = db.select(
          'SELECT label, n, geom FROM features WHERE map=? AND layer=?',
          [legacyMap ?? map, legacyLayer ?? layerName]);
    }
  }
  /* the scales of the lot 176 answer on the plain layers of the
     older base ( lot 295 ) */
  if (rs.isEmpty) {
    final legacyMap = legacyDbMapKeys[map];
    final legacyLayer = legacyDbLayerKeysAlt[layerName];
    if (legacyMap != null && legacyLayer != null) {
      rs = db.select(
          'SELECT label, n, geom FROM features WHERE map=? AND layer=?',
          [legacyMap, legacyLayer]);
    }
  }
  if (rs.isEmpty) return _layerCache[cacheKey] = GeoLayer(const []);
  final raw = [
    for (final r in rs)
      _RawGeo(r['label'] as String, r['n'] as int, r['geom'] as Uint8List)
  ];
  /* a heavy layer ( the world borders of the 1:10M precision ) decodes
     in a background isolate: the UI thread never freezes, the status
     bar counts the worker while it runs */
  AppWorkers.spawned++;
  try {
    final features = await Isolate.run(() => raw.map(_decodeGeo).toList());
    return _layerCache[cacheKey] = GeoLayer(features);
  } finally {
    AppWorkers.spawned--;
  }
}

/// The named points of one layer of a map.
Future<List<NamedPoint>> points(String map, String layerName) async {
  final cacheKey = '$map/$layerName';
  final cached = _pointCache[cacheKey];
  if (cached != null) return cached;
  final db = await openAssetDb('geo.db');
  var rs = db.select(
      'SELECT name, x, y, info FROM places WHERE map=? AND layer=? '
      'ORDER BY name',
      [map, layerName]);
  /* same legacy fallback as layer() ( lot 294 ) */
  if (rs.isEmpty) {
    final legacyMap = legacyDbMapKeys[map];
    final legacyLayer = legacyDbLayerKeys[layerName];
    if (legacyMap != null || legacyLayer != null) {
      rs = db.select(
          'SELECT name, x, y, info FROM places WHERE map=? AND layer=? '
          'ORDER BY name',
          [legacyMap ?? map, legacyLayer ?? layerName]);
    }
  }
  if (rs.isEmpty) {
    final legacyMap = legacyDbMapKeys[map];
    final legacyLayer = legacyDbLayerKeysAlt[layerName];
    if (legacyMap != null && legacyLayer != null) {
      rs = db.select(
          'SELECT name, x, y, info FROM places WHERE map=? AND layer=? '
          'ORDER BY name',
          [legacyMap, legacyLayer]);
    }
  }
  return _pointCache[cacheKey] = rs
      .map((r) => NamedPoint(r['name'] as String, (r['x'] as num).toDouble(),
          (r['y'] as num).toDouble(), (r['info'] ?? '') as String))
      .toList();
}

/* the stations of the transports arrive one record per line in the
   source of the base ( lot 296 ): the same platform can travel
   several times, once per line, a few ten-thousandths of a degree
   apart, and the painter stacked its records on the same pixel ( the
   transfer ring of one on the plain dot of another, the bubble of
   the one hiding the bubble of the other ). The points closer than
   [maxSeparation] ( in the degrees of the base, x already carries
   the shrink of the projection ) merge into one record: the union
   of the line codes of their info fields, the name of the richest
   one ( the earliest on a tie ); the icon and the bubble then read
   the same codes, like the merged stations of the web site. The
   platform data itself keeps its duplicates, the merge answers at
   load time, whatever the age of the embedded base. */
List<NamedPoint> mergeStationPoints(List<NamedPoint> pts,
    {double maxSeparation = 0.0005}) {
  final order = List<int>.generate(pts.length, (i) => i)
    ..sort((a, b) {
      final byX = pts[a].x.compareTo(pts[b].x);
      return byX != 0 ? byX : a - b;
    });
  final alive = <int>[];
  for (final i in order) {
    final p = pts[i];
    var hit = -1;
    var best = maxSeparation * maxSeparation;
    for (var k = alive.length - 1; k >= 0; k--) {
      final q = pts[alive[k]];
      final dx = p.x - q.x;
      if (dx > maxSeparation) break;
      final dy = p.y - q.y;
      final d2 = dx * dx + dy * dy;
      if (d2 <= best) {
        best = d2;
        hit = alive[k];
      }
    }
    if (hit < 0) {
      alive.add(i);
      continue;
    }
    /* the union of the codes, the name of the richest record */
    final q = pts[hit];
    final codes = <String>[];
    for (final raw in '${q.info},${p.info}'.split(',')) {
      final c = raw.trim();
      if (c.isNotEmpty && !codes.contains(c)) codes.add(c);
    }
    final info = codes.join(',');
    final name = p.info.split(',').length > q.info.split(',').length
        ? p.name
        : q.name;
    pts[hit] = NamedPoint(name, q.x, q.y, info);
  }
  return [for (final i in alive) pts[i]];
}

/* the idle trim of the decoded caches ( lot 140 ): only the active
   screen keeps its decoded data, the maps and the languages the user
   left give their layers, their points and their conjugation tables
   back. The handles of the databases stay open, they weigh nothing,
   a revisited screen decodes again in its isolate, the visit costs
   a fraction of a second */
/// Gives the cached layers back to the machine, keeping [keepMap] and [keepLanguage] when given ( lot 140 ).
void trimCaches({String? keepMap, String? keepLanguage}) {
  if (keepMap == null) {
    _layerCache.clear();
    _pointCache.clear();
  } else {
    _layerCache.removeWhere((k, _) => !k.startsWith('$keepMap/'));
    _pointCache.removeWhere((k, _) => !k.startsWith('$keepMap/'));
  }
  _conjCache.removeWhere((k, _) => k != keepLanguage);
}

/* ---------------- countries ---------------- */

/// A country or territory of the ISO 3166-1 list: English name,
/// population, official languages, currencies, area in km2,
/// telephone calling codes and flag. Built by tools/build_countries.py
/// from Wikidata ( CC0 ) and the flag-icons collection ( MIT ).
/// One country of the world table ( code, name, languages, currencies, area, population ).
class Country {
  final String code;
  final String name;
  final int? population;
  final List<String> languages;
  final List<Map> currencies;
  final double? area;
  final List<String> callingCodes;
  final String? flagSvg;
  Country(this.code, this.name, this.population, this.languages,
      this.currencies, this.area, this.callingCodes, this.flagSvg);
}

/// Loads the country table of geo.db, ordered by English name.
/// Every country of the world table.
Future<List<Country>> countries() async {
  final db = await openAssetDb('geo.db');
  final rs = db.select('SELECT code, name, population, languages,'
      ' currencies, area, calling_codes, flag FROM countries'
      ' ORDER BY name');
  List<dynamic> jsonArray(String? v) =>
      (v == null || v.isEmpty) ? const [] : jsonDecode(v) as List<dynamic>;
  return rs.map((r) {
    final flag = (r['flag'] ?? '') as String;
    return Country(
      r['code'] as String,
      r['name'] as String,
      r['population'] as int?,
      [for (final v in jsonArray(r['languages'] as String?)) v as String],
      [
        for (final v in jsonArray(r['currencies'] as String?))
          Map.from(v as Map)
      ],
      (r['area'] as num?)?.toDouble(),
      [for (final v in jsonArray(r['calling_codes'] as String?)) v as String],
      flag.isEmpty ? null : flag,
    );
  }).toList();
}