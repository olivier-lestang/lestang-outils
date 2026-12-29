/* The client of the confined OCR worker ( lot 338b ): the editor
   spawns the same executable with --ocr-worker inside the OS
   sandbox ( no network, the working folder alone writable ) and
   talks to it through the file channel with a session token (
   the lot 191 pattern ). The JPEG of the page rides a binary
   sidecar of the request, the words of the answer ride the JSON.
   The watchdog checks the child every three seconds: a violation
   kills it and wakes onViolation, a quiet death wakes onDied and
   the caller decides ( the respawn policy of the pool lands with
   the lot 339 ). A worker that never starts throws and the
   caller answers its honest dialog.
    */
import 'dart:async';
import 'dart:io';
import 'dart:typed_data' show Uint8List;

import 'package:lestang_outils/core/design_log.dart'
    show designDebugLog;
import 'package:lestang_outils/core/os_sandbox/os_sandbox.dart';
import 'package:lestang_outils/core/worker_death.dart'
    show bundleLogTail, describeExitCode;
import 'package:lestang_outils/core/os_sandbox/sandbox_lifecycle.dart'
    show markSandboxAlive;
import 'package:lestang_outils/core/workers.dart' show AppWorkers;

import 'ocr_page_metrics.dart' show ocrPageMetricsJson;
import 'ocr_realign_plan.dart' show kRealignJpegQuality;
import 'ocr_winml_config.dart'
    show ocrProductionAbMemoryOverrideAllowed;
import 'ocr_worker_protocol.dart';

/// The timeout of one recognize call: the engine builds on the
/// first ask ( seconds of session creation on the 31 Mio of the
/// models ) and a dense page walks hundreds of crops, the cap
/// stays generous.
const Duration kOcrCallTimeout = Duration(seconds: 120);

/// Deskew adds native estimation and one full-page resampling before OCR.
/// A timeout kills the child because deleting its request cannot stop native code.
const Duration kOcrRealignCallTimeout = Duration(seconds: 300);

/// Three full OCR passes in one diagnostic worker: the comparison keeps
/// a longer watchdog than one ordinary recognition call.
const Duration kOcrCompareCallTimeout = Duration(seconds: 600);

/// A real-page benchmark runs warmup plus two interleaved configurations
/// for every measured iteration. Dense pages can legitimately exceed the
/// comparison probe's ten-minute watchdog, so this diagnostic gets its own
/// longer bound instead of being killed halfway through a report.
const Duration kOcrBenchmarkCallTimeout = Duration(minutes: 30);

/// Production A/B uses the same generous bound as the real-page benchmark,
/// but keeps its own timeout and error channel.
const Duration kOcrProductionAbCallTimeout = Duration(minutes: 30);

class OcrWorkerClient implements OcrPoolWorker, OcrDeskewWorker, OcrPageWorker {
  OcrWorkerClient._(this.process, this.workDir, this.token,
      {this.memoryMb}) {
    Directory('$workDir/in').createSync(recursive: true);
    Directory('$workDir/out').createSync(recursive: true);
  }

  final SandboxedProcess process;
  final String workDir;

  /// The benchmark-only Job Object override. Production A/B refuses to use a
  /// worker started with this diagnostic override.
  final int? memoryMb;

  /// The session token, rides in every file name and is
  /// validated in every response.
  final String token;
  int _id = 0;
  Timer? _pollTimer;
  Timer? _safety;
  Timer? _watchdog;
  /// The last beat of the stamp of the live run ( lot 430 ).
  DateTime? _aliveAt;
  StreamSubscription<FileSystemEvent>? _watch;
  bool _watchOk = false;
  bool _passQueued = false;
  bool _fastPoll = false;
  bool _dead = false;
  final Map<int, Completer<Map<String, dynamic>>> _pending = {};
  final Map<int, void Function(OcrRealignProgress)> _progress = {};

  /// Called when the watchdog sees the child leave its
  /// confinement: the client is already dead, the caller decides.
  void Function(String message)? onViolation;

