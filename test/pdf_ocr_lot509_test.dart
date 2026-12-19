/* Lot 509 + 510: scripted walks prove sequential rendering, immediate
   parallel submission, measured counters and cancellation without a native
   worker. Realign produces JPEG pixels, never OCR words or text.
   SPDX-License-Identifier: MIT. */

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_plan.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_progress.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_walk.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_protocol.dart';

Future<void> _flush() async {
  for (var i = 0; i < 8; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

OcrRealignResult _result(bool applied) {
  return OcrRealignResult(
    applied: applied,
    status: applied ? 1 : 0,
    angleDeg: 1.25,
    correctionDeg: -1.25,
    validZones: 6,
    inlierZones: 6,
    dispersionDeg: 0.01,
    inlierWeightRatio: 0.95,
    sourceWidth: 100,
    sourceHeight: 200,
    outputWidth: applied ? 101 : 100,
    outputHeight: applied ? 201 : 200,
    sourcePageWidthPt: 100,
    sourcePageHeightPt: 200,
    outputPageWidthPt: applied ? 101 : 100,
    outputPageHeightPt: applied ? 201 : 200,
    dpi: 72,
    jpegBytes: applied
        ? Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9])
        : null,
  );
}

class _Harness {
  _Harness(List<int> pages) {
    tracker = OcrRealignProgressTracker(pages.length);
    walk = OcrRealignWalk(
      pages: pages,
      pageSizeOf: (_) => <double>[100, 200],
      renderScaleFactor: 0.5,
      render: (page, asked) {
        events.add('render:$page');
        askedScales[page] = asked;
        final gate = Completer<Uint8List?>();
        renders[page] = gate;
        return gate.future;
      },
      submit: (page, jpeg, widthPt, heightPt, onProgress) {
        events.add('submit:$page');
        submitted[page] = jpeg;
        pageSizes[page] = <double>[widthPt, heightPt];
        progress[page] = onProgress;
        final gate = Completer<OcrRealignResult?>();
        answers[page] = gate;
        return gate.future;
      },
      apply: (page, result) {
        events.add('apply:$page');
        results[page] = result;
        if (result.applied) applied.add(page);
      },
      cancelPool: () {
        cancelCalls++;
        return cancelGate?.future ?? Future<void>.value();
      },
      tracker: tracker,
      publish: () => publishes++,
      isCurrent: () => current,
      log: logs.add,
    );
  }

  late final OcrRealignProgressTracker tracker;
  late final OcrRealignWalk walk;
  final List<String> events = <String>[];
  final List<String> logs = <String>[];
  final List<int> applied = <int>[];
  final Map<int, double> askedScales = <int, double>{};
  final Map<int, List<double>> pageSizes = <int, List<double>>{};
  final Map<int, Uint8List> submitted = <int, Uint8List>{};
  final Map<int, Completer<Uint8List?>> renders =
      <int, Completer<Uint8List?>>{};
  final Map<int, Completer<OcrRealignResult?>> answers =
      <int, Completer<OcrRealignResult?>>{};
  final Map<int, void Function(OcrRealignPoolProgress)> progress =
      <int, void Function(OcrRealignPoolProgress)>{};
  final Map<int, OcrRealignResult> results = <int, OcrRealignResult>{};
  Completer<void>? cancelGate;
  int cancelCalls = 0;
  int publishes = 0;
  bool current = true;
}

