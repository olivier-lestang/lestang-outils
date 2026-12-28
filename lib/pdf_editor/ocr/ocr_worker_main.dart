/* The main of the confined OCR worker ( lot 338b ): the same
   executable relaunched with --ocr-worker <workDir> <token>, the
   pinned PP-OCRv6 models and the onnxruntime run inside the OS
   sandbox and the UI process keeps its memory flat ( the 31 Mio
   of the detection model, the recognition model and the
   dictionary of the base bundle never load outside the confined
   child ). The channel is the file channel of the render worker
   ( one JSON request per file in in/, one JSON response in out/,
   the session token in every name and every response ), the JPEG
   of the page rides a binary sidecar the JSON request names. The
   engine builds on the first ask: an idle worker loads nothing,
   a machine that never clicks the OCR button never pays the
   models, and a refusal stays cached ( a missing onnxruntime
   never reloads the weights on every click ).
   Lot 518: the realignment rides the shared image core: the sidecar
   decodes through the one decoder of the app and the deskewed answer
   encodes through its one encoder.
    */
import 'dart:async';
import 'dart:convert' show jsonEncode, utf8;
import 'dart:io';
import 'dart:typed_data' show Uint8List;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:image/image.dart' show decodeImage;
import 'package:lestang_outils/core/memory.dart'
    show processCpuTimeMs, processRssBytes, systemMemory;
import 'package:lestang_outils/image_convert/image_convert_client.dart'
    show ImageConvertRequest, imageConvertNative;

import 'ocr_assets.dart';
import 'ocr_compare.dart'
    show kOcrCompareGrayLevels, kOcrCompareThreshold,
        ocrCompareGrayLevelsRgb, ocrCompareThresholdRgb;
import 'ocr_deskew_geometry.dart' show ocrRestoreDeskewedWords;
import 'ocr_deskew_native.dart'
    show DeskewPageCache, nativeDeskew;
import 'ocr_dict.dart' show loadRecDict;
import 'ocr_engine.dart';
import 'ocr_native.dart'
    show NativeOcrWord, OcrNativeInference, nativeRecognizeWords, setNativeDetCap;
import 'ocr_onnx.dart';
import 'ocr_winml.dart';
import 'ocr_winml_config.dart';
import 'ocr_realign_plan.dart';
import 'ocr_rec_trace.dart'
    show setOcrRecTraceEnabled, setOcrRecTraceHashEnabled;
import 'ocr_text.dart'
    show ocrAssignLineIds, ocrKeepConfident, ocrPageText;
import 'ocr_worker_protocol.dart';

part 'ocr_worker_operations.dart';

/// One pinned asset as verified bytes: null when the file of the
/// bundle answers a wrong size or a wrong digest, a forged or
/// truncated weight never reaches the runtime ( the pattern of
/// the lot 337, raised on the bytes instead of a second read ).
Future<Uint8List?> _verifiedAsset(OcrPinnedFile f) async {
  try {
    final data = await rootBundle.load(f.asset);
    if (data.lengthInBytes != f.bytes) return null;
    final bytes = data.buffer
        .asUint8List(data.offsetInBytes, data.lengthInBytes);
    if (ocrSha256Of(bytes) != f.sha256) return null;
    return bytes;
  } catch (_) {
    return null;
  }
}

/* The Squeeze diagnostic model is copied by the benchmark parent into
   the worker workDir. It is never an asset pin: the expected size and
   digest arrive only with the explicit benchmark environment. */
Future<Uint8List?> _verifiedBenchmarkRec(String workDir) async {
  try {
    final expectedBytes = int.tryParse(
        Platform.environment['OCR_BENCH_REC_MODEL_BYTES'] ?? '');
    final expectedSha256 =
        Platform.environment['OCR_BENCH_REC_MODEL_SHA256'] ?? '';
    if (expectedBytes == null || expectedBytes <= 0 ||
        expectedSha256.length != 64) {
      return null;
    }
    final bytes =
        await File('$workDir/benchmark-rec.onnx').readAsBytes();
    if (bytes.length != expectedBytes) return null;
    if (ocrSha256Of(bytes) != expectedSha256.toLowerCase()) return null;
    return bytes;
  } catch (_) {
    return null;
  }
}