  /// Called when the watchdog sees the child die: the caller
  /// respawns or answers its fallback ( the lot 339 wires the
  /// policy of the respawn ).
  void Function()? onDied;

  /// A dead client answers at once, no call ever writes into the
  /// deleted working folder.
  @override
  bool get dead => _dead;

  String? _lastRecognizeError;

  /// The cause of the latest null recognize answer, when the channel
  /// supplied one. The probe writes it into its report instead of
  /// reducing a crash or a timeout to a generic refusal ( lot 485 ).
  String? get lastRecognizeError => _lastRecognizeError;

  String? _lastRealignError;

  String? _lastCompareError;
  String? _lastBenchmarkError;
  String? _lastProductionAbError;
  String? _lastProductionAbWordsError;

  /// The cause of the latest real-page benchmark refusal.
  String? get lastBenchmarkError => _lastBenchmarkError;

  /// The cause of the latest production A/B measurement refusal.
  String? get lastProductionAbError => _lastProductionAbError;

  /// The cause of the latest local word-difference diagnostic refusal.
  String? get lastProductionAbWordsError => _lastProductionAbWordsError;

  /// The cause of the latest diagnostic comparison refusal.
  String? get lastCompareError => _lastCompareError;

  /// The cause of the latest realign refusal, timeout or malformed answer.
  String? get lastRealignError => _lastRealignError;

  /// Spawns the OCR worker inside the OS sandbox. Throws when no
  /// confinement is available ( fail closed, the lot 191 stance
  /// ): the caller answers its dialog and never walks the models
  /// in the UI process. Lot 350: [pack] names a pinned pack, its
  /// id rides the argv and the worker walks its models, a null
  /// pack answers the socle of the fifty languages. [memoryMb] is an
  /// optional diagnostic Job Object override; null keeps the platform
  /// default.
  static Future<OcrWorkerClient> start(
      {String? pack,
      int? detCap,
      int? memoryMb,
      String? benchmarkRecModel}) async {
    /* the working folder lives inside the profile folder of the
       confinement container when the platform offers one, the
       system temp answers the rest */
    final basePath = await containerWorkDir() ?? Directory.systemTemp.path;
    final workDir = await Directory(basePath).createTemp('lestang-ocr-');
    final token = newSessionToken();
    if (benchmarkRecModel != null && benchmarkRecModel.isNotEmpty) {
      /* Benchmark-only diagnostic weights ride in the one folder the
         confined worker can read. Production callers never pass this
         argument, and the worker verifies the copied bytes before use. */
      File(benchmarkRecModel)
          .copySync('${workDir.path}/benchmark-rec.onnx');
    }
    await hardenSandboxDir(workDir.path);
    /* lot 430: the folder of a live run carries a stamp from its
       birth, the sweep of the pool tells it from the folder of a run
       that died ( the lot 417 recipe, word for word ) */
    markSandboxAlive(workDir.path);
    final profile = SandboxProfile.forCurrent(
        workDir: workDir.path, readDirs: const []);
    final argv = [kOcrWorkerArg, workDir.path, token];
    if (pack != null && pack.isNotEmpty) argv.add(pack);
    /* lot 476: the probe pins the cap of the detector of its worker,
       a flag the worker strips before it reads the positions above
       ( the app never passes it ) */
    if (detCap != null && detCap > 0) {
      argv.add('$kOcrDetCapFlag$detCap');
    }
    final proc = await SandboxedProcess.start(profile,
        Platform.resolvedExecutable, argv, memoryMb: memoryMb);
    final client =
        OcrWorkerClient._(proc, workDir.path, token, memoryMb: memoryMb);
    /* the status bar counts the worker processes ( lot 293 ) */
    AppWorkers.processes++;
    client._startWatch();
    client._watchdog = Timer.periodic(
        const Duration(seconds: 3), (_) => client._checkConfined());
    return client;
  }

