/* Pure metrics for the lot 613 real-page benchmark. The main report
   contains counts and durations only. Word operations, which can carry
   recognized text, are returned separately for the dedicated report. */
import 'dart:typed_data' show Uint8List;

import 'ocr_worker_protocol.dart' show OcrWorkerWord;

/// Whitespace-delimited words of the OCR answer, in reading order.
List<String> ocrBenchTokens(List<OcrWorkerWord> words) {
  final text = words.map((w) => w.text).join(' ').trim();
  if (text.isEmpty) return <String>[];
  return text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
}

/// Nearest-rank percentile of a non-empty sample. The input is not changed.
double? ocrBenchPercentile(List<num> values, double percentile) {
  if (values.isEmpty) return null;
  final sorted = values.map((v) => v.toDouble()).toList()..sort();
  final p = percentile < 0
      ? 0.0
      : percentile > 1
          ? 1.0
          : percentile;
  final index = (p * sorted.length).ceil() - 1;
  return sorted[index < 0 ? 0 : index > sorted.length - 1
      ? sorted.length - 1
      : index];
}

/// Median, using the average of the two middle values for even samples.
double? ocrBenchMedian(List<num> values) {
  if (values.isEmpty) return null;
  final sorted = values.map((v) => v.toDouble()).toList()..sort();
  final middle = sorted.length ~/ 2;
  if (sorted.length.isOdd) return sorted[middle];
  return (sorted[middle - 1] + sorted[middle]) / 2;
}

num? _ocrBenchVramLocalValue(dynamic snapshot, String field) {
  if (snapshot is! Map) return null;
  final local = snapshot['local'];
  if (local is! Map) return null;
  final value = local[field];
  return value is num ? value : null;
}

Map<String, dynamic> _ocrBenchNumericSummary(List<num> values) {
  return <String, dynamic>{
    'median': ocrBenchMedian(values),
    'p95': ocrBenchPercentile(values, 0.95),
    'min': values.isEmpty ? null : values.reduce((a, b) => a < b ? a : b),
    'max': values.isEmpty ? null : values.reduce((a, b) => a > b ? a : b),
  };
}

Map<String, dynamic> _ocrBenchVramSummary(
    List<Map<String, dynamic>> samples) {
  final before = <num>[];
  final after = <num>[];
  final delta = <num>[];
  final budget = <num>[];
  final scopes = <String>{};
  final attributions = <String>{};
  var reports = 0;
  var snapshotMaps = 0;
  var scopedMaps = 0;
  var attributedMaps = 0;
  for (final sample in samples) {
    final beforeSnapshot = sample['vramBefore'];
    final afterSnapshot = sample['vramAfter'];
    if (beforeSnapshot is Map || afterSnapshot is Map) reports++;
    for (final snapshot in <dynamic>[beforeSnapshot, afterSnapshot]) {
      if (snapshot is! Map) continue;
      snapshotMaps++;
      final scope = snapshot['scope'];
      if (scope is String) {
        scopes.add(scope);
        scopedMaps++;
      }
      final attribution = snapshot['attribution'];
      if (attribution is String) {
        attributions.add(attribution);
        attributedMaps++;
      }
    }
    final beforeUsage = _ocrBenchVramLocalValue(beforeSnapshot, 'usageBytes');
    final afterUsage = _ocrBenchVramLocalValue(afterSnapshot, 'usageBytes');
    if (beforeUsage != null) before.add(beforeUsage);
    if (afterUsage != null) after.add(afterUsage);
    if (beforeUsage != null && afterUsage != null) {
      delta.add(afterUsage - beforeUsage);
    }
    final afterBudget =
        _ocrBenchVramLocalValue(afterSnapshot, 'budgetBytes');
    final beforeBudget =
        _ocrBenchVramLocalValue(beforeSnapshot, 'budgetBytes');
    final value = afterBudget ?? beforeBudget;
    if (value != null) budget.add(value);
  }
  return <String, dynamic>{
    'scope': snapshotMaps > 0 &&
            scopedMaps == snapshotMaps &&
            scopes.length == 1
        ? scopes.single
        : 'unverified',
    'attribution': snapshotMaps > 0 &&
            attributedMaps == snapshotMaps &&
            attributions.length == 1
        ? attributions.single
        : 'unverified',
    'status': delta.isNotEmpty
        ? 'ok'
        : reports == 0
            ? 'unavailable'
            : 'error',
    'samples': delta.length,
    'localUsageBeforeBytes': _ocrBenchNumericSummary(before),
    'localUsageAfterBytes': _ocrBenchNumericSummary(after),
    'localUsageDeltaBytes': _ocrBenchNumericSummary(delta),
    'localBudgetBytes': _ocrBenchNumericSummary(budget),
  };
}

