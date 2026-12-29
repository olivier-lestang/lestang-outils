/* Engine construction and page operations for the confined OCR worker.
   This textual part shares the private context and top-level helpers;
   it is not compiled as a separate module. */

part of 'ocr_worker_main.dart';

extension _OcrWorkerOperations on _OcrWorkerContext {
  /// One interactive page, with an optional structured performance record.
  /// The record is attached to the response and mirrored to worker-debug.log;
  /// it never contains recognised words or a full document path.
  Future<Map<String, dynamic>> recognizePage(
      int id, Map<String, dynamic> r) async {
    final metricsRequested = r['metrics'] == true;
    final rawDocument = r['document'];
    final rawPage = r['page'];
    final rawWidthPt = r['pageWidthPt'];
    final rawHeightPt = r['pageHeightPt'];
    final pageWidthPt = rawWidthPt is num && rawWidthPt.isFinite &&
            rawWidthPt > 0
        ? rawWidthPt.toDouble()
        : null;
    final pageHeightPt = rawHeightPt is num && rawHeightPt.isFinite &&
            rawHeightPt > 0
        ? rawHeightPt.toDouble()
        : null;
    final document =
        ocrDocumentLogName(rawDocument is String ? rawDocument : null);
    final page = rawPage is int ? rawPage : 0;
    final total = Stopwatch()..start();
    final stages = <String, int>{};
    final stageMemory = <String, Map<String, int>>{};
    final rssBefore = processRssBytes();
    final cpuBefore = processCpuTimeMs();
    final systemBefore = systemMemory();
    var status = 'error';
    var provider = <String, dynamic>{'status': 'unavailable'};
    Map<String, dynamic>? vramBefore;
    Map<String, dynamic>? vramAfter;
    Map<String, dynamic>? nativeTiming;
    var wordCount = 0;
    var jpegBytes = 0;
    var imageWidth = 0;
    var imageHeight = 0;

    void snapshot(String stage) {
      if (!metricsRequested) return;
      stageMemory[stage] = <String, int>{
        'rssBytes': processRssBytes(),
        'cpuTimeMs': processCpuTimeMs(),
      };
    }

    Map<String, dynamic> readProvider() {
      final built = productionEngine;
      if (built == null) {
        if (engine == null) return <String, dynamic>{'status': 'unavailable'};
        return <String, dynamic>{
          'status': 'ok',
          'runtime': 'onnxruntime',
          'actual_provider': 'cpu',
          'gpu_fp16_opt_in': engineGpuRequested ? 1 : 0,
        };
      }
      try {
        if (built.winmlRunner != null) {
          final info = ocrProviderLog(built.providerInfo());
          info['runtime'] = 'winml';
          return info;
        }
        return <String, dynamic>{
          'status': 'ok',
          'runtime': 'onnxruntime',
          'actual_provider': 'cpu',
          'gpu_fp16_opt_in': 0,
        };
      } catch (_) {
        return <String, dynamic>{'status': 'unavailable'};
      }
    }

    Map<String, dynamic> readVram() {
      final runner = productionEngine?.winmlRunner;
      if (runner == null) return <String, dynamic>{'status': 'not_applicable'};
      try {
        return ocrVramLog(runner.vramInfo());
      } catch (_) {
        return <String, dynamic>{'status': 'unavailable'};
      }
    }

    Future<Map<String, dynamic>> run() async {
      final bootWatch = Stopwatch()..start();
      final boot = await buildEngine();
      stages['engineBuildMs'] = bootWatch.elapsedMilliseconds;
      snapshot('engine');
      if (boot['ok'] != true) return boot;
      if (metricsRequested) {
        provider = readProvider();
        vramBefore = readVram();
      }

      final sidecarWatch = Stopwatch()..start();
      final sidecar =
          File('${inDir.path}/${ocrRequestPayloadName(token, id)}');
      Uint8List? jpeg;
      try {
        jpeg = sidecar.readAsBytesSync();
        sidecar.deleteSync();
      } catch (_) {
        /* a request without its image answers its error */
      }
      stages['sidecarReadMs'] = sidecarWatch.elapsedMilliseconds;
      snapshot('sidecar');
      if (jpeg == null) return <String, dynamic>{'ok': false, 'error': 'no image'};
      jpegBytes = jpeg.length;

      final decodeWatch = Stopwatch()..start();
      final pageImage = decodeImage(jpeg);
      stages['jpegDecodeMs'] = decodeWatch.elapsedMilliseconds;
      snapshot('decode');
      if (pageImage == null) {
        return <String, dynamic>{'ok': false, 'error': 'no image'};
      }
      imageWidth = pageImage.width;
      imageHeight = pageImage.height;

      final conversionWatch = Stopwatch()..start();
      final rgb = ocrImageRgb(pageImage);
      stages['rgbConversionMs'] = conversionWatch.elapsedMilliseconds;
      snapshot('rgb');

      DeskewPageCache? deskewCache;
      DeskewNative? deskew;
      final deskewInfo = <String, dynamic>{'status': 'unavailable'};
      final layoutInfo = <String, dynamic>{'status': 'unavailable'};
      try {
        var recognitionRgb = rgb;
        var recognitionWidth = pageImage.width;
        var recognitionHeight = pageImage.height;

        /* Deskew is a page transform, not a silent zero-degree fallback.
           The affine correction is applied only beyond the absolute 0.5
           degree gate; smaller estimates keep the original raster. */
        final deskewWatch = Stopwatch()..start();
        deskew = nativeDeskew();
        if (deskew != null) {
          try {
            final estimate = deskew.estimate(
                rgb, pageImage.width, pageImage.height);
            final apply = estimate.status == deskewStatusOk &&
                estimate.correctionDeg.isFinite &&
                estimate.correctionDeg.abs() > 0.5;
            deskewInfo
              ..['status'] = estimate.status
              ..['angleDeg'] = estimate.angleDeg
              ..['correctionDeg'] = estimate.correctionDeg
              ..['applied'] = apply
              ..['validZones'] = estimate.validZones
              ..['inlierZones'] = estimate.inlierZones;
            if (apply) {
              final created = deskew.createCache(
                  rgb, pageImage.width, pageImage.height,
                  estimate.correctionDeg);
              deskewCache = created;
              recognitionRgb = created.rgb;
              recognitionWidth = created.width;
              recognitionHeight = created.height;
            }
          } catch (e) {
            /* A deskew failure never prevents the ordinary OCR walk. */
            deskewCache?.dispose();
            deskewCache = null;
            recognitionRgb = rgb;
            recognitionWidth = pageImage.width;
            recognitionHeight = pageImage.height;
            deskewInfo
              ..['status'] = 'error'
              ..['applied'] = false
              ..['error'] = e.toString();
            wlog('ocr deskew fallback id=$id: $e');
          }
        }
        stages['deskewMs'] = deskewWatch.elapsedMilliseconds;
        snapshot('deskew');

        /* PP-Layout reads the deskewed raster when a cache exists. Fewer
           than three usable text zones keeps the legacy coverage path. */
        setNativeLayoutBoxes(const <NativeLayoutBox>[]);
        final layoutRunner = productionEngine?.layoutRunner;
        if (layoutRunner != null) {
          final layoutWatch = Stopwatch()..start();
          try {
            final blocks = layoutRunner.recognize(
                recognitionRgb, recognitionWidth, recognitionHeight);
            final nativeBoxes = ocrLayoutNativeBoxes(
                blocks, recognitionWidth, recognitionHeight);
            layoutInfo
              ..['status'] = 'ok'
              ..['zones'] = blocks.length
              ..['textZones'] = nativeBoxes.length;
            for (final block in blocks) {
              final priority = ocrLayoutMergePriority(
                  block, recognitionWidth, recognitionHeight);
              wlog('ocr layout block id=$id class=${block.classId} '
                  'score=${block.score.toStringAsFixed(3)} '
                  'box=${block.left.toStringAsFixed(1)},'
                  '${block.top.toStringAsFixed(1)},'
                  '${block.right.toStringAsFixed(1)},'
                  '${block.bottom.toStringAsFixed(1)} '
                  'priority=${priority.toStringAsFixed(1)} '
                  'pageNumber=${ocrLayoutIsPageNumberBlock(
                      block, recognitionWidth, recognitionHeight)}');
            }
            if (nativeBoxes.length >= 3) {
              final applied = setNativeLayoutBoxes(nativeBoxes);
              layoutInfo['applied'] = applied;
              if (!applied) layoutInfo['status'] = 'fallback';
            } else {
              layoutInfo['status'] = 'fallback';
              layoutInfo['applied'] = false;
            }
          } catch (e) {
            layoutInfo
              ..['status'] = 'error'
              ..['applied'] = false
              ..['error'] = e.toString();
            wlog('ocr layout fallback id=$id: $e');
          } finally {
            stages['layoutMs'] = layoutWatch.elapsedMilliseconds;
            snapshot('layout');
          }
        } else if (productionEngine?.layoutError != null) {
          layoutInfo['status'] = 'error';
          layoutInfo['error'] = productionEngine!.layoutError;
        }
        wlog('ocr page id=$id deskew=${deskewInfo['status']} '
            'angle=${deskewInfo['angleDeg']} layout=${layoutInfo['status']} '
            'zones=${layoutInfo['zones']} applied=${layoutInfo['applied']}');

        /* Zero clears a previous page when the request has no geometry.
           The planner classifies the physical PDF page, never the expanded
           deskewed raster, so the original points stay unchanged. */
        final geometrySet = setNativePageGeometry(
            pageWidthPt ?? 0, pageHeightPt ?? 0);
        final timingEnabled =
            metricsRequested && setNativePageTimingEnabled(true);
        final nativeWatch = Stopwatch()..start();
        try {
          final res = await engine!.recognizeRgb(
              recognitionRgb, recognitionWidth, recognitionHeight);
          stages['nativeRecognitionMs'] = nativeWatch.elapsedMilliseconds;
          if (timingEnabled) nativeTiming = nativePageTiming();
          var words = <OcrWorkerWord>[
            for (final w in res.words)
              OcrWorkerWord(w.text, w.score, w.box.x, w.box.y, w.box.w,
                  w.box.h)
          ];
          words = ocrAssignLineIds(words);
          final currentCache = deskewCache;
          if (currentCache != null) {
            final nativeForTransform = <NativeOcrWord>[
              for (final word in words)
                (text: word.text, score: word.score, x: word.x, y: word.y,
                    w: word.w, h: word.h),
            ];
            final quads = deskew!.transformWords(
                nativeForTransform, currentCache.toOriginal);
            words = ocrRestoreDeskewedWords(words, quads);
          }
          wordCount = words.length;
          return <String, dynamic>{
            'ok': true,
            'words': <Map<String, dynamic>>[
              for (final w in words) w.toMap(),
            ],
            'deskew': deskewInfo,
            'layout': layoutInfo,
          };
        } catch (e) {
          stages['nativeRecognitionMs'] = nativeWatch.elapsedMilliseconds;
          if (timingEnabled) nativeTiming = nativePageTiming();
          rethrow;
        } finally {
          if (geometrySet) setNativePageGeometry(0, 0);
          setNativeLayoutBoxes(const <NativeLayoutBox>[]);
          if (timingEnabled) setNativePageTimingEnabled(false);
          if (metricsRequested) vramAfter = readVram();
          snapshot('native');
        }
      } finally {
        deskewCache?.dispose();
      }
    }