  /* the watch on the out/ folder carries the answers, the poll
     stays the safety net of a missed event: it walks ONLY while
     calls wait, an idle client wakes nothing but the watchdog (
     the lot 229 + 206ter stance of the render client ) */
  void _startWatch() {
    try {
      _watch = Directory('$workDir/out').watch().listen(
          (_) => _wake(),
          onError: (Object e) => _watchDown(e));
      _watchOk = true;
    } catch (e) {
      _watchDown(e);
    }
  }

  void _watchDown(Object e) {
    _watchOk = false;
    _watch?.cancel();
    _watch = null;
    designDebugLog('ocr worker: out watch down: $e, the poll '
        'alone carries the answers');
    _schedule();
  }

  void _wake() {
    if (_dead || !_watchOk) return;
    if (_passQueued) return;
    _passQueued = true;
    Timer(const Duration(milliseconds: 20), () {
      _passQueued = false;
      if (_dead) return;
      _poll();
    });
  }

  void _schedule() {
    if (_dead) return;
    if (_watchOk) {
      final want = _pending.isNotEmpty;
      if (want == (_safety?.isActive ?? false)) return;
      _safety?.cancel();
      _safety = null;
      if (want) {
        _safety = Timer.periodic(
            const Duration(milliseconds: 500), (_) => _poll());
      }
      return;
    }
    /* a refused watch walks the old poll alone, fast while calls
       wait, slow once idle */
    final wantFast = _pending.isNotEmpty;
    if (_pollTimer != null && wantFast == _fastPoll) return;
    _pollTimer?.cancel();
    _fastPoll = wantFast;
    _pollTimer = Timer.periodic(
        Duration(milliseconds: wantFast ? 20 : 500), (_) => _poll());
  }

  void _poll() {
    if (_dead) return;
    final out = Directory('$workDir/out');
    List<File> files;
    try {
      files = out.listSync().whereType<File>().toList();
    } catch (_) {
      return;
    }
    final responsePrefix = 'res-$token-';
    final progressPrefix = 'prg-$token-';
    for (final f in files) {
      try {
        /* Only this session's responses and progress are read. A planted file
           is dropped without a look; a half-written JSON file waits next pass. */
        final name = f.path.split(RegExp(r'[\\/]')).last;
        final isResponse = name.startsWith(responsePrefix);
        final isProgress = name.startsWith(progressPrefix);
        final isRealignPayload = name.startsWith('realign-$token-') &&
            name.endsWith('.jpg');
        if (isRealignPayload && !isResponse && !isProgress) {
          /* The worker flushes the JPEG before the JSON response. Never
             delete it as an unknown file: the response names it below. */
          continue;
        }
        if (!isResponse && !isProgress) {
          f.deleteSync();
          continue;
        }
        final r = parseResponse(f.readAsStringSync());
        if (r == null) continue;
        f.deleteSync();
        if (r['token'] != token) continue;
        if (isProgress) {
          final progress = OcrRealignProgress.fromMap(r);
          if (progress == null) continue;
          final callback = _progress[progress.id];
          if (callback != null) {
            try {
              callback(progress);
            } catch (e) {
              designDebugLog('ocr worker: progress callback failed: $e');
            }
          }
          continue;
        }
        final id = r['id'];
        if (id is int) {
          if (r['ok'] != true) {
            try {
              final stale = File('${out.path}/${ocrRealignOutputName(token, id)}');
              if (stale.existsSync()) stale.deleteSync();
            } catch (_) {}
          }
          /* The v2 realign answer names its JPEG sidecar only after the bytes
             are flushed. Read that exact session file before completing the
             JSON waiter; a half-written JSON never deletes the sidecar. */
          final bin = r['bin'];
          if (r['ok'] == true && bin is String &&
              r['realign'] is Map<String, dynamic>) {
            final expected = ocrRealignOutputName(token, id);
            if (bin != expected) {
              r['ok'] = false;
              r['error'] = 'unexpected realign payload';
            } else {
              try {
                final payload = File('${out.path}/$expected');
                final raw = payload.readAsBytesSync();
                payload.deleteSync();
                final realign = r['realign'];
                if (realign is Map<String, dynamic>) {
                  realign['jpegBytes'] = raw;
                } else {
                  r['ok'] = false;
                  r['error'] = 'missing realign result';
                }
              } catch (e) {
                r['ok'] = false;
                r['error'] = 'realign payload: $e';
              }
            }
          }
          _progress.remove(id);
          final c = _pending.remove(id);
          c?.complete(r);
        }
      } catch (_) {
        /* a half written response waits the next pass */
      }
    }
    _schedule();
  }