/// Summary of the raw samples returned by the confined worker.
Map<String, dynamic> ocrBenchSummary(
    List<Map<String, dynamic>> samples,
    {bool includeAdapterVram = false}) {
  final latency = <num>[
    for (final s in samples) if (s['latencyMs'] is num) s['latencyMs'] as num
  ];
  final cpu = <num>[
    for (final s in samples)
      if (s['processCpuMs'] is num) s['processCpuMs'] as num
  ];
  final rss = <num>[
    for (final s in samples)
      if (s['rssAfterBytes'] is num) s['rssAfterBytes'] as num
  ];
  final result = <String, dynamic>{
    'samples': samples.length,
    'latencyMs': <String, dynamic>{
      'median': ocrBenchMedian(latency),
      'p95': ocrBenchPercentile(latency, 0.95),
      'min': latency.isEmpty ? null : latency.reduce((a, b) => a < b ? a : b),
      'max': latency.isEmpty ? null : latency.reduce((a, b) => a > b ? a : b),
    },
    'processCpuMs': <String, dynamic>{
      'median': ocrBenchMedian(cpu),
      'p95': ocrBenchPercentile(cpu, 0.95),
      'total': cpu.fold<int>(0, (sum, v) => sum + v.toInt()),
    },
    'rssBytes': <String, dynamic>{
      'median': ocrBenchMedian(rss),
      'max': rss.isEmpty ? null : rss.reduce((a, b) => a > b ? a : b),
    },
  };
  if (includeAdapterVram) {
    result['adapterVram'] = _ocrBenchVramSummary(samples);
  }
  return result;
}

int _characterDistance(String a, String b) {
  final left = a.runes.toList();
  final right = b.runes.toList();
  var previous = List<int>.generate(right.length + 1, (i) => i);
  var current = List<int>.filled(right.length + 1, 0);
  for (var i = 1; i <= left.length; i++) {
    current[0] = i;
    for (var j = 1; j <= right.length; j++) {
      final substitution =
          previous[j - 1] + (left[i - 1] == right[j - 1] ? 0 : 1);
      final deletion = previous[j] + 1;
      final insertion = current[j - 1] + 1;
      current[j] = substitution < deletion
          ? (substitution < insertion ? substitution : insertion)
          : (deletion < insertion ? deletion : insertion);
    }
    final swap = previous;
    previous = current;
    current = swap;
  }
  return previous[right.length];
}

/* One byte per cell stores the backtrack direction while only two
   distance rows are kept. This avoids a large int matrix on dense pages. */
