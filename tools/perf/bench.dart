/* The bench of the perf campaign of the PDF scanner
   ( protocol docs/PROTOCOLE-PERF-SCANNER.md ): one pass per
   invocation ( --corpus --passe P0|P1|P2|P3|P4|P2b|P5 --out ),
   calling the EXACT scanner of the repo ( scanDocInfo + riskOf of
   lib/features/pdf_docinfo/domain/doc_info.dart ), in a dedicated
   Isolate, in lots of at most 300 s separated by 30 s pauses,
   with the RAM sampled by ProcessInfo.currentRss, and one JSON per
   ( machine, pass ) in the shape of annexe A.
   The raw text handed to scanDocInfo is the text of the app
   worker: the file bytes read as latin1 plus the inflated
   streams. P2b scans the structural skeleton ( the file text minus
   the stream contents, the text R2 would scan ): the measurable
   proxy of R2 today, through the same scanDocInfo.
   SPDX-License-Identifier: MIT. */

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import '../../lib/features/pdf_docinfo/domain/doc_info.dart';
import 'perf_common.dart';

double _r2(num x) => (x * 100).round() / 100;

Never _fail(String message) {
  stderr.writeln(message);
  exit(2);
}

class _Args {
  final Map<String, String> _v = <String, String>{};

  static _Args parse(List<String> argv) {
    final a = _Args();
    for (var i = 0; i < argv.length; i += 2) {
      final k = argv[i];
      if (!k.startsWith('--') || i + 1 >= argv.length) {
        _fail('bad argument "$k": the bench takes --key value pairs '
            '( see tools/perf/README.md )');
      }
      // An empty value ( the shell harnesses pass the machine
      // options unconditionally ) is read as absent.
      if (argv[i + 1].isNotEmpty) a._v[k.substring(2)] = argv[i + 1];
    }
    return a;
  }

  String? operator [](String k) => _v[k];
}

/// One stream segment of a PDF: the content lives in
/// [start, end) of the original bytes ( the latin1 text has one
/// code unit per byte, so the indices are the same ), [flate]
/// tells whether the dictionary asked for zlib.
class _Seg {
  const _Seg(this.start, this.end, this.flate);
  final int start;
  final int end;
  final bool flate;
}

/// Walks the latin1 text of a PDF and returns the stream segments
/// in order: the keyword 'stream' preceded by a whitespace ( this
/// skips the 'stream' inside 'endstream' ), the content up to the
/// /Length of the dictionary when it parses ( which resists a
/// binary content holding the word 'endstream' by accident ), else
/// up to the next 'endstream'.
List<_Seg> _streamSegments(String raw) {
  const ws = <int>[9, 10, 12, 13, 32, 0];
  final segs = <_Seg>[];
  final n = raw.length;
  var pos = 0;
  while (true) {
    final s = raw.indexOf('stream', pos);
    if (s < 0) break;
    pos = s + 6;
    if (s > 0 && !ws.contains(raw.codeUnitAt(s - 1))) continue;
    var cs = s + 6;
    if (cs < n && raw.codeUnitAt(cs) == 13) cs++;
    if (cs < n && raw.codeUnitAt(cs) == 10) cs++;
    if (cs >= n) break;
    final b1 = raw.lastIndexOf('endobj', s);
    final b2 = raw.lastIndexOf('endstream', s);
    final b3 = raw.lastIndexOf('startxref', s);
    var d = 0;
    if (b1 >= 0 && b1 + 6 > d) d = b1 + 6;
    if (b2 >= 0 && b2 + 9 > d) d = b2 + 9;
    if (b3 >= 0 && b3 + 9 > d) d = b3 + 9;
    if (d > s) d = s;
    final dict = raw.substring(d, s);
    var ce = -1;
    final lm = RegExp(r'/Length\s+(\d+)').firstMatch(dict);
    if (lm != null) {
      final len = int.tryParse(lm.group(1)!);
      if (len != null && len >= 0 && cs + len <= n) ce = cs + len;
    }
    if (ce < 0) {
      final e = raw.indexOf('endstream', cs);
      if (e < 0) break;
      ce = e;
    }
    segs.add(_Seg(cs, ce, dict.contains('/FlateDecode')));
    pos = ce;
  }
  return segs;
}

/// The raw text of the app worker: the file as latin1 plus the
/// inflated streams. A broken stream is tolerated ( the scanner of
/// the app is as forgiving ).
String _fullRaw(String raw, List<int> bytes, List<_Seg> segs) {
  if (segs.isEmpty) return raw;
  final buf = StringBuffer(raw);
  for (final seg in segs) {
    if (!seg.flate) continue;
    try {
      buf.write(latin1.decode(zlib.decode(bytes.sublist(seg.start, seg.end))));
    } on Object {
      /* broken stream: tolerated */
    }
  }
  return buf.toString();
}