  /* the watchdog of the lot 191: the child must stay inside its
     job, a violation kills it, a quiet death wakes onDied */
  Future<void> _checkConfined() async {
    if (_dead) return;
    /* lot 430: the stamp of the live run, one beat per minute ( the
       watchdog walks every three seconds ) */
    final now = DateTime.now();
    final beat = _aliveAt;
    if (beat == null || now.difference(beat) >= const Duration(minutes: 1)) {
      _aliveAt = now;
      markSandboxAlive(workDir);
    }
    final pid = process.pid;
    if (pid == null) return; /* spawned through Process.start */
    final r = await checkSpawnedConfined(pid);
    /* Cancellation may have killed the worker while this await was pending.
       A voluntary death must never re-enter the crash path of the pool. */
    if (_dead) return;
    if (r == null) return;
    /* lot 488: private bytes alone did not prove which commit counter
       refused the native allocation. Sample the job and system counters
       only while a call waits, plus on death, before either early return. */
    final alive = r['alive'] == true;
    if (_pending.isNotEmpty || !alive) {
      final commitMb = r['commitMb'];
      final jobMemoryLimitMb = r['jobMemoryLimitMb'];
      final jobPeakMemoryMb = r['jobPeakMemoryMb'];
      final systemCommitMb = r['systemCommitMb'];
      final systemCommitLimitMb = r['systemCommitLimitMb'];
      final systemCommitPeakMb = r['systemCommitPeakMb'];
      designDebugLog('ocr worker memory: commitMb=$commitMb '
          'jobMemoryLimitMb=$jobMemoryLimitMb '
          'jobPeakMemoryMb=$jobPeakMemoryMb '
          'systemCommitMb=$systemCommitMb '
          'systemCommitLimitMb=$systemCommitLimitMb '
          'systemCommitPeakMb=$systemCommitPeakMb alive=$alive');
    }
    if (!alive) {
      onDied?.call();
      final exit = r['exitCode'];
      await _die(exit is int
          ? 'worker died, ${describeExitCode(exit)}'
          : 'worker died');
      return;
    }
    final inJob = r['inJob'] == true;
    final integrity = r['integrity'] is int ? r['integrity'] as int : 0;
    final appContainer = r['appContainer'];
    if (inJob && (appContainer == true || integrity <= 0x1000)) {
      return;
    }
    onViolation?.call('ocr worker pid $pid out of confinement '
        '(inJob=$inJob integrity=$integrity '
        'appContainer=$appContainer)');
    await _die('sandbox violation');
  }

  Future<void> _die(String error) async {
    if (_dead) return;
    _dead = true;
    designDebugLog('ocr worker: the client dies ($error)');
    /* the last words of the child live in its working folder, the
       client relays them before the folder leaves */
    try {
      final f = File('$workDir/worker-debug.log');
      if (f.existsSync()) {
        for (final line in f.readAsLinesSync()) {
          if (line.trim().isNotEmpty) {
            designDebugLog('ocr worker (dart): $line');
          }
        }
      }
    } catch (_) {
      /* the relay never blocks the death */
    }
    /* lot 493: the confined worker writes its markers in the design
       log of the bundle, next to the executable, not in its working
       folder. Its tail joins the death report: " no marker " becomes
       an information again, not an absence of proof. */
    final tail = bundleLogTail();
    if (tail.isNotEmpty) {
      designDebugLog('ocr worker: the bundle log tail at death: $tail');
    }
    _watch?.cancel();
    _safety?.cancel();
    _pollTimer?.cancel();
    _watchdog?.cancel();
    _watch = null;
    _safety = null;
    _pollTimer = null;
    _watchdog = null;
    for (final c in _pending.values) {
      c.complete({'ok': false, 'error': error});
    }
    _pending.clear();
    _progress.clear();
    AppWorkers.processes--;
    if (AppWorkers.processes < 0) AppWorkers.processes = 0;
    await process.kill();
    try {
      Directory(workDir).deleteSync(recursive: true);
    } catch (_) {}
  }

