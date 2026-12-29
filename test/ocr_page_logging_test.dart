import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_page_metrics.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_protocol.dart';

void main() {
  group('OCR interactive page diagnostics', () {
    test('the old recognize command keeps its original shape', () {
      expect(ocrRecognizeCmd(), <String, dynamic>{'cmd': 'recognize'});
      expect(
          ocrRecognizeCmd(document: 'contract.pdf', page: 2, metrics: true),
          <String, dynamic>{
            'cmd': 'recognize',
            'document': 'contract.pdf',
            'page': 2,
            'metrics': true,
          });
    });

    test('document logging keeps only a safe final name', () {
      expect(ocrDocumentLogName(r'C:\Users\olivl\Documents\contract.pdf'),
          'contract.pdf');
      expect(ocrDocumentLogName('/tmp/contract.pdf'), 'contract.pdf');
      expect(ocrDocumentLogName('bad\nname.pdf'), 'bad_name.pdf');
      expect(ocrDocumentLogName(null), 'unknown');
    });

    test('provider and VRAM logs exclude identifiers and error text', () {
      final provider = ocrProviderLog(<String, dynamic>{
        'actual_provider': 'dml',
        'requested_provider': 'gpu',
        'adapter_luid': 'secret',
        'processId': 42,
        'error': 'C:\\private\\path',
      });
      final vram = ocrVramLog(<String, dynamic>{
        'status': 'ok',
        'scope': 'process_adapter_node',
        'attribution': 'process',
        'adapterLuid': 'secret',
        'processId': 42,
        'error': 'C:\\private\\path',
        'local': <String, dynamic>{
          'status': 'ok',
          'usageBytes': 123,
          'error': 'private',
        },
        'nonLocal': <String, dynamic>{'status': 'ok', 'usageBytes': 456},
      });
      final encoded = jsonEncode(<String, dynamic>{
        'provider': provider,
        'vram': vram,
      });
      expect(encoded, isNot(contains('secret')));
      expect(encoded, isNot(contains('private')));
      expect(encoded, isNot(contains('processId')));
      expect(encoded, isNot(contains('adapterLuid')));
      expect(provider['actual_provider'], 'dml');
      expect(vram['local']['usageBytes'], 123);
    });

    test('interactive recognition reads the sidecar in the input directory', () {
      final operations =
          File('lib/pdf_editor/ocr/ocr_worker_operations.dart')
              .readAsStringSync();
      expect(operations,
          contains(r"File('${inDir.path}/${ocrRequestPayloadName(token, id)}')"));
      expect(operations, isNot(contains(r'$inDir.path/')));
    });

    test('the native timing API and Dart binding stay paired', () {
      final header =
          File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
      final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync() +
          File('native/pdf_ocr/pdf_ocr_native/foundation.inc')
              .readAsStringSync() +
          File('native/pdf_ocr/pdf_ocr_native/legacy_exports.inc')
              .readAsStringSync() +
          File('native/pdf_ocr/pdf_ocr_native/detection.inc')
              .readAsStringSync() +
          File('native/pdf_ocr/pdf_ocr_native/recognition.inc')
              .readAsStringSync();
      final dart =
          File('lib/pdf_editor/ocr/ocr_native.dart').readAsStringSync();
      for (final symbol in <String>[
        'pdfo_set_page_timing_enabled',
        'pdfo_last_page_timing',
      ]) {
        expect(header, contains(symbol));
        expect(core, contains(symbol));
        expect(dart, contains(symbol));
      }
      expect(header, contains('typedef struct PdfoPageTiming'));
      expect(dart, contains('class PdfoPageTimingNative'));
      expect(core, contains('detectionPreprocessUs'));
      expect(core, contains('recognitionInferenceUs'));
      expect(core, contains('recognitionDecodeUs'));
    });
  });
}
