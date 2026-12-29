/* The pool of the confined OCR workers ( lot 339 + 341 ): the
   walk of the convert tab may ask many pages at once and one
   worker answers them one by one, the pool spawns a fresh worker
   only under a real backlog ( a call that would queue behind a
   busy worker ), never for the pleasure of the count, and never
   past the CEILING the machine answers ( the cores and the ram
   of ocr_machine.dart, lot 341 ). The first worker of the
   session stays WARM until the editor closes: its engine ( the
   31 Mio of the pinned models and the onnxruntime sessions )
   builds once and every click after the first answers in
   milliseconds, the extras die after half a minute of calm. A
   quiet death ( a crash, an exit, the watchdog ) respawns the
   worker and the page walks ONE more time: a single hiccup of
   the child never reads like a failure to the user. A violation
   of the confinement fails the pool CLOSED for the session ( a
   worker that leaves its sandbox is a signal of security, not a
   hiccup ) and too many quiet deaths inside the window of the
   budget fail it the same way: the honest dialog answers, no
   word is faked. Lot 342: the spawn of an EXTRA worker asks the
   LIVE memory of the machine first ( core/memory.dart, the
   floor of the house ): a pressed machine keeps the workers it
   holds and the call queues, the first worker of a session
   never asks ( a pool that never starts answers no ocr at
   all ). Pure policy on top of the client of the lot 338b,
   the tests walk it with scripted workers, the CI spawns
   no process.  */
import 'dart:async';
import 'dart:typed_data' show Uint8List;

import 'package:lestang_outils/core/design_log.dart'
    show designDebugLog;
import 'package:lestang_outils/core/memory.dart'
    show memoryLow, systemMemory;

import 'ocr_client.dart' show OcrWorkerClient;
import 'ocr_machine.dart';
import 'ocr_realign_progress.dart' show OcrRealignPoolProgress;
import 'ocr_realign_plan.dart' show kRealignJpegQuality;
import 'ocr_worker_protocol.dart';

/// The calm that kills the extras: the first worker stays warm
/// for the whole session, a worker spawned under a backlog dies
/// after half a minute without a call.
const Duration kOcrIdleShutdown = Duration(seconds: 30);

/// The respawn budget: more than two quiet deaths of the pool
/// inside one minute read like a machine where the worker cannot
/// live ( a sandbox refused, an antivirus that kills the child )
/// and the pool fails for the session instead of looping.
const int kOcrRespawnMax = 2;
const Duration kOcrRespawnWindow = Duration(seconds: 60);

class _OcrRealignCall {
  _OcrRealignCall(this.pageId, this.generation);

  final int pageId;
  final int generation;
  int attempts = 0;
  int workerId = -1;
  bool cancelled = false;
  final Completer<void> cancelSignal = Completer<void>();
  OcrPoolWorker? worker;
  OcrRealignResult? completed;
}

class _OcrWaiter {
  _OcrWaiter(this.call);

  final _OcrRealignCall call;
  final Completer<OcrPoolWorker?> completer = Completer<OcrPoolWorker?>();
}

class _OcrRealignDecision {
  const _OcrRealignDecision(this.worker, this.waiter);

  final OcrPoolWorker? worker;
  final _OcrWaiter? waiter;
}

class OcrWorkerPool {
  OcrWorkerPool({Future<OcrPoolWorker> Function()? spawn, int? ceiling,
      this.memoryPressed})
      : _spawn = spawn ?? OcrWorkerClient.start,
        _ceilingOverride = ceiling;

  /// The factory of the workers, the tests script a fake.
  final Future<OcrPoolWorker> Function() _spawn;

  /// The live veto of the extra spawns ( lot 342 ): the caller
  /// scripts the answer in the tests, the machine answers
  /// otherwise ( the floor of the house, one free gigabyte ).
  final bool Function()? memoryPressed;

  /// The ceiling pinned by the caller ( the tests ), the machine
  /// answers otherwise.
  final int? _ceilingOverride;

  /// The count of workers the machine carries ( lot 341 ): the
  /// cores and the ram decide ( see ocrPoolCeiling ), the answer
  /// reads the machine ONCE per pool, the probe never walks
  /// twice.
  late final int _ceiling = _ceilingOverride ?? ocrPoolCeiling();

  /// The live workers of the pool, the first of the list is the
  /// warm one that never idles out.
  final List<OcrPoolWorker> _workers = [];