  Future<Map<String, dynamic>> _send(Map<String, dynamic> r,
      {Duration timeout = const Duration(seconds: 60)}) {
    if (_dead) {
      return Future<Map<String, dynamic>>.value(
          const <String, dynamic>{'ok': false, 'error': 'worker died'});
    }
    final id = ++_id;
    r['id'] = id;
    r['token'] = token;
    /* the version of the channel rides every request */
    r['v'] = channelProtocolVersion;
    final c = Completer<Map<String, dynamic>>();
    _pending[id] = c;
    File('$workDir/in/${requestFileName(token, id)}')
        .writeAsStringSync(encodeRequest(r));
    _schedule();
    return c.future.timeout(timeout);
  }

  /// Builds the engine of the worker ( the models, the dictionary,
  /// the sessions ): true when the worker answers ready, false
  /// answers the missing library or the broken asset and the
  /// error rides the design log.
  @override
  Future<bool> startEngine() async {
    try {
      final r = await _send(ocrStartCmd());
      if (r['ok'] == true) return true;
      designDebugLog('ocr worker: the engine refused to start: '
          '${r['error']}');
      return false;
    } catch (e) {
      designDebugLog('ocr worker: the start never answered: $e');
      return false;
    }
  }

  /// Recognizes the words of one page image ( the JPEG bytes the
  /// render worker answered ), null when the worker refuses, dies
  /// or stays mute: the caller answers its honest dialog.
  @override
  Future<List<OcrWorkerWord>?> recognize(Uint8List jpeg) async {
    _lastRecognizeError = null;
    if (_dead) {
      _lastRecognizeError = 'worker died';
      return null;
    }
    final id = ++_id;
    final r = ocrRecognizeCmd();
    r['id'] = id;
    r['token'] = token;
    r['v'] = channelProtocolVersion;
    /* the image lands in its sidecar BEFORE the request that
       names it, the worker never reads a half written jpeg */
    File('$workDir/in/${ocrRequestPayloadName(token, id)}')
        .writeAsBytesSync(jpeg);
    final c = Completer<Map<String, dynamic>>();
    _pending[id] = c;
    File('$workDir/in/${requestFileName(token, id)}')
        .writeAsStringSync(encodeRequest(r));
    _schedule();
    try {
      final res = await c.future.timeout(kOcrCallTimeout);
      if (res['ok'] != true) {
        final rawError = res['error'];
        final error = rawError == null || rawError.toString().isEmpty
            ? 'refused'
            : rawError.toString();
        _lastRecognizeError = error;
        designDebugLog('ocr worker: recognize refused: $error');
        return null;
      }
      final words = res['words'];
      if (words is! List) {
        _lastRecognizeError = 'malformed response';
        designDebugLog(
            'ocr worker: recognize refused: malformed response');
        return null;
      }
      final out = <OcrWorkerWord>[];
      for (final w in words) {
        if (w is Map<String, dynamic>) {
          final one = OcrWorkerWord.fromMap(w);
          if (one != null) out.add(one);
        }
      }
      return out;
    } catch (e) {
      _lastRecognizeError = '$e';
      designDebugLog('ocr worker: recognize failed ( timeout of '
          'the mute worker or dead worker ): $e');
      return null;
    }
  }