/// The structural skeleton of a file: the latin1 text with the
/// stream contents excised. A marker that lives here is
/// structural; a marker that lives only in the raw text is noise
/// of the compressed streams ( the logic of the pdf.js v2
/// classifier of the previous campaign ).
String _skeleton(String raw, List<_Seg> segs) {
  if (segs.isEmpty) return raw;
  final buf = StringBuffer();
  var pos = 0;
  for (final seg in segs) {
    if (seg.start < pos) continue;
    buf.write(raw.substring(pos, seg.start));
    pos = seg.end > seg.start ? seg.end : seg.start;
  }
  if (pos < raw.length) buf.write(raw.substring(pos));
  return buf.toString();
}

/// Lists the PDF files below a root, deterministic order, with
/// their sizes. [skipStressPrefix] excludes the stress subtree of
/// the corpus ( P0 lists the manifest tree, the stress sample
/// lives outside the manifest, section 3 ).
(List<String>, List<int>) _walk(String root, bool skipStressPrefix) {
  final paths = <String>[];
  final sizes = <int>[];
  final dir = Directory(root);
  if (!dir.existsSync()) return (paths, sizes);
  final norm = root.replaceAll('\\', '/');
  final skip = '$norm/stress/';
  for (final e in dir.listSync(recursive: true)) {
    if (e is! File) continue;
    final p = e.path.replaceAll('\\', '/');
    if (!p.toLowerCase().endsWith('.pdf')) continue;
    if (skipStressPrefix && p.startsWith(skip)) continue;
    try {
      sizes.add(e.statSync().size);
      paths.add(p);
    } on Object {
      /* unreadable entry: skipped */
    }
  }
  final order = <int>[
    for (var i = 0; i < paths.length; i++) i,
  ]..sort((a, b) => paths[a].compareTo(paths[b]));
  return (
    <String>[for (final i in order) paths[i]],
    <int>[for (final i in order) sizes[i]],
  );
}

// ----------------------------------------------------------------
// The worker isolate: the whole measured work happens here, one
// core, like the scan of the app ( the campaign has measured
// CPU/wall = 1.00, the Isolate is its translation ). The main
// isolate only samples the RSS and writes the JSON.
// ----------------------------------------------------------------

Future<void> _worker(Map<String, Object?> cfg) async {
  final port = cfg['port'] as SendPort;
  try {
    await _runWorker(cfg, port);
  } catch (e, st) {
    port.send({'type': 'worker-error', 'error': '$e', 'stack': '$st'});
  }
}

