part of 'pdf_render_client.dart';

// Confined worker shards, their binary channel and their document copies.
class _PdfWorkerShard {
  _PdfWorkerShard._(this.process, this.workDir, this.token) {
    Directory('$workDir/in').createSync(recursive: true);
    Directory('$workDir/out').createSync(recursive: true);
  }

  final SandboxedProcess process;
  final String workDir;

  /// The session token of the lot 191: 16 random bytes as hex, it
  /// rides in every file name and is validated in every response.
  final String token;
  int _id = 0;
  int _copyId = 0;
  /* lot 416: the last heartbeat of the sandbox, refreshed by the
     watchdog once a minute ( the sweep of a later pool reads it ) */
  DateTime _aliveAt = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _timer;
  Timer? _watchdog;

  /* lot 229: the reader of the answers wakes on the events of the
     out/ folder, the poll of the lot 206ter stays the safety net
     of a missed event ( it walks only while calls wait ). A
     refused watch walks the old poll alone, the channel never
     depends on the notifications of one platform. */
  StreamSubscription<FileSystemEvent>? _watch;
  Timer? _safety;
  Timer? _debugRelay;
  bool _watchOk = false;
  bool _passQueued = false;
  /* lot 245: the idle sleep of the shard, the facade walks it */
  bool _idleSleep = false;

  /* lot 206dixseptier: how far the relay read the log of the
     worker, the next pass picks up the new lines */
  int _workerLogLen = 0;
  /* lot 206dixneufier: the same cursor for the two logs of the
     runner of the child, the milestones of the cpp and the stderr
     of the process */
  int _cppLogLen = 0;
  int _errLogLen = 0;
  /* lot 206ter: the poll walks with the work, a dead client never
     wakes again */
  bool _fast = false;
  bool _dead = false;
  /* lot 206vingtdeuxier: the watchdog logs the full confinement
     of the child once per client, the SID of its AppContainer
     rides beside the SDDL of the working folder and the log of
     the run compares the ACE of the DACL with the principal of
     the token */
  bool _confinedLogged = false;
  final Map<int, Completer<Map<String, dynamic>>> _pending = {};

  /// The requests in flight ( lot 230 ): the routing of the pool
  /// reads it to pick its calmest shard for the rail.
  int get pendingCount => _pending.length;

  /// True when the shard holds its copy of the document ( lot
  /// 230 ): the routing never sends a render to a shard that
  /// never opened the file.
  bool hasDoc(String path) => _copies.containsKey(path);

  /// The copies of the opened PDFs ( lot 204 ): the key is the
  /// original path the caller knows, the value the copy inside the
  /// working folder the worker reads. The confinement container of
  /// the worker reads no other user path, the parent hands every
  /// document over as a copy and the worker never learns the
  /// original location.
  final Map<String, String> _copies = {};

  /// Called when the watchdog sees the child leave its confinement
  /// ( lot 191 ): the client is already dead, the caller respawns.
  void Function(String message)? onViolation;

  /// Called when the watchdog sees the child die ( lot 206 ): a
  /// dead worker ( the memory cap of its job, a crash ) is no
  /// escape, the client dies quietly and the caller respawns
  /// without alarming the user.
  void Function()? onDied;