  /// Starts in flight also occupy a ceiling slot. The slot is reserved
  /// synchronously before the factory yields, so simultaneous calls cannot
  /// all observe an empty pool and spawn past the ceiling.
  int _spawning = 0;

  /// The calls each worker carries, the dispatch walks the least
  /// loaded healthy worker.
  final Map<OcrPoolWorker, int> _load = {};

  /// The calls that wait behind a busy pool at its ceiling.
  final List<Completer<OcrPoolWorker?>> _waiting = [];

  /// Realign has its own typed queue so cancellation never revokes ordinary OCR.
  final List<_OcrWaiter> _realignWaiting = [];
  final Set<_OcrRealignCall> _realignCalls = {};
  int _realignGeneration = 0;
  int _nextWorkerId = 1;
  final Map<OcrPoolWorker, int> _workerIds = {};

  /// The quiet deaths of the window, a violation never lands
  /// here ( it kills the pool at once ).
  final List<DateTime> _deaths = [];

  /// True once the pool failed for the session ( a violation, a
  /// spent budget, a refused spawn, the editor that closes ).
  bool _dead = false;
  Timer? _idleTimer;

  /// Recognizes the words of one page image: the least loaded
  /// healthy worker answers, a busy pool under its ceiling spawns
  /// a fresh one, a pool at its ceiling queues the call. Null
  /// answers a refusal, a spent pool or a worker that died twice
  /// for the same page, the caller answers its honest dialog.
  Future<List<OcrWorkerWord>?> recognize(Uint8List jpeg) =>
      _recognize(jpeg);

  /// Page-aware recognition keeps the document name and page number on the
  /// worker request. Scripted OcrPoolWorker fakes without [OcrPageWorker]
  /// retain the original recognize call.
  Future<List<OcrWorkerWord>?> recognizePage(Uint8List jpeg,
      {String? document,
      int? page,
      bool metrics = false,
      double? pageWidthPt,
      double? pageHeightPt}) =>
      _recognize(jpeg,
          document: document,
          page: page,
          metrics: metrics,
          pageWidthPt: pageWidthPt,
          pageHeightPt: pageHeightPt);

  Future<List<OcrWorkerWord>?> _recognize(Uint8List jpeg,
      {String? document,
      int? page,
      bool metrics = false,
      double? pageWidthPt,
      double? pageHeightPt}) async {
    if (_dead) return null;
    Future<List<OcrWorkerWord>?> run(OcrPoolWorker worker) {
      if (worker is OcrPageWorker) {
        return (worker as OcrPageWorker).recognizePage(jpeg,
            document: document,
            page: page,
            metrics: metrics,
            pageWidthPt: pageWidthPt,
            pageHeightPt: pageHeightPt);
      }
      return worker.recognize(jpeg);
    }

    final first = await _acquire();
    if (first == null) return null;
    List<OcrWorkerWord>? words;
    try {
      words = await run(first);
    } finally {
      _release(first);
    }
    /* a quiet death mid call answers null, the pool respawns and
       the page walks ONE more time: a single crash of the child
       never reads like a failure to the user */
    if (words != null || !first.dead || _dead) return words;
    designDebugLog(
        'ocr pool: a worker died mid call, the page walks again');
    final second = await _acquire();
    if (second == null) return null;
    try {
      return await run(second);
    } finally {
      _release(second);
    }
  }