  /// Page-aware variant used by the editor for per-page debug metrics.
  /// Recognizes the words of one page image ( the JPEG bytes the
  /// render worker answered ), null when the worker refuses, dies
  /// or stays mute: the caller answers its honest dialog.
  @override
  Future<List<OcrWorkerWord>?> recognizePage(Uint8List jpeg,
      {String? document,
      int? page,
      bool metrics = false,
      double? pageWidthPt,
      double? pageHeightPt}) async {
    _lastRecognizeError = null;
    if (_dead) {
      _lastRecognizeError = 'worker died';
      return null;
    }
    final id = ++_id;
    final r = ocrRecognizeCmd(
        document: document,
        page: page,
        metrics: metrics,
        pageWidthPt: pageWidthPt,
        pageHeightPt: pageHeightPt);
    r['id'] = id;
    r['token'] = token;
    r['v'] = channelProtocolVersion;
    /* the image lands in its sidecar BEFORE the request that
       names it, the worker never reads a half written jpeg */
    File('$workDir/in/${ocrRequestPayloadName(token, id)}')
        .writeAsBytesSync(jpeg);
    final c = Completer<Map<String, dynamic>>();
    _pending[id] = c;
    File('$workDir/in/${requestFileName(token, id)}')
        .writeAsStringSync(encodeRequest(r));
    _schedule();
    try {
      final res = await c.future.timeout(kOcrCallTimeout);
      final rawMetrics = res['metrics'];
      if (metrics && rawMetrics is Map<String, dynamic>) {
        designDebugLog('ocr page metrics '
            '${ocrPageMetricsJson(rawMetrics)}');
      }
      if (res['ok'] != true) {
        final rawError = res['error'];
        final error = rawError == null || rawError.toString().isEmpty
            ? 'refused'
            : rawError.toString();
        _lastRecognizeError = error;
        designDebugLog('ocr worker: recognize refused: $error');
        return null;
      }
      final words = res['words'];
      if (words is! List) {
        _lastRecognizeError = 'malformed response';
        designDebugLog(
            'ocr worker: recognize refused: malformed response');
        return null;
      }
      final out = <OcrWorkerWord>[];
      for (final w in words) {
        if (w is Map<String, dynamic>) {
          final one = OcrWorkerWord.fromMap(w);
          if (one != null) out.add(one);
        }
      }
      return out;
    } catch (e) {
      _lastRecognizeError = '$e';
      designDebugLog('ocr worker: recognize failed ( timeout of '
          'the mute worker or dead worker ): $e');
      return null;
    }
  }

  /// Runs the RGB, 140-level gray and threshold-140 comparison in one
  /// confined worker. The JPEG rides the usual sidecar; the worker keeps
  /// the decoded page and every deskewed cache in memory between stages.
  Future<Map<String, dynamic>?> compare(
    Uint8List jpeg, {
    required double pageWidthPt,
    required double pageHeightPt,
    int grayLevels = 140,
    int threshold = 140,
  }) async {
    _lastCompareError = null;
    if (_dead) {
      _lastCompareError = 'worker died';
      return null;
    }
    final id = ++_id;
    final sidecar = File('$workDir/in/${ocrRequestPayloadName(token, id)}');
    final c = Completer<Map<String, dynamic>>();
    try {
      final r = ocrCompareCmd(pageWidthPt, pageHeightPt,
          grayLevels: grayLevels, threshold: threshold);
      r['id'] = id;
      r['token'] = token;
      r['v'] = channelProtocolVersion;
      sidecar.writeAsBytesSync(jpeg);
      _pending[id] = c;
      File('$workDir/in/${requestFileName(token, id)}')
          .writeAsStringSync(encodeRequest(r));
      _schedule();
      final res = await c.future.timeout(kOcrCompareCallTimeout);
      if (res['ok'] != true) {
        final rawError = res['error'];
        _lastCompareError = rawError == null ||
                rawError.toString().isEmpty
            ? 'refused'
            : rawError.toString();
        return null;
      }
      final raw = res['compare'];
      if (raw is! Map<String, dynamic>) {
        _lastCompareError = 'malformed compare response';
        return null;
      }
      return Map<String, dynamic>.from(raw);
    } on TimeoutException {
      _lastCompareError = 'compare timeout';
      await _die('compare timeout');
      return null;
    } catch (e) {
      _pending.remove(id);
      try {
        if (sidecar.existsSync()) sidecar.deleteSync();
      } catch (_) {}
      _lastCompareError = '$e';
      return null;
    }
  }