String _memoryMiB(int? bytes) => bytes == null
    ? 'unknown'
    : (bytes / (1024 * 1024)).toStringAsFixed(1);

/// One production engine and, when WinML is selected, its thin runner.
/// Keeping this construction in one helper prevents the ordinary production
/// path and the production A/B reference from silently selecting different
/// runtimes.
class _OcrProductionEngine {
  _OcrProductionEngine(this.engine, this.winmlRunner);

  final OcrEngine engine;
  final OcrWinmlRunner? winmlRunner;
  Map<String, dynamic>? _providerInfo;

  Map<String, dynamic> providerInfo() {
    final info = _providerInfo;
    if (info == null) {
      throw StateError('the production provider diagnostics are unavailable');
    }
    return info;
  }

  void close() => winmlRunner?.close();
}

_OcrProductionEngine _createProductionEngine({
  required Uint8List detModel,
  required Uint8List recModel,
  required String yml,
  required int recClasses,
  required bool useWinml,
  OcrGpuFp16OptInConfig? gpuOptIn,
}) {
  if (nativeRecognizeWords() == null) {
    throw StateError('the native OCR core never resolved');
  }
  final OcrNativeInference runner;
  if (gpuOptIn != null) {
    runner = OcrWinmlRunner.openGpuFp16(
      detModel: detModel,
      recModel: recModel,
      recClasses: recClasses,
      deviceIndex: gpuOptIn.deviceIndex,
      dxgiAdapterIndex: gpuOptIn.dxgiAdapterIndex,
      luid: gpuOptIn.luid,
    );
  } else if (useWinml) {
    runner = OcrWinmlRunner.open(
      detModel: detModel,
      recModel: recModel,
      recClasses: recClasses,
      providerName: 'cpu',
    );
  } else {
    runner = OcrOnnxRunner.open(
      detModel: detModel,
      recModel: recModel,
      recClasses: recClasses,
    );
  }
  final built = _OcrProductionEngine(
    OcrEngine(infer: runner, yml: yml),
    runner is OcrWinmlRunner ? runner : null,
  );
  try {
    if (built.winmlRunner != null) {
      built._providerInfo =
          _verifyProductionProvider(built, gpuOptIn: gpuOptIn);
    }
    return built;
  } catch (e) {
    built.close();
    rethrow;
  }
}

/// Verifies the provider diagnostics at the production boundary. CPU FP32
/// must remain CPU; GPU FP16 must match the complete explicit DXGI target and
/// have DML assignments in both graphs. Any mismatch throws instead of
/// falling back to another provider.
Map<String, dynamic> _verifyProductionProvider(
  _OcrProductionEngine built, {
  OcrGpuFp16OptInConfig? gpuOptIn,
}) {
  final runner = built.winmlRunner;
  if (runner == null) {
    throw StateError('the production WinML runner is unavailable');
  }
  final info = runner.providerInfo();
  if (gpuOptIn == null) {
    if (info['requested_provider'] != 'cpu' ||
        info['actual_provider'] != 'cpu' ||
        info['gpu_fp16_opt_in'] != 0) {
      throw StateError('the production CPU FP32 provider was not selected');
    }
    return info;
  }
  final detDmlNodes = info['det_dml_nodes'];
  final recDmlNodes = info['rec_dml_nodes'];
  final verified = info['gpu_fp16_opt_in'] == 1 &&
      info['requested_provider'] == 'gpu' &&
      info['actual_provider'] == 'dml' &&
      info['device_index'] == gpuOptIn.deviceIndex &&
      info['gpu_device_source'] == 'dxgi_explicit' &&
      info['dxgi_adapter'] == gpuOptIn.dxgiAdapterIndex &&
      info['adapter_luid'] == gpuOptIn.luid &&
      detDmlNodes is int &&
      detDmlNodes > 0 &&
      recDmlNodes is int &&
      recDmlNodes > 0;
  if (!verified) {
    throw StateError(
        'the production GPU FP16 provider, device, LUID or DML assignment '
        'verification failed');
  }
  return info;
}