Future<void> _runWorker(Map<String, Object?> cfg, SendPort port) async {
  final passe = cfg['passe'] as String;
  final corpusDir = (cfg['corpusDir'] as String).replaceAll('\\', '/');
  final stressDir = '$corpusDir/stress';
  final errors = <String>[];

  // The plan of the pass. P0 walks the corpus itself, P4 lives
  // outside the manifest ( section 3 ), the others follow the
  // manifest order.
  var paths = (cfg['paths'] as List<dynamic>).cast<String>().toList();
  var sizes = (cfg['sizes'] as List<dynamic>).cast<int>().toList();
  var strata = (cfg['strata'] as List<dynamic>).cast<String>().toList();
  if (passe == 'P0') {
    final (ps, sz) = _walk(corpusDir, true);
    paths = ps;
    sizes = sz;
    strata = <String>[for (final b in sz) stratumOf(b)];
    if (paths.isEmpty) {
      port.send(<String, Object?>{
        'type': 'worker-error',
        'error': 'no pdf under $corpusDir ( the stress tree is not '
            'part of P0, see tools/perf/corpus/ACQUISITION.md )',
      });
      return;
    }
  }
  if (passe == 'P4') {
    final (ps, sz) = _walk(stressDir, false);
    paths = ps;
    sizes = sz;
    strata = <String>[for (final b in sz) stratumOf(b)];
    if (paths.isEmpty) {
      port.send(<String, Object?>{
        'type': 'worker-error',
        'error': 'no stress file under $stressDir ( 10 to 20 sain '
            'PDF of 30 to 100 MB, see tools/perf/corpus/ACQUISITION.md )',
      });
      return;
    }
  }

  // The warmup pass of section 5, rejected from the results. P5
  // skips it: its run 1 must stay cold, a generic warmup would
  // erase the very signal the pass measures.
  if (cfg['warmup'] == true) {
    await _warmup(port, passe, corpusDir, paths);
    await Future<void>.delayed(const Duration(seconds: kPauseS));
  }
  port.send({'type': 'measure-start'});

  final runCount = passe == 'P5' ? 3 : 1;
  final runs = <Map<String, Object?>>[];
  for (var r = 0; r < runCount; r++) {
    port.send({'type': 'run-start', 'index': r});
    final Map<String, Object?> m;
    switch (passe) {
      case 'P0':
        m = await _p0Run(corpusDir);
        break;
      case 'P1':
        m = await _lotRun(port, r, paths, sizes, strata, errors, _opP1, false);
        break;
      case 'P2b':
        m = await _lotRun(port, r, paths, sizes, strata, errors, _opP2b, false);
        break;
      case 'P4':
        m = await _p4Run(port, stressDir, paths, sizes, strata, errors);
        break;
      default: // P2, P3, P5: the complete scan, verdicts counted
        m = await _lotRun(port, r, paths, sizes, strata, errors, _opScan, true);
        break;
    }
    m['index'] = r;
    m['label'] = r == 0 ? 'cold' : 'warm';
    port.send({'type': 'run-done', 'index': r, 'metrics': m});
    runs.add(m);
  }

  Object? drift;
  if (passe == 'P5') {
    final f1 = (runs[0]['throughput_fs'] as num?) ?? 0;
    final f3 = (runs[2]['throughput_fs'] as num?) ?? 0;
    drift = f1 > 0 ? _r2((f1 - f3) / f1 * 100) : null;
  }
  port.send(<String, Object?>{
    'type': 'pass-done',
    'runs': runs,
    'drift_pct': drift,
    'error_files': errors,
  });
}

Future<void> _warmup(
    SendPort port, String passe, String corpusDir, List<String> paths) async {
  port.send({'type': 'log', 'text': 'warmup: $kWarmupS s, rejected'});
  final budget = const Duration(seconds: kWarmupS);
  final sw = Stopwatch()..start();
  if (passe == 'P0') {
    while (sw.elapsed < budget) {
      _walk(corpusDir, true);
    }
    port.send({'type': 'log', 'text': 'warmup done'});
    return;
  }
  if (paths.isEmpty) return;
  var i = 0;
  while (sw.elapsed < budget) {
    final p = paths[i % paths.length];
    i++;
    try {
      final b = File(p).readAsBytesSync();
      if (passe == 'P1') continue;
      final raw = latin1.decode(b);
      final segs = _streamSegments(raw);
      if (passe == 'P2b') {
        scanDocInfo(_skeleton(raw, segs));
      } else {
        scanDocInfo(_fullRaw(raw, b, segs));
      }
    } on Object {
      /* warmup tolerates everything */
    }
  }
  port.send({'type': 'log', 'text': 'warmup done'});
}

/// What one measured file does: the prepare time ( read and
/// build the text ), the scan time ( scanDocInfo + riskOf, the
/// pure scanner of the repo, nothing else inside the chrono ),
/// the verdict and the info behind it.
class _OpResult {
  const _OpResult(this.prepareUs, this.scanUs, this.risk, this.info);
  final int prepareUs;
  final int scanUs;
  final DocRisk risk;
  final DocInfo info;
}

_OpResult _opP1(String path) {
  final sw = Stopwatch()..start();
  File(path).readAsBytesSync();
  sw.stop();
  return _OpResult(sw.elapsedMicroseconds, 0, DocRisk.none, const DocInfo());
}

_OpResult _opP2b(String path) {
  final p = Stopwatch()..start();
  final b = File(path).readAsBytesSync();
  final raw = latin1.decode(b);
  final skel = _skeleton(raw, _streamSegments(raw));
  p.stop();
  final s = Stopwatch()..start();
  final info = scanDocInfo(skel);
  final risk = riskOf(info);
  s.stop();
  return _OpResult(p.elapsedMicroseconds, s.elapsedMicroseconds, risk, info);
}

_OpResult _opScan(String path) {
  final p = Stopwatch()..start();
  final b = File(path).readAsBytesSync();
  final raw = latin1.decode(b);
  final segs = _streamSegments(raw);
  final full = _fullRaw(raw, b, segs);
  p.stop();
  final s = Stopwatch()..start();
  final info = scanDocInfo(full);
  final risk = riskOf(info);
  s.stop();
  return _OpResult(p.elapsedMicroseconds, s.elapsedMicroseconds, risk, info);
}