  /// Runs the interleaved CPU FP32/GPU FP16 benchmark in the confined
  /// worker. The response contains samples and words for the dedicated
  /// comparison report; ordinary logs receive counts only.
  Future<Map<String, dynamic>?> benchmark(
    Uint8List jpeg, {
    required int cpuDevice,
    required int gpuDevice,
    int warmup = 3,
    int iterations = 10,
  }) async {
    _lastBenchmarkError = null;
    if (_dead) {
      _lastBenchmarkError = 'worker died';
      return null;
    }
    final id = ++_id;
    final sidecar = File('$workDir/in/${ocrRequestPayloadName(token, id)}');
    final c = Completer<Map<String, dynamic>>();
    try {
      final r = ocrBenchmarkCmd(
        cpuDevice: cpuDevice,
        gpuDevice: gpuDevice,
        warmup: warmup,
        iterations: iterations,
      );
      r['id'] = id;
      r['token'] = token;
      r['v'] = channelProtocolVersion;
      sidecar.writeAsBytesSync(jpeg);
      _pending[id] = c;
      File('$workDir/in/${requestFileName(token, id)}')
          .writeAsStringSync(encodeRequest(r));
      _schedule();
      final res = await c.future.timeout(kOcrBenchmarkCallTimeout);
      if (res['ok'] != true) {
        _lastBenchmarkError = res['error']?.toString() ?? 'refused';
        return null;
      }
      final raw = res['benchmark'];
      if (raw is! Map<String, dynamic>) {
        _lastBenchmarkError = 'malformed benchmark response';
        return null;
      }
      return Map<String, dynamic>.from(raw);
    } on TimeoutException {
      _lastBenchmarkError = 'benchmark timeout';
      await _die('benchmark timeout');
      return null;
    } catch (e) {
      _pending.remove(id);
      try {
        if (sidecar.existsSync()) sidecar.deleteSync();
      } catch (_) {}
      _lastBenchmarkError = '$e';
      return null;
    }
  }

  /// Sends one production A/B request. The measurement response contains
  /// samples and technical counters only; recognized words stay in the
  /// separate, explicitly gated diagnostic response.
  Future<Map<String, dynamic>?> _sendProductionAb(
    Uint8List jpeg,
    Map<String, dynamic> request, {
    required bool wordsDiagnostic,
  }) async {
    if (wordsDiagnostic) {
      _lastProductionAbWordsError = null;
    } else {
      _lastProductionAbError = null;
    }
    void setError(String error) {
      if (wordsDiagnostic) {
        _lastProductionAbWordsError = error;
      } else {
        _lastProductionAbError = error;
      }
    }

    if (!ocrProductionAbMemoryOverrideAllowed(memoryMb)) {
      setError('productionAb does not allow a memory override');
      return null;
    }
    if (_dead) {
      setError('worker died');
      return null;
    }
    final id = ++_id;
    final sidecar = File('$workDir/in/${ocrRequestPayloadName(token, id)}');
    final c = Completer<Map<String, dynamic>>();
    try {
      request['id'] = id;
      request['token'] = token;
      request['v'] = channelProtocolVersion;
      sidecar.writeAsBytesSync(jpeg);
      _pending[id] = c;
      File('$workDir/in/${requestFileName(token, id)}')
          .writeAsStringSync(encodeRequest(request));
      _schedule();
      final res = await c.future.timeout(kOcrProductionAbCallTimeout);
      if (res['ok'] != true) {
        setError(res['error']?.toString() ?? 'refused');
        try {
          if (sidecar.existsSync()) sidecar.deleteSync();
        } catch (_) {}
        return null;
      }
      final raw = res[
          wordsDiagnostic ? 'productionAbWords' : 'productionAb'];
      if (raw is! Map<String, dynamic>) {
        setError(wordsDiagnostic
            ? 'malformed productionAb words response'
            : 'malformed productionAb response');
        return null;
      }
      return Map<String, dynamic>.from(raw);
    } on TimeoutException {
      final error = wordsDiagnostic
          ? 'productionAb words timeout'
          : 'productionAb timeout';
      setError(error);
      await _die(error);
      return null;
    } catch (e) {
      _pending.remove(id);
      try {
        if (sidecar.existsSync()) sidecar.deleteSync();
      } catch (_) {}
      setError('$e');
      return null;
    }
  }

