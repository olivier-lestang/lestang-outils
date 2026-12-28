/* Lot 613: real-PDF CPU FP32 versus GPU FP16 benchmark. The parent
   renders each selected page once and sends the same JPEG to the
   confined OCR worker. The worker decodes it once and runs both model
   configurations on the same RGB buffer. This file writes two reports:
   metrics JSON without recognized text, and a separate word-difference
   JSON containing the operations needed for the accuracy review. */
import 'dart:convert' show jsonEncode;
import 'dart:io';
import 'dart:typed_data' show Uint8List;

import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:lestang_outils/core/machine_profile.dart'
    show overviewScaleOf;
import 'package:lestang_outils/core/os_sandbox/os_sandbox.dart'
    show checkSpawnedConfined;
import 'package:lestang_outils/render_worker/pdf_render_client.dart';

import 'ocr_client.dart';
import 'ocr_bench_metrics.dart';
import 'ocr_probe.dart' show kOcrRasterPixels, ocrProbeInts;
import 'ocr_raster.dart' show ocrRasterScale;
import 'ocr_worker_protocol.dart' show OcrWorkerWord;

const String kOcrBenchArg = '--ocr-bench';

class OcrBenchConfig {
  const OcrBenchConfig({
    required this.doc,
    required this.pages,
    required this.out,
    required this.differencesOut,
    required this.cap,
    required this.cpuDevice,
    required this.gpuDevice,
    required this.warmup,
    required this.iterations,
    this.dpi,
    this.memoryMb,
    this.gpuVariant = 'io32',
    this.gpuRecModel,
  });

  final String doc;
  final List<int> pages;
  final String out;
  final String differencesOut;
  final int cap;
  final int cpuDevice;
  final int gpuDevice;
  final int warmup;
  final int iterations;
  final double? dpi;
  final int? memoryMb;
  final String gpuVariant;
  final String? gpuRecModel;

  double rasterScale(double widthPt, double heightPt) {
    final pinned = dpi;
    return pinned != null ? pinned / 72.0 : ocrRasterScale(widthPt, heightPt);
  }
}

String _ocrBenchExeDir() {
  try {
    return File(Platform.resolvedExecutable).parent.path;
  } catch (_) {
    return Directory.current.path;
  }
}

int _ocrBenchInt(Map<String, String> env, String name, int fallback) {
  final value = int.tryParse(env[name] ?? '');
  return value ?? fallback;
}

OcrBenchConfig? ocrBenchConfig(Map<String, String> env) {
  final doc = env['OCR_BENCH_DOC'];
  if (doc == null || doc.trim().isEmpty) return null;
  final exeDir = _ocrBenchExeDir();
  final dpi = double.tryParse(env['OCR_BENCH_DPI'] ?? '');
  final parsedCap = _ocrBenchInt(env, 'OCR_BENCH_CAP', 1568);
  /* Keep the report aligned with the native detector contract. */
  final effectiveCap =
      (parsedCap > 0 ? parsedCap : 1568).clamp(1568, 4000).toInt();
  final parsedCpuDevice = _ocrBenchInt(env, 'OCR_BENCH_CPU_DEVICE', 0);
  final parsedGpuDevice = _ocrBenchInt(env, 'OCR_BENCH_GPU_DEVICE', 1);
  final parsedMemoryMb = _ocrBenchInt(env, 'OCR_BENCH_MEMORY_MB', 0);
  final requestedGpuVariant = env['OCR_BENCH_GPU_VARIANT'];
  /* Lot 617: the io16 control assets are gone, squeeze is the only
     named variant beyond the io32 default. */
  final gpuVariant =
      requestedGpuVariant == 'squeeze' ? 'squeeze' : 'io32';
  final requestedGpuRecModel = env['OCR_BENCH_REC_MODEL']?.trim();
  return OcrBenchConfig(
    doc: doc.trim(),
    pages: ocrProbeInts(env['OCR_BENCH_PAGES'], const <int>[1]),
    out: (env['OCR_BENCH_OUT'] ?? '').trim().isNotEmpty
        ? env['OCR_BENCH_OUT']!.trim()
        : '$exeDir/ocr-bench.json',
    differencesOut:
        (env['OCR_BENCH_DIFF'] ?? '').trim().isNotEmpty
            ? env['OCR_BENCH_DIFF']!.trim()
            : '$exeDir/ocr-bench-word-differences.json',
    cap: effectiveCap,
    cpuDevice: parsedCpuDevice < 0 ? 0 : parsedCpuDevice,
    gpuDevice: parsedGpuDevice < 0 ? 1 : parsedGpuDevice,
    warmup: _ocrBenchInt(env, 'OCR_BENCH_WARMUP', 3).clamp(0, 20).toInt(),
    iterations:
        _ocrBenchInt(env, 'OCR_BENCH_ITERATIONS', 10).clamp(1, 100).toInt(),
    dpi: dpi != null && dpi > 0 ? dpi : null,
    memoryMb: parsedMemoryMb > 0 ? parsedMemoryMb : null,
    gpuVariant: gpuVariant,
    gpuRecModel: requestedGpuRecModel == null || requestedGpuRecModel.isEmpty
        ? null
        : requestedGpuRecModel,
  );
}