    late Map<String, dynamic> response;
    try {
      response = await run();
      status = response['ok'] == true ? 'ok' : 'error';
    } catch (e) {
      status = 'error';
      response = <String, dynamic>{'ok': false, 'error': '$e'};
    } finally {
      total.stop();
      stages['totalMs'] = total.elapsedMilliseconds;
      snapshot('end');
      if (metricsRequested) {
        final systemAfter = systemMemory();
        final metrics = <String, dynamic>{
          'document': document,
          'page': page,
          'requestId': id,
          'status': status,
          'stagesMs': stages,
          'words': wordCount,
          'image': <String, dynamic>{
            'jpegBytes': jpegBytes,
            'width': imageWidth,
            'height': imageHeight,
          },
          'memory': <String, dynamic>{
            'rssBeforeBytes': rssBefore,
            'rssAfterBytes': processRssBytes(),
            'peakRssBytes': ProcessInfo.maxRss,
            'cpuBeforeMs': cpuBefore,
            'cpuAfterMs': processCpuTimeMs(),
            'systemTotalBytes': systemBefore?.totalBytes,
            'systemAvailableBeforeBytes': systemBefore?.availableBytes,
            'systemAvailableAfterBytes': systemAfter?.availableBytes,
            'byStage': stageMemory,
          },
          'provider': provider,
          'gpu': <String, dynamic>{
            'requested': engineGpuRequested,
            'used': provider['actual_provider'] == 'dml' ||
                    provider['actual_provider'] == 'gpu'
                ? true
                : provider['actual_provider'] == 'cpu'
                    ? false
                    : null,
            'vramBefore':
                vramBefore ?? <String, dynamic>{'status': 'unavailable'},
            'vramAfter':
                vramAfter ?? <String, dynamic>{'status': 'unavailable'},
            'attribution': 'process_adapter_node_not_system_wide',
            'gpuMemoryBytes': null,
            'gpuUtilizationPercent': null,
          },
          'native': nativeTiming ?? <String, dynamic>{'status': 'unavailable'},
        };
        response['metrics'] = metrics;
        wlog('ocr_page_metrics ${ocrPageMetricsJson(metrics)}');
      }
    }
    return response;
  }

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
    final layout = await _verifiedAsset(ocrLayoutFile);
    final layoutConfig = await _verifiedAsset(ocrLayoutConfigFile);
    if (layout == null || layoutConfig == null) {
      wlog('layout asset unavailable, default coverage fallback');
    }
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
    engineGpuRequested = gpuOptIn != null;
    try {
      final built = _createProductionEngine(
        detModel: det,
        recModel: rec,
        yml: ymlText,
        recClasses: dict.length + 1,
        layoutModel: layout,
        useWinml: useWinml || useGpuFp16,
        gpuOptIn: gpuOptIn,
      );
      engine = built.engine;
      productionEngine = built;
      if (built.layoutError != null) {
        wlog('layout unavailable: ${built.layoutError}');
      }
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
      /* Lot 617: the io16 control assets are gone, io32 is the only
         FP16 frontier of the benchmark, squeeze keeps its own rec. */
      final squeeze = ocrBenchmarkGpuVariant == 'squeeze';
      final gpuDet = await _verifiedAsset(ocrBenchmarkFp16DetFile);
      final gpuRec = squeeze
          ? await _verifiedBenchmarkRec(workDir)
          : await _verifiedAsset(ocrBenchmarkFp16RecFile);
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
        toDeskewed:
            cache == null ? null : List<double>.of(cache.toDeskewed),
        toOriginal:
            cache == null ? null : List<double>.of(cache.toOriginal),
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
    final dpiW = page.width * 72.0 / pageWidthPt.toDouble();
    final dpiH = page.height * 72.0 / pageHeightPt.toDouble();
    if (!(dpiW > 0) || !(dpiH > 0) ||
        (dpiW - dpiH).abs() > dpiW * 0.02) {
      return {'ok': false, 'error': 'compare page aspect ratio'};
    }
    final dpi = (dpiW + dpiH) / 2.0;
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
        /* Recognition runs on the deskewed raster when a cache exists. Its
           physical geometry follows that raster, never the source PDF page. */
        final outputPageWidthPt = outputWidth * 72.0 / dpi;
        final outputPageHeightPt = outputHeight * 72.0 / dpi;
        final geometrySet = setNativePageGeometry(
            outputPageWidthPt, outputPageHeightPt);
        late final List<NativeOcrWord> nativeWords;
        try {
          nativeWords = recognize(
              ocrRgb, outputWidth, outputHeight, ocr.yml, ocr.infer);
        } finally {
          if (geometrySet) setNativePageGeometry(0, 0);
        }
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

}
