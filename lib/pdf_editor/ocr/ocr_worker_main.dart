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

  /* the engine of the worker: built once from the verified
     assets on the first ask, the classes of the recognition head
     must answer the dictionary ( the blank + the characters +
     the trailing space of the lot 337 ) */
  OcrEngine? engine;
  String? engineError;

  /* Lot 613 benchmark engines live only in this diagnostic worker. The
     production engine above keeps its original CPU/default behavior. */
  String? benchmarkKey;

  /* The diagnostic GPU variant is process-wide: io32 keeps the existing
     FP32-I/O assets, io16 selects the FP16-I/O control models, and squeeze
     selects the explicitly copied diagnostic graph rewrite. Production OCR
     never reads this variable. */
  final requestedBenchmarkGpuVariant =
      Platform.environment['OCR_BENCH_GPU_VARIANT'];
  final ocrBenchmarkGpuVariant = requestedBenchmarkGpuVariant == 'io16'
      ? 'io16'
      : requestedBenchmarkGpuVariant == 'squeeze'
          ? 'squeeze'
          : 'io32';
  OcrEngine? benchmarkCpuEngine;
  OcrEngine? benchmarkGpuEngine;
  OcrWinmlRunner? benchmarkCpuRunner;
  OcrWinmlRunner? benchmarkGpuRunner;
  Map<String, dynamic>? benchmarkCpuInfo;
  Map<String, dynamic>? benchmarkGpuInfo;
  String? benchmarkError;

  /* Production A/B engines are separate from both the ordinary production
     engine and the OCR_BENCH_* benchmark engines. They are built only when
     the versioned productionAb command explicitly asks for them. */
  _OcrProductionEngine? productionAbCpu;
  _OcrProductionEngine? productionAbGpu;
  String? productionAbError;

  Future<Map<String, dynamic>> buildEngine() async {
    if (engine != null) return {'ok': true};
    if (engineError != null) {
      return {'ok': false, 'error': engineError};
    }
    /* lot 350: an unknown pack id refuses here, the socle never
       walks in silence behind the back of the pick */
    if (packArg.isNotEmpty && pack == null) {
      engineError = 'unknown ocr pack: $packArg';
      wlog('engine refused: $engineError');
      return {'ok': false, 'error': engineError!};
    }
    OcrGpuFp16OptInConfig? gpuOptIn;
    try {
      gpuOptIn = parseOcrGpuFp16OptInConfig(Platform.environment);
    } catch (e) {
      engineError = 'winml GPU FP16 opt-in: $e';
      wlog('engine refused: $engineError');
      return {'ok': false, 'error': engineError!};
    }
    final useGpuFp16 = gpuOptIn != null;
    final gpuDeviceIndex = gpuOptIn?.deviceIndex ?? -1;
    if (useGpuFp16 && pack != null) {
      engineError = 'GPU FP16 opt-in currently requires the base OCR bundle; '
          'a script pack has no pinned FP16 recognition model';
      wlog('engine refused: $engineError');
      return {'ok': false, 'error': engineError!};
    }
    wlog('engine build starts gpuFp16=$useGpuFp16');
    final det = await _verifiedAsset(
        useGpuFp16 ? ocrGpuFp16DetFile : ocrDetFile);
    /* lot 350: the pack owns its rec model and its dict, the
       socle answers the rest. GPU FP16 never substitutes an FP32 pack. */
    final rec = await _verifiedAsset(useGpuFp16
        ? ocrGpuFp16RecFile
        : (pack?.model ?? ocrBaseRecFile));
    final yml = await _verifiedAsset(pack?.dict ?? ocrBaseDictFile);
    if (det == null || rec == null || yml == null) {
      engineError = 'a pinned OCR asset failed its check '
          '( det=${det != null} rec=${rec != null} '
          'yml=${yml != null} )';
      wlog('engine refused: $engineError');
      return {'ok': false, 'error': engineError!};
    }
    final ymlText = utf8.decode(yml);
    final dict = loadRecDict(ymlText);
    final dictChars = pack?.dictChars ?? ocrBaseDictChars;
    if (dict.length != dictChars + 1) {
      engineError = 'the dictionary answers ${dict.length} '
          'entries, ${dictChars + 1} were wanted';
      wlog('engine refused: $engineError');
      return {'ok': false, 'error': engineError!};
    }
    final useWinml = Platform.environment['OCR_WINML'] == '1';
    try {
      final built = _createProductionEngine(
        detModel: det,
        recModel: rec,
        yml: ymlText,
        recClasses: dict.length + 1,
        useWinml: useWinml || useGpuFp16,
        gpuOptIn: gpuOptIn,
      );
      engine = built.engine;
    } catch (e) {
      /* the onnxruntime that never opens answers here, the
         message rides the error of the start */
      engineError = '${useWinml ? 'winml' : 'ort'}: $e';
      wlog('engine refused: $engineError');
      return {'ok': false, 'error': engineError!};
    }
    wlog('engine ready, ${dict.length + 1} classes '
        'gpuFp16=$useGpuFp16 gpuDevice=$gpuDeviceIndex');
    return {'ok': true, 'classes': dict.length + 1};
  }

  Future<Map<String, dynamic>> buildProductionAbEngines() async {
    if (productionAbCpu != null && productionAbGpu != null) {
      return {'ok': true};
    }
    if (productionAbError != null) {
      return {'ok': false, 'error': productionAbError};
    }
    if (packArg.isNotEmpty) {
      productionAbError = pack == null
          ? 'unknown ocr pack: $packArg'
          : 'productionAb requires the base OCR bundle';
      wlog('productionAb engines refused: $productionAbError');
      return {'ok': false, 'error': productionAbError};
    }
    OcrGpuFp16OptInConfig? parsedOptIn;
    try {
      parsedOptIn = parseOcrGpuFp16OptInConfig(Platform.environment);
    } catch (e) {
      productionAbError = 'productionAb GPU FP16 opt-in: $e';
      wlog('productionAb engines refused: $productionAbError');
      return {'ok': false, 'error': productionAbError};
    }
    final target = parsedOptIn;
    if (target == null) {
      productionAbError = 'productionAb requires OCR_WINML=1, '
          'OCR_WINML_GPU_FP16=1, OCR_WINML_GPU_DEVICE_INDEX, '
          'OCR_WINML_DXGI_ADAPTER and OCR_WINML_GPU_LUID';
      wlog('productionAb engines refused: $productionAbError');
      return {'ok': false, 'error': productionAbError};
    }
    _OcrProductionEngine? cpu;
    _OcrProductionEngine? gpu;
    try {
      final cpuDet = await _verifiedAsset(ocrDetFile);
      final cpuRec = await _verifiedAsset(ocrBaseRecFile);
      final gpuDet = await _verifiedAsset(ocrGpuFp16DetFile);
      final gpuRec = await _verifiedAsset(ocrGpuFp16RecFile);
      final yml = await _verifiedAsset(ocrBaseDictFile);
      if (cpuDet == null || cpuRec == null || gpuDet == null ||
          gpuRec == null || yml == null) {
        throw StateError('a production A/B OCR asset failed its integrity check');
      }
      final ymlText = utf8.decode(yml);
      final dict = loadRecDict(ymlText);
      if (dict.length != ocrBaseDictChars + 1) {
        throw StateError('the production A/B dictionary has a wrong size');
      }
      cpu = _createProductionEngine(
        detModel: cpuDet,
        recModel: cpuRec,
        yml: ymlText,
        recClasses: dict.length + 1,
        useWinml: true,
      );
      gpu = _createProductionEngine(
        detModel: gpuDet,
        recModel: gpuRec,
        yml: ymlText,
        recClasses: dict.length + 1,
        useWinml: true,
        gpuOptIn: target,
      );
      productionAbCpu = cpu;
      productionAbGpu = gpu;
      productionAbError = null;
      final gpuProviderInfo = productionAbGpu!.providerInfo();
      wlog('productionAb engines ready reference=winml_cpu_fp32 '
          'hypothesis=winml_gpu_fp16_io32 device=${target.deviceIndex} '
          'dxgi=${target.dxgiAdapterIndex} '
          'detDmlNodes=${gpuProviderInfo['det_dml_nodes']}/'
          '${gpuProviderInfo['rec_dml_nodes']}');
      return {'ok': true};
    } catch (e) {
      cpu?.close();
      gpu?.close();
      productionAbCpu = null;
      productionAbGpu = null;
      productionAbError = '$e';
      wlog('productionAb engines refused: $productionAbError');
      return {'ok': false, 'error': productionAbError};
    }
  }

  Future<Map<String, dynamic>> buildBenchmarkEngines(
      int cpuDevice, int gpuDevice) async {
    final key = '$cpuDevice/$gpuDevice/$ocrBenchmarkGpuVariant';
    if (benchmarkKey == key && benchmarkError != null) {
      return {'ok': false, 'error': benchmarkError};
    }
    if (benchmarkKey == key &&
        benchmarkCpuEngine != null &&
        benchmarkGpuEngine != null) {
      return {'ok': true};
    }
    if (benchmarkKey != null && benchmarkKey != key) {
      benchmarkCpuRunner?.close();
      benchmarkGpuRunner?.close();
      benchmarkCpuRunner = null;
      benchmarkGpuRunner = null;
      benchmarkCpuEngine = null;
      benchmarkGpuEngine = null;
      benchmarkCpuInfo = null;
      benchmarkGpuInfo = null;
      benchmarkError = null;
    }
    benchmarkKey = key;
    OcrWinmlRunner? cpuRunner;
    OcrWinmlRunner? gpuRunner;
    try {
      final cpuDet = await _verifiedAsset(ocrDetFile);
      final cpuRec = await _verifiedAsset(ocrBaseRecFile);
      final io16 = ocrBenchmarkGpuVariant == 'io16';
      final squeeze = ocrBenchmarkGpuVariant == 'squeeze';
      final gpuDet = await _verifiedAsset(
          io16 ? ocrBenchmarkFp16Io16DetFile : ocrBenchmarkFp16DetFile);
      final gpuRec = squeeze
          ? await _verifiedBenchmarkRec(workDir)
          : await _verifiedAsset(
              io16 ? ocrBenchmarkFp16Io16RecFile : ocrBenchmarkFp16RecFile);
      final yml = await _verifiedAsset(ocrBaseDictFile);
      if (cpuDet == null || cpuRec == null || gpuDet == null ||
          gpuRec == null || yml == null) {
        throw StateError('a benchmark OCR asset failed its integrity check');
      }
      final ymlText = utf8.decode(yml);
      final dict = loadRecDict(ymlText);
      if (dict.length != ocrBaseDictChars + 1) {
        throw StateError('the benchmark dictionary has a wrong size');
      }
      if (nativeRecognizeWords() == null) {
        throw StateError('the native OCR core never resolved');
      }
      cpuRunner = OcrWinmlRunner.open(
        detModel: cpuDet,
        recModel: cpuRec,
        recClasses: dict.length + 1,
        providerName: 'cpu',
        deviceIndex: cpuDevice,
        benchmark: true,
      );
      gpuRunner = OcrWinmlRunner.open(
        detModel: gpuDet,
        recModel: gpuRec,
        recClasses: dict.length + 1,
        providerName: 'gpu',
        deviceIndex: gpuDevice,
        benchmark: true,
      );
      final cpuInfo = cpuRunner.providerInfo();
      final gpuInfo = gpuRunner.providerInfo();
      if (cpuInfo['actual_provider'] != 'cpu' ||
          gpuInfo['actual_provider'] != 'dml') {
        throw StateError('the benchmark provider was not actually selected');
      }
      benchmarkCpuRunner = cpuRunner;
      benchmarkGpuRunner = gpuRunner;
      benchmarkCpuEngine = OcrEngine(infer: cpuRunner, yml: ymlText);
      benchmarkGpuEngine = OcrEngine(infer: gpuRunner, yml: ymlText);
      benchmarkCpuInfo = cpuInfo;
      benchmarkGpuInfo = gpuInfo;
      benchmarkError = null;
      wlog('benchmark engines ready cpuDevice=$cpuDevice gpuDevice=$gpuDevice '
          'gpuVariant=$ocrBenchmarkGpuVariant '
          'gpuDmlNodes=${gpuInfo['det_dml_nodes']}/'
          '${gpuInfo['rec_dml_nodes']}');
      return {'ok': true};
    } catch (e) {
      cpuRunner?.close();
      gpuRunner?.close();
      benchmarkCpuRunner = null;
      benchmarkGpuRunner = null;
      benchmarkCpuEngine = null;
      benchmarkGpuEngine = null;
      benchmarkCpuInfo = null;
      benchmarkGpuInfo = null;
      benchmarkError = '$e';
      wlog('benchmark engines refused: $benchmarkError');
      return {'ok': false, 'error': benchmarkError};
    }
  }

  Future<Map<String, dynamic>> benchmarkPage(
      int id, Map<String, dynamic> r) async {
    if (r['benchmarkV'] != ocrBenchmarkProtocolVersion) {
      return {'ok': false, 'error': 'benchmark protocol version'};
    }
    final rawCpuDevice = r['cpuDevice'];
    final rawGpuDevice = r['gpuDevice'];
    final rawWarmup = r['warmup'];
    final rawIterations = r['iterations'];
    if (rawCpuDevice is! int || rawGpuDevice is! int ||
        rawCpuDevice < 0 || rawGpuDevice < 0 || rawWarmup is! int ||
        rawIterations is! int || rawWarmup < 0 || rawWarmup > 20 ||
        rawIterations < 1 || rawIterations > 100) {
      return {'ok': false, 'error': 'invalid benchmark parameters'};
    }
    /* The compound validation promotes these dynamic values to int;
       keep the typed locals explicit at the channel boundary. */
    final cpuDevice = rawCpuDevice;
    final gpuDevice = rawGpuDevice;
    final warmup = rawWarmup;
    final iterations = rawIterations;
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
    /* Both configurations receive exactly the same RGB allocation. JPEG
       decoding and RGB conversion are outside the measured loop. */
    final rgb = ocrImageRgb(page);
    final built = await buildBenchmarkEngines(cpuDevice, gpuDevice);
    if (built['ok'] != true) return built;
    final cpuEngine = benchmarkCpuEngine!;
    final gpuEngine = benchmarkGpuEngine!;
    final cpuSamples = <Map<String, dynamic>>[];
    final gpuSamples = <Map<String, dynamic>>[];
    OcrPageResult? cpuLast;
    OcrPageResult? gpuLast;

    Future<OcrPageResult> measure(
        String name, OcrEngine engine, int iteration,
        {bool record = true}) async {
      /* DXGI queries stay outside the measured inference and its CPU time.
         They describe this process's budget, usage and reservation on the
         selected adapter node. */
      final vramBefore = record && name == 'gpu'
          ? benchmarkGpuRunner!.vramInfo()
          : null;
      final cpuBefore = processCpuTimeMs();
      final rssBefore = processRssBytes();
      final watch = Stopwatch()..start();
      final result = await engine.recognizeRgb(rgb, page.width, page.height);
      watch.stop();
      final latencyMs = watch.elapsedMilliseconds;
      final processCpuMs = processCpuTimeMs() - cpuBefore;
      final rssAfter = processRssBytes();
      final peakRssBytes = ProcessInfo.maxRss;
      final vramAfter = record && name == 'gpu'
          ? benchmarkGpuRunner!.vramInfo()
          : null;
      if (record) {
        final sample = <String, dynamic>{
          'iteration': iteration,
          'timestampUnixMs': DateTime.now().millisecondsSinceEpoch,
          'latencyMs': latencyMs,
          'processCpuMs': processCpuMs,
          'rssBeforeBytes': rssBefore,
          'rssAfterBytes': rssAfter,
          'peakRssBytes': peakRssBytes,
        };
        if (name == 'gpu') {
          sample['vramBefore'] = vramBefore;
          sample['vramAfter'] = vramAfter;
        }
        if (name == 'cpu') {
          cpuSamples.add(sample);
          cpuLast = result;
        } else {
          gpuSamples.add(sample);
          gpuLast = result;
        }
      }
      return result;
    }

    try {
      for (var i = 0; i < warmup; i++) {
        await measure('cpu', cpuEngine, -1 - i * 2, record: false);
        await measure('gpu', gpuEngine, -1 - i * 2, record: false);
      }
      for (var i = 0; i < iterations; i++) {
        /* Alternate the order so a thermal or cache bias does not always
           favor the same configuration. */
        if (i.isEven) {
          await measure('cpu', cpuEngine, i);
          await measure('gpu', gpuEngine, i);
        } else {
          await measure('gpu', gpuEngine, i);
          await measure('cpu', cpuEngine, i);
        }
      }
      List<Map<String, dynamic>> wordsOf(OcrPageResult? result) =>
          result == null
              ? <Map<String, dynamic>>[]
              : <Map<String, dynamic>>[
                  for (final w in result.words)
                    OcrWorkerWord(w.text, w.score, w.box.x, w.box.y,
                        w.box.w, w.box.h)
                    .toMap()
                ];
      wlog('benchmark page id=$id iterations=$iterations '
          'cpuSamples=${cpuSamples.length} gpuSamples=${gpuSamples.length}');
      return {
        'ok': true,
        'benchmark': <String, dynamic>{
          'width': page.width,
          'height': page.height,
          'rgbBytes': rgb.length,
          'warmup': warmup,
          'iterations': iterations,
          'cpu': <String, dynamic>{
            'provider': benchmarkCpuInfo,
            'samples': cpuSamples,
            'words': wordsOf(cpuLast),
          },
          'gpu': <String, dynamic>{
            'variant': ocrBenchmarkGpuVariant,
            'provider': benchmarkGpuInfo,
            'samples': gpuSamples,
            'words': wordsOf(gpuLast),
          },
          'workerRssBytes': processRssBytes(),
          'workerPeakRssBytes': ProcessInfo.maxRss,
          'workerCpuTimeMs': processCpuTimeMs(),
          'gpuMemoryBytes': null,
          'gpuUtilizationPercent': null,
          'power': 'power_not_measured',
        },
      };
    } catch (e) {
      wlog('benchmark page id=$id failed: $e');
      return {'ok': false, 'error': 'benchmark: $e'};
    }
  }

  Future<Map<String, dynamic>> productionAbPage(
      int id, Map<String, dynamic> r,
      {required bool wordsDiagnostic}) async {
    final requestError =
        ocrProductionAbRequestError(r, wordsDiagnostic: wordsDiagnostic);
    if (requestError != null) {
      return {'ok': false, 'error': requestError};
    }
    if (wordsDiagnostic &&
        !ocrProductionAbWordsDiagnosticAllowed(Platform.environment)) {
      return {
        'ok': false,
        'error': 'productionAb words require OCR_WINML_DIAGNOSTIC_WORDS=1',
      };
    }
    final warmup = wordsDiagnostic ? 0 : r['warmup'] as int;
    final iterations = wordsDiagnostic ? 1 : r['iterations'] as int;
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
    /* Both production configurations receive exactly the same RGB buffer.
       Decoding and conversion stay outside the measured inference loop. */
    final rgb = ocrImageRgb(page);
    final built = await buildProductionAbEngines();
    if (built['ok'] != true) return built;
    final cpuEngine = productionAbCpu!.engine;
    final gpuEngine = productionAbGpu!.engine;
    final cpuSamples = <Map<String, dynamic>>[];
    final gpuSamples = <Map<String, dynamic>>[];
    OcrPageResult? cpuLast;
    OcrPageResult? gpuLast;

    Future<OcrPageResult> measure(
        String name, OcrEngine currentEngine, int iteration,
        {bool record = true}) async {
      final isGpu = name == 'gpu';
      final vramBefore = record && isGpu
          ? productionAbGpu!.winmlRunner!.vramInfo()
          : null;
      final cpuBefore = processCpuTimeMs();
      final rssBefore = processRssBytes();
      final watch = Stopwatch()..start();
      final result = await currentEngine.recognizeRgb(
          rgb, page.width, page.height);
      watch.stop();
      final latencyMs = watch.elapsedMilliseconds;
      final processCpuMs = processCpuTimeMs() - cpuBefore;
      final rssAfter = processRssBytes();
      final peakRssBytes = ProcessInfo.maxRss;
      final vramAfter = record && isGpu
          ? productionAbGpu!.winmlRunner!.vramInfo()
          : null;
      if (isGpu) {
        gpuLast = result;
      } else {
        cpuLast = result;
      }
      if (record) {
        final sample = <String, dynamic>{
          'iteration': iteration,
          'timestampUnixMs': DateTime.now().millisecondsSinceEpoch,
          'latencyMs': latencyMs,
          'processCpuMs': processCpuMs,
          'rssBeforeBytes': rssBefore,
          'rssAfterBytes': rssAfter,
          'peakRssBytes': peakRssBytes,
        };
        if (isGpu) {
          sample['vramBefore'] = vramBefore;
          sample['vramAfter'] = vramAfter;
          gpuSamples.add(sample);
        } else {
          cpuSamples.add(sample);
        }
      }
      return result;
    }

    try {
      if (wordsDiagnostic) {
        await measure('cpu', cpuEngine, -1, record: false);
        await measure('gpu', gpuEngine, -1, record: false);
      } else {
        for (var i = 0; i < warmup; i++) {
          await measure('cpu', cpuEngine, -1 - i * 2, record: false);
          await measure('gpu', gpuEngine, -1 - i * 2, record: false);
        }
        for (var i = 0; i < iterations; i++) {
          /* Alternate the order so thermal or cache bias does not always
             favor the same production configuration. */
          if (i.isEven) {
            await measure('cpu', cpuEngine, i);
            await measure('gpu', gpuEngine, i);
          } else {
            await measure('gpu', gpuEngine, i);
            await measure('cpu', cpuEngine, i);
          }
        }
      }
      List<Map<String, dynamic>> wordsOf(OcrPageResult? result) =>
          result == null
              ? <Map<String, dynamic>>[]
              : <Map<String, dynamic>>[
                  for (final w in result.words)
                    OcrWorkerWord(w.text, w.score, w.box.x, w.box.y,
                            w.box.w, w.box.h)
                        .toMap()
                ];
      final response = <String, dynamic>{
        'width': page.width,
        'height': page.height,
        'rgbBytes': rgb.length,
        'warmup': warmup,
        'iterations': iterations,
        'reference': 'winml_cpu_fp32',
        'hypothesis': 'winml_gpu_fp16_io32',
        'cpu': <String, dynamic>{
          'name': 'winml_cpu_fp32',
          'provider': productionAbCpu!.providerInfo(),
          'samples': cpuSamples,
          'wordCount': cpuLast?.words.length ?? 0,
        },
        'gpu': <String, dynamic>{
          'name': 'winml_gpu_fp16_io32',
          'provider': productionAbGpu!.providerInfo(),
          'samples': gpuSamples,
          'wordCount': gpuLast?.words.length ?? 0,
        },
        'workerRssBytes': processRssBytes(),
        'workerPeakRssBytes': ProcessInfo.maxRss,
        'workerCpuTimeMs': processCpuTimeMs(),
        'gpuMemoryBytes': null,
        'gpuUtilizationPercent': null,
        'power': 'power_not_measured',
        'paddleParity': 'not_run',
      };
      if (wordsDiagnostic) {
        /* These two fields exist only in the separately gated diagnostic
           response. They are never copied into metrics or worker logs. */
        response['cpuWords'] = wordsOf(cpuLast);
        response['gpuWords'] = wordsOf(gpuLast);
      }
      wlog('productionAb page id=$id diagnostic=$wordsDiagnostic '
          'cpuSamples=${cpuSamples.length} gpuSamples=${gpuSamples.length} '
          'cpuWords=${cpuLast?.words.length ?? 0} '
          'gpuWords=${gpuLast?.words.length ?? 0}');
      final answer = <String, dynamic>{'ok': true};
      answer[wordsDiagnostic ? 'productionAbWords' : 'productionAb'] =
          response;
      return answer;
    } catch (e) {
      wlog('productionAb page id=$id failed: $e');
      return {'ok': false, 'error': 'productionAb: $e'};
    }
  }

  Future<Map<String, dynamic>> realignPage(
      int id, Map<String, dynamic> r) async {
    final pageWidthPt = r['pageWidthPt'];
    final pageHeightPt = r['pageHeightPt'];
    if (pageWidthPt is! num || pageHeightPt is! num ||
        !(pageWidthPt > 0) || !(pageHeightPt > 0)) {
      return {'ok': false, 'error': 'bad realign page size'};
    }
    /* Lot 523: the final JPEG answers the quality the user chose in
       the fold-out menu of the screen; anything but a sane int keeps
       the 90 of the road. */
    final rawQuality = r['quality'];
    final quality = rawQuality is int && rawQuality >= 10 &&
            rawQuality <= 100
        ? rawQuality
        : kRealignJpegQuality;
    final sidecar =
        File('${inDir.path}/${ocrRequestPayloadName(token, id)}');
    Uint8List? jpeg;
    try {
      jpeg = sidecar.readAsBytesSync();
      sidecar.deleteSync();
    } catch (_) {
      /* a request without its raster answers its error */
    }
    final bytes = jpeg;
    if (bytes == null) return {'ok': false, 'error': 'no image'};

    final watch = Stopwatch()..start();
    DeskewPageCache? cache;
    var completed = false;
    void progress(String phase, double fraction) {
      final map = <String, dynamic>{
        'id': id,
        'token': token,
        'phase': phase,
        'fraction': fraction,
      };
      File('${outDir.path}/${ocrProgressFileName(token, id)}')
          .writeAsStringSync(jsonEncode(map));
      wlog('realign id=$id progress phase=$phase fraction=$fraction '
          'elapsedMs=${watch.elapsedMilliseconds}');
    }

    void mark(String stage) {
      wlog('realign id=$id stage=$stage '
          'elapsedMs=${watch.elapsedMilliseconds}');
      logMemory('realign-$stage');
    }

    try {
      /* Realign is a pixel road only. It never calls buildEngine and never
         loads the detection or recognition models of ordinary OCR. Lot
         518: the sidecar decodes through the shared image core, the
         one decoder of the app, and the deskewed answer rides its
         encoder. */
      final core = imageConvertNative();
      if (core == null) {
        return {'ok': false, 'error': 'the image conversion core never '
            'resolved'};
      }
      final page = core.decodeRgb(bytes);
      progress('decode', 0.05);
      mark('decode ${page.width}x${page.height}');

      final widthPt = pageWidthPt.toDouble();
      final heightPt = pageHeightPt.toDouble();
      final dpiW = page.width * 72.0 / widthPt;
      final dpiH = page.height * 72.0 / heightPt;
      if (!(dpiW > 0) || !(dpiH > 0) ||
          (dpiW - dpiH).abs() > dpiW * 0.02) {
        return {'ok': false, 'error': 'realign page aspect ratio'};
      }
      final dpi = (dpiW + dpiH) / 2.0;
      final rgb = page.rgb;
      final native = nativeDeskew();
      if (native == null) {
        return {'ok': false, 'error': 'the native deskew core never resolved'};
      }
      final options = native.defaultOptions();
      wlog('realign id=$id options min=${options.minAngleDeg} '
          'max=${options.maxAngleDeg} coarse=${options.coarseStepDeg} '
          'fine=${options.fineStepDeg} margin=${options.marginFraction} '
          'analysisMaxSide=${options.analysisMaxSide}');
      final estimate = native.estimate(rgb, page.width, page.height, options);
      progress('estimate', 0.25);
      mark('estimate status=${estimate.status} '
          'angle=${estimate.angleDeg} correction=${estimate.correctionDeg} '
          'validZones=${estimate.validZones} '
          'inlierZones=${estimate.inlierZones} '
          'evaluations=${estimate.angleEvaluations}');
      for (var i = 0; i < estimate.zones.length; i++) {
        final z = estimate.zones[i];
        wlog('realign id=$id zone=$i valid=${z.valid} inlier=${z.inlier} '
            'lines=${z.lineCount} angle=${z.angleDeg} '
            'variance=${z.varianceDeg2} weight=${z.weight} score=${z.score}');
      }

      final applied = estimate.canApply;
      var outputWidth = page.width;
      var outputHeight = page.height;
      var outputPageWidthPt = widthPt;
      var outputPageHeightPt = heightPt;
      var outputName = '';
      if (applied) {
        progress('prepare', 0.40);
        final expected =
            deskewExpandedDimensions(page.width, page.height,
                estimate.correctionDeg);
        if (expected[0] > kRealignMaxSide ||
            expected[1] > kRealignMaxSide ||
            expected[0] * expected[1] * 3 > kRealignMaxCacheBytes) {
          throw StateError('realign cache budget');
        }
        final created = native.createCache(
            rgb, page.width, page.height, estimate.correctionDeg,
            maxCacheMb: kRealignMaxCacheBytes ~/ (1024 * 1024));
        cache = created;
        if (created.width != expected[0] ||
            created.height != expected[1]) {
          throw StateError('dimension mismatch: native answered '
              '${created.width}x${created.height}, expected '
              '${expected[0]}x${expected[1]}');
        }
        outputWidth = created.width;
        outputHeight = created.height;
        /* The native resampling keeps the pixels-per-point scale. The canvas
           grows with the rotated page, so the physical page grows too and the
           effective DPI stays the planned value. */
        outputPageWidthPt = outputWidth * 72.0 / dpi;
        outputPageHeightPt = outputHeight * 72.0 / dpi;
        final metricsError = validateOcrRealignMetrics(
          sourceWidth: page.width,
          sourceHeight: page.height,
          outputWidth: outputWidth,
          outputHeight: outputHeight,
          sourcePageWidthPt: widthPt,
          sourcePageHeightPt: heightPt,
          outputPageWidthPt: outputPageWidthPt,
          outputPageHeightPt: outputPageHeightPt,
          dpi: dpi,
        );
        if (metricsError.isNotEmpty) {
          throw StateError(metricsError);
        }
        mark('prepare applied=true cache=${outputWidth}x$outputHeight');

        progress('jpeg', 0.65);
        final outputJpeg = core.encodeRgb(created.rgb, outputWidth,
            outputHeight, ImageConvertRequest(quality: quality));
        if (outputJpeg.length < 4 ||
            outputJpeg[0] != 0xff || outputJpeg[1] != 0xd8) {
          throw StateError('jpeg encoding failed');
        }
        outputName = ocrRealignOutputName(token, id);
        File('${outDir.path}/$outputName')
            .writeAsBytesSync(outputJpeg, flush: true);
        progress('jpeg', 0.95);
        mark('jpeg bytes=${outputJpeg.length} quality=$quality');
      } else {
        progress('prepare', 0.95);
        mark('prepare applied=false cache=original');
      }

      final result = OcrRealignResult(
        applied: applied,
        status: estimate.status,
        angleDeg: estimate.angleDeg,
        correctionDeg: estimate.correctionDeg,
        validZones: estimate.validZones,
        inlierZones: estimate.inlierZones,
        dispersionDeg: estimate.dispersionDeg,
        inlierWeightRatio: estimate.inlierWeightRatio,
        sourceWidth: page.width,
        sourceHeight: page.height,
        outputWidth: outputWidth,
        outputHeight: outputHeight,
        sourcePageWidthPt: widthPt,
        sourcePageHeightPt: heightPt,
        outputPageWidthPt: outputPageWidthPt,
        outputPageHeightPt: outputPageHeightPt,
        dpi: dpi,
        zones: [
          for (final z in estimate.zones)
            OcrDeskewZone(
              angleDeg: z.angleDeg,
              varianceDeg2: z.varianceDeg2,
              weight: z.weight,
              score: z.score,
              lineCount: z.lineCount,
              valid: z.valid,
              inlier: z.inlier,
            ),
        ],
      );
      completed = true;
      return {
        'ok': true,
        'realign': result.toMap(),
        if (outputName.isNotEmpty) 'bin': outputName,
      };
    } catch (e) {
      wlog('realign id=$id failed elapsedMs=${watch.elapsedMilliseconds}: $e');
      logMemory('realign-failed');
      return {'ok': false, 'error': 'realign: $e'};
    } finally {
      cache?.dispose();
      if (!completed) {
        try {
          final stale = File('${outDir.path}/${ocrRealignOutputName(token, id)}');
          if (stale.existsSync()) stale.deleteSync();
        } catch (_) {}
      }
      wlog('realign id=$id cache released '
          'elapsedMs=${watch.elapsedMilliseconds}');
      logMemory('realign-cache-released');
    }
  }

  /// The diagnostic comparison of the colour and gray roads. The JPEG
  /// sidecar is read once, the decoded RGB page stays in this process,
  /// and each variant owns its deskew cache only until its OCR answer.
  /// No intermediate JPEG or raw RGB sidecar is written between Deskew
  /// and recognition; the ordinary recognize/realign road still uses
  /// those sidecars and is measured separately by its own logs.
  Future<Map<String, dynamic>> comparePage(
      int id, Map<String, dynamic> r) async {
    final pageWidthPt = r['pageWidthPt'];
    final pageHeightPt = r['pageHeightPt'];
    if (pageWidthPt is! num || pageHeightPt is! num ||
        !(pageWidthPt > 0) || !(pageHeightPt > 0)) {
      return {'ok': false, 'error': 'bad compare page size'};
    }
    final rawLevels = r['grayLevels'];
    final grayLevels = rawLevels is int && rawLevels >= 2 &&
            rawLevels <= 256
        ? rawLevels
        : kOcrCompareGrayLevels;
    final rawThreshold = r['threshold'];
    final threshold = rawThreshold is int && rawThreshold >= 0 &&
            rawThreshold <= 255
        ? rawThreshold
        : kOcrCompareThreshold;
    if (r['compareV'] != ocrCompareProtocolVersion) {
      return {'ok': false, 'error': 'compare protocol version'};
    }

    final sidecar =
        File('${inDir.path}/${ocrRequestPayloadName(token, id)}');
    Uint8List? jpeg;
    var sidecarDeleted = false;
    try {
      jpeg = sidecar.readAsBytesSync();
      sidecar.deleteSync();
      sidecarDeleted = true;
    } catch (_) {
      /* a request without its raster answers its error */
    }
    final bytes = jpeg;
    if (bytes == null) return {'ok': false, 'error': 'no image'};

    final boot = await buildEngine();
    if (boot['ok'] != true) return boot;
    final ocr = engine;
    if (ocr == null) {
      return {'ok': false, 'error': 'the OCR engine never built'};
    }
    final core = imageConvertNative();
    if (core == null) {
      return {'ok': false, 'error': 'the image conversion core never resolved'};
    }
    final native = nativeDeskew();
    if (native == null) {
      return {'ok': false, 'error': 'the native deskew core never resolved'};
    }
    final recognize = nativeRecognizeWords();
    if (recognize == null) {
      return {'ok': false, 'error': 'the native OCR core never resolved'};
    }

    final decodeWatch = Stopwatch()..start();
    final page = core.decodeRgb(bytes);
    final decodeMs = decodeWatch.elapsedMilliseconds;
    final decodeRssBytes = processRssBytes();
    logMemory('compare-decode ${page.width}x${page.height}');
    final rgb = page.rgb;
    final variants = <String, dynamic>{};
    final conversionMs = <String, int>{};
    final conversionRssBytes = <String, int>{'rgb': decodeRssBytes};

    Future<Map<String, dynamic>> runVariant(
        String name, Uint8List inputRgb) async {
      final total = Stopwatch()..start();
      DeskewPageCache? cache;
      try {
        final deskewWatch = Stopwatch()..start();
        final estimate = native.estimate(
            inputRgb, page.width, page.height, native.defaultOptions());
        final applied = estimate.canApply;
        if (applied) {
          final expected = deskewExpandedDimensions(
              page.width, page.height, estimate.correctionDeg);
          if (expected[0] > kRealignMaxSide ||
              expected[1] > kRealignMaxSide ||
              expected[0] * expected[1] * 3 > kRealignMaxCacheBytes) {
            throw StateError('compare cache budget');
          }
          cache = native.createCache(
              inputRgb, page.width, page.height, estimate.correctionDeg,
              maxCacheMb: kRealignMaxCacheBytes ~/ (1024 * 1024));
        }
        final deskewMs = deskewWatch.elapsedMilliseconds;
        final deskewRssBytes = processRssBytes();
        final outputWidth = cache?.width ?? page.width;
        final outputHeight = cache?.height ?? page.height;
        final ocrRgb = cache?.rgb ?? inputRgb;
        final ocrWatch = Stopwatch()..start();
        final nativeWords = recognize(
            ocrRgb, outputWidth, outputHeight, ocr.yml, ocr.infer);
        final ocrMs = ocrWatch.elapsedMilliseconds;
        final ocrRssBytes = processRssBytes();
        var words = <OcrWorkerWord>[
          for (final word in nativeWords)
            OcrWorkerWord(word.text, word.score, word.x, word.y,
                word.w, word.h),
        ];
        words = ocrAssignLineIds(words);
        final currentCache = cache;
        if (currentCache != null) {
          final nativeForTransform = <NativeOcrWord>[
            for (final word in words)
              (text: word.text, score: word.score, x: word.x, y: word.y,
                  w: word.w, h: word.h),
          ];
          final quads = native.transformWords(
              nativeForTransform, currentCache.toOriginal);
          words = ocrRestoreDeskewedWords(words, quads);
        }
        total.stop();
        final endRssBytes = processRssBytes();
        logMemory('compare-$name-end');
        wlog('compare id=$id variant=$name totalMs=${total.elapsedMilliseconds} '
            'deskewMs=$deskewMs ocrMs=$ocrMs words=${words.length} '
            'applied=$applied');
        return {
          'ok': true,
          'text': ocrPageText(words),
          'words': [for (final word in words) word.toMap()],
          'metrics': {
            'totalMs': total.elapsedMilliseconds,
            'deskewMs': deskewMs,
            'ocrMs': ocrMs,
            'applied': applied,
            'angleDeg': estimate.angleDeg,
            'correctionDeg': estimate.correctionDeg,
            'sourceWidth': page.width,
            'sourceHeight': page.height,
            'outputWidth': outputWidth,
            'outputHeight': outputHeight,
            'wordCount': words.length,
            'keptWordCount': ocrKeepConfident(words).length,
            'deskewRssBytes': deskewRssBytes,
            'ocrRssBytes': ocrRssBytes,
            'endRssBytes': endRssBytes,
            'rssBytes': endRssBytes,
            'peakRssBytes': ProcessInfo.maxRss,
          },
        };
      } catch (e) {
        wlog('compare id=$id variant=$name failed: $e');
        return {'ok': false, 'error': '$e'};
      } finally {
        cache?.dispose();
      }
    }

    Future<Map<String, dynamic>> runConverted(
        String name, Uint8List Function() convert) async {
      final watch = Stopwatch()..start();
      final converted = convert();
      conversionMs[name] = watch.elapsedMilliseconds;
      conversionRssBytes[name] = processRssBytes();
      return runVariant(name, converted);
    }

    variants['rgb'] = await runVariant('rgb', rgb);
    variants['gray140'] = await runConverted('gray140', () =>
        ocrCompareGrayLevelsRgb(
            rgb, page.width, page.height, grayLevels));
    variants['threshold140'] = await runConverted('threshold140', () =>
        ocrCompareThresholdRgb(
            rgb, page.width, page.height, threshold));
    logMemory('compare-end');
    return {
      'ok': true,
      'compare': {
        'grayLevels': grayLevels,
        'threshold': threshold,
        'inputBytes': bytes.length,
        'inputSidecarDeleted': sidecarDeleted,
        'intermediateSidecarWrites': 0,
        'intermediateSidecarReads': 0,
        'decodeMs': decodeMs,
        'decodeRssBytes': decodeRssBytes,
        'conversionMs': conversionMs,
        'conversionRssBytes': conversionRssBytes,
        'rssBytes': processRssBytes(),
        'peakRssBytes': ProcessInfo.maxRss,
        'variants': variants,
      },
    };
  }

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