  /// Realigns one page. pageId is stable across the single crash retry. A
  /// successful answer is linearized as completed before a later cancellation;
  /// cancelled active and queued calls never retry.
  Future<OcrRealignResult?> realign(int pageId, Uint8List jpeg,
      {required double pageWidthPt,
      required double pageHeightPt,
      int quality = kRealignJpegQuality,
      void Function(OcrRealignPoolProgress progress)? onProgress}) async {
    if (_dead) return null;
    for (final other in _realignCalls) {
      if (other.generation == _realignGeneration &&
          other.pageId == pageId &&
          !other.cancelled) {
        throw ArgumentError('duplicate realign page id $pageId');
      }
    }
    final call = _OcrRealignCall(pageId, _realignGeneration);
    _realignCalls.add(call);
    try {
      while (call.attempts < 2) {
        call.attempts++;
        final acquired = await _acquireRealign(call);
        if (acquired == null) return null;
        if (!_isCurrent(call)) {
          _release(acquired);
          return null;
        }
        if (acquired is! OcrDeskewWorker) {
          _release(acquired);
          return null;
        }
        final worker = acquired;
        final deskew = worker as OcrDeskewWorker;
        call.worker = worker;
        call.workerId = _workerIds[worker] ?? -1;
        OcrRealignResult? result;
        try {
          result = await deskew.realign(jpeg,
              pageWidthPt: pageWidthPt,
              pageHeightPt: pageHeightPt,
              quality: quality,
              onProgress: (progress) {
            if (!_isCurrent(call) ||
                call.worker != worker ||
                call.completed != null) {
              return;
            }
            onProgress?.call(OcrRealignPoolProgress(
              pageId: pageId,
              workerId: call.workerId,
              generation: call.generation,
              phase: progress.phase,
              fraction: progress.fraction,
            ));
          });
          /* Cancellation wins while the worker answer is in flight. A late
             result must not become a completed page or trigger a retry. */
          if (result != null && _isCurrent(call)) call.completed = result;
        } catch (e) {
          designDebugLog('ocr pool: realign page $pageId failed: $e');
        } finally {
          call.worker = null;
          _release(worker);
        }
        /* A result completed before cancellation remains a completed page. */
        if (call.completed != null) return call.completed;
        if (!_isCurrent(call) || !worker.dead || call.attempts >= 2) {
          return null;
        }
        designDebugLog('ocr pool: realign page $pageId crashed, '
            'one retry with the same page id');
      }
      return null;
    } finally {
      _realignCalls.remove(call);
    }
  }

  /// Cancels the active generation only. Workers are removed from the book
  /// BEFORE they are killed, so their voluntary death never spends the crash
  /// budget. Already completed results are not revoked.
  Future<void> cancelRealign() async {
    _realignGeneration++;
    final workers = <OcrPoolWorker>{};
    for (final call in List<_OcrRealignCall>.of(_realignCalls)) {
      if (call.completed != null) continue;
      call.cancelled = true;
      if (!call.cancelSignal.isCompleted) call.cancelSignal.complete();
      final worker = call.worker;
      if (worker != null) workers.add(worker);
    }
    for (final waiter in List<_OcrWaiter>.of(_realignWaiting)) {
      _realignWaiting.remove(waiter);
      if (!waiter.completer.isCompleted) waiter.completer.complete(null);
    }
    for (final worker in workers) {
      if (!_workers.contains(worker)) continue;
      _workers.remove(worker);
      _load.remove(worker);
      _workerIds.remove(worker);
      if (worker is OcrDeskewWorker) {
        await (worker as OcrDeskewWorker).cancelRealign();
      } else {
        await worker.dispose();
      }
    }
    /* Ordinary OCR waiters keep their historical behavior after a shared
       worker was killed for realign cancellation. */
    if (_waiting.isNotEmpty && !_dead) {
      unawaited(_spawnHeld().then((fresh) {
        if (fresh == null) return;
        if (_dead || _waiting.isEmpty) {
          _release(fresh);
          return;
        }
        final waiter = _waiting.removeAt(0);
        if (waiter.isCompleted) {
          _release(fresh);
        } else {
          waiter.complete(fresh);
        }
      }));
    }
  }

  bool _isCurrent(_OcrRealignCall call) =>
      !_dead && !call.cancelled && call.generation == _realignGeneration;

  Future<_OcrRealignDecision> _acquireRealignDecision(
      _OcrRealignCall call) async {
    if (!_isCurrent(call)) return const _OcrRealignDecision(null, null);
    if (_workers.isEmpty) {
      if (_spawning < _ceiling) {
        final worker = await _spawnHeld();
        if (worker != null) {
          if (!_isCurrent(call)) {
            _release(worker);
            return const _OcrRealignDecision(null, null);
          }
          return _OcrRealignDecision(worker, null);
        }
        if (_dead) return const _OcrRealignDecision(null, null);
      }
    } else {
      final least = _leastLoaded();
      if ((_load[least] ?? 0) == 0) {
        _hold(least);
        return _OcrRealignDecision(least, null);
      }
      if (_workers.length + _spawning < _ceiling) {
        if (_machinePressed()) {
          designDebugLog('ocr pool: the machine is pressed, the '
              'realign call queues');
        } else {
          final worker = await _spawnHeld();
          if (worker != null) {
            if (!_isCurrent(call)) {
              _release(worker);
              return const _OcrRealignDecision(null, null);
            }
            return _OcrRealignDecision(worker, null);
          }
          if (_dead) return const _OcrRealignDecision(null, null);
        }
      }
    }
    if (!_isCurrent(call)) return const _OcrRealignDecision(null, null);
    /* A refused start with no other start in flight must not leave a
       waiter behind a pool that will never release a worker. */
    if (_workers.isEmpty && _spawning == 0) {
      return const _OcrRealignDecision(null, null);
    }
    final waiter = _OcrWaiter(call);
    _realignWaiting.add(waiter);
    return _OcrRealignDecision(null, waiter);
  }