/// The generic lot loop of every per-file pass ( P1, P2, P3, P2b,
/// P5 ): one core, lots closed at [kLotStopS] and never
/// interrupted, 30 s pauses between lots, the durations exclude
/// the pauses and the warmup. [classifyNoise] builds the skeleton
/// of the alerted files to locate their markers ( section 6 ),
/// outside both chronos.
Future<Map<String, Object?>> _lotRun(
    SendPort port,
    int run,
    List<String> paths,
    List<int> sizes,
    List<String> strata,
    List<String> errors,
    _OpResult Function(String) op,
    bool classifyNoise) async {
  final verdicts = <String, int>{'none': 0, 'low': 0, 'high': 0};
  final noise = <String, int>{'structural': 0, 'in_streams': 0};
  final noiseByStratum = <String, Map<String, int>>{};
  final byStratum = <String, List<int>>{};
  final times = <int>[];
  var files = 0;
  var bytes = 0;
  var scanUs = 0;
  var prepareUs = 0;
  var filesWithStreamNoise = 0;
  var lots = 1;
  const budget = Duration(seconds: kLotStopS);
  final runSw = Stopwatch()..start();
  final lotSw = Stopwatch()..start();
  var lastProgressUs = 0;

  for (var i = 0; i < paths.length; i++) {
    var ok = false;
    var res = const _OpResult(0, 0, DocRisk.none, DocInfo());
    try {
      res = op(paths[i]);
      ok = true;
    } catch (e) {
      if (errors.length < 100) errors.add('${paths[i]}: $e');
    }
    files++;
    bytes += sizes[i];
    if (ok) {
      times.add(res.scanUs);
      scanUs += res.scanUs;
      prepareUs += res.prepareUs;
      byStratum.putIfAbsent(strata[i], () => <int>[]).add(res.scanUs);
      verdicts[res.risk.name] = (verdicts[res.risk.name] ?? 0) + 1;
      if (classifyNoise && res.risk != DocRisk.none) {
        final b = File(paths[i]).readAsBytesSync();
        final raw = latin1.decode(b);
        final skel = _skeleton(raw, _streamSegments(raw));
        var anyStream = false;
        void mark(List<String> markers) {
          var structural = false;
          for (final mk in markers) {
            if (skel.contains(mk)) {
              structural = true;
              break;
            }
          }
          final key = structural ? 'structural' : 'in_streams';
          noise[key] = (noise[key] ?? 0) + 1;
          final st = noiseByStratum.putIfAbsent(
              strata[i], () => <String, int>{'structural': 0, 'in_streams': 0});
          st[key] = (st[key] ?? 0) + 1;
          if (!structural) anyStream = true;
        }
        if (res.info.encrypted) mark(const ['/Encrypt']);
        if (res.info.javascript) mark(const ['/JS', '/JavaScript']);
        if (res.info.openAction) mark(const ['/OpenAction', '/AA']);
        if (res.info.signature) mark(const ['/ByteRange', '/Sig']);
        if (anyStream) filesWithStreamNoise++;
      }
    }
    if (i < paths.length - 1 && lotSw.elapsed >= budget) {
      lotSw.stop();
      runSw.stop();
      port.send(<String, Object?>{
        'type': 'lot-done',
        'run': run,
        'lot': lots,
        'files': files,
      });
      await Future<void>.delayed(const Duration(seconds: kPauseS));
      lots++;
      lastProgressUs = 0;
      lotSw.reset();
      runSw.start();
      lotSw.start();
      continue;
    }
    final nowUs = lotSw.elapsedMicroseconds;
    if (nowUs - lastProgressUs >= 30 * 1000 * 1000) {
      lastProgressUs = nowUs;
      final s = runSw.elapsedMicroseconds / 1e6;
      port.send(<String, Object?>{
        'type': 'progress',
        'run': run,
        'files': files,
        'elapsed_s': _r2(s),
        'fs': _r2(files / s),
      });
    }
  }
  runSw.stop();
  lotSw.stop();
  var d = runSw.elapsedMicroseconds / 1e6;
  if (d <= 0) d = 1e-9;

  final medStratum = <String, int>{};
  final pctStratum = <String, Map<String, int>>{};
  for (final s in kStrata) {
    final l = byStratum[s];
    if (l == null || l.isEmpty) continue;
    medStratum[s] = percentileOf(l, 0.5);
    pctStratum[s] = <String, int>{
      'p50': percentileOf(l, 0.5),
      'p95': percentileOf(l, 0.95),
      'p99': percentileOf(l, 0.99),
    };
  }
  return <String, Object?>{
    'files': files,
    'bytes': bytes,
    'duration_s': _r2(d),
    'throughput_fs': _r2(files / d),
    'throughput_mbs': _r2(bytes / 1e6 / d),
    'scan_s': _r2(scanUs / 1e6),
    'prepare_s': _r2(prepareUs / 1e6),
    'percentiles_us': <String, int>{
      'p50': percentileOf(times, 0.5),
      'p95': percentileOf(times, 0.95),
      'p99': percentileOf(times, 0.99),
    },
    'by_stratum_us': medStratum,
    'percentiles_by_stratum_us': pctStratum,
    'verdicts': verdicts,
    'noise_alerts': classifyNoise ? noise : null,
    'noise_by_stratum': classifyNoise ? noiseByStratum : null,
    'files_with_stream_noise': classifyNoise ? filesWithStreamNoise : null,
    'strata': strataCounts(sizes),
    'lots': lots,
  };
}

