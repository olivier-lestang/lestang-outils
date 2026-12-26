import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_bench_metrics.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_protocol.dart';

OcrWorkerWord _word(String text) => OcrWorkerWord(text, 1.0, 0, 0, 1, 1);

void main() {
  group('lot 613 benchmark metrics', () {
    test('median and p95 use the raw samples', () {
      final samples = <Map<String, dynamic>>[
        for (final value in <int>[40, 10, 30, 20])
          <String, dynamic>{
            'latencyMs': value,
            'processCpuMs': value ~/ 2,
            'rssAfterBytes': 1000 + value,
          }
      ];
      final summary = ocrBenchSummary(samples);
      final latency = summary['latencyMs'] as Map<String, dynamic>;
      expect(latency['median'], 25);
      expect(latency['p95'], 40);
      expect(summary['samples'], 4);
    });

    test('word differences and CER use the FP32 reference', () {
      final comparison = ocrBenchCompare(
        <OcrWorkerWord>[_word('Bonjour'), _word('monde')],
        <OcrWorkerWord>[_word('Bonjour'), _word('mond')],
      );
      final metrics = comparison['metrics'] as Map<String, dynamic>;
      expect(metrics['referenceWordCount'], 2);
      expect(metrics['hypothesisWordCount'], 2);
      expect(metrics['exactWordCount'], 1);
      expect(metrics['replacedWordCount'], 1);
      expect(metrics['differentWordCount'], 1);
      expect(metrics['cer'], greaterThan(0));
      expect(comparison['operations'], hasLength(2));
    });

    test('insertions and deletions stay in the dedicated operations', () {
      final comparison = ocrBenchCompare(
        <OcrWorkerWord>[_word('un'), _word('deux')],
        <OcrWorkerWord>[_word('un'), _word('trois'), _word('deux')],
      );
      final metrics = comparison['metrics'] as Map<String, dynamic>;
      expect(metrics['insertedWordCount'], 1);
      expect(metrics['deletedWordCount'], 0);
      expect(
        (comparison['operations'] as List)
            .any((op) => op['op'] == 'insert'),
        isTrue,
      );
    });
  });
}
