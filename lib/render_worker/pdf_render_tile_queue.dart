part of 'pdf_render_client.dart';

// Priority queue of the tile asks waiting for a worker slot.

/* -------------------------------------------------------------- *
 *  lot 463: the queue of the tiles.                               *
 * -------------------------------------------------------------- */

/// One ask waiting for a slot of the pool ( lot 463 ): the priority
/// of its caller, the instant it arrived, the job it runs and the
/// word that frees its future when the pool leaves first.
class _TileAsk {
  _TileAsk(this.pri, this.since, this.start, this.cancel);

  final int pri;
  final DateTime since;
  final Future<void> Function() start;
  final void Function() cancel;
}

/// The queue of the tiles of the pool ( lot 463 ): at most [max]
/// asks walk at once, the highest priority leaves first, the order
/// of arrival breaks the ties. The run of the 17/12 asked 502 tiles
/// in one minute, the rail and the pages of a zoom together, and
/// every ask entered the pipe of a shard at once: the page on stage
/// waited behind all of them ( the log read 2.0 s for the page 37
/// and 7.2 s for the page 66 of the same travel ). The worker walks
/// its own pipe in order, no cancel reaches it: the queue orders
/// what enters that pipe.
class _TileQueue {
  _TileQueue(this.max);

  final int max;
  int _running = 0;
  int _waitedMs = 0;
  final List<_TileAsk> _waiting = [];

  /// Runs [job] behind the asks of a higher priority and answers its
  /// value. The asks that never ran answer null when the pool leaves.
  Future<T?> run<T>(int pri, Future<T?> Function() job) {
    final c = Completer<T?>();
    _waiting.insert(
        queueIndexFor([for (final a in _waiting) a.pri], pri),
        _TileAsk(pri, DateTime.now(), () async {
          try {
            c.complete(await job());
          } catch (e, s) {
            c.completeError(e, s);
          }
        }, () {
          if (!c.isCompleted) c.complete(null);
        }));
    _pump();
    return c.future;
  }

  void _pump() {
    while (_running < max && _waiting.isNotEmpty) {
      final ask = _waiting.removeAt(0);
      _running++;
      final wait = DateTime.now().difference(ask.since).inMilliseconds;
      if (wait >= 1000 && wait >= _waitedMs) {
        _waitedMs = wait;
        renderDebugLog('tile queue: an ask of pri ${ask.pri} waited '
            '$wait ms behind ${_waiting.length} queued');
      }
      unawaited(Future<void>.sync(ask.start).whenComplete(() {
        _running--;
        _pump();
      }));
    }
  }

  void cancelAll() {
    for (final a in _waiting) {
      a.cancel();
    }
    _waiting.clear();
  }
}