/* Mutable state shared by the worker entry point and its operations part. */
class _OcrWorkerContext {
  _OcrWorkerContext({
    required this.workDir,
    required this.token,
    required this.packArg,
    required this.pack,
    required this.wlog,
    required this.logMemory,
    required this.inDir,
    required this.outDir,
    required String? requestedBenchmarkGpuVariant,
  }) : ocrBenchmarkGpuVariant = requestedBenchmarkGpuVariant == 'io16'
            ? 'io16'
            : requestedBenchmarkGpuVariant == 'squeeze'
                ? 'squeeze'
                : 'io32';

  final String workDir;
  final String token;
  final String packArg;
  final OcrPack? pack;
  final void Function(String) wlog;
  final void Function(String) logMemory;
  final Directory inDir;
  final Directory outDir;
  final String ocrBenchmarkGpuVariant;

  OcrEngine? engine;
  String? engineError;

  String? benchmarkKey;
  OcrEngine? benchmarkCpuEngine;
  OcrEngine? benchmarkGpuEngine;
  OcrWinmlRunner? benchmarkCpuRunner;
  OcrWinmlRunner? benchmarkGpuRunner;
  Map<String, dynamic>? benchmarkCpuInfo;
  Map<String, dynamic>? benchmarkGpuInfo;
  String? benchmarkError;

  _OcrProductionEngine? productionAbCpu;
  _OcrProductionEngine? productionAbGpu;
  String? productionAbError;
}

