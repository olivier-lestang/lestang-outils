/* Lot 613 production A/B probe. The measurement mode uses the production
   WinML CPU FP32 reference and the explicit production GPU FP16 io32 engine.
   It never writes recognized text. The separate words mode is intentionally
   opt-in and writes only its dedicated local word-difference report. */
import 'dart:convert' show jsonEncode;
import 'dart:io';
import 'dart:typed_data' show Uint8List;

import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:lestang_outils/core/machine_profile.dart'
    show overviewScaleOf;
import 'package:lestang_outils/core/os_sandbox/os_sandbox.dart'
    show checkSpawnedConfined;
import 'package:lestang_outils/render_worker/pdf_render_client.dart';

import 'ocr_bench_metrics.dart' show ocrBenchCompare, ocrBenchSummary;
import 'ocr_client.dart';
import 'ocr_winml_config.dart' show ocrProductionAbWordsDiagnosticAllowed;
import 'ocr_probe.dart' show kOcrRasterPixels, ocrProbeInts;
import 'ocr_raster.dart' show ocrRasterScale;
import 'ocr_worker_protocol.dart' show OcrWorkerWord;

const String kOcrProductionAbArg = '--ocr-production-ab';
const String kOcrProductionAbWordsArg = '--ocr-production-ab-words';

class OcrProductionAbConfig {
  const OcrProductionAbConfig({
    required this.doc,
    required this.pages,
    required this.out,
    required this.differencesOut,
    required this.cap,
    required this.warmup,
    required this.iterations,
    this.dpi,
  });

  final String doc;
  final List<int> pages;
  final String out;
  final String differencesOut;
  final int cap;
  final int warmup;
  final int iterations;
  final double? dpi;

  double rasterScale(double widthPt, double heightPt) {
    final pinned = dpi;
    return pinned != null ? pinned / 72.0 : ocrRasterScale(widthPt, heightPt);
  }
}

String _ocrProductionAbExeDir() {
  try {
    return File(Platform.resolvedExecutable).parent.path;
  } catch (_) {
    return Directory.current.path;
  }
}

int _ocrProductionAbInt(Map<String, String> env, String name, int fallback) {
  final value = int.tryParse(env[name] ?? '');
  return value ?? fallback;
}

OcrProductionAbConfig? ocrProductionAbConfig(Map<String, String> env) {
  final doc = env['OCR_PRODUCTION_AB_DOC'];
  if (doc == null || doc.trim().isEmpty) return null;
  final exeDir = _ocrProductionAbExeDir();
  final dpi = double.tryParse(env['OCR_PRODUCTION_AB_DPI'] ?? '');
  final parsedCap = _ocrProductionAbInt(env, 'OCR_PRODUCTION_AB_CAP', 1568);
  final effectiveCap =
      (parsedCap > 0 ? parsedCap : 1568).clamp(1568, 4000).toInt();
  return OcrProductionAbConfig(
    doc: doc.trim(),
    pages: ocrProbeInts(env['OCR_PRODUCTION_AB_PAGES'], const <int>[1]),
    out: (env['OCR_PRODUCTION_AB_OUT'] ?? '').trim().isNotEmpty
        ? env['OCR_PRODUCTION_AB_OUT']!.trim()
        : '$exeDir/ocr-production-ab.json',
    differencesOut:
        (env['OCR_PRODUCTION_AB_DIFF'] ?? '').trim().isNotEmpty
            ? env['OCR_PRODUCTION_AB_DIFF']!.trim()
            : '$exeDir/ocr-production-ab-word-differences.json',
    cap: effectiveCap,
    warmup:
        _ocrProductionAbInt(env, 'OCR_PRODUCTION_AB_WARMUP', 3).clamp(0, 20).toInt(),
    iterations: _ocrProductionAbInt(env, 'OCR_PRODUCTION_AB_ITERATIONS', 10)
        .clamp(1, 100)
        .toInt(),
    dpi: dpi != null && dpi > 0 ? dpi : null,
  );
}

