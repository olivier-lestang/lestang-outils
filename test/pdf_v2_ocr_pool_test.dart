/* Lot 339 + 341: the tests of the pool of the confined OCR
   workers. The workers are SCRIPTED fakes behind the spawner, no
   process spawns here ( the confined child answers the runs of
   the machine of Olivier, the CI keeps its Linux runner without
   the spawn ). The ceiling and the memory veto ride the tests (
   the count and the pressure that answer the machine walk their
   own file ). The policy of the pool walks alone: the backlog
   spawns, the queue waits at the ceiling, the calm reclaims the
   extras, the quiet death retries once, the violation and the
   spent budget fail the session, the pressed machine vetoes the
   extra spawns ( lot 342 ).
   SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:typed_data' show Uint8List;

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_pool.dart';
import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_worker_protocol.dart';

const List<OcrWorkerWord> _words = [
  OcrWorkerWord('abc', 0.9, 10, 20, 30, 40),
];

enum _Mode { words, dieMidCall, violateMidCall }

/* One scripted worker: its recognize waits the gate of its id
   when the script holds one, the modes die or violate mid call. */
class _FakePoolWorker implements OcrPoolWorker {
  _FakePoolWorker(this.id, this.gates, this.mode);

  final String id;
  final Map<String, Completer<List<OcrWorkerWord>?>> gates;
  final _Mode mode;
  int disposes = 0;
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
    switch (mode) {
      case _Mode.dieMidCall:
        dead = true;
        onDied?.call();
        return null;
      case _Mode.violateMidCall:
        dead = true;
        onViolation?.call('out of confinement');
        return null;
      case _Mode.words:
        final gate = gates[id];
        if (gate != null) return gate.future;
        return _words;
    }
  }

  @override
  Future<void> dispose() async {
    disposes++;
    dead = true;
  }
}

/* The script of one test: the spawner counts, the gates hold the
   busy workers, the mode of every spawn answers the index, the
   ceiling and the memory veto ride the pool instead of the
   machine. */
class _Script {
  _Script({this.ceiling = 2, this.pressed});

  final int ceiling;

  /// The scripted memory veto of the extra spawns ( lot 342 ):
  /// false keeps the honest spawn policy of the pool.
  final bool Function()? pressed;

  final gates = <String, Completer<List<OcrWorkerWord>?>>{};
  final workers = <_FakePoolWorker>[];
  int spawns = 0;

  OcrWorkerPool build({_Mode Function(int index)? mode}) {
    return OcrWorkerPool(spawn: () async {
      spawns++;
      final w = _FakePoolWorker(
          'w$spawns', gates, mode?.call(spawns) ?? _Mode.words);
      workers.add(w);
      return w;
    }, ceiling: ceiling,
        memoryPressed: pressed ?? () => false);
  }
}