  /// Spawns the worker inside the OS sandbox of the platform. Throws
  /// when no confinement is available ( lot 191, fail closed ): the
  /// caller falls back to the in-process render.
  static Future<_PdfWorkerShard> start() async {
    /* lot 204: the working folder lives inside the profile folder
       of the confinement container, the only place of the user
       profile the child reaches ( the system temp is not one );
       without the container the spawn fails closed and the caller
       falls back to the in-process render */
    /* lot 206quatorzecier: the folder of the container tells its
       story first: a null answer means the channel or the profile
       refused, the spawn below fails closed and every page renders
       in the parent, the run reads it here instead of guessing */
    final container = await containerWorkDir();
    if (container == null) {
      /* lot 206quinzecier: the refusal of the channel rides the log
         with its message, the stage and the code of the native call
         tell the leg that broke */
      renderDebugLog('client start: no container folder '
          '( ${containerWorkDirFailure ?? 'unknown refusal'} ), '
          'the spawn fails closed');
    }
    final basePath = container ?? Directory.systemTemp.path;
    final workDir = await Directory(basePath).createTemp('lestang-render-');
    renderDebugLog('client start: workDir=${workDir.path}');
  /* lot 416: the stamp of a live run, read by the sweep of the next
     pool: a folder without a fresh one belongs to a run that died */
  markSandboxAlive(workDir.path);
    final token = newSessionToken();
    /* lot 191: the working folder is locked to the current user,
       SYSTEM and Administrators before the child starts, a low
       integrity process of another app cannot plant files in it */
    final hardened = await hardenSandboxDir(workDir.path);
    /* lot 206vingtetunier: the hardening tells the run whether the
       DACL of the working folder answered: a false means the child
       may not write a single log inside it and the inherited pipe
       alone carries its words */
    renderDebugLog('client start: hardened=$hardened');
    /* lot 206vingtdeuxier: the SDDL of the working folder answers
       whether the ACE of the container stands in the REAL
       descriptor: the run of the 206vingtetunier saw the child
       refused at the write of its own folder ( code 5 ) while the
       hardening said success, the DACL of the folder here and
       the SID of the token of the child ( the watchdog logs it
       once ) name the broken leg without a guess */
    final acl = await readDirAcl(workDir.path);
    renderDebugLog('client start: acl=${acl ?? 'unreadable'}');
    final profile = SandboxProfile.forCurrent(
        workDir: workDir.path, readDirs: [Directory.current.path]);
    final exe = Platform.resolvedExecutable;
    final proc = await SandboxedProcess.start(
        profile, exe, ['--pdf-worker', workDir.path, token]);
    /* lot 206quatorzecier: a spawn that lands tells its pid, a run
       with a pid and no answer says the child dies at startup */
    renderDebugLog('client start: worker spawned '
        'pid=${proc.pid ?? proc.process?.pid}');
    final client = _PdfWorkerShard._(proc, workDir.path, token);
    /* lot 206ter: the poll of the answers walks with the work: fast
       while calls wait, slow once idle, a laptop sleeps with the
       app. Lot 229: the watch on the out/ folder takes the lead, a
       refused watch falls back on the poll alone */
    client._startWatch();
    /* lot 229: the relay of the worker log walks its own slow
       debug-only timer, an idle client never scans a folder again */
    if (kDebugMode) {
      client._debugRelay = Timer.periodic(
          const Duration(seconds: 2), (_) => client._relayWorkerLog());
    }
    /* lot 191: the watchdog walks the confinement of the child;
       lot 206 shortens the walk to three seconds: a worker that
       dies mid tile comes back before the tiles give up */
    client._watchdog = Timer.periodic(
        const Duration(seconds: 3), (_) => client._checkConfined());
    return client;
  }