/// P0: the plain traversal of the corpus tree ( one lot, the
/// walk takes 1-2 min, under the lot budget ).
Future<Map<String, Object?>> _p0Run(String corpusDir) async {
  final sw = Stopwatch()..start();
  final (paths, sizes) = _walk(corpusDir, true);
  sw.stop();
  var d = sw.elapsedMicroseconds / 1e6;
  if (d <= 0) d = 1e-9;
  var bytes = 0;
  for (final s in sizes) {
    bytes += s;
  }
  return <String, Object?>{
    'files': paths.length,
    'bytes': bytes,
    'duration_s': _r2(d),
    'throughput_fs': _r2(paths.length / d),
    'throughput_mbs': _r2(bytes / 1e6 / d),
    'percentiles_us': null,
    'by_stratum_us': null,
    'verdicts': null,
    'noise_alerts': null,
    'strata': strataCounts(sizes),
    'lots': 1,
  };
}

/// P4: the stress sample, 10 to 20 files of 30 to 100 MB, one
/// file per lot so each one gets its own RAM attribution ( the
/// main isolate samples the RSS between the file-start and
/// file-done messages ).
Future<Map<String, Object?>> _p4Run(
    SendPort port,
    String stressDir,
    List<String> paths,
    List<int> sizes,
    List<String> strata,
    List<String> errors) async {
  final verdicts = <String, int>{'none': 0, 'low': 0, 'high': 0};
  final times = <int>[];
  final stress = <Map<String, Object?>>[];
  final byStratum = <String, List<int>>{};
  var bytes = 0;
  var scanUs = 0;
  var prepareUs = 0;
  final runSw = Stopwatch()..start();
  for (var i = 0; i < paths.length; i++) {
    final rel = paths[i].substring(stressDir.length + 1);
    port.send(<String, Object?>{
      'type': 'file-start',
      'relpath': rel,
      'bytes': sizes[i],
    });
    var res = const _OpResult(0, 0, DocRisk.none, DocInfo());
    var ok = false;
    try {
      res = _opScan(paths[i]);
      ok = true;
    } catch (e) {
      if (errors.length < 100) errors.add('${paths[i]}: $e');
    }
    port.send(<String, Object?>{
      'type': 'file-done',
      'relpath': rel,
    });
    bytes += sizes[i];
    if (ok) {
      times.add(res.scanUs);
      scanUs += res.scanUs;
      prepareUs += res.prepareUs;
      byStratum.putIfAbsent(strata[i], () => <int>[]).add(res.scanUs);
      verdicts[res.risk.name] = (verdicts[res.risk.name] ?? 0) + 1;
      stress.add(<String, Object?>{
        'relpath': rel,
        'bytes': sizes[i],
        'prepare_ms': _r2(res.prepareUs / 1000),
        'scan_ms': _r2(res.scanUs / 1000),
      });
    }
    if (i < paths.length - 1) {
      runSw.stop();
      port.send(<String, Object?>{
        'type': 'lot-done',
        'run': 0,
        'lot': i + 1,
        'files': i + 1,
      });
      await Future<void>.delayed(const Duration(seconds: kPauseS));
      runSw.start();
    }
  }
  runSw.stop();
  var d = runSw.elapsedMicroseconds / 1e6;
  if (d <= 0) d = 1e-9;
  final medStratum = <String, int>{};
  for (final s in kStrata) {
    final l = byStratum[s];
    if (l == null || l.isEmpty) continue;
    medStratum[s] = percentileOf(l, 0.5);
  }
  return <String, Object?>{
    'files': paths.length,
    'bytes': bytes,
    'duration_s': _r2(d),
    'throughput_fs': _r2(paths.length / d),
    'throughput_mbs': _r2(bytes / 1e6 / d),
    'scan_s': _r2(scanUs / 1e6),
    'prepare_s': _r2(prepareUs / 1e6),
    'percentiles_us': <String, int>{
      'p50': percentileOf(times, 0.5),
      'p95': percentileOf(times, 0.95),
      'p99': percentileOf(times, 0.99),
    },
    'by_stratum_us': medStratum,
    'verdicts': verdicts,
    'noise_alerts': null,
    'stress_files': stress,
    'strata': strataCounts(sizes),
    'lots': paths.length,
  };
}