bool ocrProductionAbWordsWanted(List<String> args, Map<String, String> env) =>
    args.contains(kOcrProductionAbWordsArg) ||
    env['OCR_PRODUCTION_AB_WORDS'] == '1';

bool ocrProductionAbWanted(List<String> args, Map<String, String> env) =>
    !ocrProductionAbWordsWanted(args, env) &&
    (args.contains(kOcrProductionAbArg) ||
        (env['OCR_PRODUCTION_AB_DOC'] ?? '').trim().isNotEmpty);

Future<void> runOcrProductionAb() async {
  exit(await runOcrProductionAbOnce(wordsDiagnostic: false));
}

Future<void> runOcrProductionAbWords() async {
  exit(await runOcrProductionAbOnce(wordsDiagnostic: true));
}

List<OcrWorkerWord>? _productionAbWords(dynamic raw) {
  if (raw is! List) return null;
  final out = <OcrWorkerWord>[];
  for (final value in raw) {
    if (value is! Map) return null;
    final word = OcrWorkerWord.fromMap(Map<String, dynamic>.from(value));
    if (word == null) return null;
    out.add(word);
  }
  return out;
}

List<Map<String, dynamic>>? _productionAbSamples(dynamic raw) {
  if (raw is! List) return null;
  final out = <Map<String, dynamic>>[];
  for (final value in raw) {
    if (value is! Map) return null;
    out.add(Map<String, dynamic>.from(value));
  }
  return out;
}

