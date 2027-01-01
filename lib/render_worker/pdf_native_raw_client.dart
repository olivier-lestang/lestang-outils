part of 'pdf_render_client.dart';

// Persistent dedicated C++ PDF worker for Windows. Open, JPEG, raw tiles and
// every structure read use this process. Every raw tile owns one unnamed
// section lease; no refusal falls back to pdfrx or to another PDF route.

class _PdfNativeOpenResult {
  const _PdfNativeOpenResult(this.doc, this.refusal);

  final WorkerDoc? doc;
  final String? refusal;
}

bool _pdfNativeRawConfined(Map<String, dynamic>? status) {
  if (status == null) return false;
  return status['alive'] == true &&
      status['inJob'] == true &&
      status['appContainer'] == true &&
      status['privateDesktop'] == true &&
      status['integrityKnown'] == true &&
      status['integrity'] == 4096 &&
      status['jobMemoryLimitMb'] == 2048;
}

class _PdfNativeWorker {
  _PdfNativeWorker._(this.process, this.workDir, this.token) {
    Directory('$workDir/in').createSync(recursive: true);
    Directory('$workDir/out').createSync(recursive: true);
  }

  final SandboxedProcess process;
  final String workDir;
  final String token;
  final Map<int, Completer<Map<String, dynamic>>> _pending = {};
  final Map<String, String> _copies = {};
  final Map<String, WorkerDoc> _docs = {};
  final Map<String, Future<_PdfNativeOpenResult>> _opens = {};
  int _id = 0;
  int _copyId = 0;
  int _activeLeases = 0;
  int _nativeLogLen = 0;
  Timer? _timer;
  Timer? _watchdog;
  StreamSubscription<FileSystemEvent>? _watch;
  bool _passQueued = false;
  bool _dead = false;
  bool _idleSleep = false;
  DateTime _aliveAt = DateTime.fromMillisecondsSinceEpoch(0);

  void Function(String message)? onViolation;
  void Function()? onDied;

  int get activeLeaseCount => _activeLeases;
  bool get isDead => _dead;
  int get pendingCount => _pending.length;

  Map<String, dynamic> probeSnapshot() {
    List<String> outFiles = const [];
    try {
      outFiles = Directory('$workDir/out')
          .listSync()
          .whereType<File>()
          .map((f) => f.path.split(RegExp(r'[\\/]')).last)
          .toList()
        ..sort();
    } catch (_) {}
    return <String, dynamic>{
      'pid': process.pid,
      'workDir': workDir,
      'outFiles': outFiles,
      'activeLeases': _activeLeases,
      'dead': _dead,
    };
  }