// ----------------------------------------------------------------
// The main isolate: the plan, the machine block, the RSS sampler
// and the JSON of annexe A.
// ----------------------------------------------------------------

String _pubspecVersion(Directory repo) {
  try {
    for (final line in File('${repo.path}/pubspec.yaml').readAsLinesSync()) {
      final m = RegExp(r'^version:\s*(\S+)\s*$').firstMatch(line);
      if (m != null) return m.group(1)!;
    }
  } on Object {
    /* reported as unknown */
  }
  return 'unknown';
}

String _gitCommit(Directory repo) {
  final git = '${repo.path.replaceAll('\\', '/')}/.git';
  try {
    var head = File('$git/HEAD').readAsStringSync().trim();
    if (head.startsWith('ref:')) {
      final ref = head.substring(4).trim();
      final f = File('$git/$ref');
      if (f.existsSync()) {
        head = f.readAsStringSync().trim();
      } else {
        final packed = File('$git/packed-refs');
        if (packed.existsSync()) {
          head = '';
          for (final line in packed.readAsLinesSync()) {
            if (line.endsWith(' $ref')) {
              head = line.split(' ')[0];
              break;
            }
          }
        }
      }
    }
    if (head.length >= 8) return head.substring(0, 8);
    if (head.isNotEmpty) return head;
  } on Object {
    /* reported as unknown */
  }
  return 'unknown';
}

