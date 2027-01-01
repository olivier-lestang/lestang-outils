part of 'pdf_render_client.dart';

// Pool facade, routing, rendering and native channel helpers.
/* lot 230: the facade of the pool. The screen talks to ONE client,
   the pool stays its implementation detail: the api keeps the
   shape of the client before ( the screen never learns the
   shards exist ). The page on stage ( pri 0 and pri 1 ) and every
   read of the user ( the search, the outline, the links, the
   trust panel ) walk the FRONT shard, their renders never queue
   behind a thumbnail; the rail ( pri 2 ) walks the calmest shard
   that holds the document, so the pool of processes answers what
   pdfium alone cannot: one thread per document, several
    documents and several renders at once.
    Lot 418: the shards behind open a document ON DEMAND. They used to
    open their own copy the moment the front landed the open: three
    copies of every document on the disk, three parses of pdfium, three
    crypt reports, for a rail that may never ask a single thumbnail. The
    shard the routing hands work opens the document itself, with the
    password the front kept, and the flights of the same document share
    one open.
    Lot 601: on macOS the asks the native channel serves ( the tiles
    since lot 598, the structure reads since lot 600, the page text
    since lot 601 ) never reach the pool, the shards answer the
    reads the channel does not serve yet.
    Lot 602: the search joins the served asks. Lot 603: the trust
    scan joins them too, the shards answer signatures alone on
    macOS. Lot 605: the signatures join them too, the shards answer
    no read on macOS. Lot 611: the open walks the native door too,
    the pool leaves macOS entirely, the shards of Windows and Linux
    answer the platform alone. */
class PdfRenderClient {
  PdfRenderClient._(this._shards);

  final List<_PdfWorkerShard> _shards;

  // Lot 646: Windows has one dedicated persistent C++ worker for open, JPEG,
  // raw tiles and every read. It is supervised independently because each raw
  // call owns a section lease. Lot 647 will add reusable slots and workers.
  _PdfNativeRawClient? _nativeRaw;
  bool _nativeRawRegistered = false;
  bool _nativeRawDead = false;
  bool _nativeRawStarting = false;
  bool _nativeRawGaveUp = false;
  RespawnPolicy? _nativeRawPolicy;
  int _nativeWorkerCount = 2;
  int _nativeTileBudgetBytes = 64 * 1024 * 1024;

  /// The shard of the page on stage and of the reads: index 0,
  /// the first spawned and the only one the spawn fails closed on.
  static const int _front = 0;

  /// Called when a shard leaves its confinement ( lot 191 ): the
  /// screen walks its proven road, it disposes the whole pool.
  void Function(String message)? onViolation;

  /// Called when the FRONT shard gave up its respawns ( lot 230 ):
  /// the screen walks its proven heavy road ( dispose, fallback ).
  /// The deaths the pool absorbs alone never wake it.
  void Function()? onDied;

  /// The registry of the open documents ( lot 230 ): every shard
  /// holds its own copy, the facade hands the passwords back to a
  /// respawned shard without asking the user twice ( the stance
  /// of the lot 225: the memory alone, nothing on the disk ).
  final Set<String> _openPaths = {};
  final Map<String, String> _passwords = {};

  /* lot 418: the lazy opens. The shards behind the front open a
     document the first time the routing hands them work, and the asks
     of the same document share one open: the rail sends ten thumbnails
     at once, the document opens once */
  final Map<int, Map<String, Future<bool>>> _lazyOpens = {};

  /// The tile cache of the pool ( lot 231 ): the tiles of the
  /// pages the user just saw stay in memory, the scroll back
  /// lands without a worker round trip. The budget walks the
  /// ram of the machine, the LRU keeps the newest tiles.
  TileLru? _tiles;

  /* lot 463: the queue of the tiles. At most one ask per shard walks
     at once and the highest priority leaves first, so the page on
     stage passes the thumbnails of the rail and the pages a travel
     crossed instead of queueing behind them.
     Lot 611: macOS owns no shard any more, the native channel answers
     the tile asks of the platform and the queue keeps its priority
     order with the lanes of a small pool, a queue of zero lanes would
     answer no ask at all. */
  late final _TileQueue _tileQueue =
      _TileQueue(_shards.isEmpty
          ? (_nativeRaw?.workerCount ?? 2)
          : _shards.length);

  /* lot 231: the single flight of the tiles: the scroll asks the
     same page many times inside its debounce, the first flight
     owns the road and the callers behind it share its answer */
  final Map<String, Future<Uint8List?>> _jpegFlights = {};
  final Map<String, Future<PdfRawTile?>> _rawFlights = {};

  /// The page counts of the open documents ( lot 231 ): the
  /// prefetch of the neighbours reads them.
  final Map<String, int> _pageCounts = {};

  /* lot 242, lot 610: the power budgets of the session ( the
     profile of the machine alone ): the prefetch reads them */
  PowerBudgets _budgets = budgetsFor(MachineTier.standard, null, 2);

  /* lot 244: the memory watch of the pool: a timer reads the free
     ram of the machine every five seconds, a machine under
     pressure trims the tile cache at once */
  Timer? _memoryWatch;

  /* lot 230: the internal respawn. A shard that dies comes back
     alone behind the policy of the lot 218 ( the backoff walks
     1, 2, 4, 8 then 30 s ), the facade re-opens its documents,
     the user never sees the seam: the tiles of the page on stage
     retry behind their own clock and land once the shard lives */
  final Map<int, RespawnPolicy> _policies = {};
  final Set<int> _deadShards = {};

