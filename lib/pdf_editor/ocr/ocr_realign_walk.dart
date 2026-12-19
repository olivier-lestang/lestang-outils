/* Lot 510: the measured walk of pixel realign. Rendering stays sequential,
   every JPEG is submitted as soon as it answers, and at most four confined
   native deskew calls run at once. The screen owns document identity and the
   run number through [isCurrent]; this class owns submission and cancellation
   ordering. No OCR words are produced or reprojected here.
   SPDX-License-Identifier: MIT. */

import 'dart:async';
import 'dart:typed_data' show Uint8List;

import 'ocr_realign_plan.dart'
    show kRealignMaxNativeCalls, ocrRealignPlanOf;
import 'ocr_realign_progress.dart';
import 'ocr_worker_protocol.dart' show OcrRealignResult;

typedef OcrRealignRenderPage = Future<Uint8List?> Function(
    int pageId, double askedScale);

typedef OcrRealignSubmitPage = Future<OcrRealignResult?> Function(
    int pageId,
    Uint8List jpeg,
    double pageWidthPt,
    double pageHeightPt,
    void Function(OcrRealignPoolProgress progress) onProgress);

typedef OcrRealignApplyPage = void Function(
    int pageId, OcrRealignResult result);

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

/// One realign walk. Completed answers are applied immediately; cancellation
/// stops new submissions and ignores late answers, while pages already applied
/// stay in the replacement list of the screen.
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

  bool get _active {
    if (!_finished && !_cancelRequested && !isCurrent()) {
      _requestCancel();
    }
    return !_finished && !_cancelRequested;
  }

  void _requestCancel() {
    if (_finished || _cancelRequested) return;
    _cancelRequested = true;
    for (final worker in tracker.snapshot.workers) {
      tracker.abandonPage(worker.pageId, worker.workerId);
    }
    try {
      publish();
    } catch (_) {
      /* A progress sink must not leave the native pool running. */
    }
    _cancelFuture = _cancelSafely();
  }

  void _log(String message) {
    try {
      log(message);
    } catch (_) {
      /* Diagnostics are never allowed to change the walk outcome. */
    }
  }

  /// Stops new work at once. The run awaits both the pool cancellation and all
  /// outstanding calls, including when Cancel arrives during the final wait.
  void cancel() => _requestCancel();

  Future<void> _cancelSafely() async {
    try {
      await cancelPool();
    } catch (error) {
      _log('v2 realign cancel failed: $error');
    }
  }

  Future<void> _waitForCancel() async {
    final pending = _cancelFuture;
    if (pending != null) await pending;
  }

  void _failBeforeSubmit(int pageId, String message) {
    if (!_active) return;
    _failed++;
    _log('v2 realign page $pageId: $message');
    tracker.completePage(pageId, _pageWorkers[pageId] ?? -1);
    publish();
  }

  Future<void> _consume(int pageId, Future<OcrRealignResult?> answer) async {
    try {
      final result = await answer;
      if (!_active) return;
      if (result == null) {
        _failed++;
        _log('v2 realign page $pageId: no answer');
      } else {
        apply(pageId, result);
        if (result.applied) _applied++;
        _log('v2 realign page $pageId: status ${result.status}, '
            'applied ${result.applied}, angle '
            '${result.angleDeg.toStringAsFixed(3)}, correction '
            '${result.correctionDeg.toStringAsFixed(3)}, '
            'zones ${result.inlierZones}/${result.validZones}, '
            'jpeg ${result.jpegBytes?.length ?? 0}');
      }
    } catch (error) {
      if (!_active) return;
      _failed++;
      _log('v2 realign page $pageId failed: $error');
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
        final plan = ocrRealignPlanOf(size[0], size[1],
            renderScaleFactor: renderScaleFactor);
        late final Uint8List? jpeg;
        try {
          jpeg = await render(pageId, plan.askedScale);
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
          final answer = submit(pageId, bytes, plan.pageWidthPt,
              plan.pageHeightPt, (progress) {
            if (!_active || progress.pageId != pageId) return;
            _pageWorkers[pageId] = progress.workerId;
            tracker.update(progress);
            publish();
          });
          /* Do not await here: the next render starts while deskew runs. */
          pending.add(_consume(pageId, answer));
        } catch (error) {
          _failBeforeSubmit(pageId, 'submission failed: $error');
        }
        /* Four native calls maximum. Waiting for the oldest answer keeps the
           other calls in flight and bounds the memory of the worker pool. */
        if (pending.length >= kRealignMaxNativeCalls) {
          final oldest = pending.removeAt(0);
          await oldest;
        }
      }
      await _waitForCancel();
      await Future.wait(pending);
      /* Cancel may have arrived while the outstanding calls were awaited. */
      await _waitForCancel();
    } catch (error) {
      /* An exception before the final wait must not leave native calls or
         late answers alive after the screen has abandoned this run. */
      _requestCancel();
      await _waitForCancel();
      try {
        await Future.wait(pending);
      } catch (_) {
        /* Preserve the exception that triggered this cleanup. */
      }
      rethrow;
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
