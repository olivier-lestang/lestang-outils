/* The shared helpers of the perf campaign of the PDF scanner
   ( protocol docs/PROTOCOLE-PERF-SCANNER.md ): the constants of the
   harness rhythm, the strata of the manifest, the manifest itself
   and the deterministic draws ( P3, the verification sample ).
   Pure Dart, no Flutter: the harness runs with the plain `dart`
   CLI on both machines of the campaign ( section 5 ).
   SPDX-License-Identifier: MIT. */

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// The passes of the protocol ( section 4 ): P5 = three P2 runs
/// ( one cold, two hot ) in one invocation.
const List<String> kPasses = ['P0', 'P1', 'P2', 'P3', 'P4', 'P2b', 'P5'];

/// The rhythm of section 5: a lot never exceeds [kLotMaxS], it is
/// closed at [kLotStopS] so the overshoot of the last file keeps it
/// honest, and [kPauseS] separates the lots. A lot is never
/// interrupted.
const int kLotMaxS = 300;
const int kLotStopS = 240;
const int kPauseS = 30;

/// The warmup pass, rejected from the results ( section 5 ).
const int kWarmupS = 120;

/// P3 draws [kP3Files] files, at least [kP3Floor] per non-empty
/// stratum ( section 4 ).
const int kP3Files = 10000;
const int kP3Floor = 100;

/// The default shared seed: same seed on every machine or the
/// fixed draws ( P3, the verification sample ) are not
/// comparable.
const int kDefaultSeed = 20261206;

/// The strata of section 3: S1 < 10 Ko, S2 10-100 Ko, S3 100 Ko -
/// 1 Mo, S4 1-10 Mo, S5 > 10 Mo ( 1024-based bounds ).
const List<String> kStrata = ['S1', 'S2', 'S3', 'S4', 'S5'];

/// The stratum of one file by its size.
String stratumOf(int bytes) {
  if (bytes < 10 * 1024) return 'S1';
  if (bytes < 100 * 1024) return 'S2';
  if (bytes < 1024 * 1024) return 'S3';
  if (bytes < 10 * 1024 * 1024) return 'S4';
  return 'S5';
}

/// The number of files of each stratum.
Map<String, int> strataCounts(Iterable<int> sizes) {
  final out = <String, int>{};
  for (final b in sizes) {
    final s = stratumOf(b);
    out[s] = (out[s] ?? 0) + 1;
  }
  return out;
}

/// One file of the manifest. The manifest is the only truth of the
/// campaign ( section 3 ): the corpus itself is never committed.
class ManifestEntry {
  const ManifestEntry(this.relpath, this.bytes, this.sha256);
  final String relpath;
  final int bytes;
  final String sha256;
}

/// Reads the manifest of a corpus ( `manifest.json`, an array of
/// `{ "relpath", "bytes", "sha256" }` ), always returned sorted by
/// relpath so every machine walks it in the same order.
List<ManifestEntry> loadManifest(String corpusDir) {
  final f = File('$corpusDir/manifest.json');
  if (!f.existsSync()) {
    _fail('no manifest at $corpusDir/manifest.json: run '
        'make_manifest.dart first ( tools/perf/corpus/ACQUISITION.md )');
  }
  final dynamic decoded = jsonDecode(f.readAsStringSync());
  if (decoded is! List) {
    _fail('the manifest at $corpusDir/manifest.json is not a JSON array');
  }
  final out = <ManifestEntry>[];
  for (final dynamic e in decoded) {
    final m = e as Map<String, dynamic>;
    out.add(ManifestEntry(
      m['relpath'] as String,
      m['bytes'] as int,
      m['sha256'] as String,
    ));
  }
  out.sort((a, b) => a.relpath.compareTo(b.relpath));
  return out;
}

/// The sha256 of a file content, lowercase hex.
String sha256HexOf(List<int> bytes) => sha256.convert(bytes).toString();

/// The deterministic score of one file for a fixed draw: the first
/// 8 bytes of sha256( `<seed>:<relpath>` ) folded into one
/// integer ( the fold wraps around 2^63, it only serves the
/// ordering ). Same manifest + same seed = same draw on every
/// machine, whatever the enumeration order of the walker.
int shaScore(int seed, String relpath) {
  final d = sha256.convert(utf8.encode('$seed:$relpath')).bytes;
  var u = 0;
  for (var i = 0; i < 8; i++) {
    u = (u << 8) | d[i];
  }
  return u;
}

