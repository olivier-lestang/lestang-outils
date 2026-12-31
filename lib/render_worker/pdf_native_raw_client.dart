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

class _PdfNativeRawClient {
  _PdfNativeRawClient._(this.process, this.workDir, this.token) {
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

  static Future<_PdfNativeRawClient> start() async {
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
    _PdfNativeRawClient? client;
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
      final created = _PdfNativeRawClient._(proc, workDir.path, token);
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
        if (target != null) {
          try {
            File(target).deleteSync();
          } catch (_) {}
        }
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
      int pri = 0}) async {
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
      final owned = PdfSharedTileSection.create(capacity);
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
        return owned.requestFields(childHandle);
      });
      responseReceived = true;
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
      if (childHandle != 0 && !responseReceived && !_dead) {
        // The request may still run in the child. Kill and respawn it so an
        // uncertain duplicated handle can never leak in a persistent process.
        onDied?.call();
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

  Future<void> _die() async {
    if (_dead) return;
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
