/* Lot 504: parallel realign cancellation, crash retry and progress accounting. */
import 'dart:async';
import 'dart:typed_data' show Uint8List;

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_pool.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_progress.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_plan.dart'
    show kRealignJpegQuality;
import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_protocol.dart';

OcrRealignResult _result() => OcrRealignResult(
      applied: true,
      status: 0,
      angleDeg: 1,
      correctionDeg: -1,
      validZones: 6,
      inlierZones: 6,
      dispersionDeg: 0,
      inlierWeightRatio: 1,
      sourceWidth: 100,
      sourceHeight: 200,
      outputWidth: 100,
      outputHeight: 200,
      sourcePageWidthPt: 100,
      sourcePageHeightPt: 200,
      outputPageWidthPt: 100,
      outputPageHeightPt: 200,
      dpi: 72,
      jpegBytes: Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]),
    );

class _FakeDeskewWorker implements OcrPoolWorker, OcrDeskewWorker {
  _FakeDeskewWorker(this.id);

  final int id;
  Completer<OcrRealignResult?>? gate;
  Completer<List<OcrWorkerWord>?>? recognizeGate;
  bool crash = false;
  int activeRecognize = 0;
  int maxActiveRecognize = 0;
  int realignCalls = 0;
  int cancelCount = 0;
  int disposeCount = 0;
  bool completeGateOnCancel = true;

  @override
  bool dead = false;
  @override
  void Function()? onDied;
  @override
  void Function(String message)? onViolation;

  @override
  Future<bool> startEngine() async => true;

  @override
  Future<List<OcrWorkerWord>?> recognize(Uint8List jpeg) async {
    activeRecognize++;
    if (activeRecognize > maxActiveRecognize) {
      maxActiveRecognize = activeRecognize;
    }
    try {
      final pending = recognizeGate;
      if (pending != null) return await pending.future;
      return const [];
    } finally {
      activeRecognize--;
    }
  }

  @override
  Future<OcrRealignResult?> realign(Uint8List jpeg,
      {required double pageWidthPt,
      required double pageHeightPt,
      int quality = kRealignJpegQuality,
      void Function(OcrRealignProgress progress)? onProgress}) async {
    realignCalls++;
    onProgress?.call(OcrRealignProgress(id, 'ocr', 0.45));
    if (crash) {
      dead = true;
      onDied?.call();
      return null;
    }
    final pending = gate;
    if (pending != null) return pending.future;
    return _result();
  }

  @override
  Future<void> cancelRealign() async {
    cancelCount++;
    dead = true;
    final pending = gate;
    if (completeGateOnCancel && pending != null && !pending.isCompleted) {
      pending.complete(null);
    }
    /* Even a late watchdog notification must be ignored after pool removal. */
    onDied?.call();
  }

  @override
  Future<void> dispose() async {
    disposeCount++;
    dead = true;
    final pending = gate;
    if (pending != null && !pending.isCompleted) pending.complete(null);
  }
}

class _Script {
  _Script({this.ceiling = 2, this.configure});

  final int ceiling;
  final void Function(_FakeDeskewWorker worker, int index)? configure;
  final workers = <_FakeDeskewWorker>[];

  OcrWorkerPool build() => OcrWorkerPool(spawn: () async {
        final worker = _FakeDeskewWorker(workers.length + 1);
        configure?.call(worker, workers.length + 1);
        workers.add(worker);
        return worker;
      }, ceiling: ceiling, memoryPressed: () => false);
}

