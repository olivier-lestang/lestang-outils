part of 'pdf_render_client.dart';

/// Public reads and lifecycle operations of [PdfRenderClient].
///
/// This extension keeps the original methods in the same library so they
/// retain access to the private pool state.
extension PdfRenderClientReads on PdfRenderClient {
  // Expose the class static to the extension's implicit member scope.
  int get _front => PdfRenderClient._front;

  /// Searches [query] in every page of the document, the front
  /// shard answers off macOS ( the reads of the user never queue
  /// behind the rail, the worker walks them first inside its queue ).
  Future<List<SearchHit>> search(String path, String query) {
    /* Lot 602: on macOS the search rides the native channel door,
       the confined pool keeps the reads the channel does not serve
       yet. */
    if (Platform.isMacOS) {
      return _searchNative(path, query);
    }
    if (Platform.isWindows) {
      final native = _nativeRaw;
      if (native == null) return Future.value(const <SearchHit>[]);
      return native.search(path, query);
    }
    return _shards[_front].search(path, query);
  }
  /// The text of one page with its character rects ( lot 235 ),
  /// the front shard answers off macOS.
  Future<PageTextRaw?> text(String path, int page) {
    /* Lot 601: on macOS the page text rides the native channel door,
       the confined pool keeps the reads the channel does not serve
       yet. */
    if (Platform.isMacOS) {
      return _readTextNative(path, page);
    }
    if (Platform.isWindows) {
      final native = _nativeRaw;
      if (native == null) return Future<PageTextRaw?>.value(null);
      return native.text(path, page);
    }
    return _shards[_front].text(path, page);
  }

  /// The signatures of the document ( lot 241 ): the native channel
  /// answers on macOS ( lot 605 ), the front shard answers in its
  /// sandbox off macOS.
  Future<List<PdfSignatureInfo>> signatures(String path,
      {List<String> trusted = const []}) {
    /* Lot 605: on macOS the signatures ride the native channel door,
       the confined pool answers no read on macOS anymore. */
    if (Platform.isMacOS) {
      return _signaturesNative(path, trusted: trusted);
    }
    if (Platform.isWindows) {
      final native = _nativeRaw;
      if (native == null) {
        return Future.value(const <PdfSignatureInfo>[]);
      }
      return native.signatures(path, trusted: trusted);
    }
    return _shards[_front].signatures(path, trusted: trusted);
  }

  /// The outline of the document, the front shard answers off macOS.
  Future<List<OutlineNode>> outline(String path) {
    /* Lot 600: on macOS the outline rides the native channel door, the
       confined pool keeps the reads the channel does not serve yet. */
    if (Platform.isMacOS) {
      return _readNative(path, 'outline', outlineFromWorker);
    }
    if (Platform.isWindows) {
      final native = _nativeRaw;
      if (native == null) return Future.value(const <OutlineNode>[]);
      return native.outline(path);
    }
    return _shards[_front].outline(path);
  }

  /// The links of the document, the front shard answers off macOS.
  Future<List<PageLink>> links(String path) {
    /* Lot 600: on macOS the links ride the native channel door too,
       the same supervised read job names its own kind. */
    if (Platform.isMacOS) {
      return _readNative(path, 'links', linksFromWorker);
    }
    if (Platform.isWindows) {
      final native = _nativeRaw;
      if (native == null) return Future.value(const <PageLink>[]);
      return native.links(path);
    }
    return _shards[_front].links(path);
  }

  /// The raw trust information of the document, the front shard
  /// answers off macOS.
  Future<Map<String, dynamic>?> docInfoRaw(String path) {
    /* Lot 603: on macOS the trust scan rides the native channel
       door, the confined pool keeps the reads the channel does not
       serve yet. */
    if (Platform.isMacOS) {
      return _docInfoNative(path);
    }
    if (Platform.isWindows) {
      final native = _nativeRaw;
      if (native == null) {
        return Future<Map<String, dynamic>?>.value(null);
      }
      return native.docInfoRaw(path);
    }
    return _shards[_front].docInfoRaw(path);
  }