Future<void> main(List<String> argv) async {
  final args = _Args.parse(argv);
  final passe =
      (args['passe'] ?? _fail('--passe is required ( P0 P1 P2 P3 P4 P2b P5 )'))
          .toUpperCase();
  if (!kPasses.contains(passe)) _fail('unknown pass $passe');
  var corpus = args['corpus'] ??
      _fail('--corpus is required ( the folder of manifest.json, pdfs/ and '
          'stress/, see tools/perf/corpus/ACQUISITION.md )');
  if (corpus.endsWith('/') || corpus.endsWith('\\')) {
    corpus = corpus.substring(0, corpus.length - 1);
  }
  final out = args['out'] ??
      _fail('--out is required ( tools/perf/results/<machine>_<passe>.json )');
  final repo = Directory(args['repo'] ?? '.');
  final seedStr = args['seed'] ?? '$kDefaultSeed';
  final seed = int.tryParse(seedStr);
  if (seed == null) _fail('bad --seed: $seedStr');
  final ramStr = args['ram'];
  int? ram;
  if (ramStr != null) {
    ram = int.tryParse(ramStr);
    if (ram == null) _fail('bad --ram: $ramStr');
  }
  // P5 measures the cold-to-hot drift: no generic warmup, its run
  // 1 must stay the cold one ( section 4 ).
  final warmup = passe != 'P5';

  // The plan: the manifest order for P1, P2, P3, P2b and P5, the
  // fixed P3 draw ( same seed everywhere ), P0 and P4 walk.
  final paths = <String>[];
  final sizes = <int>[];
  final strata = <String>[];
  if (passe != 'P0' && passe != 'P4') {
    final manifest = loadManifest(corpus);
    final entries = passe == 'P3' ? drawP3(manifest, seed) : manifest;
    var missing = 0;
    var firstMissing = '';
    for (final e in entries) {
      final p = '$corpus/${e.relpath}';
      if (!File(p).existsSync()) {
        missing++;
        if (firstMissing.isEmpty) firstMissing = p;
      }
      paths.add(p);
      sizes.add(e.bytes);
      strata.add(stratumOf(e.bytes));
    }
    if (missing > 0) {
      _fail('$missing file(s) of the manifest are missing on this machine '
          '( first: $firstMissing ): the copy of the corpus is incomplete, '
          'see tools/perf/corpus/ACQUISITION.md');
    }
  }

  final machine = <String, Object?>{
    'id': args['machine'] ?? Platform.localHostname,
    'model': args['model'] ?? '',
    'os': Platform.operatingSystem,
    'ram_gb': ram,
    'vm': args['vm'],
    'build': _pubspecVersion(repo),
    'commit': _gitCommit(repo),
  };
  stdout.writeln('bench: pass $passe, machine ${machine['id']} '
      '( commit ${machine['commit']}, build ${machine['build']} )');
  stdout.writeln('corpus: $corpus, ${paths.length} files');
  stdout.writeln('rhythm: lots <= ${kLotStopS}s + pause ${kPauseS}s, '
      'warmup ${warmup ? kWarmupS : 0}s, seed $seed');

  final rp = ReceivePort();
  final cfg = <String, Object?>{
    'port': rp.sendPort,
    'passe': passe,
    'corpusDir': corpus,
    'paths': paths,
    'sizes': sizes,
    'strata': strata,
    'warmup': warmup,
  };
  await Isolate.spawn(_worker, cfg);

  // The RSS sampler of section 5: ProcessInfo.currentRss every
  // 100 ms in this isolate, while the worker scans synchronously.
  final rssBase = ProcessInfo.currentRss;
  var sampling = false;
  var peak = 0;
  var runPeak = 0;
  var currentFile = '';
  final runPeaks = <int, int>{};
  final filePeaks = <String, int>{};
  final wall = Stopwatch()..start();
  Timer? sampler;
  sampler = Timer.periodic(const Duration(milliseconds: 100), (Timer _) {
    final rss = ProcessInfo.currentRss;
    if (!sampling) return;
    if (rss > peak) peak = rss;
    if (rss > runPeak) runPeak = rss;
    if (currentFile.isNotEmpty) {
      final old = filePeaks[currentFile];
      if (old == null || rss > old) filePeaks[currentFile] = rss;
    }
  });

  var exitCodeDone = false;
  rp.listen((dynamic message) {
    if (exitCodeDone) return;
    final m = message as Map<String, Object?>;
    switch (m['type'] as String) {
      case 'log':
        stdout.writeln(m['text'] as String);
        break;
      case 'measure-start':
        sampling = true;
        peak = 0;
        runPeak = 0;
        break;
      case 'run-start':
        runPeak = 0;
        currentFile = '';
        break;
      case 'file-start':
        currentFile = m['relpath'] as String? ?? '';
        break;
      case 'file-done':
        currentFile = '';
        break;
      case 'progress':
        stdout.writeln('  ... ${m['files']} files, ${m['elapsed_s']} s, '
            '${m['fs']} files/s');
        break;
      case 'lot-done':
        stdout.writeln('  lot ${m['lot']} closed at ${m['files']} files, '
            'pause ${kPauseS}s');
        break;
      case 'run-done':
        runPeaks[m['index'] as int] = runPeak;
        break;
      case 'pass-done':
        exitCodeDone = true;
        sampler?.cancel();
        _writeJson(
          out: out,
          message: m,
          machine: machine,
          passe: passe,
          seed: seed,
          warmup: warmup,
          wall: wall,
          peak: peak,
          runPeaks: runPeaks,
          filePeaks: filePeaks,
          rssBase: rssBase,
        );
        break;
      case 'worker-error':
        exitCodeDone = true;
        sampler?.cancel();
        stderr.writeln('worker failed: ${m['error']}');
        exit(1);
    }
  });
}

