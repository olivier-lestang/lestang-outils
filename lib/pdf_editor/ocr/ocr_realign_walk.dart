/* Lot 509: the measured walk of non-destructive page realign. Rendering stays
   sequential, every JPEG is submitted as soon as it answers, and OCR calls run
   in parallel. Cancellation stops new submissions, ignores an in-flight render
   and preserves pages already applied. Pure Dart, with scripted tests.
   SPDX-License-Identifier: MIT. */

import 'dart:async';
import 'dart:typed_data' show Uint8List;

import 'ocr_raster.dart' show ocrRealignRasterScale;
import 'ocr_realign_progress.dart';
import 'ocr_text.dart'
    show PageOcrWord, ocrKeepConfident, ocrReadingOrder, ocrWordToPage;
import 'ocr_worker_protocol.dart' show OcrRealignResult;

typedef OcrRealignRenderPage = Future<Uint8List?> Function(
    int pageId, double askedScale);

typedef OcrRealignSubmitPage = Future<OcrRealignResult?> Function(
    int pageId,
    Uint8List jpeg,
    void Function(OcrRealignPoolProgress progress) onProgress);

typedef OcrRealignApplyPage = void Function(
    int pageId, OcrRealignResult result, List<PageOcrWord> words);

/// Filters and orders words in OCR space, then maps their existing geometry to
/// the original page. Line bands are never recomputed after reprojection.
List<PageOcrWord> ocrRealignWordsToPage(
    OcrRealignResult result, double pxPerPt) {
  final kept = ocrKeepConfident(result.words);
  final ordered = ocrReadingOrder(kept);
  final placed = <PageOcrWord>[];
  for (final word in ordered) {
    final pageWord = ocrWordToPage(word, pxPerPt);
    if (pageWord.text.isNotEmpty) placed.add(pageWord);
  }
  return placed;
}

/// The honest counters of one completed walk. Cancelled pages that never
/// answered are absent from processed and failed.
class OcrRealignWalkSummary {
  const OcrRealignWalkSummary({
    required this.processed,
    required this.applied,
    required this.failed,
    required this.rendered,
    required this.cancelled,
  });

  final int processed;
  final int applied;
  final int failed;
  final int rendered;
  final bool cancelled;
}

/// One realign walk. The screen owns document identity and the run number
/// through [isCurrent]; this class owns submission and cancellation ordering.
class OcrRealignWalk {
  OcrRealignWalk({
    required List<int> pages,
    required this.pageSizeOf,
    required this.renderScaleFactor,
    required this.render,
    required this.submit,
    required this.apply,
    required this.cancelPool,
    required this.tracker,
    required this.publish,
    required this.isCurrent,
    required this.log,
  }) : _pages = List.unmodifiable(pages) {
    if (_pages.toSet().length != _pages.length) {
      throw ArgumentError('duplicate realign page id');
    }
  }

  final List<int> _pages;
  final List<double> Function(int pageId) pageSizeOf;
  final double renderScaleFactor;
  final OcrRealignRenderPage render;
  final OcrRealignSubmitPage submit;
  final OcrRealignApplyPage apply;
  final Future<void> Function() cancelPool;
  final OcrRealignProgressTracker tracker;
  final void Function() publish;
  final bool Function() isCurrent;
  final void Function(String message) log;

  final Map<int, int> _pageWorkers = <int, int>{};
  Future<void>? _cancelFuture;
  bool _started = false;
  bool _finished = false;
  bool _cancelRequested = false;
  int _applied = 0;
  int _failed = 0;
  int _rendered = 0;

  int get processed => tracker.processedPages;
  int get applied => _applied;
  int get failed => _failed;
  int get rendered => _rendered;
  bool get cancelled => _cancelRequested;

  bool get _active =>
      !_finished && !_cancelRequested && isCurrent();

  /// Stops new work at once. The run awaits both the pool cancellation and all
  /// outstanding calls, including when Cancel arrives during the final wait.
  void cancel() {
    if (_finished || _cancelRequested) return;
    _cancelRequested = true;
    for (final worker in tracker.snapshot.workers) {
      tracker.abandonPage(worker.pageId, worker.workerId);
    }
    publish();
    _cancelFuture = _cancelSafely();
  }

  Future<void> _cancelSafely() async {
    try {
      await cancelPool();
    } catch (error) {
      log('v2 realign cancel failed: $error');
    }
  }

  Future<void> _waitForCancel() async {
    final pending = _cancelFuture;
    if (pending != null) await pending;
  }

  void _failBeforeSubmit(int pageId, String message) {
    if (!_active) return;
    _failed++;
    log('v2 realign page $pageId: $message');
    tracker.completePage(pageId, _pageWorkers[pageId] ?? -1);
    publish();
  }

  Future<void> _consume(int pageId, Future<OcrRealignResult?> answer,
      double pxPerPt) async {
    try {
      final result = await answer;
      if (!_active) return;
      if (result == null) {
        _failed++;
        log('v2 realign page $pageId: no answer');
      } else {
        final words = ocrRealignWordsToPage(result, pxPerPt);
        apply(pageId, result, words);
        if (result.applied) _applied++;
        log('v2 realign page $pageId: status ${result.status}, '
            'applied ${result.applied}, angle '
            '${result.angleDeg.toStringAsFixed(3)}, correction '
            '${result.correctionDeg.toStringAsFixed(3)}, '
            'zones ${result.inlierZones}/${result.validZones}, '
            'words ${result.words.length}, placed ${words.length}');
      }
    } catch (error) {
      if (!_active) return;
      _failed++;
      log('v2 realign page $pageId failed: $error');
    } finally {
      if (_active) {
        tracker.completePage(pageId, _pageWorkers[pageId] ?? -1);
        publish();
      }
    }
  }

  Future<OcrRealignWalkSummary> run() async {
    if (_started) throw StateError('a realign walk runs only once');
    _started = true;
    final pending = <Future<void>>[];
    try {
      for (final pageId in _pages) {
        if (!_active) break;
        final size = pageSizeOf(pageId);
        if (size.length < 2) {
          throw ArgumentError('page $pageId has no size');
        }
        final asked = ocrRealignRasterScale(size[0], size[1],
            renderScaleFactor: renderScaleFactor);
        final pxPerPt = asked * renderScaleFactor;
        late final Uint8List? jpeg;
        try {
          jpeg = await render(pageId, asked);
        } catch (error) {
          _failBeforeSubmit(pageId, 'render failed: $error');
          continue;
        }
        /* Cancel wins while the render is in flight: its JPEG is ignored. */
        if (!_active) break;
        final bytes = jpeg;
        if (bytes == null) {
          _failBeforeSubmit(pageId, 'no render, the worker was not asked');
          continue;
        }
        _rendered++;
        try {
          final answer = submit(pageId, bytes, (progress) {
            if (!_active || progress.pageId != pageId) return;
            _pageWorkers[pageId] = progress.workerId;
            tracker.update(progress);
            publish();
          });
          /* Do not await here: the next render starts while OCR runs. */
          pending.add(_consume(pageId, answer, pxPerPt));
        } catch (error) {
          _failBeforeSubmit(pageId, 'submission failed: $error');
        }
      }
      await _waitForCancel();
      await Future.wait(pending);
      /* Cancel may have arrived while the outstanding calls were awaited. */
      await _waitForCancel();
    } finally {
      _finished = true;
    }
    return OcrRealignWalkSummary(
      processed: processed,
      applied: applied,
      failed: failed,
      rendered: rendered,
      cancelled: cancelled,
    );
  }
}