void main() {
  test('each page gets its own realign plan and duplicate ids are refused', () {
    final plan = ocrRealignPlanOf(100, 200, renderScaleFactor: 0.5);
    expect(plan.pageWidthPt, 100);
    expect(plan.pageHeightPt, 200);
    expect(plan.askedScale, greaterThan(0));
    expect(() => ocrRealignPlanOf(0, 200), throwsArgumentError);
    expect(() => _Harness([1, 1]), throwsArgumentError);
  });

  test('render is sequential while native calls and application stay immediate',
      () async {
    final h = _Harness([1, 2, 3]);
    final running = h.walk.run();
    await _flush();
    expect(h.events, ['render:1']);
    expect(h.tracker.snapshot.fraction, 0);

    h.renders[1]!.complete(Uint8List.fromList([1]));
    await _flush();
    expect(h.events, ['render:1', 'submit:1', 'render:2']);
    expect(h.applied, isEmpty);
    expect(h.pageSizes[1], [100, 200]);

    h.renders[2]!.complete(Uint8List.fromList([2]));
    await _flush();
    expect(h.events,
        ['render:1', 'submit:1', 'render:2', 'submit:2', 'render:3']);
    h.renders[3]!.complete(Uint8List.fromList([3]));
    await _flush();
    expect(h.events.last, 'submit:3');
    expect(h.answers.keys, containsAll([1, 2, 3]));

    h.progress[1]!(const OcrRealignPoolProgress(
        pageId: 1, workerId: 1, generation: 0, phase: 'estimate', fraction: 0.25));
    h.progress[2]!(const OcrRealignPoolProgress(
        pageId: 2, workerId: 2, generation: 0, phase: 'transform', fraction: 0.5));
    expect(h.tracker.snapshot.fraction, closeTo(0.25, 1e-9));
    expect(h.tracker.snapshot.workers.map((w) => w.workerId), [1, 2]);
    expect(h.publishes, greaterThan(0));

    /* Page 2 answers first: it is applied while pages 1 and 3 still wait. */
    h.answers[2]!.complete(_result(true));
    await _flush();
    expect(h.applied, [2]);
    expect(h.walk.processed, 1);
    expect(h.walk.applied, 1);
    expect(h.walk.failed, 0);

    /* A usable answer with applied=false is processed, not failed. */
    h.answers[1]!.complete(_result(false));
    await _flush();
    expect(h.applied, [2]);
    expect(h.results.containsKey(1), isTrue);
    expect(h.walk.processed, 2);
    expect(h.walk.applied, 1);
    expect(h.walk.failed, 0);

    h.answers[3]!.complete(null);
    final summary = await running.timeout(const Duration(seconds: 1));
    expect(summary.processed, 3);
    expect(summary.applied, 1);
    expect(summary.failed, 1);
    expect(summary.rendered, 3);
    expect(summary.cancelled, isFalse);
    expect(h.tracker.snapshot.fraction, 1);
  });

  test('at most four native calls wait before the next render', () async {
    final h = _Harness([1, 2, 3, 4, 5]);
    final running = h.walk.run();
    await _flush();
    for (var page = 1; page <= 4; page++) {
      h.renders[page]!.complete(Uint8List.fromList([page]));
      await _flush();
    }
    expect(h.answers.keys, containsAll([1, 2, 3, 4]));
    expect(h.renders.containsKey(5), isFalse);

    h.answers[1]!.complete(_result(true));
    await _flush();
    expect(h.renders.containsKey(5), isTrue);
    h.renders[5]!.complete(Uint8List.fromList([5]));
    await _flush();
    for (final page in [2, 3, 4, 5]) {
      h.answers[page]!.complete(_result(true));
    }
    final summary = await running.timeout(const Duration(seconds: 1));
    expect(summary.processed, 5);
    expect(summary.applied, 5);
    expect(summary.failed, 0);
  });

  test('cancel ignores a render and a late answer but keeps applied pages',
      () async {
    final h = _Harness([1, 2, 3]);
    var finished = false;
    final observed = h.walk.run().then((summary) {
      finished = true;
      return summary;
    });
    await _flush();
    h.renders[1]!.complete(Uint8List.fromList([1]));
    await _flush();
    h.renders[2]!.complete(Uint8List.fromList([2]));
    await _flush();
    expect(h.events, contains('render:3'));

    h.progress[1]!(const OcrRealignPoolProgress(
        pageId: 1, workerId: 1, generation: 0, phase: 'estimate', fraction: 0.4));
    h.answers[1]!.complete(_result(true));
    await _flush();
    expect(h.applied, [1]);
    h.progress[2]!(const OcrRealignPoolProgress(
        pageId: 2, workerId: 2, generation: 0, phase: 'transform', fraction: 0.6));
    expect(h.tracker.snapshot.workers.single.pageId, 2);

    h.cancelGate = Completer<void>();
    h.walk.cancel();
    h.walk.cancel();
    expect(h.cancelCalls, 1);
    expect(h.tracker.processedPages, 1);
    expect(h.tracker.snapshot.workers, isEmpty);

    /* The JPEG of page 3 and the late answer of page 2 arrive after Cancel. */
    h.renders[3]!.complete(Uint8List.fromList([3]));
    h.answers[2]!.complete(_result(true));
    await _flush();
    expect(h.answers.containsKey(3), isFalse);
    expect(h.applied, [1]);
    expect(h.walk.processed, 1);
    expect(h.walk.failed, 0);
    expect(finished, isFalse);

    /* The walk waits for pool cancellation as well as outstanding calls. */
    h.cancelGate!.complete();
    final summary = await observed.timeout(const Duration(seconds: 1));
    expect(summary.cancelled, isTrue);
    expect(summary.processed, 1);
    expect(summary.applied, 1);
    expect(summary.failed, 0);
    expect(summary.rendered, 2);
    expect(h.results.keys, [1]);
  });

  test('a stale document stops the pool without applying a late answer',
      () async {
    final h = _Harness([1]);
    final running = h.walk.run();
    await _flush();
    h.renders[1]!.complete(Uint8List.fromList([1]));
    await _flush();
    expect(h.answers.keys, [1]);

    h.current = false;
    h.answers[1]!.complete(_result(true));
    final summary = await running.timeout(const Duration(seconds: 1));
    expect(summary.cancelled, isTrue);
    expect(summary.applied, 0);
    expect(h.applied, isEmpty);
    expect(h.cancelCalls, 1);
  });

  test('cancel during the final answer wait is fully awaited', () async {
    final h = _Harness([1]);
    var finished = false;
    final observed = h.walk.run().then((summary) {
      finished = true;
      return summary;
    });
    await _flush();
    h.renders[1]!.complete(Uint8List.fromList([1]));
    await _flush();
    expect(h.answers.keys, [1]);

    h.cancelGate = Completer<void>();
    h.walk.cancel();
    h.answers[1]!.complete(null);
    await _flush();
    expect(finished, isFalse);
    expect(h.walk.processed, 0);
    expect(h.walk.failed, 0);

    h.cancelGate!.complete();
    final summary = await observed.timeout(const Duration(seconds: 1));
    expect(summary.cancelled, isTrue);
    expect(summary.processed, 0);
    expect(summary.failed, 0);
    expect(summary.rendered, 1);
    expect(h.cancelCalls, 1);
  });

  test('render refusals are processed failures without a worker submission',
      () async {
    final h = _Harness([1, 2]);
    final running = h.walk.run();
    await _flush();
    h.renders[1]!.complete(null);
    await _flush();
    expect(h.answers.containsKey(1), isFalse);
    expect(h.events, contains('render:2'));
    expect(h.walk.processed, 1);
    expect(h.walk.failed, 1);

    h.renders[2]!.completeError(StateError('broken render'));
    final summary = await running.timeout(const Duration(seconds: 1));
    expect(summary.processed, 2);
    expect(summary.failed, 2);
    expect(summary.rendered, 0);
    expect(summary.applied, 0);
    expect(h.submitted, isEmpty);
    expect(h.tracker.snapshot.fraction, 1);
  });

  test('the screen wires inspection, native realign and the PDF writer', () {
    final screen = File('lib/pdf_editor/screen.dart').readAsStringSync();
    final ocr = File('lib/pdf_editor/screen_ocr.dart').readAsStringSync();
    expect(screen, contains("case 'b_realign':"));
    expect(screen, contains('replacePdfPagesWithJpegTask'));
    expect(ocr, contains('inspectPdfRealignPagesTask'));
    expect(ocr, contains('ocr.realign('));
    expect(ocr, contains('pageWidthPt: widthPt'));
    expect(ocr, contains('replacePdfPagesWithJpegTask'));
    expect(ocr, contains('pdf-realign-marks'));
    expect(ocr, contains('d.marks.count'));
    expect(ocr, isNot(contains('d.ocrTexts')));
  });
}