void _writeJson({
  required String out,
  required Map<String, Object?> message,
  required Map<String, Object?> machine,
  required String passe,
  required int seed,
  required bool warmup,
  required Stopwatch wall,
  required int peak,
  required Map<int, int> runPeaks,
  required Map<String, int> filePeaks,
  required int rssBase,
}) {
  final rawRuns = message['runs'] as List<dynamic>;
  final runs = <Map<String, Object?>>[];
  for (var i = 0; i < rawRuns.length; i++) {
    final rm = Map<String, Object?>.from(rawRuns[i] as Map);
    rm['peak_rss_mb'] = _r2((runPeaks[i] ?? 0) / 1e6);
    runs.add(rm);
  }
  // P4: the sampled RSS of each file joins its record, with the
  // RAM-to-size ratio of section 6 ( 10-12x expected without R7 ).
  final stress = runs[0]['stress_files'];
  if (stress is List) {
    for (final dynamic sf in stress) {
      final f = sf as Map<String, Object?>;
      final rel = f['relpath'] as String? ?? '';
      final pk = filePeaks[rel] ?? 0;
      f['peak_rss_mb'] = _r2(pk / 1e6);
      final b = (f['bytes'] as num?) ?? 0;
      f['rss_to_bytes'] = b > 0 ? _r2(pk / b) : null;
    }
  }
  final errorFiles =
      (message['error_files'] as List<dynamic>? ?? const <dynamic>[])
          .cast<String>();

  final json = <String, Object?>{
    'machine': machine,
    'passe': passe,
    'seed': passe == 'P3' ? seed : null,
    'warmup_s': warmup ? kWarmupS : 0,
    'wall_s': _r2(wall.elapsedMicroseconds / 1e6),
  };
  final r0 = runs[0];
  if (runs.length == 1) {
    json['files'] = r0['files'];
    json['bytes'] = r0['bytes'];
    json['duration_s'] = r0['duration_s'];
    json['throughput_fs'] = r0['throughput_fs'];
    json['throughput_mbs'] = r0['throughput_mbs'];
    json['percentiles_us'] = r0['percentiles_us'];
    json['by_stratum_us'] = r0['by_stratum_us'];
    json['peak_rss_mb'] = r0['peak_rss_mb'];
    json['verdicts'] = r0['verdicts'];
    json['noise_alerts'] = r0['noise_alerts'];
    for (final k in const [
      'scan_s',
      'prepare_s',
      'percentiles_by_stratum_us',
      'noise_by_stratum',
      'files_with_stream_noise',
      'stress_files',
      'strata',
      'lots',
    ]) {
      final v = r0[k];
      if (v != null) json[k] = v;
    }
  } else {
    // P5: three P2 runs, the drift between run 1 and run 3 is
    // the signal of section 6. The top level aggregates ( files
    // and bytes are one traversal, duration is the total ); the
    // runs array holds the detail of each repetition.
    var dur = 0.0;
    var files = 0;
    var bytes = 0;
    final verdicts = <String, int>{'none': 0, 'low': 0, 'high': 0};
    final noise = <String, int>{'structural': 0, 'in_streams': 0};
    for (final r in runs) {
      dur += ((r['duration_s'] as num?) ?? 0).toDouble();
      files = ((r['files'] as num?) ?? 0).toInt();
      bytes = ((r['bytes'] as num?) ?? 0).toInt();
      final v = r['verdicts'] as Map<String, dynamic>? ??
          const <String, dynamic>{};
      for (final k in const ['none', 'low', 'high']) {
        verdicts[k] = (verdicts[k] ?? 0) + ((v[k] as num?) ?? 0).toInt();
      }
      final na = r['noise_alerts'] as Map<String, dynamic>? ??
          const <String, dynamic>{};
      for (final k in const ['structural', 'in_streams']) {
        noise[k] = (noise[k] ?? 0) + ((na[k] as num?) ?? 0).toInt();
      }
    }
    json['files'] = files;
    json['bytes'] = bytes;
    json['duration_s'] = _r2(dur);
    json['throughput_fs'] = _r2(files * runs.length / dur);
    json['throughput_mbs'] = _r2(bytes * runs.length / 1e6 / dur);
    json['percentiles_us'] = null;
    json['by_stratum_us'] = null;
    json['peak_rss_mb'] = _r2(peak / 1e6);
    json['verdicts'] = verdicts;
    json['noise_alerts'] = noise;
    json['drift_pct'] = message['drift_pct'];
    json['runs'] = runs;
    json['strata'] = r0['strata'];
  }
  json['errors'] = errorFiles.length;
  if (errorFiles.isNotEmpty) json['error_files'] = errorFiles;
  json['rss_base_mb'] = _r2(rssBase / 1e6);
  json['harness'] =
      'tools/perf/bench.dart ( docs/PROTOCOLE-PERF-SCANNER.md v1, annexe A )';

  File(out).parent.createSync(recursive: true);
  File(out)
      .writeAsStringSync('${JsonEncoder.withIndent('  ').convert(json)}\n');
  stdout.writeln('');
  stdout.writeln('pass $passe done: ${json['files']} files, '
      '${json['duration_s']} s, ${json['throughput_fs']} files/s');
  final p = json['percentiles_us'];
  if (p is Map) {
    stdout.writeln('  percentiles ( scan, us ): p50 ${p['p50']}, '
        'p95 ${p['p95']}, p99 ${p['p99']}');
  }
  stdout.writeln('  peak RSS: ${json['peak_rss_mb']} MB, written: $out');
  if (json['drift_pct'] != null) {
    stdout.writeln('  drift run1 -> run3: ${json['drift_pct']} %');
  }
  exit(0);
}