Future<int> runOcrProductionAbOnce({required bool wordsDiagnostic}) async {
  final cfg = ocrProductionAbConfig(Platform.environment);
  if (cfg == null) {
    final route = wordsDiagnostic ? kOcrProductionAbWordsArg : kOcrProductionAbArg;
    stderr.writeln('usage: $route with '
        'OCR_PRODUCTION_AB_DOC=<file.pdf>');
    return 64;
  }
  if (wordsDiagnostic &&
      !ocrProductionAbWordsDiagnosticAllowed(Platform.environment)) {
    stderr.writeln('ocr production Ab words require '
        'OCR_WINML_DIAGNOSTIC_WORDS=1');
    return 64;
  }
  WidgetsFlutterBinding.ensureInitialized();
  PdfRenderClient? renderClient;
  OcrWorkerClient? worker;
  final pageReports = <Map<String, dynamic>>[];
  final differenceReports = <Map<String, dynamic>>[];
  final allCpuSamples = <Map<String, dynamic>>[];
  final allGpuSamples = <Map<String, dynamic>>[];
  var failed = false;
  try {
    final render = await PdfRenderClient.start();
    renderClient = render;
    final opened = await render.open(cfg.doc);
    if (opened == null) {
      stderr.writeln('ocr production Ab: ${cfg.doc} never opened');
      return 2;
    }
    final doc = opened;
    final startedWorker = await OcrWorkerClient.start(
      detCap: cfg.cap,
    );
    worker = startedWorker;
    final activeWorker = startedWorker;
    final requestedPages = cfg.pages.contains(0)
        ? List<int>.generate(doc.pageCount, (i) => i + 1)
        : cfg.pages;
    final out = wordsDiagnostic
        ? null
        : (File(cfg.out)..parent.createSync(recursive: true));
    final differencesOut = wordsDiagnostic
        ? (File(cfg.differencesOut)..parent.createSync(recursive: true))
        : null;

    for (final pageNumber in requestedPages) {
      if (pageNumber < 1 || pageNumber > doc.pageCount) {
        failed = true;
        continue;
      }
      final sizes = doc.sizes[pageNumber - 1];
      final width = sizes.isNotEmpty ? sizes[0] : 595.0;
      final height = sizes.length > 1 ? sizes[1] : 842.0;
      final scale = overviewScaleOf(
          width, height, cfg.rasterScale(width, height), kOcrRasterPixels);
      Uint8List? jpeg;
      try {
        jpeg = await render.renderJpeg(cfg.doc, pageNumber, scale);
      } catch (e) {
        pageReports.add(<String, dynamic>{
          'doc': cfg.doc,
          'page': pageNumber,
          'note': 'render: $e',
        });
        failed = true;
        continue;
      }
      if (jpeg == null) {
        pageReports.add(<String, dynamic>{
          'doc': cfg.doc,
          'page': pageNumber,
          'note': 'render: no jpeg',
        });
        failed = true;
        continue;
      }

      Map<String, dynamic>? response;
      try {
        response = wordsDiagnostic
            ? await activeWorker.productionAbWords(jpeg)
            : await activeWorker.productionAb(
                jpeg,
                warmup: cfg.warmup,
                iterations: cfg.iterations,
              );
      } catch (_) {
        response = null;
      }
      Map<String, dynamic>? jobMemory;
      final workerPid = activeWorker.process.pid;
      if (workerPid != null) {
        jobMemory = await checkSpawnedConfined(workerPid);
      }
      if (response == null) {
        final error = wordsDiagnostic
            ? activeWorker.lastProductionAbWordsError
            : activeWorker.lastProductionAbError;
        pageReports.add(<String, dynamic>{
          'doc': cfg.doc,
          'page': pageNumber,
          'note': 'productionAb: ${error ?? 'refused'}',
          'jobMemory': ?jobMemory,
        });
        failed = true;
        continue;
      }

      if (wordsDiagnostic) {
        final cpuWords = _productionAbWords(response['cpuWords']);
        final gpuWords = _productionAbWords(response['gpuWords']);
        if (cpuWords == null || gpuWords == null) {
          pageReports.add(<String, dynamic>{
            'doc': cfg.doc,
            'page': pageNumber,
            'note': 'productionAb words: malformed response',
          });
          failed = true;
          continue;
        }
        final comparison = ocrBenchCompare(cpuWords, gpuWords);
        final metrics = comparison['metrics'] as Map<String, dynamic>;
        pageReports.add(<String, dynamic>{
          'doc': cfg.doc,
          'page': pageNumber,
          'referenceWordCount': metrics['referenceWordCount'],
          'hypothesisWordCount': metrics['hypothesisWordCount'],
          'exactWordCount': metrics['exactWordCount'],
          'differentWordCount': metrics['differentWordCount'],
          'wordErrorRate': metrics['wordErrorRate'],
          'cer': metrics['cer'],
        });
        differenceReports.add(<String, dynamic>{
          'doc': cfg.doc,
          'page': pageNumber,
          'reference': 'winml_cpu_fp32',
          'hypothesis': 'winml_gpu_fp16_io32',
          'operations': <Map<String, dynamic>>[
            for (final operation in comparison['operations'] as List)
              if (operation is Map && operation['op'] != 'equal')
                Map<String, dynamic>.from(operation)
          ],
        });
        stdout.writeln('ocr production Ab words: page $pageNumber '
            'referenceWords=${metrics['referenceWordCount']} '
            'gpuWords=${metrics['hypothesisWordCount']} '
            'differentWords=${metrics['differentWordCount']}');
        continue;
      }

      final cpu = response['cpu'];
      final gpu = response['gpu'];
      if (cpu is! Map || gpu is! Map) {
        pageReports.add(<String, dynamic>{
          'doc': cfg.doc,
          'page': pageNumber,
          'note': 'productionAb: malformed configurations',
        });
        failed = true;
        continue;
      }
      final cpuMap = Map<String, dynamic>.from(cpu);
      final gpuMap = Map<String, dynamic>.from(gpu);
      final cpuSamples = _productionAbSamples(cpuMap['samples']);
      final gpuSamples = _productionAbSamples(gpuMap['samples']);
      final cpuWordCount = cpuMap['wordCount'];
      final gpuWordCount = gpuMap['wordCount'];
      if (cpuSamples == null || gpuSamples == null ||
          cpuSamples.length != cfg.iterations ||
          gpuSamples.length != cfg.iterations ||
          cpuWordCount is! int || gpuWordCount is! int) {
        pageReports.add(<String, dynamic>{
          'doc': cfg.doc,
          'page': pageNumber,
          'note': 'productionAb: incomplete or malformed measurements',
        });
        failed = true;
        continue;
      }
      allCpuSamples.addAll(cpuSamples);
      allGpuSamples.addAll(gpuSamples);
      final gpuSummary = ocrBenchSummary(gpuSamples, includeAdapterVram: true);
      pageReports.add(<String, dynamic>{
        'doc': cfg.doc,
        'page': pageNumber,
        'widthPx': response['width'],
        'heightPx': response['height'],
        'rgbBytes': response['rgbBytes'],
        'cap': cfg.cap,
        'scale': scale,
        'warmup': cfg.warmup,
        'iterations': cfg.iterations,
        'reference': response['reference'],
        'hypothesis': response['hypothesis'],
        'cpu': <String, dynamic>{
          'name': cpuMap['name'],
          'provider': cpuMap['provider'],
          'summary': ocrBenchSummary(cpuSamples),
          'samples': cpuSamples,
          'wordCount': cpuWordCount,
        },
        'gpu': <String, dynamic>{
          'name': gpuMap['name'],
          'provider': gpuMap['provider'],
          'summary': gpuSummary,
          'adapterVram': gpuSummary['adapterVram'],
          'samples': gpuSamples,
          'wordCount': gpuWordCount,
          'memoryBytes': response['gpuMemoryBytes'],
          'utilizationPercent': response['gpuUtilizationPercent'],
        },
        'comparison': <String, dynamic>{
          'referenceWordCount': cpuWordCount,
          'hypothesisWordCount': gpuWordCount,
          'wordDifferences': 'separate_diagnostic_required',
        },
        'worker': <String, dynamic>{
          'sandbox': 'confined_worker_response_ok',
          'rssBytes': response['workerRssBytes'],
          'peakRssBytes': response['workerPeakRssBytes'],
          'cpuTimeMs': response['workerCpuTimeMs'],
          'jobMemory': ?jobMemory,
        },
        'power': response['power'] ?? 'power_not_measured',
        'paddleParity': 'not_run',
      });
      stdout.writeln('ocr production Ab: page $pageNumber '
          'referenceWords=$cpuWordCount gpuWords=$gpuWordCount');
    }

    if (wordsDiagnostic) {
      await differencesOut!.writeAsString(
          '${jsonEncode(<String, dynamic>{
            'type': 'ocr_production_ab_word_differences',
            'reference': 'winml_cpu_fp32',
            'hypothesis': 'winml_gpu_fp16_io32',
            'pages': differenceReports,
          })}\n',
          flush: true);
      stdout.writeln('ocr production Ab differences: ${cfg.differencesOut}');
    } else {
      final report = <String, dynamic>{
        'type': 'ocr_production_ab',
        'doc': cfg.doc,
        'cap': cfg.cap,
        'warmup': cfg.warmup,
        'iterations': cfg.iterations,
        'reference': 'winml_cpu_fp32',
        'hypothesis': 'winml_gpu_fp16_io32',
        'pages': pageReports,
        'cpu': ocrBenchSummary(allCpuSamples),
        'gpu': ocrBenchSummary(allGpuSamples, includeAdapterVram: true),
        'gpuMemoryBytes': null,
        'gpuUtilizationPercent': null,
        'power': 'power_not_measured',
        'paddleParity': 'not_run',
        'gpuVariant': 'io32',
        'assetPolicy': 'base_io32_pinned',
        'memoryOverride': null,
        'pinned': true,
      };
      await out!.writeAsString('${jsonEncode(report)}\n', flush: true);
      stdout.writeln('ocr production Ab: ${cfg.out}');
    }
    return failed || pageReports.isEmpty ? 1 : 0;
  } catch (e) {
    stderr.writeln('ocr production Ab: $e');
    return 2;
  } finally {
    final startedWorker = worker;
    if (startedWorker != null) {
      try {
        await startedWorker.dispose();
      } catch (_) {}
    }
    final startedRender = renderClient;
    if (startedRender != null) {
      try {
        await startedRender.dispose();
      } catch (_) {}
    }
  }
}
