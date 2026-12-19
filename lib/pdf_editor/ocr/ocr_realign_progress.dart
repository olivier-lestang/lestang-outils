/* Lot 504: pure progress accounting for parallel page realign. The global rate
   is monotone; per-worker rows describe active pages, not estimated time.
   SPDX-License-Identifier: MIT. */

/// One progress event routed by the pool. pageId remains stable across a crash
/// retry; workerId and generation identify the actual execution attempt.
class OcrRealignPoolProgress {
  const OcrRealignPoolProgress({
    required this.pageId,
    required this.workerId,
    required this.generation,
    required this.phase,
    required this.fraction,
  });

  final int pageId;
  final int workerId;
  final int generation;
  final String phase;
  final double fraction;
}

class OcrRealignWorkerSnapshot {
  const OcrRealignWorkerSnapshot({
    required this.workerId,
    required this.pageId,
    required this.phase,
    required this.fraction,
    required this.processedPages,
  });

  final int workerId;
  final int pageId;
  final String phase;
  final double fraction;
  final int processedPages;
}

class OcrRealignProgressSnapshot {
  const OcrRealignProgressSnapshot({
    required this.totalPages,
    required this.processedPages,
    required this.fraction,
    required this.workers,
  });

  final int totalPages;
  final int processedPages;
  final double fraction;
  final List<OcrRealignWorkerSnapshot> workers;
}

/// Mutable event sink with immutable snapshots for the dialog.
class OcrRealignProgressTracker {
  OcrRealignProgressTracker(this.totalPages) {
    if (totalPages < 0) throw ArgumentError('negative total pages');
  }

  final int totalPages;
  final Map<int, double> _activePages = {};
  final Map<int, int> _pageWorkers = {};
  final Map<int, OcrRealignWorkerSnapshot> _workers = {};
  final Map<int, int> _workerCompleted = {};
  final Set<int> _completedPages = {};
  double _maximumFraction = 0;
  int _processedPages = 0;

  int get processedPages => _processedPages;

  void update(OcrRealignPoolProgress progress) {
    if (progress.fraction.isNaN ||
        progress.fraction.isInfinite ||
        progress.fraction < 0 ||
        progress.fraction > 1 ||
        _completedPages.contains(progress.pageId)) {
      return;
    }
    final previousWorker = _workers[progress.workerId];
    if (previousWorker != null &&
        previousWorker.pageId != progress.pageId) {
      _activePages.remove(previousWorker.pageId);
      _pageWorkers.remove(previousWorker.pageId);
    }
    final previousPageWorker = _pageWorkers[progress.pageId];
    if (previousPageWorker != null &&
        previousPageWorker != progress.workerId) {
      final previous = _workers[previousPageWorker];
      if (previous != null && previous.pageId == progress.pageId) {
        _workers.remove(previousPageWorker);
      }
    }
    _activePages[progress.pageId] = progress.fraction;
    _pageWorkers[progress.pageId] = progress.workerId;
    _workers[progress.workerId] = OcrRealignWorkerSnapshot(
      workerId: progress.workerId,
      pageId: progress.pageId,
      phase: progress.phase,
      fraction: progress.fraction,
      processedPages: _workerCompleted[progress.workerId] ?? 0,
    );
    _recompute();
  }

  /// Counts one processed page once, whether it succeeded or failed. The UI
  /// uses abandonPage for an active page cancelled before its answer.
  void completePage(int pageId, int workerId) {
    final added = _completedPages.add(pageId);
    if (added) {
      _processedPages++;
      _workerCompleted[workerId] = (_workerCompleted[workerId] ?? 0) + 1;
    }
    _activePages.remove(pageId);
    _pageWorkers.remove(pageId);
    final worker = _workers[workerId];
    if (worker != null && worker.pageId == pageId) {
      _workers.remove(workerId);
    }
    _recompute();
  }

  /// Removes an active page without counting it as processed.
  void abandonPage(int pageId, int workerId) {
    _activePages.remove(pageId);
    _pageWorkers.remove(pageId);
    final worker = _workers[workerId];
    if (worker != null && worker.pageId == pageId) {
      _workers.remove(workerId);
    }
    _recompute();
  }

  void _recompute() {
    if (totalPages == 0) {
      _maximumFraction = 0;
      return;
    }
    var active = 0.0;
    for (final fraction in _activePages.values) {
      active += fraction;
    }
    final raw = (_processedPages + active) / totalPages;
    final clamped = raw < 0 ? 0.0 : (raw > 1 ? 1.0 : raw);
    if (clamped > _maximumFraction) _maximumFraction = clamped;
  }

  OcrRealignProgressSnapshot get snapshot {
    final workers = _workers.values.toList()
      ..sort((a, b) => a.workerId.compareTo(b.workerId));
    return OcrRealignProgressSnapshot(
      totalPages: totalPages,
      processedPages: _processedPages,
      fraction: totalPages == 0 ? 0 : _maximumFraction,
      workers: List.unmodifiable(workers),
    );
  }
}