  /// Measures the explicit WinML CPU FP32 reference against the opt-in
  /// production GPU FP16 io32 engine on the same RGB buffer.
  Future<Map<String, dynamic>?> productionAb(
    Uint8List jpeg, {
    int warmup = 3,
    int iterations = 10,
  }) =>
      _sendProductionAb(
        jpeg,
        ocrProductionAbCmd(warmup: warmup, iterations: iterations),
        wordsDiagnostic: false,
      );

  /// Runs the separate local word-difference diagnostic. The worker refuses
  /// this call unless OCR_WINML_DIAGNOSTIC_WORDS=1 was explicitly supplied.
  Future<Map<String, dynamic>?> productionAbWords(Uint8List jpeg) =>
      _sendProductionAb(
        jpeg,
        ocrProductionAbWordsCmd(),
        wordsDiagnostic: true,
      );

  @override
  Future<OcrRealignResult?> realign(Uint8List jpeg,
      {required double pageWidthPt,
      required double pageHeightPt,
      int quality = kRealignJpegQuality,
      void Function(OcrRealignProgress progress)? onProgress}) async {
    _lastRealignError = null;
    if (_dead) {
      _lastRealignError = 'worker died';
      return null;
    }
    final id = ++_id;
    final sidecar = File('$workDir/in/${ocrRequestPayloadName(token, id)}');
    final c = Completer<Map<String, dynamic>>();
    try {
      final r = ocrRealignCmd(pageWidthPt, pageHeightPt, quality);
      r['id'] = id;
      r['token'] = token;
      r['v'] = channelProtocolVersion;
      /* The image lands before the request, exactly as ordinary recognize. */
      sidecar.writeAsBytesSync(jpeg);
      _pending[id] = c;
      if (onProgress != null) _progress[id] = onProgress;
      File('$workDir/in/${requestFileName(token, id)}')
          .writeAsStringSync(encodeRequest(r));
      _schedule();
      final res = await c.future.timeout(kOcrRealignCallTimeout);
      if (res['ok'] != true) {
        final rawError = res['error'];
        final error = rawError == null || rawError.toString().isEmpty
            ? 'refused'
            : rawError.toString();
        _lastRealignError = error;
        designDebugLog('ocr worker: realign refused: $error');
        return null;
      }
      final raw = res['realign'];
      if (raw is! Map<String, dynamic>) {
        _lastRealignError = 'malformed realign response';
        designDebugLog('ocr worker: $_lastRealignError');
        return null;
      }
      final result = OcrRealignResult.fromMap(raw);
      if (result == null) {
        _lastRealignError = 'malformed realign result';
        designDebugLog('ocr worker: $_lastRealignError');
        return null;
      }
      designDebugLog('ocr worker: realign id=$id applied=${result.applied} '
          'status=${result.status} '
          'angle=${result.angleDeg.toStringAsFixed(2)} '
          'correction=${result.correctionDeg.toStringAsFixed(2)} '
          'jpeg=${result.jpegBytes?.length ?? 0}');
      return result;
    } on TimeoutException {
      _lastRealignError = 'realign timeout';
      designDebugLog('ocr worker: realign id=$id timed out, killing the child');
      await _die('realign timeout');
      return null;
    } catch (e) {
      _pending.remove(id);
      _progress.remove(id);
      try {
        if (sidecar.existsSync()) sidecar.deleteSync();
      } catch (_) {}
      _lastRealignError = '$e';
      designDebugLog('ocr worker: realign id=$id failed: $e');
      return null;
    }
  }

  @override
  Future<void> cancelRealign() => _die('realign cancelled');

  @override
  Future<void> dispose() => _die('worker disposed');
}