bool ocrBenchWanted(List<String> args, Map<String, String> env) =>
    args.contains(kOcrBenchArg) ||
    (env['OCR_BENCH_DOC'] ?? '').trim().isNotEmpty;

Future<void> runOcrBench() async {
  exit(await runOcrBenchOnce());
}

List<OcrWorkerWord>? _benchWords(dynamic raw) {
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

List<Map<String, dynamic>>? _benchSamples(dynamic raw) {
  if (raw is! List) return null;
  final out = <Map<String, dynamic>>[];
  for (final value in raw) {
    if (value is! Map) return null;
    out.add(Map<String, dynamic>.from(value));
  }
  return out;
}

class _BenchMeasurements {
  const _BenchMeasurements({
    required this.cpuWords,
    required this.gpuWords,
    required this.cpuSamples,
    required this.gpuSamples,
  });

  final List<OcrWorkerWord> cpuWords;
  final List<OcrWorkerWord> gpuWords;
  final List<Map<String, dynamic>> cpuSamples;
  final List<Map<String, dynamic>> gpuSamples;
}

_BenchMeasurements? _benchMeasurements(
    Map<String, dynamic> cpu, Map<String, dynamic> gpu, int iterations) {
  final cpuWords = _benchWords(cpu['words']);
  if (cpuWords == null) return null;
  final gpuWords = _benchWords(gpu['words']);
  if (gpuWords == null) return null;
  final cpuSamples = _benchSamples(cpu['samples']);
  if (cpuSamples == null) return null;
  final gpuSamples = _benchSamples(gpu['samples']);
  if (gpuSamples == null) return null;
  if (cpuSamples.length != iterations || gpuSamples.length != iterations) {
    return null;
  }
  return _BenchMeasurements(
    cpuWords: cpuWords,
    gpuWords: gpuWords,
    cpuSamples: cpuSamples,
    gpuSamples: gpuSamples,
  );
}

Future<int> runOcrBenchOnce() async {
  final cfg = ocrBenchConfig(Platform.environment);
  if (cfg == null) {
    stderr.writeln('usage: $kOcrBenchArg with OCR_BENCH_DOC=<file.pdf>');
    return 64;
  }
  if (cfg.gpuVariant == 'squeeze' &&
      (cfg.gpuRecModel == null ||
          Platform.environment['OCR_BENCH_REC_MODEL_SHA256'] == null ||
          Platform.environment['OCR_BENCH_REC_MODEL_BYTES'] == null)) {
    stderr.writeln(
        'ocr bench: squeeze requires OCR_BENCH_REC_MODEL and its integrity metadata');
    return 64;
  }
  final gpuHypothesis = 'gpu_fp16_${cfg.gpuVariant}';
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
      stderr.writeln('ocr bench: ${cfg.doc} never opened');
      return 2;
    }
    final doc = opened;
    final startedWorker = await OcrWorkerClient.start(
        detCap: cfg.cap,
        memoryMb: cfg.memoryMb,
        benchmarkRecModel:
            cfg.gpuVariant == 'squeeze' ? cfg.gpuRecModel : null);
    worker = startedWorker;
    final activeWorker = startedWorker;
    final requestedPages = cfg.pages.contains(0)
        ? List<int>.generate(doc.pageCount, (i) => i + 1)
        : cfg.pages;
    final out = File(cfg.out)..parent.createSync(recursive: true);
    final differencesOut = File(cfg.differencesOut)
      ..parent.createSync(recursive: true);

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
        response = await activeWorker.benchmark(
          jpeg,
          cpuDevice: cfg.cpuDevice,
          gpuDevice: cfg.gpuDevice,
          warmup: cfg.warmup,
          iterations: cfg.iterations,
        );
      } catch (e) {
        response = null;
      }
      /* Lot 613: read the existing confinement counters after the call,
         including a native OOM refusal. This is measurement only: the
         benchmark never changes the worker Job Object or its memory cap. */
      Map<String, dynamic>? jobMemory;
      final workerPid = activeWorker.process.pid;
      if (workerPid != null) {
        jobMemory = await checkSpawnedConfined(workerPid);
      }
      if (response == null) {
        pageReports.add(<String, dynamic>{
          'doc': cfg.doc,
          'page': pageNumber,
          'note': 'benchmark: ${activeWorker.lastBenchmarkError ?? 'refused'}',
          'jobMemory': ?jobMemory,
        });
        failed = true;
        continue;
      }
      final cpu = response['cpu'];
      final gpu = response['gpu'];
      if (cpu is! Map || gpu is! Map) {
        pageReports.add(<String, dynamic>{
          'doc': cfg.doc,
          'page': pageNumber,
          'note': 'benchmark: malformed configurations',
        });
        failed = true;
        continue;
      }
      final cpuMap = Map<String, dynamic>.from(cpu);
      final gpuMap = Map<String, dynamic>.from(gpu);
      final measurements = _benchMeasurements(cpuMap, gpuMap, cfg.iterations);
      if (measurements == null) {
        pageReports.add(<String, dynamic>{
          'doc': cfg.doc,
          'page': pageNumber,
          'note': 'benchmark: incomplete or malformed measurements',
        });
        failed = true;
        continue;
      }
      final comparison = ocrBenchCompare(
          measurements.cpuWords, measurements.gpuWords);
      allCpuSamples.addAll(measurements.cpuSamples);
      allGpuSamples.addAll(measurements.gpuSamples);
      final metrics = comparison['metrics'] as Map<String, dynamic>;
      final gpuSummary = ocrBenchSummary(
        measurements.gpuSamples, includeAdapterVram: true);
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
        'cpu': <String, dynamic>{
          'provider': cpuMap['provider'],
          'summary': ocrBenchSummary(measurements.cpuSamples),
          'samples': measurements.cpuSamples,
        },
        'gpu': <String, dynamic>{
          'variant': cfg.gpuVariant,
          'provider': gpuMap['provider'],
          'summary': gpuSummary,
          'adapterVram': gpuSummary['adapterVram'],
          'samples': measurements.gpuSamples,
          'memoryBytes': response['gpuMemoryBytes'],
          'utilizationPercent': response['gpuUtilizationPercent'],
        },
        'comparison': metrics,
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
      differenceReports.add(<String, dynamic>{
        'doc': cfg.doc,
        'page': pageNumber,
        'reference': 'cpu_fp32',
        'hypothesis': gpuHypothesis,
        'operations': <Map<String, dynamic>>[
          for (final operation in comparison['operations'] as List)
            if (operation is Map && operation['op'] != 'equal')
              Map<String, dynamic>.from(operation)
        ],
      });
      stdout.writeln('ocr bench: page $pageNumber '
          'cpuWords=${metrics['referenceWordCount']} '
          'gpuWords=${metrics['hypothesisWordCount']} '
          'differentWords=${metrics['differentWordCount']} '
          'cer=${metrics['cer']}');
    }

    final report = <String, dynamic>{
      'type': 'ocr_real_page_benchmark',
      'doc': cfg.doc,
      'cap': cfg.cap,
      'memoryMb': cfg.memoryMb,
      'cpuDevice': cfg.cpuDevice,
      'gpuDevice': cfg.gpuDevice,
      'gpuVariant': cfg.gpuVariant,
      'warmup': cfg.warmup,
      'iterations': cfg.iterations,
      'pages': pageReports,
      'cpu': ocrBenchSummary(allCpuSamples),
      'gpu': ocrBenchSummary(allGpuSamples, includeAdapterVram: true),
      'gpuMemoryBytes': null,
      'gpuUtilizationPercent': null,
      'power': 'power_not_measured',
      'paddleParity': 'not_run',
      'pinned': false,
    };
    await out.writeAsString('${jsonEncode(report)}\n', flush: true);
    await differencesOut.writeAsString(
        '${jsonEncode(<String, dynamic>{
          'type': 'ocr_word_differences',
          'reference': 'cpu_fp32',
          'hypothesis': gpuHypothesis,
          'pages': differenceReports,
        })}\n',
        flush: true);
    stdout.writeln('ocr bench: ${cfg.out}');
    stdout.writeln('ocr bench differences: ${cfg.differencesOut}');
    return failed || pageReports.isEmpty ? 1 : 0;
  } catch (e) {
    stderr.writeln('ocr bench: $e');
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
