/* The manifest generator of the corpus of the perf campaign
   ( protocol docs/PROTOCOLE-PERF-SCANNER.md, section 3 ): the
   manifest tools/perf/corpus/manifest.json is the only truth of
   the campaign ( the corpus itself is never committed ), one
   entry per file `{ "relpath", "bytes", "sha256 }`, sorted by
   relpath, with the strata S1-S5 of the protocol.
   Two modes, run from the root of the repo with the plain `dart`
   CLI:
   - make ( default ): walks <corpus>/<pdf-dir>, hashes every PDF
     and writes manifest.json + manifest-summary.json;
   - verify: the per-machine check of the copy ( once per machine,
     section 3 ): every file exists with the manifest size, the
     total matches, and a seeded random sample is re-hashed.
   SPDX-License-Identifier: MIT. */

import 'dart:convert';
import 'dart:io';

import '../perf_common.dart';

Never _fail(String message) {
  stderr.writeln(message);
  exit(2);
}

void main(List<String> argv) {
  final v = <String, String>{};
  for (var i = 0; i < argv.length; i += 2) {
    if (!argv[i].startsWith('--') || i + 1 >= argv.length) {
      _fail('bad argument "${argv[i]}": --key value pairs expected');
    }
    v[argv[i].substring(2)] = argv[i + 1];
  }
  final mode = v['mode'] ?? 'make';
  if (mode != 'make' && mode != 'verify') _fail('unknown --mode $mode');
  var corpus = v['corpus'] ??
      _fail('--corpus is required ( tools/perf/corpus, the folder of '
          'manifest.json, pdfs/ and stress/ )');
  if (corpus.endsWith('/') || corpus.endsWith('\\')) {
    corpus = corpus.substring(0, corpus.length - 1);
  }
  final pdfDir = v['pdf-dir'] ?? 'pdfs';
  final seedStr = v['seed'] ?? '$kDefaultSeed';
  final seed = int.tryParse(seedStr);
  if (seed == null) _fail('bad --seed: $seedStr');
  final sampleStr = v['sample'] ?? '1000';
  final sample = int.tryParse(sampleStr);
  if (sample == null) _fail('bad --sample: $sampleStr');
  if (sample < 0) _fail('bad --sample: $sampleStr ( negative )');
  final root = '$corpus/$pdfDir';

  if (mode == 'make') {
    _make(corpus, root, pdfDir);
  } else {
    _verify(corpus, seed, sample);
  }
}

void _make(String corpus, String root, String pdfDir) {
  final dir = Directory(root);
  if (!dir.existsSync()) {
    _fail('no pdf folder at $root ( see tools/perf/corpus/ACQUISITION.md )');
  }
  stdout.writeln('walking $root ...');
  final files = <File>[];
  for (final e in dir.listSync(recursive: true)) {
    if (e is! File) continue;
    if (!e.path.toLowerCase().endsWith('.pdf')) continue;
    files.add(e);
  }
  files.sort((a, b) => a.path.compareTo(b.path));
  stdout.writeln('hashing ${files.length} files ( sha256 ) ...');
  final lines = <String>[];
  var total = 0;
  final strata = <String, int>{};
  var done = 0;
  for (final f in files) {
    final bytes = f.readAsBytesSync();
    final rel = f.path.replaceAll('\\', '/').substring(corpus.length + 1);
    total += bytes.length;
    final s = stratumOf(bytes.length);
    strata[s] = (strata[s] ?? 0) + 1;
    lines.add(jsonEncode(<String, Object>{
      'relpath': rel,
      'bytes': bytes.length,
      'sha256': sha256HexOf(bytes),
    }));
    done++;
    if (done % 10000 == 0) stdout.writeln('  $done / ${files.length}');
  }
  File('$corpus/manifest.json')
      .writeAsStringSync('[\n${lines.join(',\n')}\n]\n');
  File('$corpus/manifest-summary.json').writeAsStringSync(
      '${JsonEncoder.withIndent('  ').convert(<String, Object?>{
        'files': files.length,
        'bytes': total,
        'pdf_dir': pdfDir,
        'strata': strata,
      })}\n');
  stdout.writeln('');
  stdout.writeln('manifest written: $corpus/manifest.json');
  stdout.writeln('  ${files.length} files, ${(total / 1e9).toStringAsFixed(1)} GB');
  stdout.writeln('  strata: '
      '${strata.entries.map((e) => '${e.key}=${e.value}').join(' ')}');
  stdout.writeln('commit the manifest ( the PDF are never committed ), '
      'then run the verify mode on every machine that receives the corpus');
}

void _verify(String corpus, int seed, int sample) {
  stdout.writeln('loading the manifest of $corpus ...');
  final manifest = loadManifest(corpus);
  var manifestBytes = 0;
  for (final e in manifest) {
    manifestBytes += e.bytes;
  }
  stdout.writeln('  ${manifest.length} files, $manifestBytes bytes');

  stdout.writeln('checking every file ( existence + size ) ...');
  var missing = 0;
  var sizeMismatch = 0;
  var actualBytes = 0;
  String? firstProblem;
  for (final e in manifest) {
    final f = File('$corpus/${e.relpath}');
    if (!f.existsSync()) {
      missing++;
      if (firstProblem == null) firstProblem = '${e.relpath} ( missing )';
      continue;
    }
    final size = f.statSync().size;
    actualBytes += size;
    if (size != e.bytes) {
      sizeMismatch++;
      if (firstProblem == null) {
        firstProblem = '${e.relpath} ( manifest ${e.bytes} B, disk $size B )';
      }
    }
  }
  stdout.writeln('  missing: $missing, size mismatches: $sizeMismatch');

  stdout.writeln('hashing the seeded sample of $sample file(s) ...');
  var hashMismatch = 0;
  final sampleList = drawSample(manifest, seed, sample);
  for (final e in sampleList) {
    final f = File('$corpus/${e.relpath}');
    if (!f.existsSync()) continue; // already counted above
    final hex = sha256HexOf(f.readAsBytesSync());
    if (hex != e.sha256) {
      hashMismatch++;
      if (firstProblem == null) firstProblem = '${e.relpath} ( sha256 )';
    }
  }
  stdout.writeln('  sha256 mismatches: $hashMismatch');

  final totalOk = actualBytes == manifestBytes && missing == 0;
  stdout.writeln('');
  if (totalOk && sizeMismatch == 0 && hashMismatch == 0) {
    stdout.writeln('verify OK: the copy of $corpus matches the manifest '
        '( total $actualBytes bytes, sample of ${sampleList.length} re-hashed )');
    return;
  }
  _fail('verify FAILED ( first problem: $firstProblem ): redo the copy of '
      'the corpus, see tools/perf/corpus/ACQUISITION.md');
}