/// Reads the requests of the in/ folder, answers in out/, forever.
Future<void> runOcrWorker(List<String> args) async {
  /* lot 476: the probe pins the cap of the detector with a flag the
     client appends AFTER the pack, so the positions below read the
     argv of the lots 338b and 350 unchanged once the flag leaves */
  final detCap = ocrDetCapArg(args);
  final rest = ocrArgsSansDetCap(args);
  final workDir = rest.length > 1 && rest.first == kOcrWorkerArg
      ? rest[1]
      : '';
  /* the session token comes with the working directory ( the lot
     191 pattern of the render worker ) */
  final token = rest.length > 2 ? rest[2] : '';
  /* lot 350: the 4th argv names a pinned pack, its absence
     walks the socle of the fifty languages */
  final packArg = rest.length > 3 ? rest[3] : '';
  final pack = packArg.isEmpty ? null : ocrPackNamed(packArg);
  if (workDir.isEmpty) {
    stderr.writeln('usage: $kOcrWorkerArg <workDir> [token]');
    exit(64);
  }
  /* the story of the child lives inside its working folder, the
     parent relays the lines when the worker dies */
  void wlog(String line) {
    try {
      File('$workDir/worker-debug.log').writeAsStringSync(
          '${DateTime.now().toIso8601String()} $line\n',
          mode: FileMode.append);
    } catch (_) {
      /* the log never breaks the worker */
    }
  }

  void logMemory(String stage) {
    final memory = systemMemory();
    wlog('memory stage=$stage rssMiB=${_memoryMiB(processRssBytes())} '
        'peakRssMiB=${_memoryMiB(ProcessInfo.maxRss)} '
        'totalMiB=${_memoryMiB(memory?.totalBytes)} '
        'availableMiB=${_memoryMiB(memory?.availableBytes)}');
  }

  wlog('ocr worker up token=$token');
  /* rootBundle walks the asset channel of the engine, the binding
     of the child builds before the first load: the render worker
     asks nothing of the assets, this one reads 31 Mio of pinned
     weights through them */
  WidgetsFlutterBinding.ensureInitialized();
  final inDir = Directory('$workDir/in');
  final outDir = Directory('$workDir/out');
  /* a worker that cannot create its folders dies LOUD and FAST (
     the lot 206vingttroisier lesson of the render worker ) */
  try {
    inDir.createSync(recursive: true);
    outDir.createSync(recursive: true);
  } catch (e) {
    // ignore: avoid_print
    print('ocr worker folders refused: $e');
    exit(1);
  }
  wlog('folders ready');
  /* lot 476: the probe pinned a cap of the detector, the core takes
     it before the first page ( 0 restores the 1568 of the tiles, the
     setter clamps outside the range of the det yml ) */
  if (detCap > 0) {
    setNativeDetCap(detCap);
    wlog('detector cap $detCap, the reference of the det yml');
  }
  /* lot 486: markers and the frame hash are separate opt-ins. The lot
     484 VM died in TypedListBase.setRange during the optimizing JIT,
     so the cheap markers must not imply the crypto chunk copy. */
  final recTrace = Platform.environment['OCR_TRACE_REC'] == '1';
  final recTraceHash = recTrace &&
      Platform.environment['OCR_TRACE_REC_HASH'] == '1';
  setOcrRecTraceEnabled(recTrace);
  setOcrRecTraceHashEnabled(recTraceHash);
  if (recTrace) {
    wlog(recTraceHash
        ? 'recognition trace enabled with frame hash'
        : 'recognition trace enabled, markers only');
  }

  /* The diagnostic GPU variant is process-wide: io32 keeps the existing
     FP32-I/O assets, io16 selects the FP16-I/O control models, and squeeze
     selects the explicitly copied diagnostic graph rewrite. Production OCR
     never reads this variable. */
  final requestedBenchmarkGpuVariant =
      Platform.environment['OCR_BENCH_GPU_VARIANT'];

  /* The entry point keeps the protocol dispatcher and the scan loop. */
  final context = _OcrWorkerContext(
    workDir: workDir,
    token: token,
    packArg: packArg,
    pack: pack,
    wlog: wlog,
    logMemory: logMemory,
    inDir: inDir,
    outDir: outDir,
    requestedBenchmarkGpuVariant: requestedBenchmarkGpuVariant,
  );

  OcrEngine? engine;
  Future<Map<String, dynamic>> buildEngine() async {
    final result = await context.buildEngine();
    engine = context.engine;
    return result;
  }

  Future<Map<String, dynamic>> benchmarkPage(
          int id, Map<String, dynamic> r) =>
      context.benchmarkPage(id, r);

  Future<Map<String, dynamic>> productionAbPage(
          int id, Map<String, dynamic> r,
          {required bool wordsDiagnostic}) =>
      context.productionAbPage(id, r, wordsDiagnostic: wordsDiagnostic);

  Future<Map<String, dynamic>> realignPage(
          int id, Map<String, dynamic> r) =>
      context.realignPage(id, r);

  Future<Map<String, dynamic>> comparePage(
          int id, Map<String, dynamic> r) =>
      context.comparePage(id, r);

  Future<Map<String, dynamic>> handle(
      Map<String, dynamic> r, int id) async {
    /* the version of the channel rides every request, a parent
       from a newer build reads its error instead of a silent
       mismatch ( the pair ships inside one binary ) */
    final v = r['v'];
    if (v is int && v > channelProtocolVersion) {
      return {'ok': false, 'error': 'protocol version'};
    }
    final cmd = r['cmd'];
    if (cmd == 'ping') return {'ok': true, 'pong': true};
    if (cmd == 'start') return buildEngine();
    if (cmd == 'realign') {
      if (r['deskewV'] != deskewProtocolVersion) {
        return {'ok': false, 'error': 'deskew protocol version'};
      }
      /* No buildEngine here: realign measures and resamples pixels only. */
      return realignPage(id, r);
    }
    if (cmd == 'benchmark') {
      try {
        return await benchmarkPage(id, r);
      } catch (e) {
        wlog('benchmark id=$id failed: $e');
        return {'ok': false, 'error': 'benchmark: $e'};
      }
    }
    if (isOcrProductionAbCommand(r) || isOcrProductionAbWordsCommand(r)) {
      final wordsDiagnostic = isOcrProductionAbWordsCommand(r);
      try {
        return await productionAbPage(id, r,
            wordsDiagnostic: wordsDiagnostic);
      } catch (e) {
        wlog('productionAb id=$id failed: $e');
        return {'ok': false, 'error': 'productionAb: $e'};
      }
    }
    if (cmd == 'compare') {
      try {
        return await comparePage(id, r);
      } catch (e) {
        wlog('compare id=$id failed: $e');
        logMemory('compare-failed');
        return {'ok': false, 'error': 'compare: $e'};
      }
    }
    if (cmd == 'recognize') {
      final boot = await buildEngine();
      if (boot['ok'] != true) return boot;
      /* the raster of the page rides the sidecar of the request,
         the bytes leave with the answer. Lot 598: the auto-detect
         decoder reads the JPEG of the confined pool route and the
         bitmap of the native macOS channel route the same way */
      final sidecar =
          File('${inDir.path}/${ocrRequestPayloadName(token, id)}');
      Uint8List? jpeg;
      try {
        jpeg = sidecar.readAsBytesSync();
        sidecar.deleteSync();
      } catch (_) {
        /* a request without its image answers its error */
      }
      if (jpeg == null) return {'ok': false, 'error': 'no image'};
      final page = decodeImage(jpeg);
      if (page == null) return {'ok': false, 'error': 'no image'};
      try {
        final res = await engine!.recognize(page);
        return {
          'ok': true,
          'words': [
            for (final w in res.words)
              OcrWorkerWord(w.text, w.score, w.box.x, w.box.y,
                  w.box.w, w.box.h).toMap(),
          ],
        };
      } catch (e) {
        return {'ok': false, 'error': '$e'};
      }
    }
    return {'ok': false, 'error': 'unknown cmd'};
  }

  /* the throttles of the error lines, a broken folder or a half
     written request would spam the log every pass */
  int scanErrors = 0;
  int reqErrors = 0;
  /* one scan at a time ( the lot 206vingtsixier lesson ): the
     guard keeps a long recognize from relaunching itself on the
     next tick, its request file dies inside its own pass */
  bool scanning = false;

  Future<void> scanPass() async {
    List<File> files;
    try {
      files = inDir.listSync().whereType<File>().toList();
    } catch (e) {
      if (scanErrors < 10) {
        scanErrors++;
        wlog('scan failed: $e');
      }
      return;
    }
    final prefix = 'req-$token-';
    for (final f in files) {
      /* the sidecar images ride the same folder, the pass reads
         the JSON alone: the handler of a recognize finds its
         image by name, an orphan of a crashed request leaves
         with the working folder */
      final name = f.path.split(RegExp(r'[\\/]')).last;
      if (!name.startsWith(prefix) || !name.endsWith('.json')) {
        continue;
      }
      try {
        final r = parseResponse(f.readAsStringSync());
        if (r == null || r['token'] != token) {
          f.deleteSync();
          continue;
        }
        final id = r['id'];
        if (id is! int) {
          f.deleteSync();
          continue;
        }
        wlog('request id=$id cmd=${r['cmd']} seen');
        final res = await handle(r, id);
        res['id'] = id;
        res['token'] = token;
        File('${outDir.path}/${responseFileName(token, id)}')
            .writeAsStringSync(jsonEncode(res));
        wlog('answer id=$id written');
        f.deleteSync();
      } catch (e) {
        /* a half written request waits the next pass */
        if (reqErrors < 10) {
          reqErrors++;
          wlog('request failed: $e');
        }
      }
    }
  }

  /* the guard wrapper walks AFTER its pass: a local function of
     the Dart reads only the locals declared BEFORE it ( the
     lesson of the failed build of the lot 206vingtsixier ) */
  Future<void> scan() async {
    if (scanning) return;
    scanning = true;
    try {
      await scanPass();
    } finally {
      scanning = false;
    }
  }

  /* the loop wakes on the events of the in/ folder ( the native
     change notifications of the platform ), the pass lands
     twenty milliseconds after the first event of a burst, the
     half second scan stays the safety net of a missed event. An
     idle worker wakes nothing, a laptop sleeps with the app ( the
     lot 229 stance of the render worker ). */
  bool watchOk = false;
  bool scanQueued = false;
  Timer? fallbackScan;
  void queueScan() {
    if (scanQueued || !watchOk) return;
    scanQueued = true;
    Timer(const Duration(milliseconds: 20), () {
      scanQueued = false;
      scan();
    });
  }

  void startFallbackScan() {
    fallbackScan ??= Timer.periodic(
        const Duration(milliseconds: 20), (_) => scan());
  }

  try {
    inDir.watch().listen((_) => queueScan(),
        onError: (Object e) {
      wlog('in watch down: $e, the scan alone carries the '
          'requests');
      watchOk = false;
      startFallbackScan();
    });
    watchOk = true;
    wlog('in watch ok');
  } catch (e) {
    wlog('in watch refused: $e, the scan alone carries the '
        'requests');
  }
  if (watchOk) {
    Timer.periodic(const Duration(milliseconds: 500), (_) => scan());
  } else {
    startFallbackScan();
  }
  /* the worker lives until the parent kills it */
  await Completer<void>().future;
}
