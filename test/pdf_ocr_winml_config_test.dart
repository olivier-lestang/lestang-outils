import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_winml.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_winml_config.dart';

void main() {
  group('Windows ML GPU FP16 opt-in configuration', () {
    test('CPU and disabled configurations stay inactive', () {
      expect(parseOcrGpuFp16OptInConfig(<String, String>{}), isNull);
      expect(
          parseOcrGpuFp16OptInConfig(<String, String>{
            'OCR_WINML_GPU_FP16': '0',
          }),
          isNull);
    });

    test('a partial GPU target cannot silently select CPU', () {
      final complete = <String, String>{
        'OCR_WINML': '1',
        'OCR_WINML_GPU_FP16': '1',
        'OCR_WINML_GPU_DEVICE_INDEX': '1',
        'OCR_WINML_DXGI_ADAPTER': '0',
        'OCR_WINML_GPU_LUID': '123456789',
      };
      final withoutFlag = Map<String, String>.from(complete)
        ..remove('OCR_WINML_GPU_FP16');
      expect(() => parseOcrGpuFp16OptInConfig(withoutFlag),
          throwsArgumentError);
      final disabledWithTarget = Map<String, String>.from(complete)
        ..['OCR_WINML_GPU_FP16'] = '0';
      expect(() => parseOcrGpuFp16OptInConfig(disabledWithTarget),
          throwsArgumentError);
      expect(parseOcrGpuFp16OptInConfig(<String, String>{
        'OCR_WINML': '1',
      }), isNull);
    });

    test('a complete explicit target is returned without guessing', () {
      final config = parseOcrGpuFp16OptInConfig(<String, String>{
        'OCR_WINML': '1',
        'OCR_WINML_GPU_FP16': '1',
        'OCR_WINML_GPU_DEVICE_INDEX': '1',
        'OCR_WINML_DXGI_ADAPTER': '0',
        'OCR_WINML_GPU_LUID': '123456789',
      });
      expect(config, isNotNull);
      expect(config!.deviceIndex, 1);
      expect(config.dxgiAdapterIndex, 0);
      expect(config.luid, '123456789');
    });

    test('the WinML backend must also be explicitly selected', () {
      expect(
          () => parseOcrGpuFp16OptInConfig(<String, String>{
                'OCR_WINML_GPU_FP16': '1',
                'OCR_WINML_GPU_DEVICE_INDEX': '1',
                'OCR_WINML_DXGI_ADAPTER': '0',
                'OCR_WINML_GPU_LUID': '123456789',
              }),
          throwsArgumentError);
    });

    test('missing device, DXGI adapter or LUID refuses the request', () {
      final complete = <String, String>{
        'OCR_WINML': '1',
        'OCR_WINML_GPU_FP16': '1',
        'OCR_WINML_GPU_DEVICE_INDEX': '1',
        'OCR_WINML_DXGI_ADAPTER': '0',
        'OCR_WINML_GPU_LUID': '123456789',
      };
      for (final key in <String>[
        'OCR_WINML_GPU_DEVICE_INDEX',
        'OCR_WINML_DXGI_ADAPTER',
        'OCR_WINML_GPU_LUID',
      ]) {
        final incomplete = Map<String, String>.from(complete)..remove(key);
        expect(
            () => parseOcrGpuFp16OptInConfig(incomplete),
            throwsArgumentError,
            reason: key);
      }
    });

    test('invalid values never fall back to an automatic GPU', () {
      expect(
          () => parseOcrGpuFp16OptInConfig(<String, String>{
                'OCR_WINML': '1',
                'OCR_WINML_GPU_FP16': 'yes',
              }),
          throwsArgumentError);
      expect(
          () => parseOcrGpuFp16OptInConfig(<String, String>{
                'OCR_WINML': '1',
                'OCR_WINML_GPU_FP16': '1',
                'OCR_WINML_GPU_DEVICE_INDEX': '-1',
                'OCR_WINML_DXGI_ADAPTER': '0',
                'OCR_WINML_GPU_LUID': '123456789',
              }),
          throwsArgumentError);
      for (final luid in <String>['-1', '01']) {
        expect(
            () => parseOcrGpuFp16OptInConfig(<String, String>{
                  'OCR_WINML': '1',
                  'OCR_WINML_GPU_FP16': '1',
                  'OCR_WINML_GPU_DEVICE_INDEX': '1',
                  'OCR_WINML_DXGI_ADAPTER': '0',
                  'OCR_WINML_GPU_LUID': luid,
                }),
            throwsArgumentError,
            reason: luid);
      }
    });
  });

  group('Windows ML GPU FP16 runner arguments', () {
    test('invalid provider, benchmark or device combinations are refused',
        () {
      final det = Uint8List(1);
      final rec = Uint8List(1);
      expect(
          () => OcrWinmlRunner.open(
                detModel: det,
                recModel: rec,
                recClasses: 1,
                providerName: 'cpu',
                deviceIndex: 1,
                gpuFp16OptIn: true,
              ),
          throwsArgumentError);
      expect(
          () => OcrWinmlRunner.open(
                detModel: det,
                recModel: rec,
                recClasses: 1,
                providerName: 'gpu',
                deviceIndex: 1,
                benchmark: true,
                gpuFp16OptIn: true,
              ),
          throwsArgumentError);
      expect(
          () => OcrWinmlRunner.open(
                detModel: det,
                recModel: rec,
                recClasses: 1,
                providerName: 'gpu',
                deviceIndex: -1,
                gpuFp16OptIn: true,
              ),
          throwsArgumentError);
    });
  });
}
