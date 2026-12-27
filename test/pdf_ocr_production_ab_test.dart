import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_production_ab_probe.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_winml_config.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_protocol.dart';

void main() {
  group('productionAb protocol and routing', () {
    test('measurement and benchmark commands stay distinct', () {
      final measurement = ocrProductionAbCmd(warmup: 2, iterations: 4);
      expect(measurement['cmd'], 'productionAb');
      expect(measurement['productionAbV'], ocrProductionAbProtocolVersion);
      expect(measurement['warmup'], 2);
      expect(measurement['iterations'], 4);
      expect(measurement.containsKey('benchmarkV'), isFalse);

      final benchmark = ocrBenchmarkCmd(cpuDevice: 0, gpuDevice: 1);
      expect(benchmark['cmd'], 'benchmark');
      expect(benchmark['benchmarkV'], ocrBenchmarkProtocolVersion);
      expect(benchmark.containsKey('productionAbV'), isFalse);
      expect(isOcrProductionAbCommand(measurement), isTrue);
      expect(isOcrProductionAbCommand(benchmark), isFalse);
    });

    test('word differences have a separate versioned command', () {
      final words = ocrProductionAbWordsCmd();
      expect(words['cmd'], 'productionAbWords');
      expect(words['productionAbWordsV'],
          ocrProductionAbWordsProtocolVersion);
      expect(words.containsKey('productionAbV'), isFalse);
      expect(isOcrProductionAbWordsCommand(words), isTrue);
      expect(isOcrProductionAbCommand(words), isFalse);
    });

    test('request validation refuses wrong versions and unsafe counts', () {
      final valid = ocrProductionAbCmd(warmup: 0, iterations: 1);
      expect(ocrProductionAbRequestError(valid, wordsDiagnostic: false), isNull);
      expect(
          ocrProductionAbRequestError(
            <String, dynamic>{...valid, 'productionAbV': 99},
            wordsDiagnostic: false,
          ),
          'productionAb protocol version');
      expect(
          ocrProductionAbRequestError(
            <String, dynamic>{...valid, 'productionAbV': 1.0},
            wordsDiagnostic: false,
          ),
          'productionAb protocol version');
      expect(
          ocrProductionAbRequestError(
            <String, dynamic>{...valid, 'cmd': 'benchmark'},
            wordsDiagnostic: false,
          ),
          'productionAb command');
      for (final entry in <Map<String, dynamic>>[
        <String, dynamic>{...valid, 'warmup': -1},
        <String, dynamic>{...valid, 'warmup': 21},
        <String, dynamic>{...valid, 'iterations': 0},
        <String, dynamic>{...valid, 'iterations': 101},
        <String, dynamic>{...valid, 'warmup': '3'},
      ]) {
        expect(
            ocrProductionAbRequestError(entry, wordsDiagnostic: false),
            'invalid productionAb parameters');
      }
    });

    test('the word diagnostic rejects measurement parameters', () {
      final words = ocrProductionAbWordsCmd();
      expect(
          ocrProductionAbRequestError(words, wordsDiagnostic: true), isNull);
      expect(
          ocrProductionAbRequestError(
            <String, dynamic>{...words, 'warmup': 0},
            wordsDiagnostic: true,
          ),
          'invalid productionAb words parameters');
      expect(
          ocrProductionAbRequestError(
            <String, dynamic>{...words, 'productionAbWordsV': 0},
            wordsDiagnostic: true,
          ),
          'productionAb protocol version');
    });
  });

  group('productionAb probe routing', () {
    test('the words route cannot be confused with measurement', () {
      final env = <String, String>{'OCR_PRODUCTION_AB_DOC': '/tmp/doc.pdf'};
      expect(ocrProductionAbWanted(const <String>[], env), isTrue);
      expect(ocrProductionAbWordsWanted(const <String>[], env), isFalse);
      expect(
          ocrProductionAbWanted(<String>[kOcrProductionAbWordsArg], env),
          isFalse);
      expect(
          ocrProductionAbWordsWanted(<String>[kOcrProductionAbWordsArg], env),
          isTrue);
      expect(
          ocrProductionAbWanted(<String>[kOcrProductionAbArg], env), isTrue);
    });

    test('memory override is never allowed for production A/B', () {
      expect(ocrProductionAbMemoryOverrideAllowed(null), isTrue);
      expect(ocrProductionAbMemoryOverrideAllowed(0), isFalse);
      expect(ocrProductionAbMemoryOverrideAllowed(4096), isFalse);
    });
  });

  group('productionAb fail-closed gates', () {
    test('word diagnostics require the exact explicit opt-in', () {
      expect(ocrProductionAbWordsDiagnosticAllowed(<String, String>{}),
          isFalse);
      for (final value in <String>['', '0', 'yes', 'true', '01']) {
        expect(
            ocrProductionAbWordsDiagnosticAllowed(<String, String>{
              'OCR_WINML_DIAGNOSTIC_WORDS': value,
            }),
            isFalse,
            reason: value);
      }
      expect(
          ocrProductionAbWordsDiagnosticAllowed(<String, String>{
            'OCR_WINML_DIAGNOSTIC_WORDS': '1',
          }),
          isTrue);
    });

    test('all five GPU target variables remain mandatory', () {
      final complete = <String, String>{
        'OCR_WINML': '1',
        'OCR_WINML_GPU_FP16': '1',
        'OCR_WINML_GPU_DEVICE_INDEX': '1',
        'OCR_WINML_DXGI_ADAPTER': '0',
        'OCR_WINML_GPU_LUID': '123456789',
      };
      expect(parseOcrGpuFp16OptInConfig(complete), isNotNull);
      for (final key in <String>[
        'OCR_WINML',
        'OCR_WINML_GPU_FP16',
        'OCR_WINML_GPU_DEVICE_INDEX',
        'OCR_WINML_DXGI_ADAPTER',
        'OCR_WINML_GPU_LUID',
      ]) {
        final incomplete = Map<String, String>.from(complete)..remove(key);
        expect(
          () => parseOcrGpuFp16OptInConfig(incomplete),
          throwsArgumentError,
          reason: key,
        );
      }
    });
  });
}