List<Map<String, String>> _wordOperations(List<String> a, List<String> b) {
  final cells = (a.length + 1) * (b.length + 1);
  if (cells > 50000000) {
    throw StateError('word comparison is too large for this diagnostic');
  }
  final directions = Uint8List(cells);
  var previous = List<int>.generate(b.length + 1, (i) => i);
  var current = List<int>.filled(b.length + 1, 0);
  final width = b.length + 1;
  for (var j = 1; j <= b.length; j++) {
    directions[j] = 3; // left: insertion
  }
  for (var i = 1; i <= a.length; i++) {
    current[0] = i;
    directions[i * width] = 2; // up: deletion
    for (var j = 1; j <= b.length; j++) {
      final diagonal = previous[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
      final up = previous[j] + 1;
      final left = current[j - 1] + 1;
      var best = diagonal;
      var direction = 1;
      if (up < best) {
        best = up;
        direction = 2;
      }
      if (left < best) {
        best = left;
        direction = 3;
      }
      current[j] = best;
      directions[i * width + j] = direction;
    }
    final swap = previous;
    previous = current;
    current = swap;
  }
  final reversed = <Map<String, String>>[];
  var i = a.length;
  var j = b.length;
  while (i > 0 || j > 0) {
    final direction = directions[i * width + j];
    if (i > 0 && j > 0 && direction == 1) {
      final same = a[i - 1] == b[j - 1];
      reversed.add(<String, String>{
        'op': same ? 'equal' : 'replace',
        'reference': a[i - 1],
        'hypothesis': b[j - 1],
      });
      i--;
      j--;
    } else if (i > 0 && (j == 0 || direction == 2)) {
      reversed.add(<String, String>{
        'op': 'delete',
        'reference': a[i - 1],
        'hypothesis': '',
      });
      i--;
    } else {
      reversed.add(<String, String>{
        'op': 'insert',
        'reference': '',
        'hypothesis': b[j - 1],
      });
      j--;
    }
  }
  return reversed.reversed.toList();
}

/// Compares GPU FP16 words with the CPU FP32 reference. The returned
/// [operations] are for the dedicated word-difference report only.
Map<String, dynamic> ocrBenchCompare(
    List<OcrWorkerWord> referenceWords, List<OcrWorkerWord> hypothesisWords) {
  final reference = ocrBenchTokens(referenceWords);
  final hypothesis = ocrBenchTokens(hypothesisWords);
  final operations = _wordOperations(reference, hypothesis);
  var equal = 0;
  var replaced = 0;
  var deleted = 0;
  var inserted = 0;
  for (final operation in operations) {
    switch (operation['op']) {
      case 'equal':
        equal++;
        break;
      case 'replace':
        replaced++;
        break;
      case 'delete':
        deleted++;
        break;
      case 'insert':
        inserted++;
        break;
    }
  }
  final referenceText = reference.join(' ');
  final hypothesisText = hypothesis.join(' ');
  final characterErrors = _characterDistance(referenceText, hypothesisText);
  final referenceCharacters = referenceText.runes.length;
  final normalizedReference = referenceText.toLowerCase();
  final normalizedHypothesis = hypothesisText.toLowerCase();
  final normalizedErrors =
      _characterDistance(normalizedReference, normalizedHypothesis);
  final normalizedReferenceCharacters = normalizedReference.runes.length;
  final wordErrors = replaced + deleted + inserted;
  return <String, dynamic>{
    'metrics': <String, dynamic>{
      'referenceWordCount': reference.length,
      'hypothesisWordCount': hypothesis.length,
      'exactWordCount': equal,
      'replacedWordCount': replaced,
      'deletedWordCount': deleted,
      'insertedWordCount': inserted,
      'differentWordCount': wordErrors,
      'wordErrorRate': reference.isEmpty
          ? (hypothesis.isEmpty ? 0.0 : 1.0)
          : wordErrors / reference.length,
      'referenceCharacterCount': referenceCharacters,
      'characterErrorCount': characterErrors,
      'cer': referenceCharacters == 0
          ? (hypothesisText.isEmpty ? 0.0 : 1.0)
          : characterErrors / referenceCharacters,
      'normalizedCharacterErrorCount': normalizedErrors,
      'normalizedCer': normalizedReferenceCharacters == 0
          ? (normalizedHypothesis.isEmpty ? 0.0 : 1.0)
          : normalizedErrors / normalizedReferenceCharacters,
    },
    'operations': operations,
  };
}