List<MapEntry<int, ManifestEntry>> _scored(
    List<ManifestEntry> list, int seed) {
  final out = <MapEntry<int, ManifestEntry>>[
    for (final e in list)
      MapEntry<int, ManifestEntry>(shaScore(seed, e.relpath), e),
  ]..sort((a, b) {
      final c = a.key.compareTo(b.key);
      return c != 0 ? c : a.value.relpath.compareTo(b.value.relpath);
    });
  return out;
}

/// The P3 draw ( section 4 ): [kP3Files] files of the manifest,
/// stratified S1-S5, proportional to the strata with a floor of
/// [kP3Floor] per non-empty stratum, then re-balanced
/// deterministically ( the largest strata move first, they absorb
/// the residue ). Drawn once, reused as is on every machine.
List<ManifestEntry> drawP3(List<ManifestEntry> manifest, int seed) {
  final byStratum = <String, List<ManifestEntry>>{};
  for (final e in manifest) {
    byStratum.putIfAbsent(stratumOf(e.bytes), () => <ManifestEntry>[]).add(e);
  }
  final alloc = <String, int>{};
  var sum = 0;
  for (final s in kStrata) {
    final c = byStratum[s]?.length ?? 0;
    if (c == 0) {
      alloc[s] = 0;
      continue;
    }
    var a = (c * kP3Files / manifest.length).round();
    if (a < kP3Floor) a = kP3Floor;
    if (a > c) a = c;
    alloc[s] = a;
    sum += a;
  }
  // trim the overflow: the largest allocations give back one file
  // at a time, never below their floor.
  while (sum > kP3Files) {
    final order = kStrata.toList()
      ..sort((a, b) => (alloc[b] ?? 0).compareTo(alloc[a] ?? 0));
    var moved = false;
    for (final s in order) {
      final a = alloc[s] ?? 0;
      final c = byStratum[s]?.length ?? 0;
      final floor = c < kP3Floor ? c : kP3Floor;
      if (a > floor) {
        alloc[s] = a - 1;
        sum--;
        moved = true;
        break;
      }
    }
    if (!moved) break;
  }
  // fill the residue: the strata with room take more, largest
  // first, the corpus may be smaller than the quota.
  if (sum < kP3Files) {
    final order = kStrata.toList()
      ..sort((a, b) =>
          (byStratum[b]?.length ?? 0).compareTo(byStratum[a]?.length ?? 0));
    var need = kP3Files - sum;
    for (final s in order) {
      if (need <= 0) break;
      final c = byStratum[s]?.length ?? 0;
      final room = c - (alloc[s] ?? 0);
      final take = room < need ? room : need;
      if (take > 0) {
        alloc[s] = (alloc[s] ?? 0) + take;
        need -= take;
      }
    }
  }
  final out = <ManifestEntry>[];
  for (final s in kStrata) {
    final list = byStratum[s];
    final take = alloc[s] ?? 0;
    if (list == null || take == 0) continue;
    final scored = _scored(list, seed);
    out.addAll(take < scored.length
        ? scored.sublist(0, take).map((e) => e.value)
        : scored.map((e) => e.value));
  }
  out.sort((a, b) => a.relpath.compareTo(b.relpath));
  return out;
}

/// A seeded sample of [n] files for the per-machine verification
/// of the copy ( section 3 ): sha256 of the sample + total of the
/// sizes. Deterministic, like every draw of the campaign.
List<ManifestEntry> drawSample(List<ManifestEntry> manifest, int seed, int n) {
  if (n >= manifest.length) return manifest.toList();
  final scored = _scored(manifest, seed);
  final out = <ManifestEntry>[
    for (var i = 0; i < n; i++) scored[i].value,
  ];
  out.sort((a, b) => a.relpath.compareTo(b.relpath));
  return out;
}

/// The percentile [q] ( 0..1, nearest rank ) of a list of integer
/// microsecond durations. Returns 0 when the list is empty.
int percentileOf(List<int> values, double q) {
  if (values.isEmpty) return 0;
  final s = values.toList()..sort();
  var i = (s.length * q).ceil() - 1;
  if (i < 0) i = 0;
  if (i >= s.length) i = s.length - 1;
  return s[i];
}

Never _fail(String message) {
  stderr.writeln(message);
  exit(2);
}