Future<void> _flush() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  final bytes = Uint8List(0);

  test('cancel stops active and queued pages without any retry', () async {
    final script = _Script(ceiling: 2, configure: (worker, _) {
      worker.gate = Completer<OcrRealignResult?>();
    });
    final pool = script.build();
    final calls = [
      pool.realign(1, bytes, pageWidthPt: 100, pageHeightPt: 200),
      pool.realign(2, bytes, pageWidthPt: 100, pageHeightPt: 200),
      pool.realign(3, bytes, pageWidthPt: 100, pageHeightPt: 200),
    ];
    await _flush();
    expect(script.workers.length, 2);
    expect(script.workers[0].realignCalls, 1);
    expect(script.workers[1].realignCalls, 1);

    await pool.cancelRealign();
    final results = await Future.wait(calls).timeout(const Duration(seconds: 1));
    expect(results, [null, null, null]);
    expect(script.workers.length, 2);
    expect(script.workers[0].cancelCount, 1);
    expect(script.workers[1].cancelCount, 1);
    await pool.dispose();
  });

  test('a result arriving after cancel is ignored without a retry', () async {
    final script = _Script(ceiling: 1, configure: (worker, _) {
      worker.gate = Completer<OcrRealignResult?>();
      worker.completeGateOnCancel = false;
    });
    final pool = script.build();
    final call = pool.realign(7, bytes, pageWidthPt: 100, pageHeightPt: 200);
    await _flush();
    final worker = script.workers.single;
    expect(worker.realignCalls, 1);

    await pool.cancelRealign();
    worker.gate!.complete(_result());
    expect(await call.timeout(const Duration(seconds: 1)), isNull);
    expect(worker.realignCalls, 1);
    expect(script.workers.length, 1);
    await pool.dispose();
  });

  test('simultaneous ordinary calls reserve ceiling slots before spawning',
      () async {
    final script = _Script(ceiling: 2, configure: (worker, _) {
      worker.recognizeGate = Completer<List<OcrWorkerWord>?>();
    });
    final pool = script.build();
    final calls = [
      pool.recognize(bytes),
      pool.recognize(bytes),
      pool.recognize(bytes),
    ];
    await _flush();
    expect(script.workers.length, 2);
    for (final worker in script.workers) {
      worker.recognizeGate!.complete(const []);
    }
    final results =
        await Future.wait(calls).timeout(const Duration(seconds: 1));
    expect(results.every((words) => words != null), isTrue);
    expect(script.workers.map((worker) => worker.maxActiveRecognize),
        everyElement(1));
    await pool.dispose();
  });

  test('cancel releases a blocked spawn and the next generation can reuse it',
      () async {
    final spawnGate = Completer<OcrPoolWorker>();
    final worker = _FakeDeskewWorker(1);
    var spawns = 0;
    final pool = OcrWorkerPool(spawn: () {
      spawns++;
      return spawnGate.future;
    }, ceiling: 1, memoryPressed: () => false);
    final first = pool.realign(1, bytes, pageWidthPt: 100, pageHeightPt: 200);
    await _flush();
    expect(spawns, 1);

    await pool.cancelRealign();
    expect(await first.timeout(const Duration(seconds: 1)), isNull);
    final second = pool.realign(2, bytes, pageWidthPt: 100, pageHeightPt: 200);
    await _flush();
    expect(worker.realignCalls, 0);

    spawnGate.complete(worker);
    final result = await second.timeout(const Duration(seconds: 1));
    expect(result, isNotNull);
    expect(result!.applied, isTrue);
    expect(spawns, 1);
    expect(worker.realignCalls, 1);
    await pool.dispose();
    expect(worker.disposeCount, 1);
  });

  test('repeated voluntary cancellations never spend the crash budget',
      () async {
    final script = _Script(ceiling: 1, configure: (worker, index) {
      if (index <= 4) worker.gate = Completer<OcrRealignResult?>();
    });
    final pool = script.build();
    for (var page = 1; page <= 4; page++) {
      final call = pool.realign(page, bytes,
          pageWidthPt: 100, pageHeightPt: 200);
      await _flush();
      await pool.cancelRealign();
      expect(await call.timeout(const Duration(seconds: 1)), isNull);
    }
    expect(script.workers.length, 4);

    /* The pool is still alive: this immediate page needs one fresh worker. */
    final last = pool.realign(99, bytes, pageWidthPt: 100, pageHeightPt: 200);
    final result = await last.timeout(const Duration(seconds: 1));
    expect(result, isNotNull);
    expect(result!.applied, isTrue);
    await pool.dispose();
  });

  test('one crash retries the same page id with a new worker id', () async {
    final script = _Script(ceiling: 2, configure: (worker, index) {
      if (index == 1) worker.crash = true;
    });
    final pool = script.build();
    final events = <OcrRealignPoolProgress>[];
    final result = await pool.realign(42, bytes, pageWidthPt: 100, pageHeightPt: 200, onProgress: events.add);
    expect(result, isNotNull);
    expect(result!.applied, isTrue);
    expect(script.workers.length, 2);
    expect(events, isNotEmpty);
    expect(events.every((e) => e.pageId == 42), isTrue);
    expect(events.every((e) => e.generation == 0), isTrue);
    expect(events.map((e) => e.workerId).toSet(), {1, 2});
    await pool.dispose();
  });

  test('the global progress is monotone and workers keep their counters', () {
    final tracker = OcrRealignProgressTracker(2);
    tracker.update(const OcrRealignPoolProgress(
        pageId: 1, workerId: 1, generation: 0, phase: 'ocr', fraction: 0.45));
    tracker.update(const OcrRealignPoolProgress(
        pageId: 2, workerId: 2, generation: 0, phase: 'ocr', fraction: 0.45));
    expect(tracker.snapshot.fraction, closeTo(0.45, 1e-9));
    tracker.update(const OcrRealignPoolProgress(
        pageId: 1, workerId: 1, generation: 0, phase: 'ocr', fraction: 0.85));
    expect(tracker.snapshot.fraction, closeTo(0.65, 1e-9));
    tracker.completePage(1, 1);
    expect(tracker.processedPages, 1);
    expect(tracker.snapshot.fraction, closeTo(0.725, 1e-9));
    tracker.update(const OcrRealignPoolProgress(
        pageId: 2, workerId: 1, generation: 0, phase: 'estimate', fraction: 0.25));
    final worker = tracker.snapshot.workers.singleWhere((w) => w.workerId == 1);
    expect(worker.processedPages, 1);
    expect(worker.pageId, 2);
    tracker.completePage(2, 1);
    tracker.completePage(2, 1);
    expect(tracker.processedPages, 2);
    expect(tracker.snapshot.fraction, 1);
  });

  test('abandoning active work never makes the global bar move backwards', () {
    final tracker = OcrRealignProgressTracker(2);
    tracker.update(const OcrRealignPoolProgress(
        pageId: 1, workerId: 1, generation: 0, phase: 'ocr', fraction: 0.85));
    tracker.update(const OcrRealignPoolProgress(
        pageId: 2, workerId: 2, generation: 0, phase: 'ocr', fraction: 0.45));
    final before = tracker.snapshot.fraction;
    tracker.abandonPage(1, 1);
    expect(tracker.snapshot.fraction, before);
    expect(tracker.processedPages, 0);
    expect(OcrRealignProgressTracker(0).snapshot.fraction, 0);
    expect(OcrRealignProgressTracker(0).snapshot.workers, isEmpty);
  });
}