  Future<OcrPoolWorker?> _acquireRealign(_OcrRealignCall call) async {
    var cancelSignalled = false;
    final pending = _acquireRealignDecision(call);
    final cancelled = call.cancelSignal.future.then((_) {
      cancelSignalled = true;
      return const _OcrRealignDecision(null, null);
    });
    /* If cancellation wins while the factory is still starting, the late
       decision releases its worker instead of leaking a held slot. */
    unawaited(pending.then((late) {
      if (!cancelSignalled) return;
      final worker = late.worker;
      if (worker != null) _release(worker);
      final waiter = late.waiter;
      if (waiter != null) {
        _realignWaiting.remove(waiter);
        if (!waiter.completer.isCompleted) waiter.completer.complete(null);
      }
    }, onError: (Object _) {}));
    final decision = await Future.any<_OcrRealignDecision>([
      pending,
      cancelled,
    ]);
    final waiter = decision.waiter;
    if (waiter != null) return waiter.completer.future;
    return decision.worker;
  }

  void _pumpRealignAfterDeath() {
    if (_dead || _realignWaiting.isEmpty) return;
    unawaited(_spawnHeld().then((fresh) {
      if (fresh == null) return;
      while (_realignWaiting.isNotEmpty) {
        final waiter = _realignWaiting.removeAt(0);
        if (waiter.completer.isCompleted) continue;
        if (!_isCurrent(waiter.call)) {
          waiter.completer.complete(null);
          continue;
        }
        waiter.completer.complete(fresh);
        return;
      }
      _release(fresh);
    }));
  }

  /// Kills every worker of the pool, the editor closes.
  Future<void> dispose() {
    _teardown('the editor closes');
    return Future<void>.value();
  }

  /// True when the machine is pressed for memory ( lot 342 ):
  /// an EXTRA spawn asks the live ram first, a machine under the
  /// floor of the house keeps the workers it holds and the call
  /// queues. The first worker of a session never asks: the
  /// ceiling of the machine already sized the pool and a pool
  /// that never starts answers no ocr at all. The tests script
  /// the answer.
  bool _machinePressed() {
    final veto = memoryPressed;
    if (veto != null) return veto();
    return memoryLow(systemMemory());
  }

  /// Picks the worker of one call: a fresh spawn under the
  /// ceiling, the least loaded worker otherwise, a place in the
  /// queue at the ceiling.
  Future<OcrPoolWorker?> _acquire() async {
    if (_dead) return null;
    if (_workers.isEmpty) {
      if (_spawning < _ceiling) {
        final w = await _spawnHeld();
        if (w != null) return w;
        if (_dead) return null;
      }
    } else {
      final least = _leastLoaded();
      if ((_load[least] ?? 0) == 0) {
        _hold(least);
        return least;
      }
      /* the pool is busy: the ceiling decides between a fresh
         spawn under a real backlog and a place in the queue, the
         pressed machine vetoes the extra and the call queues the
         same way ( lot 342 ) */
      if (_workers.length + _spawning < _ceiling) {
        if (_machinePressed()) {
          designDebugLog('ocr pool: the machine is pressed, the '
              'pool keeps its workers');
        } else {
          final w = await _spawnHeld();
          if (w != null) return w;
          if (_dead) return null;
        }
      }
    }
    if (_workers.isEmpty && _spawning == 0) return null;
    final c = Completer<OcrPoolWorker?>();
    _waiting.add(c);
    return c.future;
  }

  void _hold(OcrPoolWorker w) {
    _load[w] = (_load[w] ?? 0) + 1;
    _idleTimer?.cancel();
    _idleTimer = null;
  }

  Future<OcrPoolWorker?> _spawnHeld() => _spawnWorker();

  /// Spawns one held worker and wires its deaths, null when the pool
  /// died, the ceiling answered or the factory refused. The reservation
  /// is made before the first await and the worker is held before it is
  /// exposed, so another call can neither steal it nor exceed the ceiling.
  Future<OcrPoolWorker?> _spawnWorker() async {
    if (_dead || _workers.length + _spawning >= _ceiling) return null;
    _spawning++;
    try {
      final w = await _spawn();
      if (w.dead) {
        _rememberDeath();
        return null;
      }
      if (_dead || _workers.length >= _ceiling) {
        unawaited(w.dispose());
        return null;
      }
      w.onDied = () => _onDeath(w, false);
      w.onViolation = (m) => _onDeath(w, true);
      _workers.add(w);
      _load[w] = 0;
      _workerIds[w] = _nextWorkerId++;
      _hold(w);
      return w;
    } catch (e) {
      designDebugLog('ocr pool: the spawn refused: $e');
      _teardown('the spawn refused');
      return null;
    } finally {
      _spawning--;
    }
  }

