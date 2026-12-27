import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_assets.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_bench_metrics.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_bench_probe.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_protocol.dart';

OcrWorkerWord _word(String text) => OcrWorkerWord(text, 1.0, 0, 0, 1, 1);

void main() {
  group('lot 613 benchmark configuration', () {
    test('existing variants stay unchanged and squeeze is explicit', () {
      final base = <String, String>{'OCR_BENCH_DOC': '/tmp/doc.pdf'};
      expect(ocrBenchConfig(base)!.gpuVariant, 'io32');
      expect(
          ocrBenchConfig(<String, String>{
            ...base,
            'OCR_BENCH_GPU_VARIANT': 'io16',
          })!.gpuVariant,
          'io16');
      final squeeze = ocrBenchConfig(<String, String>{
        ...base,
        'OCR_BENCH_GPU_VARIANT': 'squeeze',
        'OCR_BENCH_REC_MODEL': '/tmp/squeeze.onnx',
      })!;
      expect(squeeze.gpuVariant, 'squeeze');
      expect(squeeze.gpuRecModel, '/tmp/squeeze.onnx');
    });
  });

  group('GPU FP16 asset selection', () {
    test('io32 assets are pinned and io16 controls stay diagnostic', () {
      expect(ocrAllPinnedFiles, contains(ocrGpuFp16DetFile));
      expect(ocrAllPinnedFiles, contains(ocrGpuFp16RecFile));
      expect(ocrAllPinnedFiles, isNot(contains(ocrBenchmarkFp16Io16DetFile)));
      expect(ocrAllPinnedFiles, isNot(contains(ocrBenchmarkFp16Io16RecFile)));
    });
  });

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
      expect(summary.containsKey('adapterVram'), isFalse);
    });

    test('GPU VRAM summary reports unavailable without snapshots', () {
      final summary = ocrBenchSummary(
          <Map<String, dynamic>>[<String, dynamic>{'latencyMs': 1}],
          includeAdapterVram: true);
      final vram = summary['adapterVram'] as Map<String, dynamic>;
      expect(vram['status'], 'unavailable');
      expect(vram['samples'], 0);
      expect(vram['scope'], 'unverified');
      expect(vram['attribution'], 'unverified');
    });

    test('process VRAM summary uses paired local snapshots', () {
      final samples = <Map<String, dynamic>>[
        <String, dynamic>{
          'vramBefore': <String, dynamic>{
            'scope': 'process_adapter_node',
            'attribution': 'process',
            'local': <String, dynamic>{
              'usageBytes': 1000,
              'budgetBytes': 10000,
            },
          },
          'vramAfter': <String, dynamic>{
            'scope': 'process_adapter_node',
            'attribution': 'process',
            'local': <String, dynamic>{
              'usageBytes': 1300,
              'budgetBytes': 10000,
            },
          },
        },
        <String, dynamic>{
          'vramBefore': <String, dynamic>{
            'scope': 'process_adapter_node',
            'attribution': 'process',
            'local': <String, dynamic>{
              'usageBytes': 2000,
              'budgetBytes': 10000,
            },
          },
          'vramAfter': <String, dynamic>{
            'scope': 'process_adapter_node',
            'attribution': 'process',
            'local': <String, dynamic>{
              'usageBytes': 1800,
              'budgetBytes': 10000,
            },
          },
        },
      ];
      final summary = ocrBenchSummary(
          samples, includeAdapterVram: true);
      final vram = summary['adapterVram'] as Map<String, dynamic>;
      expect(vram['status'], 'ok');
      expect(vram['scope'], 'process_adapter_node');
      expect(vram['attribution'], 'process');
      expect(vram['samples'], 2);
      final delta = vram['localUsageDeltaBytes'] as Map<String, dynamic>;
      expect(delta['median'], 50);
      expect(delta['min'], -200);
      expect(delta['max'], 300);
      final budget =
          vram['localBudgetBytes'] as Map<String, dynamic>;
      expect(budget['median'], 10000);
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
