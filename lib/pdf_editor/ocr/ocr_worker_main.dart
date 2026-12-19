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
   SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:convert' show jsonEncode, utf8;
import 'dart:io';
import 'dart:typed_data' show Uint8List;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:image/image.dart' show decodeJpg;
import 'package:lestang_outils/core/memory.dart'
    show processRssBytes, systemMemory;

import 'ocr_assets.dart';
import 'ocr_deskew_geometry.dart' show ocrRestoreDeskewedWords;
import 'ocr_deskew_native.dart'
    show DeskewPageCache, nativeDeskew;
import 'ocr_dict.dart' show loadRecDict;
import 'ocr_engine.dart';
import 'ocr_text.dart' show ocrAssignLineIds, ocrPageText;
import 'ocr_native.dart' show nativeRecognizeWords, setNativeDetCap;
import 'ocr_onnx.dart';
import 'ocr_raster.dart' show kOcrRasterMaxSide;
import 'ocr_rec_trace.dart'
    show setOcrRecTraceEnabled, setOcrRecTraceHashEnabled;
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

String _memoryMiB(int? bytes) => bytes == null
    ? 'unknown'
    : (bytes / (1024 * 1024)).toStringAsFixed(1);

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
    wlog('engine build starts');
    final det = await _verifiedAsset(ocrDetFile);
    /* lot 350: the pack owns its rec model and its dict, the
       socle answers the rest */
    final rec = await _verifiedAsset(pack?.model ?? ocrBaseRecFile);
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
    if (nativeRecognizeWords() == null) {
      /* lot 421: the message names the CAUSE, not the symptom. A
         symbol the runner never exported read like a broken document
         in the three logs of the 15/12, which all said the same
         line: the core never resolved */
      engineError = 'the native OCR core never resolved: the runner '
          'exports no pdfo_recognize_rgb, PDFO_EXPORT is missing from '
          'native/pdf_ocr/pdf_ocr_native.h ( the desktop runner links '
          'it, DynamicLibrary.process() reads its export table )';
      wlog('engine refused: $engineError');
      return {'ok': false, 'error': engineError!};
    }
    try {
      final runner = OcrOnnxRunner.open(
          detModel: det, recModel: rec, recClasses: dict.length + 1);
      engine = OcrEngine(infer: runner, yml: ymlText);
    } catch (e) {
      /* the onnxruntime that never opens answers here, the
         message rides the error of the start */
      engineError = 'ort: $e';
      wlog('engine refused: $engineError');
      return {'ok': false, 'error': engineError!};
    }
    wlog('engine ready, ${dict.length + 1} classes');
    return {'ok': true, 'classes': dict.length + 1};
  }

  Future<Map<String, dynamic>> realignPage(int id) async {
    final boot = await buildEngine();
    if (boot['ok'] != true) return boot;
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

    final watch = Stopwatch()..start();
    DeskewPageCache? cache;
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
      final page = decodeJpg(jpeg);
      if (page == null) return {'ok': false, 'error': 'no image'};
      progress('decode', 0.05);
      mark('decode ${page.width}x${page.height}');

      final rgb = ocrImageRgb(page);
      final native = nativeDeskew();
      if (native == null) {
        return {'ok': false, 'error': 'the native deskew core never resolved'};
      }
      final options = native.defaultOptions();
      wlog('realign id=$id options min=${options.minAngleDeg} '
          'max=${options.maxAngleDeg} coarse=${options.coarseStepDeg} '
          'fine=${options.fineStepDeg} margin=${options.marginFraction} '
          'analysisMaxSide=${options.analysisMaxSide}');
      final estimate =
          native.estimate(rgb, page.width, page.height, options);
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
      var recognitionRgb = rgb;
      var recognitionWidth = page.width;
      var recognitionHeight = page.height;
      if (applied) {
        final created = native.createCache(
            rgb, page.width, page.height, estimate.correctionDeg);
        cache = created;
        if (created.width > kOcrRasterMaxSide ||
            created.height > kOcrRasterMaxSide) {
          throw StateError('the expanded deskew cache exceeds '
              '$kOcrRasterMaxSide pixels: ${created.width}x${created.height}');
        }
        recognitionRgb = created.rgb;
        recognitionWidth = created.width;
        recognitionHeight = created.height;
      }
      progress('prepare', 0.40);
      final cacheLabel = cache == null
          ? 'original'
          : '${recognitionWidth}x$recognitionHeight';
      mark('prepare applied=$applied cache=$cacheLabel');

      progress('ocr', 0.45);
      final recognized = await engine!.recognizeRgb(
          recognitionRgb, recognitionWidth, recognitionHeight);
      progress('ocr', 0.85);
      mark('ocr words=${recognized.words.length}');

      var words = <OcrWorkerWord>[
        for (final w in recognized.words)
          OcrWorkerWord(w.text, w.score, w.box.x, w.box.y, w.box.w, w.box.h),
      ];
      words = ocrAssignLineIds(words);
      /* Text and reading order are frozen in OCR space. Only geometry changes
         below; recomputing bands on the inclined original would merge lines. */
      final text = ocrPageText(words);
      if (applied) {
        final nativeWords = [
          for (final w in words)
            (
              text: w.text,
              score: w.score,
              x: w.x,
              y: w.y,
              w: w.w,
              h: w.h,
            ),
        ];
        final quads = native.transformWords(nativeWords, cache!.toOriginal);
        words = ocrRestoreDeskewedWords(words, quads);
      }
      progress('transform', 0.95);
      mark('transform words=${words.length} textChars=${text.length}');

      final result = OcrRealignResult(
        applied: applied,
        status: estimate.status,
        angleDeg: estimate.angleDeg,
        correctionDeg: estimate.correctionDeg,
        validZones: estimate.validZones,
        inlierZones: estimate.inlierZones,
        dispersionDeg: estimate.dispersionDeg,
        inlierWeightRatio: estimate.inlierWeightRatio,
        words: words,
        text: text,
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
      return {'ok': true, 'realign': result.toMap()};
    } catch (e) {
      wlog('realign id=$id failed elapsedMs=${watch.elapsedMilliseconds}: $e');
      logMemory('realign-failed');
      return {'ok': false, 'error': 'realign: $e'};
    } finally {
      cache?.dispose();
      wlog('realign id=$id cache released '
          'elapsedMs=${watch.elapsedMilliseconds}');
      logMemory('realign-cache-released');
    }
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
      return realignPage(id);
    }
    if (cmd == 'recognize') {
      final boot = await buildEngine();
      if (boot['ok'] != true) return boot;
      /* the JPEG of the page rides the sidecar of the request,
         the bytes leave with the answer */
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
      final page = decodeJpg(jpeg);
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