  void _onDeath(OcrPoolWorker w, bool violation) {
    if (_dead || !_workers.contains(w)) return;
    _workers.remove(w);
    _load.remove(w);
    _workerIds.remove(w);
    if (violation) {
      designDebugLog('ocr pool: a worker left its confinement, '
          'the pool fails closed for the session');
      _teardown('sandbox violation');
      return;
    }
    _rememberDeath();
    /* the calls that wait behind the dead worker walk the
       respawn, a fresh worker answers the first of them */
    if (_waiting.isNotEmpty) {
      _spawnHeld().then((fresh) {
        if (fresh == null || _waiting.isEmpty) return;
        final c = _waiting.removeAt(0);
        if (!c.isCompleted) c.complete(fresh);
      });
    } else {
      _pumpRealignAfterDeath();
    }
  }

  /// Counts one quiet death against the budget, the pool fails
  /// for the session when the budget spends.
  void _rememberDeath() {
    final cut = DateTime.now().subtract(kOcrRespawnWindow);
    _deaths.removeWhere((d) => d.isBefore(cut));
    _deaths.add(DateTime.now());
    if (_deaths.length > kOcrRespawnMax) {
      designDebugLog('ocr pool: the workers died too often, the '
          'pool fails for the session');
      _teardown('the respawn budget spent');
    }
  }

  void _release(OcrPoolWorker w) {
    /* a worker that died mid call never lives in the book, its
       call walks the retry of the recognize */
    if (!_load.containsKey(w)) return;
    final l = _load[w]!;
    _load[w] = l > 0 ? l - 1 : 0;
    while (_waiting.isNotEmpty) {
      final c = _waiting.removeAt(0);
      if (c.isCompleted) continue;
      _hold(w);
      c.complete(w);
      return;
    }
    while (_realignWaiting.isNotEmpty) {
      final waiter = _realignWaiting.removeAt(0);
      if (waiter.completer.isCompleted) continue;
      if (!_isCurrent(waiter.call)) {
        waiter.completer.complete(null);
        continue;
      }
      _hold(w);
      waiter.completer.complete(w);
      return;
    }
    if (_workers.length > 1) {
      _idleTimer?.cancel();
      _idleTimer = Timer(kOcrIdleShutdown, _reclaimIdle);
    }
  }

  /// Kills the idle extras of a calm pool, the first worker stays
  /// warm for the whole session.
  void _reclaimIdle() {
    _idleTimer = null;
    for (var i = _workers.length - 1; i >= 1; i--) {
      if ((_load[_workers[i]] ?? 0) != 0) continue;
      final w = _workers.removeAt(i);
      _load.remove(w);
      _workerIds.remove(w);
      unawaited(w.dispose());
    }
  }

  OcrPoolWorker _leastLoaded() {
    var pick = _workers.first;
    for (final w in _workers) {
      if ((_load[w] ?? 0) < (_load[pick] ?? 0)) pick = w;
    }
    return pick;
  }

  /// The single exit of the pool: dead for the session, every
  /// waiter answers null, every worker dies.
  void _teardown(String why) {
    if (_dead) return;
    designDebugLog('ocr pool: the pool dies for the session '
        '( $why )');
    _dead = true;
    _realignGeneration++;
    for (final call in _realignCalls) {
      if (call.completed == null) {
        call.cancelled = true;
        if (!call.cancelSignal.isCompleted) call.cancelSignal.complete();
      }
    }
    for (final waiter in _realignWaiting) {
      if (!waiter.completer.isCompleted) waiter.completer.complete(null);
    }
    _realignWaiting.clear();
    _deaths.clear();
    _idleTimer?.cancel();
    _idleTimer = null;
    for (final c in _waiting) {
      if (!c.isCompleted) c.complete(null);
    }
    _waiting.clear();
    for (final w in List<OcrPoolWorker>.of(_workers)) {
      _load.remove(w);
      _workerIds.remove(w);
      unawaited(w.dispose());
    }
    _workers.clear();
    _workerIds.clear();
  }
}