  /* lot 230: the shards that gave up their respawns stay out of
     the routing forever, the pool walks short behind them */
  final Set<int> _gaveUpShards = {};
  Timer? _respawnWalk;
  bool _disposed = false;
  bool _frontGaveUp = false;

  /* lot 245: the idle walk of the pool: no document open since
     five minutes and the poll of the answers sleeps */
  Timer? _idleWalk;
  /// The last sweep of the sandbox folders ( lot 430 ).
  DateTime? _lastSweep;
  /* Lot 611: the base folder of the sweep on macOS, the folder the
     spawn of the retired pool used to walk ( the container folder or
     the system temp ); the pool reads the parent of the workDir of
     its front shard instead. */
  String? _nativeSweepBase;
  bool _idleSleeping = false;
  DateTime _lastActivity = DateTime.now();

  /* lot 242: the budget of the tile cache moved to the pure
     machine_profile.dart ( tileBudgetFor ), the session reads
     its PowerBudgets in _budgets */

  /* lot 231: the key of a tile walks its full signature, the
     rotation, the invert, the exact scale and the exact crop.
     Rounded keys could fold two adjacent physical grids into one
     flight and serve the wrong bitmap; toString keeps the shortest
     round-trip representation of each double. */
  /* lot 329: the key of a tile walks its bare ask too, the
     bare pages of the editor and the annotated pages of the
     reader never share a bitmap */
  static String _tileKey(String path, int page, double scale,
      {int rotation = 0,
      bool invert = false,
      List<double>? crop,
      bool annotations = true}) {
    final c = crop == null
        ? 'full'
        : [for (final v in crop) v.toString()].join(',');
    return '$path|$page|$rotation|$invert|$scale|$c|$annotations';
  }

  static Future<_PdfWorkerShard?> _tryStart(int i) async {
    try {
      return await _PdfWorkerShard.start();
    } catch (e) {
      renderDebugLog('pool: shard $i refused: $e');
      return null;
    }
  }

  void _ensureRespawnWalk() {
    if (_disposed || _respawnWalk != null) return;
    _respawnWalk = Timer.periodic(
        const Duration(seconds: 1), (_) => _respawnPass());
  }

  bool _detachNativeRaw(_PdfNativeRawClient native) {
    if (!identical(_nativeRaw, native)) return false;
    _nativeRaw = null;
    if (_nativeRawRegistered) {
      _nativeRawRegistered = false;
      AppWorkers.processes -= native.workerCount;
      if (AppWorkers.processes < 0) AppWorkers.processes = 0;
    }
    return true;
  }

  void _nativeRawFailed() {
    if (_disposed) return;
    _nativeRawDead = true;
    final policy = _nativeRawPolicy ??= RespawnPolicy();
    policy.recordIncident(DateTime.now());
    if (policy.gaveUp) {
      _nativeRawDead = false;
      _nativeRawGaveUp = true;
      onDied?.call();
      return;
    }
    _ensureRespawnWalk();
  }

  void _nativeRawDied(_PdfNativeRawClient native) {
    if (_disposed || !_detachNativeRaw(native)) return;
    renderDebugLog('native raw: worker died, supervised respawn pending');
    _nativeRawFailed();
  }

  void _nativeRawViolated(_PdfNativeRawClient native, String message) {
    if (_disposed || !_detachNativeRaw(native)) return;
    // A confinement violation is not a crash to hide behind a respawn.
    _nativeRawDead = false;
    _nativeRawGaveUp = true;
    onViolation?.call(message);
  }

  Future<bool> _startNativeRaw({bool failClosed = false}) async {
    if (_nativeRaw != null) return true;
    if (!Platform.isWindows || _disposed || _nativeRawGaveUp ||
        _nativeRawStarting) {
      return false;
    }
    _nativeRawStarting = true;
    try {
      final native = await _PdfNativeRawClient.start(
          workerCount: _nativeWorkerCount,
          tileBudgetBytes: _nativeTileBudgetBytes);
      if (_disposed) {
        await native.dispose();
        return false;
      }
      _nativeRaw = native;
      _nativeRawRegistered = true;
      _nativeRawDead = false;
      AppWorkers.processes += native.workerCount;
      native.onDied = () => _nativeRawDied(native);
      native.onViolation = (message) =>
          _nativeRawViolated(native, message);
      renderDebugLog('native pdf: persistent C++ worker pid='
          '${native.process.pid} registered');
      return true;
    } catch (e) {
      renderDebugLog('native pdf: start refused: $e');
      if (failClosed) {
        _nativeRawGaveUp = true;
        rethrow;
      }
      _nativeRawFailed();
      return false;
    } finally {
      _nativeRawStarting = false;
    }
  }