  static Future<_PdfNativeWorker> start() async {
    if (!Platform.isWindows) {
      throw UnsupportedError('the dedicated raw worker is Windows only');
    }
    final container = await containerWorkDir();
    if (container == null) {
      throw StateError('no AppContainer folder: '
          '${containerWorkDirFailure ?? 'unknown refusal'}');
    }
    final workDir = await Directory(container).createTemp('lestang-render-');
    SandboxedProcess? spawned;
    _PdfNativeWorker? client;
    try {
      markSandboxAlive(workDir.path);
      final hardened = await hardenSandboxDir(workDir.path);
      if (!hardened) {
        throw StateError('the native raw workDir could not be hardened');
      }
      final acl = await readDirAcl(workDir.path);
      renderDebugLog('native raw start: workDir=${workDir.path} acl=$acl');
      final token = newSessionToken();
      final profile = SandboxProfile.forCurrent(
          workDir: workDir.path, readDirs: [Directory.current.path]);
      final exe =
          '${File(Platform.resolvedExecutable).parent.path}/LestangPdfWorker.exe';
      final proc = await SandboxedProcess.start(
          profile, exe, ['--pdf-worker', workDir.path, token],
          memoryMb: 2048,
          windowsBundleSibling: 'LestangPdfWorker.exe');
      spawned = proc;
      final pid = proc.pid;
      if (pid == null) {
        throw StateError('the dedicated native worker answered no pid');
      }
      final startupDeadline =
          DateTime.now().add(const Duration(seconds: 15));
      while (true) {
        final status = await checkSpawnedConfined(pid);
        if (_pdfNativeRawConfined(status)) break;
        if (status?['alive'] == false) {
          throw StateError('the dedicated native worker died at startup');
        }
        if (!DateTime.now().isBefore(startupDeadline)) {
          throw StateError('the dedicated native worker startup confinement '
              'was not proven: $status');
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      final created = _PdfNativeWorker._(proc, workDir.path, token);
      client = created;
      created._startWatch();
      created._watchdog = Timer.periodic(
          const Duration(seconds: 3), (_) => created._checkConfined());
      renderDebugLog('native raw start: dedicated C++ worker pid=${proc.pid}');
      return created;
    } catch (_) {
      try {
        final created = client;
        if (created != null) {
          await created.dispose();
        } else {
          final proc = spawned;
          if (proc != null) await proc.kill();
        }
      } catch (cleanupError) {
        renderDebugLog('native raw startup cleanup failed: $cleanupError');
      }
      try {
        workDir.deleteSync(recursive: true);
      } catch (_) {}
      rethrow;
    }
  }

  void setIdleSleep(bool value) {
    if (_dead || _idleSleep == value) return;
    _idleSleep = value;
    _watchdog?.cancel();
    _watchdog = Timer.periodic(
        Duration(seconds: value ? 30 : 3), (_) => _checkConfined());
  }

  void _startWatch() {
    try {
      _watch = Directory('$workDir/out').watch().listen((_) => _wake(),
          onError: (Object e) {
        renderDebugLog('native raw out watch down: $e');
        _watch?.cancel();
        _watch = null;
        _schedule();
      });
    } catch (e) {
      renderDebugLog('native raw out watch refused: $e');
      _watch = null;
    }
  }

  void _wake() {
    if (_dead || _passQueued) return;
    _passQueued = true;
    Timer(const Duration(milliseconds: 20), () {
      _passQueued = false;
      if (!_dead) _poll();
    });
  }

  void _schedule() {
    if (_dead) return;
    if (_pending.isEmpty) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer.periodic(
        const Duration(milliseconds: 20), (_) => _poll());
  }

  void _poll() {
    if (_dead) return;
    List<File> files;
    try {
      files = Directory('$workDir/out').listSync().whereType<File>().toList();
    } catch (_) {
      return;
    }
    final prefix = 'res-$token-';
    for (final file in files) {
      try {
        final name = file.path.split(RegExp(r'[\\/]')).last;
        if (!name.startsWith(prefix)) {
          file.deleteSync();
          continue;
        }
        if (!name.endsWith('.json')) continue;
        final response = parseResponse(file.readAsStringSync());
        file.deleteSync();
        if (response == null || response['token'] != token) continue;
        final id = response['id'];
        if (id is! int) continue;
        // JPEG is the only sidecar payload on this route. Raw tiles name a
        // shared section instead; any other binary marker stays unconsumed so
        // the caller can refuse it without hiding an older transport.
        if (response['bin'] == 'jpeg') {
          final payload = File(
              '$workDir/out/${payloadFileName(token, id)}');
          try {
            response['payload'] =
                payload.existsSync() ? payload.readAsBytesSync() : null;
          } catch (_) {
            response['payload'] = null;
          }
          try {
            payload.deleteSync();
          } catch (_) {}
        }
        final completer = _pending.remove(id);
        completer?.complete(response);
      } catch (_) {
        // A response still being published is retried on the next pass.
      }
    }
    _relayNativeLog();
    _schedule();
  }

  void _relayNativeLog() {
    if (!kDebugMode) return;
    try {
      final file = File('$workDir/worker-native.log');
      if (!file.existsSync()) return;
      final length = file.lengthSync();
      if (length <= _nativeLogLen) return;
      final raf = file.openSync();
      try {
        raf.setPositionSync(_nativeLogLen);
        final text = utf8.decode(raf.readSync(length - _nativeLogLen),
            allowMalformed: true);
        for (final line in text.split('\n')) {
          if (line.trim().isNotEmpty) {
            renderDebugLog('native raw| $line');
          }
        }
      } finally {
        raf.closeSync();
      }
      _nativeLogLen = length;
    } catch (_) {}
  }

  Future<Map<String, dynamic>> _send(Map<String, dynamic> request,
      {Duration? timeout,
      String? secret,
      Map<String, dynamic> Function(int id)? sharedForId}) async {
    if (_dead) throw StateError('the native raw worker is dead');
    final id = ++_id;
    request['id'] = id;
    request['token'] = token;
    request['v'] = channelProtocolVersion;
    final shared = sharedForId?.call(id);
    if (shared != null) request['shm'] = shared;
    final completer = Completer<Map<String, dynamic>>();
    _pending[id] = completer;
    try {
      final secretName = writeOpenSecret('$workDir/in', token, id, secret);
      if (secretName != null) request['passFile'] = secretName;
      File('$workDir/in/${requestFileName(token, id)}')
          .writeAsStringSync(encodeRequest(request));
      _schedule();
      return await completer.future.timeout(
          timeout ?? requestTimeoutOf(request['cmd'] as String));
    } finally {
      _pending.remove(id);
      _schedule();
    }
  }

  Future<WorkerDoc?> open(String path,
      {String? password, void Function(String reason)? onRefused}) async {
    if (_dead || path.isEmpty) {
      onRefused?.call(_dead ? 'dead' : 'broken');
      return null;
    }
    final existing = _docs[path];
    final copied = _copies[path];
    if (existing != null && copied != null && File(copied).existsSync()) {
      return existing;
    }
    final pending = _opens[path];
    final flight = pending ?? _openCopy(path, password);
    if (pending == null) {
      _opens[path] = flight;
      unawaited(flight.whenComplete(() {
        if (identical(_opens[path], flight)) _opens.remove(path);
      }));
    }
    final result = await flight;
    if (result.doc != null) return result.doc;
    onRefused?.call(result.refusal ?? 'broken');
    return null;
  }

  Future<_PdfNativeOpenResult> _openCopy(
      String path, String? password) async {
    String? target;
    var requestStarted = false;
    var refusalAnswered = false;
    try {
      final dir = Directory('$workDir/files')..createSync(recursive: true);
      target = '${dir.path}/doc-${_copyId++}.pdf';
      File(path).copySync(target);
      var openBytes = 0;
      try {
        openBytes = File(target).lengthSync();
      } catch (_) {}
      requestStarted = true;
      final response = await _send({
        'cmd': 'open',
        'path': target,
      },
          secret: password,
          timeout: requestTimeoutOf('open', fileBytes: openBytes));
      if (response['ok'] == false) {
        final reason = response['reason'];
        final refusal = reason is String ? reason : '';
        if (refusal != 'password' &&
            refusal != 'certificate' &&
            refusal != 'unsupported' &&
            refusal != 'broken') {
          throw StateError('the native open refusal is invalid');
        }
        refusalAnswered = true;
        renderDebugLog('native open refused ($refusal): '
            '${response['error']}');
        try {
          File(target).deleteSync();
        } catch (_) {}
        return _PdfNativeOpenResult(null, refusal);
      }
      if (response['ok'] != true) {
        throw StateError('the native open answer is invalid');
      }
      final rawDoc = response['doc'];
      final doc = rawDoc is Map<String, dynamic>
          ? WorkerDoc.fromMap(rawDoc)
          : null;
      if (doc == null || doc.sizes.length != doc.pageCount) {
        throw StateError('the native open answer is invalid: '
            '${response['error']}');
      }
      _copies[path] = target;
      _docs[path] = doc;
      renderDebugLog('native open: ${doc.pageCount} pages');
      return _PdfNativeOpenResult(doc, null);
    } catch (e) {
      renderDebugLog('native open failed: $e');
      final refusal = requestStarted ? 'broken' : copyRefusalOf(e);
      if (requestStarted && !refusalAnswered && !_dead) {
        // An invalid or uncertain open answer can leave a live document in
        // the persistent child. A definitive refusal opened nothing and keeps
        // the worker alive; every other post-request failure kills it.
        onDied?.call();
        await _die();
      }
      if (target != null) {
        try {
          File(target).deleteSync();
        } catch (_) {}
      }
      return _PdfNativeOpenResult(null, _dead ? 'dead' : refusal);
    }
  }

  Future<Uint8List?> renderJpeg(String path, int page, double scale,
      {int rotation = 0,
      bool invert = false,
      List<double>? crop,
      bool annotations = true,
      String? password,
      int pri = 0}) async {
    if (_dead || page < 1) return null;
    if (await open(path, password: password) == null) return null;
    final workerPath = _copies[path];
    if (workerPath == null) return null;
    try {
      final response = await _send(renderCmd(workerPath, page, scale,
          rot: rotation,
          invert: invert,
          crop: crop,
          annots: annotations,
          pri: pri));
      final payload = response['payload'];
      final bytes = response['bytes'];
      if (response['ok'] != true ||
          response['bin'] != 'jpeg' ||
          payload is! Uint8List ||
          payload.isEmpty ||
          bytes is! int ||
          bytes != payload.length) {
        renderDebugLog('native jpeg refused: ${response['error']}');
        return null;
      }
      return payload;
    } catch (e) {
      renderDebugLog('native jpeg transport failed: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> _read(
      String path, Map<String, dynamic> request) async {
    if (_dead) return null;
    final workerPath = _copies[path];
    if (workerPath == null) return null;
    try {
      final response = await _send({...request, 'path': workerPath});
      if (response['ok'] != true) {
        renderDebugLog('native ${request['cmd']} refused: '
            '${response['error']}');
        return null;
      }
      return response;
    } catch (e) {
      renderDebugLog('native ${request['cmd']} transport failed: $e');
      return null;
    }
  }

  Future<List<SearchHit>> search(String path, String query) async {
    final response = await _read(path, searchCmd('', query));
    final hits = response?['hits'];
    if (hits is! List) return const [];
    final out = <SearchHit>[];
    for (final hit in hits) {
      if (hit is Map<String, dynamic>) {
        final parsed = SearchHit.fromMap(hit);
        if (parsed != null) out.add(parsed);
      }
    }
    return out;
  }

  Future<PageTextRaw?> text(String path, int page) async {
    final response = await _read(path, textCmd('', page));
    return response == null ? null : PageTextRaw.fromMap(response);
  }

  Future<List<PdfSignatureInfo>> signatures(String path,
      {List<String> trusted = const []}) async {
    final response =
        await _read(path, signaturesCmd('', trusted));
    final list = response?['signatures'];
    if (list is! List) return const [];
    final out = <PdfSignatureInfo>[];
    for (final entry in list) {
      if (entry is Map<String, dynamic>) {
        final parsed = PdfSignatureInfo.fromMap(entry);
        if (parsed != null) out.add(parsed);
      }
    }
    return out;
  }

  Future<List<OutlineNode>> outline(String path) async {
    final response = await _read(path, outlineCmd(''));
    return outlineFromWorker(response?['outline']);
  }

  Future<List<PageLink>> links(String path) async {
    final response = await _read(path, linksCmd(''));
    return linksFromWorker(response?['links']);
  }

  Future<Map<String, dynamic>?> docInfoRaw(String path) async {
    final response = await _read(path, docInfoCmd(''));
    final info = response?['info'];
    return info is Map<String, dynamic> ? info : null;
  }

  Future<PdfRawTile?> renderRaw(String path, int page, double scale,
      {int rotation = 0,
      required List<double>? crop,
      bool annotations = true,
      String? password,
      int pri = 0,
      PdfSharedTilePool? pool,
      void Function(PdfSharedTileSection section)? onLease}) async {
    final capacity = nativeSharedCapacityFor(crop, scale);
    if (_dead || capacity == null || crop == null || page < 1) return null;
    if (await open(path, password: password) == null) return null;
    final workerPath = _copies[path];
    final pid = process.pid;
    if (workerPath == null || pid == null) return null;

    PdfSharedTileSection? section;
    var childHandle = 0;
    var responseReceived = false;
    var transferred = false;
    var released = false;
    void release() {
      if (released) return;
      released = true;
      final owned = section;
      if (owned != null) {
        _activeLeases--;
        owned.dispose();
      }
    }

    try {
      final owned = pool == null
          ? PdfSharedTileSection.create(capacity)
          : await pool.acquire(capacity);
      section = owned;
      _activeLeases++;
      final duplicated = await duplicateSpawnedHandle(pid, owned.handle);
      if (duplicated == null) {
        renderDebugLog('native raw duplicate refused: '
            '${duplicateHandleFailure ?? 'unknown refusal'}');
        return null;
      }
      childHandle = duplicated;
      final response = await _send(
          renderCmd(workerPath, page, scale,
              rot: rotation,
              crop: crop,
              raw: true,
              annots: annotations,
              pri: pri),
          sharedForId: (id) {
        owned.reserve(id);
        onLease?.call(owned);
        return owned.requestFields(childHandle);
      });
      responseReceived = true;
      if (_dead) {
        await _die();
        return null;
      }
      if (response['ok'] != true || response['bin'] != 'shared') {
        renderDebugLog('native raw refused: ${response['error']}');
        return null;
      }
      final width = response['w'];
      final height = response['h'];
      final stride = response['stride'];
      final bytes = response['bytes'];
      final format = response['format'];
      final orientation = response['orientation'];
      if (width is! int ||
          height is! int ||
          stride is! int ||
          bytes is! int ||
          format is! String ||
          orientation is! String) {
        return null;
      }
      final descriptor = owned.readReady();
      if (descriptor.width != width ||
          descriptor.height != height ||
          descriptor.stride != stride ||
          descriptor.bytes != bytes) {
        renderDebugLog('native raw descriptor mismatch');
        return null;
      }
      final pixels = owned.pixelsFor(descriptor);
      if (!nativeBgraTileOk(
          pixels, width, height, stride, format, orientation)) {
        renderDebugLog('native raw shared descriptor refused');
        return null;
      }
      transferred = true;
      return PdfRawTile(pixels, width, height, onDispose: release);
    } catch (e) {
      renderDebugLog('native raw transport failed: $e');
      if (childHandle != 0 && !responseReceived) {
        // The request may still run in the child. Kill and wait for its confirmed
        // exit before this slot can be acquired again.
        if (!_dead) onDied?.call();
        await _die();
      }
      return null;
    } finally {
      if (!transferred) release();
    }
  }

  Future<bool> closeDoc(String path) async {
    final flight = _opens[path];
    if (flight != null) {
      try {
        await flight;
      } catch (_) {}
    }
    _opens.remove(path);
    _docs.remove(path);
    final workerPath = _copies.remove(path);
    if (workerPath == null) return true;
    var closed = false;
    if (!_dead) {
      try {
        final response = await _send({'cmd': 'close', 'path': workerPath},
            timeout: const Duration(seconds: 10));
        closed = response['ok'] == true;
      } catch (e) {
        renderDebugLog('native raw close transport failed: $e');
      }
    }
    if (!closed && !_dead) {
      // A close with an uncertain answer can leave a document handle inside
      // the persistent process. Kill it rather than leaking that handle or
      // reopening the same path beside a stale document.
      onDied?.call();
      await _die();
    }
    var removed = true;
    try {
      File(workerPath).deleteSync();
    } catch (e) {
      removed = false;
      renderDebugLog('native raw close copy removal failed: $e');
    }
    return closed && removed;
  }

  Future<void> _checkConfined() async {
    if (_dead) return;
    final beat = DateTime.now();
    if (beat.difference(_aliveAt) >= const Duration(minutes: 1)) {
      _aliveAt = beat;
      markSandboxAlive(workDir);
    }
    final pid = process.pid;
    if (pid == null) {
      onViolation?.call('the native raw worker has no supervised pid');
      await _die();
      return;
    }
    final status = await checkSpawnedConfined(pid);
    if (status == null || _dead) return;
    if (status['alive'] != true) {
      onDied?.call();
      await _die();
      return;
    }
    if (!_pdfNativeRawConfined(status)) {
      onViolation?.call('native raw worker pid $pid left its confinement: '
          'inJob=${status['inJob']} '
          'appContainer=${status['appContainer']} '
          'privateDesktop=${status['privateDesktop']} '
          'integrityKnown=${status['integrityKnown']} '
          'integrity=${status['integrity']} '
          'jobMemoryLimitMb=${status['jobMemoryLimitMb']}');
      await _die();
    }
  }

  Future<void>? _deathFlight;

  Future<void> _die() => _deathFlight ??= _dieInner();

  Future<void> _dieInner() async {
    _dead = true;
    _timer?.cancel();
    _watchdog?.cancel();
    _watch?.cancel();
    _timer = null;
    _watchdog = null;
    _watch = null;
    for (final completer in _pending.values) {
      completer.complete({'ok': false, 'error': 'native raw worker died'});
    }
    _pending.clear();
    _copies.clear();
    _docs.clear();
    _opens.clear();
    _relayNativeLog();
    await process.kill();
    // TerminateProcess is asynchronous. Do not remove a live worker's files
    // or report a clean disposal until the OS observes the process exit.
    final pid = process.pid;
    if (pid != null) {
      final deadline = DateTime.now().add(const Duration(seconds: 5));
      while (DateTime.now().isBefore(deadline)) {
        final status = await checkSpawnedConfined(pid);
        if (status != null && status['alive'] == false) break;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    }
    try {
      Directory(workDir).deleteSync(recursive: true);
    } catch (_) {}
  }

  Future<void> dispose() => _die();
}

// Lot 647: a small factory over the confined workers above. The worker class
// keeps its process, sandbox and protocol code unchanged. This facade only
// routes tiles to the least pending worker and keeps the front worker for
// opens and reads. A dead worker disposes the whole native pool; the existing
// facade respawn policy then starts a clean generation of workers.
class _PdfNativeRawClient {
  _PdfNativeRawClient._(this._workers, this._pool);

  final List<_PdfNativeWorker> _workers;
  final PdfSharedTilePool _pool;
  final Map<_PdfNativeWorker, int> _routing = <_PdfNativeWorker, int>{};
  final Map<String, String> _passwords = <String, String>{};
  final List<Map<String, dynamic>> _leaseEvents =
      <Map<String, dynamic>>[];
  bool _dead = false;
  Future<void>? _deathFlight;

  void Function(String message)? onViolation;
  void Function()? onDied;

  _PdfNativeWorker get _front => _workers.first;
  SandboxedProcess get process => _front.process;
  String get workDir => _front.workDir;
  int get workerCount => _workers.length;
  List<String> get workDirs => <String>[
        for (final worker in _workers) worker.workDir
      ];
  int get activeLeaseCount => _workers.fold<int>(
      0, (int sum, _PdfNativeWorker worker) => sum + worker.activeLeaseCount);
  bool get isDead => _dead || _workers.any((_PdfNativeWorker w) => w.isDead);
  List<Map<String, dynamic>> get leaseEvents =>
      List<Map<String, dynamic>>.unmodifiable(_leaseEvents);

  static Future<_PdfNativeRawClient> start(
      {int workerCount = 2,
      int tileBudgetBytes = 64 * 1024 * 1024}) async {
    if (!Platform.isWindows) {
      throw UnsupportedError('the dedicated raw worker is Windows only');
    }
    final count = workerCount < 1 ? 1 : workerCount > 3 ? 3 : workerCount;
    final workers = <_PdfNativeWorker>[];
    PdfSharedTilePool? pool;
    try {
      for (var i = 0; i < count; i++) {
        workers.add(await _PdfNativeWorker.start());
      }
      pool = PdfSharedTilePool.create(
          maxSlots: count * 2, byteBudget: tileBudgetBytes);
      final client = _PdfNativeRawClient._(workers, pool);
      client._wire();
      return client;
    } catch (_) {
      for (final worker in workers) {
        try {
          await worker.dispose();
        } catch (_) {}
      }
      pool?.dispose();
      rethrow;
    }
  }

  void _wire() {
    for (final worker in _workers) {
      worker.onDied = () => _workerDied();
      worker.onViolation = (String message) => _workerViolated(message);
    }
  }

  void _workerDied() {
    if (_dead) return;
    _dead = true;
    unawaited(_deathFlight ??= _disposeInner());
    onDied?.call();
  }

  void _workerViolated(String message) {
    if (_dead) return;
    _dead = true;
    unawaited(_deathFlight ??= _disposeInner());
    onViolation?.call(message);
  }

  void _recordLease(_PdfNativeWorker worker,
      PdfSharedTileSection section) {
    _leaseEvents.add(<String, dynamic>{
      'pid': worker.process.pid,
      'slot': section.slotId,
      'generation': section.generation,
    });
    if (_leaseEvents.length > 64) _leaseEvents.removeAt(0);
  }

  Future<T?> _route<T>(
      Future<T?> Function(_PdfNativeWorker worker) call) async {
    if (isDead) return null;
    final candidates = _workers.where((_PdfNativeWorker w) => !w.isDead).toList()
      ..sort((_PdfNativeWorker a, _PdfNativeWorker b) {
        final pa = a.pendingCount + (_routing[a] ?? 0);
        final pb = b.pendingCount + (_routing[b] ?? 0);
        if (pa != pb) return pa.compareTo(pb);
        return _workers.indexOf(a).compareTo(_workers.indexOf(b));
      });
    for (final worker in candidates) {
      if (_dead) return null;
      _routing[worker] = (_routing[worker] ?? 0) + 1;
      try {
        final result = await call(worker);
        if (result != null) return result;
      } catch (e) {
        renderDebugLog('native raw route failed: $e');
      } finally {
        final count = _routing[worker] ?? 1;
        if (count <= 1) {
          _routing.remove(worker);
        } else {
          _routing[worker] = count - 1;
        }
      }
    }
    return null;
  }

  Future<WorkerDoc?> open(String path,
      {String? password, void Function(String reason)? onRefused}) async {
    if (isDead || path.isEmpty) {
      onRefused?.call(isDead ? 'dead' : 'broken');
      return null;
    }
    if (password != null && password.isNotEmpty) {
      _passwords[path] = password;
    }
    return _front.open(path,
        password: password ?? _passwords[path], onRefused: onRefused);
  }

  Future<Uint8List?> renderJpeg(String path, int page, double scale,
      {int rotation = 0,
      bool invert = false,
      List<double>? crop,
      bool annotations = true,
      String? password,
      int pri = 0}) {
    return _route<Uint8List>((_PdfNativeWorker worker) =>
        worker.renderJpeg(path, page, scale,
            rotation: rotation,
            invert: invert,
            crop: crop,
            annotations: annotations,
            password: password ?? _passwords[path],
            pri: pri));
  }

  Future<PdfRawTile?> renderRaw(String path, int page, double scale,
      {int rotation = 0,
      required List<double>? crop,
      bool annotations = true,
      String? password,
      int pri = 0}) {
    return _route<PdfRawTile>((_PdfNativeWorker worker) =>
        worker.renderRaw(path, page, scale,
            rotation: rotation,
            crop: crop,
            annotations: annotations,
            password: password ?? _passwords[path],
            pri: pri,
            pool: _pool,
            onLease: (PdfSharedTileSection section) =>
                _recordLease(worker, section)));
  }

  Future<List<SearchHit>> search(String path, String query) =>
      _front.search(path, query);
  Future<PageTextRaw?> text(String path, int page) => _front.text(path, page);
  Future<List<PdfSignatureInfo>> signatures(String path,
          {List<String> trusted = const []}) =>
      _front.signatures(path, trusted: trusted);
  Future<List<OutlineNode>> outline(String path) => _front.outline(path);
  Future<List<PageLink>> links(String path) => _front.links(path);
  Future<Map<String, dynamic>?> docInfoRaw(String path) =>
      _front.docInfoRaw(path);

  Future<bool> closeDoc(String path) async {
    _passwords.remove(path);
    final results = await Future.wait<bool>(
        <Future<bool>>[for (final worker in _workers) worker.closeDoc(path)]);
    return results.every((bool result) => result);
  }

  void setIdleSleep(bool value) {
    if (_dead) return;
    for (final worker in _workers) {
      worker.setIdleSleep(value);
    }
  }

  Map<String, dynamic> probeSnapshot() {
    final front = _front.probeSnapshot();
    return <String, dynamic>{
      ...front,
      'dead': isDead,
      'activeLeases': activeLeaseCount,
      'workerCount': workerCount,
      'workers': <Map<String, dynamic>>[
        for (final worker in _workers) worker.probeSnapshot()
      ],
      'leaseEvents': leaseEvents,
      'pool': _pool.probeSnapshot(),
    };
  }

  Future<void> _disposeInner() async {
    _dead = true;
    await Future.wait<void>(
        <Future<void>>[for (final worker in _workers) worker.dispose()]);
    _pool.dispose();
  }

  Future<void> dispose() => _deathFlight ??= _disposeInner();
}