  /* lot 206ter: the poll of the answers runs at 20 ms only while
     calls wait, it slows to half a second once the last answer
     landed: the empty scan of an idle worker wakes the machine
     twenty five times less often, the energy of the laptop stays
     with the work */
  void _schedule() {
    if (_dead || _idleSleep) return;
    if (_watchOk) {
      /* lot 229: the watch carries the answers, the poll stays the
         safety net of a missed event: it walks ONLY while calls
         wait, an idle client wakes nothing but the watchdog */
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
    /* lot 206ter: the poll of the answers runs at 20 ms only while
       calls wait, it slows to half a second once the last answer
       landed: the empty scan of an idle worker wakes the machine
       twenty five times less often, the energy of the laptop stays
       with the work */
    final wantFast = _pending.isNotEmpty;
    if (_timer != null && wantFast == _fast) return;
    _timer?.cancel();
    _fast = wantFast;
    _timer = Timer.periodic(
        Duration(milliseconds: wantFast ? 20 : 500), (_) => _poll());
  }

  /* lot 229: the watch on the out/ folder. The events ride the
     native change notifications of every platform (
     ReadDirectoryChangesW, inotify, FSEvents ), the pass lands
     twenty milliseconds after the first event of a burst: a
     response file is created before its bytes, the debounce gives
     the writer the time to flush and one pass reads the whole
     burst */
  void _startWatch() {
    try {
      _watch = Directory('$workDir/out').watch().listen(
          (_) => _wake(),
          onError: (Object e) => _watchDown(e));
      _watchOk = true;
      renderDebugLog('client start: out watch ok');
    } catch (e) {
      _watchDown(e);
    }
  }

  /* lot 229: a watch that dies never breaks the channel: the
     legacy poll of the lot 206ter walks alone again */
  void _watchDown(Object e) {
    _watchOk = false;
    _watch?.cancel();
    _watch = null;
    renderDebugLog('out watch down: $e, the poll alone carries '
        'the answers');
    _schedule();
  }

  /* lot 245: the idle sleep of the shard: the poll of the answers
     stops and the watchdog slows to thirty seconds, the watch of
     the folder keeps walking ( a late answer still lands, the
     security never sleeps entirely ) */
  void setIdleSleep(bool v) {
    if (_dead || _idleSleep == v) return;
    _idleSleep = v;
    _timer?.cancel();
    _timer = null;
    _safety?.cancel();
    _safety = null;
    _watchdog?.cancel();
    _watchdog = Timer.periodic(
        Duration(seconds: v ? 30 : 3), (_) => _checkConfined());
    if (!v) _schedule();
  }

  /* lot 229: one pass per burst of events, the twenty milliseconds
     debounce keeps the latency of the old poll without its wake */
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

  void _poll() {
    final out = Directory('$workDir/out');
    List<File> files;
    try {
      files = out.listSync().whereType<File>().toList();
    } catch (_) {
      return;
    }
    final prefix = 'res-$token-';
    for (final f in files) {
      try {
        /* lot 191: only the responses of this session are read, a
           planted file is dropped without a look */
        final name = f.path.split(RegExp(r'[\\/]')).last;
        if (!name.startsWith(prefix)) {
          f.deleteSync();
          continue;
        }
        /* lot 229: the sidecar payloads of this session wait for
           their JSON answer, the answer reads and deletes them
           both; a payload whose answer never lands leaves with the
           working folder */
        if (!name.endsWith('.json')) continue;
        final r = parseResponse(f.readAsStringSync());
        f.deleteSync();
        if (r == null || r['token'] != token) continue;
        final id = r['id'];
        if (id is int) {
          /* lot 229: a binary answer names its sidecar file, the
             parent reads the raw bytes with no decode, both files
             leave together */
          if (r['bin'] is String) {
            final p = File('${out.path}/${payloadFileName(token, id)}');
            try {
              r['payload'] =
                  p.existsSync() ? p.readAsBytesSync() : null;
              p.deleteSync();
            } catch (_) {
              /* a payload that never landed answers its error */
              r['payload'] = null;
            }
          }
          /* lot 206trezecier: the answer lands in the debug log
             with the size of its payload ( the jpeg or the raw
             buffer ), a run without its answer tells the worker
             died or never saw the request */
          final p = r['payload'];
          renderDebugLog('answer id=$id ok=${r['ok']}'
              '${p is Uint8List ? ' bytes=${p.length}' : ''}');
          final c = _pending.remove(id);
          c?.complete(r);
        }
      } catch (_) {
        /* a half written response waits the next pass */
      }
    }
    /* lot 206ter: the poll walks with the work after every pass */
    _relayWorkerLog();
    _schedule();
  }

  /* lot 206dixseptier: the worker writes its story inside its
     working folder ( the confined child reaches nothing else ),
     the parent relays every new line of worker-debug.log to the
     debug log of the run: a worker that boots, sees its requests
     and answers tells each step, a worker that stays silent tells
     that its Dart never ran.
     Lot 206dixneufier: the runner of the child owns two logs of
     its own inside the same folder, worker-cpp.log carries the
     milestones of the cpp ( the engine that runs, the plugins
     that register, the pump that starts ) and worker-stderr.log
     carries the stderr of the whole process ( the words of the
     engine and of the Dart VM, the child of an AppContainer owns
     no console ), the parent relays the three files, each with
     its own cursor */
  int _relayFile(String name, String prefix, int from) {
    try {
      final f = File('$workDir/$name');
      if (!f.existsSync()) return from;
      final len = f.lengthSync();
      if (len <= from) return from;
      final raf = f.openSync();
      try {
        raf.setPositionSync(from);
        final bytes = raf.readSync(len - from);
        final text = utf8.decode(bytes, allowMalformed: true);
        for (final l in text.split('\n')) {
          if (l.trim().isNotEmpty) renderDebugLog('$prefix $l');
        }
      } finally {
        raf.closeSync();
      }
      return len;
    } catch (_) {
      /* the relay never breaks the poll */
      return from;
    }
  }

  void _relayWorkerLog() {
    if (!kDebugMode) return;
    _workerLogLen =
        _relayFile('worker-debug.log', 'worker|', _workerLogLen);
    _cppLogLen = _relayFile('worker-cpp.log', 'cpp|', _cppLogLen);
    _errLogLen = _relayFile('worker-stderr.log', 'err|', _errLogLen);
  }

  /// The watchdog of the lot 191: the child must stay inside its
  /// job. The wall itself comes in two shapes: since the lot
  /// 206quinquier the attribute list travels with the startup
  /// info and the child truly wears the AppContainer, and a
  /// container token walks at LOW integrity by design ( the runs
  /// read 0x1000, the banner of the debug log answers
  /// integrity=4096 appContainer=true ): the container is the
  /// wall, the low integrity level stays the spare wall of the
  /// builds without a container. A child inside the container
  /// passes whatever its integrity reads, a child without a
  /// container must stay low. A violation kills it, fails the
  /// pending calls and wakes onViolation.
  Future<void> _checkConfined() async {
    /* lot 416: the heartbeat. The watchdog already walks every three
       seconds ( thirty when the shard sleeps ), the stamp answers to
       the minute alone: a folder idle for half an hour still reads
       alive to the sweep of a pool that starts after it */
    final beat = DateTime.now();
    if (beat.difference(_aliveAt) >= const Duration(minutes: 1)) {
      _aliveAt = beat;
      markSandboxAlive(workDir);
    }
    final pid = process.pid;
    if (pid == null) return; /* spawned through Process.start */
    final r = await checkSpawnedConfined(pid);
    if (r == null) return;
    /* lot 206: a pid the system cannot open is a dead child, not an
       escape: the worker died ( the memory cap of its job killed it
       mid tile, a crash ), the client dies quietly and the caller
       respawns, the snackbar stays for the true violations alone */
    if (r['alive'] != true) {
      onDied?.call();
      await _die();
      return;
    }
    final inJob = r['inJob'] == true;
    final integrity = r['integrity'] is int ? r['integrity'] as int : 0;
    final appContainer = r['appContainer'];
    /* lot 218: the AppContainer token of the child walks at LOW
       integrity by design ( the runs read 0x1000, the banner of
       the debug log says integrity=4096 appContainer=true ), the
       container is the wall and the low integrity level stays
       the spare wall of the builds without a container */
    if (inJob && (appContainer == true || integrity <= 0x1000)) {
      /* lot 206vingtdeuxier: the first pass of the watchdog logs
         the full confinement once, the SID of the AppContainer
         of the child rides with it: the SDDL of the working
         folder ( client start: acl= ) and this SID name a
         mismatched ACE or a missing one, a write refused in the
         working folder ( code 5 ) reads its broken leg in the
         log instead of a guess */
      if (!_confinedLogged) {
        _confinedLogged = true;
        renderDebugLog('worker confined: inJob=$inJob '
            'integrity=$integrity appContainer=$appContainer '
            'containerSid=${r['containerSid'] ?? 'unknown'}');
      }
      return;
    }
    final msg = 'worker pid $pid out of confinement '
        '(inJob=$inJob integrity=$integrity appContainer=$appContainer)';
    onViolation?.call(msg);
    await _die();
  }

  Future<void> _die() async {
    // Relay the final native milestones before the work directory is
    // deleted.
    _relayWorkerLog();
    /* lot 206ter: a dead client never wakes its poll again */
    _dead = true;
    _timer?.cancel();
    _watchdog?.cancel();
    /* lot 229: the watch and its safety net die with the client */
    _safety?.cancel();
    _debugRelay?.cancel();
    _watch?.cancel();
    _timer = null;
    _watchdog = null;
    _safety = null;
    _debugRelay = null;
    _watch = null;
    _copies.clear();
    for (final c in _pending.values) {
      c.complete({'ok': false, 'error': 'sandbox violation'});
    }
    _pending.clear();
    /* lot 493: the tail of the design log of the bundle joins the death
       report. The confined worker writes its markers there, next to the
       executable ( worker_death.dart ). render-debug.log is another file:
       the report never writes back into the log it reads. */
    final tail = bundleLogTail();
    if (tail.isNotEmpty) {
      renderDebugLog('worker death: the bundle log tail: $tail');
    }
    await process.kill();
    try {
      Directory(workDir).deleteSync(recursive: true);
    } catch (_) {}
  }

  Future<Map<String, dynamic>> _send(Map<String, dynamic> r,
      {Duration? timeout, String? secret}) {
    final id = ++_id;
    r['id'] = id;
    r['token'] = token;
    /* lot 229: the version of the channel rides every request, a
       worker from a mismatched build answers its error instead of
       a guess */
    r['v'] = channelProtocolVersion;
    /* lot 206trezecier: every render request lands in the debug
       log with its scale and its crop, the send and the answer
       pair by their id */
    /* lot 206quatorzecier: the open and the ping ride the log too,
       the story of a session reads end to end: a run without its
       open says the spawn died before the document, an open without
       its answer says the worker never saw the request */
    final b = StringBuffer('send id=$id cmd=${r['cmd']}');
    if (r['cmd'] == 'render') {
      b.write(' page=${r['page']} scale=${r['scale']}'
          ' crop=${r['crop']} raw=${r['raw']} pri=${r['pri']}'
          ' annots=${r['annots']}');
    }
    renderDebugLog(b.toString());
    final c = Completer<Map<String, dynamic>>();
    _pending[id] = c;
    /* lot 474: the password rides a sidecar of RAW bytes, never the JSON
       of the request. The channel writes its requests to the working
       folder, so a "pass" field kept the plaintext of the document on
       the disk, in a copy of the folder, in the page cache of the
       system. The writer wipes the buffer it encoded, the worker wipes
       the one it read and deletes the file. */
    final secretName = writeOpenSecret('$workDir/in', token, id, secret);
    if (secretName != null) r['passFile'] = secretName;
    File('$workDir/in/${requestFileName(token, id)}')
        .writeAsStringSync(encodeRequest(r));
    /* lot 206ter: a call that waits wakes the fast poll at once */
    _schedule();
    /* lot 370: the open/crypt rides its size aware timeout, the
       other requests keep the seventy seconds of lot 370 */
    return c.future.timeout(timeout ??
        requestTimeoutOf(r['cmd'] is String ? r['cmd'] as String : ''));
  }

  /// Copies one PDF into the working folder ( lot 204 ) and returns
  /// the path the worker reads, null when the file cannot be handed
  /// over. A document already copied keeps its copy, the worker
  /// reads the copy and never the original location.
  /* lot 354: the copy answers its refusal by the code of the
     system, the honest dialog of the screen picks its words */
  (String?, String) _ensureCopy(String path) {
    final existing = _copies[path];
    if (existing != null && File(existing).existsSync()) {
      return (existing, '');
    }
    try {
      final dir = Directory('$workDir/files')..createSync(recursive: true);
      final target = '${dir.path}/doc-${_copyId++}.pdf';
      final tCopy = DateTime.now();
      File(path).copySync(target);
      _copies[path] = target;
      /* lot 462: the copy of a giant file is a cost of its own, the
         run of the 17/12 read a 173 MB file copied blind before the
         parse and the core: the size and the time answer here */
      renderDebugLog('copy of the document: '
          '${(File(target).lengthSync() / 1048576).toStringAsFixed(1)} '
          'MB in ${DateTime.now().difference(tCopy).inMilliseconds} ms');
      return (target, '');
    } catch (e) {
      /* lot 206quatorzecier: a document the sandbox cannot hold
         tells the run why, lot 354: the code of the system names
         the reason */
      final refusal = copyRefusalOf(e);
      renderDebugLog(
          'copy of the document failed ( $refusal ): $e');
      return (null, refusal);
    }
  }

  /// Opens a PDF inside the sandbox, returns its document. The lot
  /// 204 hands the file over as a copy inside the working folder:
  /// the confined worker reads no path outside it. The lot 225
  /// rides the password of the encrypted files: the parent asked
  /// the user once, the worker hands the answer to pdfium, the
  /// password never lands in a log and the dialog stays in the
  /// parent ( the confined worker owns no keyboard ).
  Future<WorkerDoc?> open(String path,
      {String? password, void Function(String reason)? onRefused})
      async {
    /* lot 230: a dead shard answers at once, the sixty seconds
       timeout stays for the mute worker that still lives */
    if (_dead) {
      onRefused?.call('dead');
      return null;
    }
    final (workerPath, copyRefusal) = _ensureCopy(path);
    /* lot 206quatorzecier: a copy that never lands tells the run
       the working folder refused the document */
    if (workerPath == null) {
      /* lot 354: the refusal of the copy answers its reason, the
         honest dialog of the screen picks its words */
      renderDebugLog('open refused ( $copyRefusal ): the copy '
          'into the working folder failed');
      onRefused?.call(copyRefusal);
      return null;
    }
    /* lot 370: the size of the sandbox copy drives the open/crypt
       timeout ( seventy seconds plus one per ten megabytes ) */
    var openBytes = 0;
    try {
      openBytes = File(workerPath).lengthSync();
    } catch (_) {}
    try {
      final r = await _send({
        'cmd': 'open',
        'path': workerPath,
      },
          /* lot 474: the password rides its sidecar; null answers a file
             without a password and the worker walks its empty first
             attempt alone */
          secret: password,
          timeout: requestTimeoutOf('open', fileBytes: openBytes));
      if (r['ok'] != true) {
        /* lot 206quatorzecier: the open that the worker refuses
           tells its error, lot 353: the reason of the worker
           rides along, the parent asks its password dialog
           for a protected document alone */
        final reason = r['reason'];
        final why = reason is String ? reason : 'broken';
        /* lot 429: the reason 'password' is a PROBE, not a refusal:
           the worker answers "the core owns this open, pdfium was not
           asked" the first time it meets a protected file, and the
           parent asks its password dialog. The log says so. */
        renderDebugLog(why == 'password'
            ? 'open probe: a password is needed ($why)'
            : 'open refused: ${r['error']}');
        onRefused?.call(why);
        return null;
      }
      final doc = r['doc'];
      final w = doc is Map<String, dynamic> ? WorkerDoc.fromMap(doc) : null;
      /* lot 206quatorzecier: the open that lands tells its page
         count, a null doc in the answer walks the parent road */
      renderDebugLog('open done: ${w == null
          ? 'no doc in the answer'
          : '${w.pageCount} pages in the worker'}');
      if (w == null) onRefused?.call('broken');
      return w;
    } catch (e) {
      /* lot 206quatorzecier: an open that dies ( the timeout of a
         mute worker ) tells its reason */
      /* lot 370: a timeout on the open/crypt kills the worker for a
         respawn ( the walk respawns the dead shards alone, lot 230 )
         instead of waiting on a stuck child; the parent then falls
         back on the Dart twins of the crypt pass */
      if (e is TimeoutException) {
        renderDebugLog('open timeout ( '
            '${requestTimeoutOf('open', fileBytes: openBytes).inSeconds} '
            's ), killing the worker for a respawn');
        /* lot 462: the shard that dies of a timeout tells the pool,
           which respawns it on its backoff. Without the word the
           client kept _dead and every open answered 'dead' at once
           until the app was restarted ( the run of the 17/12 18:36:
           the two giant files of Foxit killed the front, then every
           file, Siemens - Original included, answered dead ) */
        onDied?.call();
        await _die();
      }
      renderDebugLog('open failed ( timeout or dead worker ): $e');
      onRefused?.call('timeout');
      /* lot 206dixhuitier: the state of the worker log tells the run
         whether the Dart of the child ever started: an absent log
         after a minute is a child that never ran its first line, a
         log with lines is a child stuck deeper */
      renderDebugLog('worker log: ${_workerLogState()}');
      return null;
    }
  }

  /* lot 206dixhuitier: the size of the log of the worker, absent
     when the Dart of the child never wrote its first line.
     Lot 206dixneufier: the three logs of the folder tell their
     state together, the dart log names a child that booted, the
     cpp log names a runner that reached its milestones, the err
     log carries the words of the engine */
  String _workerLogState() {
    String one(String name) {
      try {
        final f = File('$workDir/$name');
        if (!f.existsSync()) return 'absent';
        return '${f.lengthSync()} b';
      } catch (_) {
        return 'unknown';
      }
    }

    return 'dart ${one('worker-debug.log')}, '
        'cpp ${one('worker-cpp.log')}, err ${one('worker-stderr.log')}';
  }

  /// Renders one page to JPEG inside the sandbox, [rotation] is
  /// the number of quarter turns baked into the pixels ( lot 182 ),
  /// [invert] turns the pixels for the night mode ( lot 186 ),
  /// [crop] renders the visible area alone ( lot 206octier ): its
  /// rect in display points ( left, top, width, height, the axes
  /// already swapped by the rotation ), the tile stays the size
  /// of the viewport whatever the zoom says. [annotations] (
  /// lot 329 ) false asks the page without the baked
  /// annotations of the file, the editing view hides the
  /// originals behind its imported marks.
  Future<Uint8List?> renderJpeg(
      String path, int page, double scale,
      {int rotation = 0,
      bool invert = false,
      List<double>? crop,
      bool annotations = true,
      int pri = 0}) async {
    /* lot 230: a dead shard answers at once, the retries of the
       tile road cover the gap of the respawn */
    if (_dead) return null;
    final workerPath = _copies[path];
    if (workerPath == null) return null;
    try {
      final r = await _send(renderCmd(workerPath, page, scale,
          rot: rotation, invert: invert, crop: crop,
          annots: annotations, pri: pri));
      if (r['ok'] != true) {
        /* lot 206trezecier: the refused render ( the worker answered
           its error ) lands in the debug log */
        renderDebugLog('jpeg refused: ${r['error']}');
        return null;
      }
      /* lot 229: the bytes of the tile come raw from the sidecar
         file, no base64 walks the channel anymore */
      final j = r['payload'];
      return j is Uint8List ? j : null;
    } catch (_) {
      /* lot 206trezecier: a request that dies ( the timeout of a
         slow or dead worker ) lands in the debug log */
      renderDebugLog('jpeg failed ( timeout of 70 s or dead worker )');
      return null;
    }
  }

  /// Renders the crop of one page to RAW pixels inside the sandbox
  /// ( lot 206douzecier ): the worker answers the BGRA buffer of
  /// the visible area alone, no encode rides the answer, the tile
  /// lands in seconds even on the debug VM ( the pure Dart JPEG of
  /// a zoomed crop crossed the window of the client ). The base
  /// tiles keep the JPEG road of the lot 181: their small pages
  /// encode in seconds. Lot 609: the annotations flag rides the ask
  /// the way it rides the jpeg road, the stage hides the baked
  /// annotations behind the imported marks of the editor.
  Future<PdfRawTile?> renderRaw(String path, int page, double scale,
      {int rotation = 0, List<double>? crop, bool annotations = true,
      int pri = 0}) async {
    /* lot 230: a dead shard answers at once, the retries of the
       tile road cover the gap of the respawn */
    if (_dead) return null;
    final workerPath = _copies[path];
    if (workerPath == null) return null;
    try {
      final r = await _send(renderCmd(workerPath, page, scale,
          rot: rotation, crop: crop, raw: true,
          annots: annotations, pri: pri));
      if (r['ok'] != true) {
        /* lot 206trezecier: the refused raw render lands in the
           debug log with the error of the worker */
        renderDebugLog('raw refused: ${r['error']}');
        return null;
      }
      /* lot 229: the buffer comes raw from the sidecar file, no
         base64 walks the channel anymore */
      final p = r['payload'];
      final w = r['w'];
      final h = r['h'];
      final stride = r['stride'];
      final format = r['format'];
      final orientation = r['orientation'];
      if (p is! Uint8List ||
          w is! int ||
          h is! int ||
          stride is! int ||
          format is! String ||
          orientation is! String) {
        return null;
      }
      /* Lot 645: every raw producer answers the same packed descriptor.
         A truncated, padded or mislabeled payload never reaches the gpu. */
      if (!nativeBgraTileOk(p, w, h, stride, format, orientation)) {
        renderDebugLog('raw refused: ${p.length} bytes for '
            '${w}x$h, stride $stride, $format $orientation');
        return null;
      }
      return PdfRawTile(p, w, h);
    } catch (_) {
      /* lot 206trezecier: a raw request that dies ( the timeout of
         a dead worker ) lands in the debug log */
      renderDebugLog('raw failed ( timeout of 70 s or dead worker )');
      return null;
    }
  }

  /// Searches [query] in every page of the document ( lot 186 ):
  /// the hits carry their merged character rects in PDF page
  /// coordinates ( y up ).
  Future<List<SearchHit>> search(String path, String query) async {
    /* lot 230: a dead shard answers at once */
    if (_dead) return const [];
    final workerPath = _copies[path];
    if (workerPath == null) return const [];
    try {
      final r = await _send(searchCmd(workerPath, query));
      if (r['ok'] != true) return const [];
      final hits = r['hits'];
      if (hits is! List) return const [];
      final out = <SearchHit>[];
      for (final h in hits) {
        if (h is Map<String, dynamic>) {
          final s = SearchHit.fromMap(h);
          if (s != null) out.add(s);
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// The outline of the document ( lot 186 ), empty when it has none.
  /// The text of one page with the rect of every character ( lot
  /// 235 ): the selection layer of the reader reads it, the rects
  /// stay in PDF page coordinates ( y up ).
  Future<PageTextRaw?> text(String path, int page) async {
    /* lot 230: a dead shard answers at once */
    if (_dead) return null;
    final workerPath = _copies[path];
    if (workerPath == null) return null;
    try {
      final r = await _send(textCmd(workerPath, page));
      if (r['ok'] != true) return null;
      return PageTextRaw.fromMap(r);
    } catch (_) {
      return null;
    }
  }

  /// The signatures of the document ( lot 241 ): the worker reads
  /// the raw file in the sandbox and verifies the /Sig objects
  /// ( digest of the ByteRange, RSA of the CMS, chain, dates ).
  Future<List<PdfSignatureInfo>> signatures(String path,
      {List<String> trusted = const []}) async {
    if (_dead) return const [];
    final workerPath = _copies[path];
    if (workerPath == null) return const [];
    try {
      final r = await _send(signaturesCmd(workerPath, trusted));
      if (r['ok'] != true) return const [];
      final list = r['signatures'];
      if (list is! List) return const [];
      final out = <PdfSignatureInfo>[];
      for (final e in list) {
        if (e is Map<String, dynamic>) {
          final s = PdfSignatureInfo.fromMap(e);
          if (s != null) out.add(s);
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// The outline of the document ( lot 186 ), empty when it has none.
  Future<List<OutlineNode>> outline(String path) async {
    /* lot 230: a dead shard answers at once */
    if (_dead) return const [];
    final workerPath = _copies[path];
    if (workerPath == null) return const [];
    try {
      final r = await _send(outlineCmd(workerPath));
      if (r['ok'] != true) return const [];
      return outlineFromWorker(r['outline']);
    } catch (_) {
      return const [];
    }
  }

  /// The links of the document ( lot 186 ): rects in PDF page
  /// coordinates ( y up ), either an url or a destination page.
  Future<List<PageLink>> links(String path) async {
    /* lot 230: a dead shard answers at once */
    if (_dead) return const [];
    final workerPath = _copies[path];
    if (workerPath == null) return const [];
    try {
      final r = await _send(linksCmd(workerPath));
      if (r['ok'] != true) return const [];
      return linksFromWorker(r['links']);
    } catch (_) {
      return const [];
    }
  }

  /// The raw trust information of the document ( lot 187 ), the
  /// domain of pdf_docinfo parses the map.
  Future<Map<String, dynamic>?> docInfoRaw(String path) async {
    /* lot 230: a dead shard answers at once */
    if (_dead) return null;
    final workerPath = _copies[path];
    if (workerPath == null) return null;
    try {
      final r = await _send(docInfoCmd(workerPath));
      if (r['ok'] != true) return null;
      final m = r['info'];
      return m is Map<String, dynamic> ? m : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> closeDoc(String path) async {
    /* lot 204: the copy of the document leaves with the handle */
    final workerPath = _copies.remove(path);
    if (workerPath != null) {
      try {
        File(workerPath).deleteSync();
      } catch (_) {}
    }
    try {
      await _send({'cmd': 'close', 'path': workerPath ?? path});
    } catch (_) {}
  }

  Future<void> dispose() async {
    /* lot 229: a client that watches its folder owns no poll timer,
       the watch alone tells a live client */
    if (_timer == null &&
        _watchdog == null &&
        _watch == null &&
        _safety == null) {
      return;
    }
    await _die();
  }
}