  /// Closes the document on every shard: the copies of the pool
  /// leave with the handle.
  Future<void> closeDoc(String path) async {
    _lastActivity = DateTime.now();
    _openPaths.remove(path);
    _passwords.remove(path);
    _pageCounts.remove(path);
    /* lot 418: an open in the air lands on a closed document, the
       open itself drops the handle it just took ( see _ensureShardDoc ) */
    for (final byPath in _lazyOpens.values) {
      byPath.remove(path);
    }
    /* lot 231: the tiles of the document leave with the handle,
       the bytes of the cache stay with the living documents */
    _tiles?.removeWhere((k) => k.startsWith('$path|'));
    final native = _nativeRaw;
    await Future.wait([
      for (final s in _shards) s.closeDoc(path),
      if (native != null) native.closeDoc(path).then((_) {}),
    ]);
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _respawnWalk?.cancel();
    _respawnWalk = null;
    _memoryWatch?.cancel();
    _idleWalk?.cancel();
    /* lot 231: the tiles and the flights of the pool leave with
       the client */
    _tiles?.clear();
    _jpegFlights.clear();
    _rawFlights.clear();
    _lazyOpens.clear();
    /* lot 463: the asks that never ran answer null, a tile of the
       closed pool never waits on a future nobody completes */
    _tileQueue.cancelAll();
    final native = _nativeRaw;
    if (native != null) {
      _detachNativeRaw(native);
      await native.dispose();
    }
    _nativeRawDead = false;
    await Future.wait([for (final s in _shards) s.dispose()]);
    AppWorkers.processes -= _shards.length;
    if (AppWorkers.processes < 0) AppWorkers.processes = 0;
  }

  /* lot 230: one shard died ( the memory cap of its job, a crash,
     never an escape: the watchdog owns that road ). The shard
     respawns alone behind its policy, its documents come back
     with their passwords, the user never sees the seam. The
     front shard that GIVES UP surfaces onDied: the screen walks
     its proven heavy road ( dispose, fallback in-process ). */
  void _shardDied(int i) {
    if (_disposed) return;
    _deadShards.add(i);
    final policy = _policies.putIfAbsent(i, RespawnPolicy.new);
    policy.recordIncident(DateTime.now());
    renderDebugLog('pool: shard $i died, incidents of the window: '
        '${policy.incidentCount(DateTime.now())}');
    if (policy.gaveUp) {
      _deadShards.remove(i);
      _gaveUpShards.add(i);
      if (i == _front && !_frontGaveUp) {
        _frontGaveUp = true;
        onDied?.call();
      }
      return;
    }
    _ensureRespawnWalk();
  }

  /* lot 230: the walk of the respawns, one tick per second while
     a dead shard waits its backoff: an idle pool owns no timer at
     all, the machine sleeps with the app */
  Future<void> _respawnPass() async {
    if (_disposed) return;
    for (final i in List<int>.of(_deadShards)) {
      final policy = _policies.putIfAbsent(i, RespawnPolicy.new);
      if (policy.waitBeforeNextSpawn(DateTime.now()) >
          Duration.zero) {
        continue;
      }
      try {
        final s = await _PdfWorkerShard.start();
        _wire(s, i);
        _shards[i] = s;
        _deadShards.remove(i);
        renderDebugLog('pool: shard $i respawned');
        /* lot 418: the front comes back with its documents ( the stage
           never asks for a document it does not hold ), the shards behind
           open theirs on demand, the rail pays the open once */
        if (i == _front) {
          for (final p in _openPaths) {
            final w = await s.open(p, password: _passwords[p]);
            if (w == null) {
              renderDebugLog('pool: shard $i refused the re-open '
                  'of its document');
            }
          }
        }
      } catch (e) {
        renderDebugLog('pool: respawn of shard $i failed: $e');
        policy.recordIncident(DateTime.now());
        if (policy.gaveUp) {
          _deadShards.remove(i);
          _gaveUpShards.add(i);
          if (i == _front && !_frontGaveUp) {
            _frontGaveUp = true;
            onDied?.call();
          }
        }
      }
    }
    if (_nativeRawDead && !_nativeRawGaveUp && _nativeRaw == null) {
      final policy = _nativeRawPolicy ??= RespawnPolicy();
      if (policy.waitBeforeNextSpawn(DateTime.now()) <= Duration.zero) {
        await _startNativeRaw();
      }
    }
    if (_deadShards.isEmpty && !_nativeRawDead) {
      _respawnWalk?.cancel();
      _respawnWalk = null;
    }
  }
}