  /// Spawns the pool. The front shard spawns first and fails closed
  /// like the client before it ( lot 191 ): without a confinement
  /// the screen walks the in-process render and never learns the
  /// pool exists. The shards behind spawn in parallel, a refused
  /// one walks the pool short: the machine of two cores asks
  /// nothing it cannot hold and the front carries the tiles alone.
  static Future<PdfRenderClient> start() async {
    /* Lot 611: on macOS the pool is RETIRED. The open, the tiles and
       every read walk the supervised native channel ( the render
       since lot 598, the reads since lot 600, the open here ), so
       the start spawns no shard, copies no sandbox document and
       starts no sandbox-exec: the budgets, the tile cache, the
       memory watch and the idle walk stay, the folders of the runs
       that died keep their sweep. Windows uses its persistent C++
       worker below; Linux keeps its confined pool. */
    if (Platform.isMacOS) {
      final ram = await machineRamMb();
      final tier = machineTierOf(ram, Platform.numberOfProcessors);
      final batt = await batteryInfo();
      final onBattery = batt != null
          ? !batt.charging
          : await powerSource() == PowerSource.battery;
      var budgets = budgetsFor(tier, ram,
          poolSizeFor(Platform.numberOfProcessors));
      if (onBattery && budgets.prefetch) {
        budgets = budgets.copyWith(prefetch: false);
      }
      final client = PdfRenderClient._(const []);
      client._budgets = budgets;
      client._tiles = TileLru(budgetBytes: budgets.tileBudgetBytes);
      client._nativeSweepBase =
          await containerWorkDir() ?? Directory.systemTemp.path;
      /* lot 416, lot 417, lot 430: the sweep of the folders of the
         runs that died keeps walking: the freshness of the stamp
         guards the live runs of the other workers ( image, OCR,
         network ), a folder without a fresh stamp belongs to a run
         that died. */
      unawaited(sweepDeadSandboxDirs(
        basePath: client._nativeSweepBase!,
        keep: const {},
        log: renderDebugLog,
      ));
      client._lastSweep = DateTime.now();
      renderDebugLog('pool start: macOS owns no shard any more, the '
          'native channel answers the PDF');
      renderDebugLog('machine profile: tier=$tier '
          'ram=${ram ?? 'null'}MB batt=${batt?.level} '
          'battery=$onBattery '
          'pool=0 tile=${budgets.tileBudgetBytes} '
          'prefetch=${budgets.prefetch}');
      client._startMemoryWatch();
      client._startIdleWalk();
      renderStats.update(
          poolSize: 0, tileBudgetBytes: budgets.tileBudgetBytes);
      return client;
    }
    if (Platform.isWindows) {
      // Lot 646: Windows owns no Flutter/pdfrx shard. The confined C++
      // process answers open, JPEG, raw and every read. Its startup is fail
      // closed: no old shard is spawned before or behind a native refusal.
      final ram = await machineRamMb();
      final tier = machineTierOf(ram, Platform.numberOfProcessors);
      final batt = await batteryInfo();
      final onBattery = batt != null
          ? !batt.charging
          : await powerSource() == PowerSource.battery;
      var budgets = budgetsFor(tier, ram,
          poolSizeFor(Platform.numberOfProcessors));
      if (onBattery && budgets.prefetch) {
        budgets = budgets.copyWith(prefetch: false);
      }
      final client = PdfRenderClient._(const []);
      client._budgets = budgets;
      client._tiles = TileLru(budgetBytes: budgets.tileBudgetBytes);
      client._nativeSweepBase =
          await containerWorkDir() ?? Directory.systemTemp.path;
      client._nativeWorkerCount = budgets.poolSize;
      client._nativeTileBudgetBytes = budgets.tileBudgetBytes;
      await client._startNativeRaw(failClosed: true);
      final native = client._nativeRaw;
      if (native == null) {
        throw StateError('the native PDF worker did not start');
      }
      unawaited(sweepDeadSandboxDirs(
        basePath: client._nativeSweepBase!,
        keep: <String>{...native.workDirs},
        log: renderDebugLog,
      ));
      client._lastSweep = DateTime.now();
      renderDebugLog('pool start: Windows owns zero shards, '
          '${native.workerCount} persistent native PDF workers');
      renderDebugLog('machine profile: tier=$tier '
          'ram=${ram ?? 'null'}MB batt=${batt?.level} '
          'battery=$onBattery pool=${native.workerCount} '
          'tile=${budgets.tileBudgetBytes} '
          'prefetch=${budgets.prefetch}');
      client._startMemoryWatch();
      client._startIdleWalk();
      renderStats.update(
          poolSize: native.workerCount,
          tileBudgetBytes: budgets.tileBudgetBytes);
      return client;
    }
    final front = await _PdfWorkerShard.start();
    /* lot 242, lot 610: the profile of the machine decides the pool,
       the cache and the prefetch, a laptop on battery skips the
       prefetch whatever the profile says */
    final ram = await machineRamMb();
    final tier = machineTierOf(ram, Platform.numberOfProcessors);
    final batt = await batteryInfo();
    final onBattery = batt != null
        ? !batt.charging
        : await powerSource() == PowerSource.battery;
    var budgets = budgetsFor(tier, ram,
        poolSizeFor(Platform.numberOfProcessors));
    if (onBattery && budgets.prefetch) {
      budgets = budgets.copyWith(prefetch: false);
    }
    final size = budgets.poolSize;
    final shards = <_PdfWorkerShard>[front];
    if (size > 1) {
      final rest = [for (var i = 1; i < size; i++) _tryStart(i)];
      shards.addAll(
          (await Future.wait(rest)).whereType<_PdfWorkerShard>());
    }
    final client = PdfRenderClient._(shards);
    /* lot 293: the status bar counts the worker processes too, a
       pool of shards is as many workers as it holds */
    AppWorkers.processes += shards.length;
    /* lot 231 + 242: the budget of the tile cache walks the
       profile of the machine */
    client._budgets = budgets;
    client._tiles = TileLru(budgetBytes: budgets.tileBudgetBytes);
    for (var i = 0; i < shards.length; i++) {
      client._wire(shards[i], i);
    }
    /* lot 416: the folders of the runs that died are swept once, at the
       start of the pool, in the background: a killed run left its folder
       and the CLEAR copies of the documents of that run inside it ( the
       measurement of the 15/12: 181 folders, 460 copies, 5.8 GB ). The
       folders of the shards that just started are never touched, and a
       folder with a fresh stamp is a live run of another window.
        lot 417: the folders of the network worker ( lestang-net- ) ride
        the same sweep. */
    unawaited(sweepDeadSandboxDirs(
      basePath: Directory(shards.first.workDir).parent.path,
      keep: {
        for (final s in shards) s.workDir,
        if (client._nativeRaw != null) ...client._nativeRaw!.workDirs,
      },
      log: renderDebugLog,
    ));
    /* lot 430: the sweep of the start counts as the sweep of the hour,
       the idle walk takes the next one an hour later */
    client._lastSweep = DateTime.now();
    renderDebugLog('pool start: ${shards.length} shard(s) for '
        '${Platform.numberOfProcessors} cores');
    renderDebugLog('pool: ${shards.length - 1} shard(s) behind, the '
        'document opens on demand');
    renderDebugLog('machine profile: tier=$tier '
        'ram=${ram ?? 'null'}MB batt=${batt?.level} '
        'battery=$onBattery '
        'pool=$size tile=${budgets.tileBudgetBytes} '
        'prefetch=${budgets.prefetch}');
    client._startMemoryWatch();
    client._startIdleWalk();
    renderStats.update(
        poolSize: shards.length,
        tileBudgetBytes: budgets.tileBudgetBytes);
    return client;
  }