void main() {
  final bytes = Uint8List(0);

  test('the workers spawn only under a real backlog', () async {
    final s = _Script(ceiling: 2);
    final pool = s.build();
    final gate = Completer<List<OcrWorkerWord>?>();
    s.gates['w1'] = gate;
    final r1 = pool.recognize(bytes);
    await Future<void>.delayed(Duration.zero);
    expect(s.spawns, 1);
    /* the first worker sits busy behind its gate, the second
       call spawns the second worker of the pool */
    final r2 = pool.recognize(bytes);
    await Future<void>.delayed(Duration.zero);
    expect(s.spawns, 2);
    /* the pool sits at its ceiling, the third call waits behind
       the busy workers, no third worker spawns */
    final r3 = pool.recognize(bytes);
    await Future<void>.delayed(Duration.zero);
    expect(s.spawns, 2);
    gate.complete(_words);
    expect((await r1)!.length, 1);
    expect((await r2)!.length, 1);
    expect((await r3)!.length, 1);
    await pool.dispose();
  });

  test('a bigger ceiling carries more workers, the queue waits',
      () async {
    final s = _Script(ceiling: 4);
    final pool = s.build();
    final gate = Completer<List<OcrWorkerWord>?>();
    s.gates['w1'] = gate;
    /* the first worker sits busy, the next three calls spawn the
       workers the ceiling answers ( lot 341 ) */
    final calls = [
      pool.recognize(bytes),
      pool.recognize(bytes),
      pool.recognize(bytes),
      pool.recognize(bytes),
    ];
    await Future<void>.delayed(Duration.zero);
    expect(s.spawns, 4);
    gate.complete(_words);
    for (final r in calls) {
      expect((await r)!.length, 1);
    }
    await pool.dispose();
  });

  test('the calm kills the extras, the first stays warm', () {
    fakeAsync((async) {
      final s = _Script(ceiling: 2);
      final pool = s.build();
      final gate = Completer<List<OcrWorkerWord>?>();
      s.gates['w1'] = gate;
      unawaited(pool.recognize(bytes));
      async.flushMicrotasks();
      unawaited(pool.recognize(bytes));
      async.flushMicrotasks();
      expect(s.spawns, 2);
      gate.complete(_words);
      async.flushMicrotasks();
      /* both calls answered, the idle timer of the pool runs,
         the extra dies after the calm, the first stays warm */
      async.elapse(kOcrIdleShutdown + const Duration(seconds: 1));
      expect(s.workers[1].disposes, 1);
      expect(s.workers[0].disposes, 0);
      expect(s.workers[0].dead, false);
      pool.dispose();
      async.flushMicrotasks();
    });
  });

  test('a pressed machine keeps its workers, the queue waits',
      () async {
    final s = _Script(ceiling: 4, pressed: () => true);
    final pool = s.build();
    final gate = Completer<List<OcrWorkerWord>?>();
    s.gates['w1'] = gate;
    /* the first worker always walks ( a pool that never starts
       answers no ocr at all ), the pressed machine vetoes the
       extra: the second call queues behind the first ( lot 342
       ) */
    final r1 = pool.recognize(bytes);
    await Future<void>.delayed(Duration.zero);
    expect(s.spawns, 1);
    final r2 = pool.recognize(bytes);
    await Future<void>.delayed(Duration.zero);
    expect(s.spawns, 1);
    gate.complete(_words);
    expect((await r1)!.length, 1);
    expect((await r2)!.length, 1);
    await pool.dispose();
  });

  test('a quiet death walks the page one more time', () async {
    final s = _Script(ceiling: 2);
    final pool = s.build(
        mode: (i) => i == 1 ? _Mode.dieMidCall : _Mode.words);
    final words = await pool.recognize(bytes);
    expect(words, isNotNull);
    expect(words!.length, 1);
    /* the first worker died mid call, the page walked again on
       the respawn */
    expect(s.spawns, 2);
    await pool.dispose();
  });

  test('a violation fails the pool closed for the session', () async {
    final s = _Script(ceiling: 2);
    final pool = s.build(mode: (_) => _Mode.violateMidCall);
    expect(await pool.recognize(bytes), isNull);
    /* the retry never spawns: the pool died at the violation */
    expect(s.spawns, 1);
    expect(await pool.recognize(bytes), isNull);
    expect(s.spawns, 1);
  });

  test('too many quiet deaths fail the pool for the session', () async {
    final s = _Script(ceiling: 2);
    final pool = s.build(mode: (_) => _Mode.dieMidCall);
    /* two deaths walk inside the budget, the answer stays
       honest ( null ) but the pool lives */
    expect(await pool.recognize(bytes), isNull);
    expect(s.spawns, 2);
    /* the third death of the window spends the budget */
    expect(await pool.recognize(bytes), isNull);
    expect(s.spawns, 3);
    /* the pool is dead for the session, no spawn anymore */
    expect(await pool.recognize(bytes), isNull);
    expect(s.spawns, 3);
  });

  test('a refused spawn fails the pool for the session', () async {
    var spawns = 0;
    final pool = OcrWorkerPool(spawn: () async {
      spawns++;
      throw StateError('no sandbox on the machine');
    }, ceiling: 2);
    expect(await pool.recognize(bytes), isNull);
    expect(spawns, 1);
    expect(await pool.recognize(bytes), isNull);
    expect(spawns, 1);
  });
}