  /* lot 244: the memory watch of the pool: every five seconds the
     free ram of the machine reads, a machine under pressure trims
     the tile cache at once, the design log tells every trim */
  void _startMemoryWatch() {
    _memoryWatch?.cancel();
    _memoryWatch = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_disposed) return;
      _checkMemory();
    });
  }

  void _checkMemory() {
    final m = systemMemory();
    renderStats.update(tilesBytes: _tiles?.totalBytes ?? 0);
    if (m == null) return;
    final want = tileBudgetUnderPressure(
        _budgets.tileBudgetBytes, m.availableBytes, m.totalBytes);
    final held = _tiles?.totalBytes ?? 0;
    if (want >= held) return;
    _tiles?.trimTo(want);
    designDebugLog('memory watch: '
        '${memoryLabel(m.availableBytes)} free, tile cache '
        '$held -> ${_tiles?.totalBytes ?? 0} bytes');
    renderStats.update(tilesBytes: _tiles?.totalBytes ?? 0);
  }

  /* lot 245: the idle walk: every thirty seconds the pool checks
     whether every document closed long ago; then the poll of the
     answers sleeps on every shard and the memory watch pauses,
     the machine rests with the app */
  void _startIdleWalk() {
    _idleWalk?.cancel();
    _idleWalk = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_disposed) return;
      _checkIdle();
      /* lot 430: the sweep is not bound to the start of the pool */
      _sweepIfDue();
      /* lot 247: the idle pool walks its disk too: the sandbox
         folders that crossed the cap prune their stale answers */
      if (_idleSleeping) unawaited(_diskWalk());
    });
  }

  /* lot 430: one sweep per hour, riding the idle walk of the lot 245:
     a session that lasts hours takes the folders of the runs that died
     meanwhile, so a killed run of this morning leaves without waiting
     the next start of the app ( and without leaning on its 30 minutes
     alone ). The folders of the live shards never leave, and the
     families of the sweep are the ones of kSandboxFolderPrefixes. */
  void _sweepIfDue() {
    final now = DateTime.now();
    final last = _lastSweep;
    if (last != null && now.difference(last) < const Duration(hours: 1)) {
      return;
    }
    _lastSweep = now;
    final String sweepBasePath = _shards.isNotEmpty
        ? Directory(_shards.first.workDir).parent.path
        : (_nativeSweepBase ?? Directory.systemTemp.path);
    unawaited(sweepDeadSandboxDirs(
      basePath: sweepBasePath,
      keep: {
        for (final s in _shards) s.workDir,
        if (_nativeRaw != null) ..._nativeRaw!.workDirs,
      },
      log: renderDebugLog,
    ));
  }

  /* lot 247: the disk walk of the idle pool: the sandbox folders
     grow with the tiles, above the cap the stale answers prune
     and the security log keeps the event ( the prune walks the
     idle pool alone, a pending answer never dies ) */
  Future<void> _diskWalk() async {
    var total = 0;
    final native = _nativeRaw;
    for (final s in _shards) {
      total += await dirSizeBytes(s.workDir);
    }
    if (native != null) {
      for (final dir in native.workDirs) {
        total += await dirSizeBytes(dir);
      }
    }
    renderStats.update(sandboxBytes: total);
    if (total <= kSandboxWarnBytes) return;
    var freed = 0;
    for (final s in _shards) {
      freed += await pruneStaleFiles(
          '${s.workDir}/out', const Duration(minutes: 10));
      freed += await pruneStaleFiles(
          '${s.workDir}/in', const Duration(minutes: 10));
    }
    if (native != null) {
      for (final dir in native.workDirs) {
        freed += await pruneStaleFiles(
            '$dir/out', const Duration(minutes: 10));
        freed += await pruneStaleFiles(
            '$dir/in', const Duration(minutes: 10));
      }
    }
    final after = total - freed;
    securityLog('sandbox folders ${memoryLabel(total)} -> '
        '${memoryLabel(after < 0 ? 0 : after)}, pruned '
        '${memoryLabel(freed)} of stale answers');
    designDebugLog('disk walk: sandbox ${memoryLabel(total)}, '
        'pruned ${memoryLabel(freed)}');
    renderStats.update(sandboxBytes: after < 0 ? 0 : after);
  }

  void _checkIdle() {
    final due = idleSleepDue(
        anyOpen: _openPaths.isNotEmpty,
        lastActivity: _lastActivity,
        now: DateTime.now());
    if (due == _idleSleeping) return;
    _idleSleeping = due;
    for (final s in _shards) {
      s.setIdleSleep(due);
    }
    _nativeRaw?.setIdleSleep(due);
    if (due) {
      _memoryWatch?.cancel();
      _memoryWatch = null;
    } else {
      _startMemoryWatch();
    }
    designDebugLog('idle walk: sleeping=$due '
        'open=${_openPaths.length}');
  }

  void _wire(_PdfWorkerShard s, int i) {
    s.onViolation = (m) => onViolation?.call(m);
    s.onDied = () => _shardDied(i);
  }

  /// The process of the front shard ( lot 230 ): the diagnostics
  /// of the run read the worker that owns the page on stage. Lot 611:
  /// macOS owns no shard any more, the retired pool answers the
  /// honest refusal of the getter, never a crash of an empty list.
  SandboxedProcess get process {
    if (Platform.isWindows) {
      final native = _nativeRaw;
      if (native != null) return native.process;
      throw StateError('the Windows native PDF worker is not running');
    }
    if (_shards.isEmpty) {
      throw StateError('the macOS client owns no worker process');
    }
    return _shards[_front].process;
  }

  /// Opens a PDF on the FRONT shard, which answers the caller ( lot
  /// 230 ). The shards behind open their own copy on demand ( lot
  /// 418 ): a shard that refuses answers nothing, the routing skips
  /// it and the front carries the tiles alone until it comes back.
  /// Lot 611: on macOS the open rides the pages kind of the native
  /// read door instead, the pool owns no shard on the platform.
  Future<WorkerDoc?> open(String path,
      {String? password, void Function(String reason)? onRefused})
      async {
    /* lot 245: an open wakes the sleeping pool at once */
    _lastActivity = DateTime.now();
    if (_idleSleeping) {
      _idleSleeping = false;
      for (final s in _shards) {
        s.setIdleSleep(false);
      }
      _nativeRaw?.setIdleSleep(false);
      _startMemoryWatch();
    }
    /* Lot 611: on macOS the open walks the native channel, the pages
       kind of the read role answers the page count, the sizes and
       the crypt report of the document; the confined pool answers
       the open of Windows and Linux below. */
    if (Platform.isMacOS) {
      final nativeDoc = await _openNative(path,
          password: password, onRefused: onRefused);
      if (nativeDoc == null) return null;
      _openPaths.add(path);
      _pageCounts[path] = nativeDoc.pageCount;
      if (password != null && password.isNotEmpty) {
        _passwords[path] = password;
      }
      return nativeDoc;
    }
    if (Platform.isWindows) {
      final native = _nativeRaw;
      if (native == null) {
        onRefused?.call('dead');
        return null;
      }
      final w = await native.open(path,
          password: password, onRefused: onRefused);
      if (w == null) return null;
      _openPaths.add(path);
      _pageCounts[path] = w.pageCount;
      if (password != null && password.isNotEmpty) {
        _passwords[path] = password;
      }
      return w;
    }
    final w = await _shards[_front].open(path,
        password: password, onRefused: onRefused);
    if (w == null) return null;
    _openPaths.add(path);
    _pageCounts[path] = w.pageCount;
    if (password != null && password.isNotEmpty) {
      _passwords[path] = password;
    }
    /* lot 418: the shards behind open the document ON DEMAND, not
       here. The pool used to open its own copy on every shard the moment
       the front landed the open: three copies of the same file on the
       disk, three parses of pdfium, three crypt reports per open, for a
       rail that may never ask a thumbnail. The routing hands a shard its
       first work, the shard opens the document then, once.
       lot 429: the count of the shards says once per pool, at its
       start, not once per document ( 25 identical lines in one
       session ). */
    return w;
  }

  /* lot 230: the routing. The pure decision walks
     pdf_pool_policy.dart, the facade feeds it the live state of
     the pool. Nothing eligible ( the respawn of the front walks )
     answers the front: it fails its render at once, the retries
     of the tile road cover the gap. */
  int _shardFor(String path, int pri) {
    final pick = pickShard(
      front: _front,
      pri: pri,
      hasDoc: [for (final s in _shards) s.hasDoc(path)],
      dead: [
        for (var i = 0; i < _shards.length; i++)
          _deadShards.contains(i) || _gaveUpShards.contains(i)
      ],
      pending: [for (final s in _shards) s.pendingCount],
      /* lot 418: a live shard that does not hold the document may open
         it on demand, the routing may therefore send it work */
      able: [
        for (var i = 0; i < _shards.length; i++)
          !_deadShards.contains(i) && !_gaveUpShards.contains(i)
      ],
    );
    return pick >= 0 ? pick : _front;
  }

  /* lot 418: the lazy open of one shard. A shard that never opened the
     document holds neither the copy nor the handle, and its render
     answers null at once ( the guard of renderJpeg ); the routing may
     still hand it work, so it opens the document first, with the
     password the front kept ( the stance of the lot 225: the memory
     alone, nothing on the disk ). One flight per shard and document. */
  Future<bool> _ensureShardDoc(int i, String path) async {
    if (i < 0 || i >= _shards.length) return false;
    final s = _shards[i];
    if (s.hasDoc(path)) return true;
    if (_deadShards.contains(i) || _gaveUpShards.contains(i)) {
      return false;
    }
    final byPath =
        _lazyOpens.putIfAbsent(i, () => <String, Future<bool>>{});
    final flight = byPath[path];
    if (flight != null) return flight;
    final f = s.open(path, password: _passwords[path]).then((w) {
      if (w == null) {
        renderDebugLog('pool: shard $i refused the lazy open of the '
            'document, the front carries the work');
        return false;
      }
      /* the document closed while its open was in the air: the handle
         leaves at once, an open never outlives its tab */
      if (!_openPaths.contains(path)) {
        unawaited(s.closeDoc(path));
        return false;
      }
      renderDebugLog('pool: shard $i opened the document on demand');
      return true;
    });
    byPath[path] = f;
    unawaited(f.whenComplete(() {
      if (identical(byPath[path], f)) byPath.remove(path);
    }));
    return f;
  }

  /* lot 418: the shard of one render, its document opened first. A
     shard that cannot open it ( dead, refused ) leaves the work to the
     front, which holds the document: a hole in the rail is worse than
     a tile paid on the front. */
  Future<_PdfWorkerShard> _shardReady(int i, String path) async {
    if (await _ensureShardDoc(i, path)) return _shards[i];
    if (i != _front && await _ensureShardDoc(_front, path)) {
      return _shards[_front];
    }
    return _shards[i];
  }

  /// Renders one page to JPEG, the routing of the pool answers
  /// the shard ( the signature keeps the one of the client
  /// before, the screen never changes ).
  Future<Uint8List?> renderJpeg(
      String path, int page, double scale,
      {int rotation = 0,
      bool invert = false,
      List<double>? crop,
      bool annotations = true,
      int pri = 0}) async {
    /* lot 231: the cache answers the tile of a page the user
       just saw without a worker round trip, the single flight
       folds the asks of the same tile inside one request */
    final key = _tileKey(path, page, scale,
        rotation: rotation, invert: invert, crop: crop,
        annotations: annotations);
    final cached = _tiles?.get(key);
    if (cached != null) return Future.value(cached);
    final flight = _jpegFlights[key];
    if (flight != null) return flight;
    final f = _renderJpegSlow(path, page, scale,
        rotation: rotation, invert: invert, crop: crop,
        annotations: annotations, pri: pri, key: key);
    _jpegFlights[key] = f;
    unawaited(f.whenComplete(() => _jpegFlights.remove(key)));
    return f;
  }

  /* lot 231: the road behind the cache: the shard renders, the
     tile lands in the cache and the neighbours of the stage
     walk their prefetch behind it */
  Future<Uint8List?> _renderJpegSlow(String path, int page,
      double scale,
      {int rotation = 0,
      bool invert = false,
      List<double>? crop,
      bool annotations = true,
      int pri = 0,
      required String key}) async {
    /* lot 463: the ask takes its place in the queue of the tiles */
    final t = await _tileQueue.run<Uint8List?>(pri, () async {
      /* Lot 598: on macOS the tiles ride the native channel of lot 597.
         The ObjC++ door owns the PowerBox bookmark and the supervised
         XPC job, the answer is the bitmap of the pinned pdfium itself.
         A refusal is a refusal: no shard and no in-process render walk
         behind the channel. Lot 599: the opening secret of a
         password-open document rides the ask with the tile, the
         supervised job opens the document itself, so the confined pool
         renders no tile on macOS anymore; it keeps the reads the
         channel does not serve yet ( lot 600 walks the outline and
         the links to the native door, lot 601 walks the page text,
         lot 602 walks the search ). */
      if (Platform.isWindows) {
        final native = _nativeRaw;
        if (native == null) {
          renderDebugLog('native jpeg refused: no supervised C++ worker');
          return null;
        }
        return native.renderJpeg(path, page, scale,
            rotation: rotation,
            invert: invert,
            crop: crop,
            annotations: annotations,
            password: _passwords[path],
            pri: pri);
      }
      if (Platform.isMacOS) {
        if (!nativeTileRouteFits(
            rotation: rotation, invert: invert, crop: crop)) {
          renderDebugLog('native tile refused: the ask carries a shape '
              'the channel route does not serve');
          return null;
        }
        return _renderJpegNative(path, page, scale,
            annotations: annotations, password: _passwords[path]);
      }
      final s = await _shardReady(_shardFor(path, pri), path);
      return s.renderJpeg(path, page, scale,
          rotation: rotation, invert: invert, crop: crop,
          annotations: annotations, pri: pri);
    });
    if (t != null) _tiles?.put(key, t);
    /* lot 231: the prefetch walks ONLY behind the page on stage
       ( pri 0, the whole page ): the neighbours ride at pri 1
       and never steal the road of the user */
    if (t != null && pri == 0 && crop == null && _budgets.prefetch) {
      final count = _pageCounts[path];
      if (count != null) {
        for (final n in prefetchNeighbours(page, count)) {
          final k = _tileKey(path, n, scale,
              rotation: rotation, invert: invert,
              annotations: annotations);
          if (_tiles?.get(k) != null) continue;
          if (_jpegFlights.containsKey(k)) continue;
          final f = _renderJpegSlow(path, n, scale,
              rotation: rotation, invert: invert,
              annotations: annotations, pri: 1, key: k);
          _jpegFlights[k] = f;
          unawaited(
              f.whenComplete(() => _jpegFlights.remove(k)));
        }
      }
    }
    return t;
  }

  /* Lot 598: the native channel tile of macOS. The ask walks the
     macos_worker door of lot 597 with the validated page, dpi and
     annotations params, the channel answers the bitmap bytes of the
     supervised render. The bytes are the plain 24-bit bitmap of the
     render core: the image cache of the framework decodes it natively,
     the OCR worker reads it through its auto-detect decoder and the
     image conversion core knows its header, no encode ever rides the
     route. The integrity check pins the header against the measured
     answer of the job, a hostile or truncated bitmap never reaches the
     tile cache. Lot 599: the stored secret of a password-open document
     rides the ask, the supervised job opens the document itself. */
  Future<Uint8List?> _renderJpegNative(String path, int page, double scale,
      {required bool annotations, String? password}) async {
    final dpi = nativeTileDpiOf(scale);
    final r = await renderPdfPage(MacosWorkerRenderRequest(
        path: path, page: page, dpi: dpi, annotations: annotations,
        password: password));
    if (!r.ok || r.bytes == null || r.bytes!.isEmpty) {
      renderDebugLog('native tile refused ( ${r.errorCode} ): ${r.message}');
      return null;
    }
    final bytes = Uint8List.fromList(r.bytes!);
    if (!nativeTileBitmapOk(bytes, r.widthPx, r.heightPx)) {
      renderDebugLog('native tile refused: the bitmap header does not '
          'match the measured answer ( ${bytes.length} bytes for '
          '${r.widthPx}x${r.heightPx} )');
      return null;
    }
    return bytes;
  }

  /* Lot 645: the native raw crop of macOS already answers the portable
     packed BGRA contract. The C++ producer owns byte order, alpha and
     top-down orientation; the facade validates the descriptor and never
     converts, resamples or pads the payload in Dart. A whole-page raw ask
     is refused because that older road still serves BMP to JPEG and OCR. */
  Future<PdfRawTile?> _renderRawNative(String path, int page,
      double scale,
      {required List<double>? crop, required bool annotations,
      String? password}) async {
    if (crop == null) {
      renderDebugLog('native raw refused: the portable road requires a crop');
      return null;
    }
    if (!nativeTileScaleOk(scale)) {
      renderDebugLog('native raw refused: the exact scale is outside '
          'the accepted range');
      return null;
    }
    final dpi = nativeTileDpiOf(scale);
    final r = await renderPdfPage(MacosWorkerRenderRequest(
        path: path, page: page, dpi: dpi,
        scale: scale, annotations: annotations, crop: crop,
        password: password));
    if (!r.ok || r.bytes == null || r.bytes!.isEmpty) {
      renderDebugLog('native raw refused ( ${r.errorCode} ): '
          '${r.message}');
      return null;
    }
    final bytes = Uint8List.fromList(r.bytes!);
    if (!nativeBgraTileOk(bytes, r.widthPx, r.heightPx, r.strideBytes,
        r.pixelFormat, r.orientation)) {
      renderDebugLog('native raw refused: the BGRA descriptor does not '
          'match the measured answer ( ${bytes.length} bytes for '
          '${r.widthPx}x${r.heightPx}, stride ${r.strideBytes}, '
          '${r.pixelFormat} ${r.orientation} )');
      return null;
    }
    return PdfRawTile(bytes, r.widthPx, r.heightPx);
  }

  /* Lot 600: the native channel structure read of macOS. The ask walks
     the macos_worker door with the kind of the read and the stored
     secret of the document, the answer walks the shape check then the
     pure parser of the domain. A refusal of the channel is a refusal:
     the honest answer of a read is the empty structure, exactly the
     one the confined pool answers when its own door refuses. */
  Future<List<T>> _readNative<T>(String path, String kind,
      List<T> Function(dynamic) parse) async {
    final r = await readPdfStructure(MacosWorkerReadRequest(
        path: path, kind: kind, password: _passwords[path]));
    final structure = nativeReadStructureOf(r.raw, kind);
    if (structure == null) {
      renderDebugLog('native read refused ( ${r.errorCode} ): '
          '${r.message}');
      return const [];
    }
    return parse(structure);
  }

  /* Lot 601: the native channel text read of macOS. The ask walks
     the same macos_worker door with the page of the read and the
     stored secret of the document, the answer walks the shape check
     then the pure parser of the domain. A refusal of the channel is
     a refusal: the honest answer of a text read is null, exactly
     the one the confined pool answers when its own door refuses. */
  Future<PageTextRaw?> _readTextNative(String path, int page) async {
    final r = await readPdfStructure(MacosWorkerReadRequest(
        path: path, kind: 'text', page: page,
        password: _passwords[path]));
    final text = nativeReadTextOf(r.raw);
    if (text == null) {
      renderDebugLog('native text refused ( ${r.errorCode} ): '
          '${r.message}');
      return null;
    }
    return text;
  }

  /* Lot 602: the native channel search of macOS. The ask walks the
     same macos_worker door with the query of the search and the
     stored secret of the document, the answer walks the shape check
     then the pure parser of the domain. A refusal of the channel is
     a refusal: the honest answer of a search is the empty hit list,
     exactly the one the confined pool answers when its own door
     refuses. */
  Future<List<SearchHit>> _searchNative(String path, String query) async {
    final r = await readPdfStructure(MacosWorkerReadRequest(
        path: path, kind: 'search', query: query,
        password: _passwords[path]));
    final hits = nativeSearchOf(r.raw);
    if (hits == null) {
      renderDebugLog('native search refused ( ${r.errorCode} ): '
          '${r.message}');
      return const [];
    }
    return hits;
  }

  /* Lot 603: the native channel trust scan of macOS. The ask walks
     the same macos_worker door with the stored secret of the
     document, the answer walks the shape check then the panel parses
     the map. A refusal of the channel is a refusal: the honest
     answer of the trust scan is the null the confined pool answers
     when its own door refuses. */
  Future<Map<String, dynamic>?> _docInfoNative(String path) async {
    final r = await readPdfStructure(MacosWorkerReadRequest(
        path: path, kind: 'docinfo',
        password: _passwords[path]));
    final info = nativeDocInfoOf(r.raw);
    if (info == null) {
      renderDebugLog('native docinfo refused ( ${r.errorCode} ): '
          '${r.message}');
      return null;
    }
    return info;
  }

  /* Lot 605: the native channel signatures of macOS. The ask walks
     the same macos_worker door with the trusted fingerprints of the
     verification panel, the answer walks the shape check then the
     panel parses the verdicts. A refusal of the channel is a
     refusal: the honest answer of the route is the empty list the
     raw walk of the file answers when it finds no signature. */
  Future<List<PdfSignatureInfo>> _signaturesNative(String path,
      {List<String> trusted = const []}) async {
    final r = await readPdfStructure(MacosWorkerReadRequest(
        path: path, kind: 'signatures',
        trusted: trusted.isEmpty ? null : trusted,
        password: _passwords[path]));
    final list = nativeSignaturesOf(r.raw);
    if (list == null) {
      renderDebugLog('native signatures refused ( ${r.errorCode} ): '
          '${r.message}');
      return const [];
    }
    return list;
  }

  /* Lot 611: the native channel open of macOS. The ask walks the
     pages kind of the read door with the secret of the document, the
     answer walks the shape check then the pure protocol parse. A
     refusal of the channel is a refusal: a locked document answers
     the honest password word the dialog of the screen reads, a
     broken file keeps its own, exactly the words the confined pool
     answers when its own door refuses. */
  Future<WorkerDoc?> _openNative(String path,
      {String? password, void Function(String reason)? onRefused}) async {
    final r = await readPdfStructure(MacosWorkerReadRequest(
        path: path, kind: 'pages',
        password: password != null && password.isNotEmpty
            ? password
            : null));
    if (!r.ok || r.kind != 'pages') {
      renderDebugLog('native open refused ( ${r.errorCode} ): '
          '${r.message}');
      onRefused?.call(
          r.errorCode == 'password_refused' ? 'password' : 'broken');
      return null;
    }
    final nativeDoc = nativeOpenDocOf(r.raw, path);
    if (nativeDoc == null) {
      renderDebugLog('native open refused: the pages answer does not '
          'walk its shape');
      onRefused?.call('broken');
      return null;
    }
    renderDebugLog('open done: ${nativeDoc.pageCount} pages in the '
        'native channel');
    return nativeDoc;
  }

  /// Renders one page to RAW BGRA pixels, the routing of the pool
  /// answers the shard. Lot 609: [annotations] rides the ask the
  /// way it rides the jpeg road ( the stage hides the baked
  /// annotations behind the imported marks of the editor ), and the
  /// raw road serves the CROP of the visible area: the stage tiles
  /// of ADR 0017 never ask the whole page anymore.
  Future<PdfRawTile?> renderRaw(String path, int page, double scale,
      {int rotation = 0, List<double>? crop, bool annotations = true,
      int pri = 0}) async {
    // Every Windows call owns a distinct section lease. Folding two callers
    // into one future would make one dispose invalidate the other caller.
    if (Platform.isWindows) {
      return _renderRawSlow(path, page, scale,
          rotation: rotation, crop: crop, annotations: annotations,
          pri: pri);
    }
    /* lot 231: the single flight folds the raw asks of the same
       tile inside one request, the zoom asks its crop many
       times inside its debounce. Lot 609: the crop rides the key,
       the cells of the visible grid ask different crops of the
       same page at once and each one owns its flight ( the key
       forgot the crop since lot 231, no caller ever asked two
       crops of one page before the visible road ). */
    final key = 'raw|${_tileKey(path, page, scale,
        rotation: rotation, crop: crop, annotations: annotations)}';
    final flight = _rawFlights[key];
    if (flight != null) return flight;
    final f = _renderRawSlow(path, page, scale,
        rotation: rotation, crop: crop, annotations: annotations,
        pri: pri);
    _rawFlights[key] = f;
    unawaited(f.whenComplete(() => _rawFlights.remove(key)));
    return f;
  }

  /* lot 231: the road behind the single flight. The raw tiles of
     the zoom never enter the jpeg cache: their life walks with
     the zoom alone, the budget of the gpu stays the business of
     the screen */
  Future<PdfRawTile?> _renderRawSlow(String path, int page,
      double scale,
      {int rotation = 0,
      List<double>? crop,
      bool annotations = true,
      int pri = 0}) async {
    final t = await _tileQueue.run<PdfRawTile?>(pri, () async {
      if (Platform.isWindows) {
        final native = _nativeRaw;
        if (native == null) {
          renderDebugLog('native raw refused: no supervised C++ worker');
          return null;
        }
        return native.renderRaw(path, page, scale,
            rotation: rotation, crop: crop, annotations: annotations,
            password: _passwords[path], pri: pri);
      }
      /* Lot 645: on macOS the raw crop rides the native channel door
         with its exact double physical scale. The channel answers the
         packed BGRA bytes of the portable C++ contract; no Dart lift,
         shard or in-process render walks behind a refusal. */
      if (Platform.isMacOS) {
        if (!nativeTileRouteFits(
            rotation: rotation, invert: false, crop: crop)) {
          renderDebugLog('native tile refused: the ask carries a shape '
              'the channel route does not serve');
          return null;
        }
        return _renderRawNative(path, page, scale,
            crop: crop, annotations: annotations,
            password: _passwords[path]);
      }
      final s = await _shardReady(_shardFor(path, pri), path);
      return s.renderRaw(path, page, scale,
          rotation: rotation, crop: crop,
          annotations: annotations, pri: pri);
    });
    /* lot 232: a giant answer never crossed the channel, the budget
       of the protocol capped the pixels. Lot 609: the ceiling walks
       out ( ADR 0017 ), the raw answers are born bounded by the
       window their crop names, the wall of 16384 pixels per side
       of the worker ( the lot 616 doubles it for the 8K screens )
       stays the last guard of a hostile or stale ask. */
    return t;
  }
}

