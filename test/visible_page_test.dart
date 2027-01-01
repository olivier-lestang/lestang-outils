/* Lot 614: the first ask of the visible grid walks after the
   mount. The lot 609 road built the seats of the cells inside
   initState: the ask read the dpr of the window through the
   inherited MediaQuery, the read threw inside initState ( an
   illegal dependency ) and the ask died in silence, its seat
   stayed blank for the whole life of the page ( the white tiles
   and the white first page of the zoom, ADR 0017 ). The suite
   pumps the page with a recording client and a prefilled
   window: the asks must land AFTER the frame, at the physical
   scale of the window, the window that moves must ask the cells
   it newly covers, a refused ask must keep its seat honest and
   a page without a window must stay quiet. No worker, no
   channel: the client records the crops and answers a BGRA tile
   of the exact requested size, or a controlled wrong/late answer.
   SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/os_sandbox/os_sandbox.dart'
    show SandboxedProcess;
import 'package:lestang_outils/pdf_editor/ui/viewer/rendered_page.dart';
import 'package:lestang_outils/render_worker/pdf_render_client.dart'
    show PdfRenderClient;
import 'package:lestang_outils/render_worker/pdf_worker_protocol.dart'
    show PdfRawTile, WorkerDoc;
import 'package:lestang_outils/shared/mock_spinner.dart' show MockSpinner;

/// The recording client of the suite: the render pool owns a
/// private constructor, the class exposes its roads ( the open,
/// the two renders, the process of the diagnostics ), the fake
/// records the raw asks and answers the exact crop size, the rest
/// throws: no worker and no channel walk here, the geometry
/// alone answers.
class _RecordingClient implements PdfRenderClient {
  final crops = <List<double>>[];
  final scales = <double>[];
  final pending = <Completer<PdfRawTile?>>[];
  bool refuse = false;
  bool wrongSize = false;
  bool defer = false;

  @override
  void Function(String message)? onViolation;

  @override
  void Function()? onDied;

  /// The diagnostics of the run read the front worker ( lot 230 ):
  /// the suite owns no worker, the honest refusal answers.
  @override
  SandboxedProcess get process =>
      throw UnimplementedError('the suite never reads the worker process');

  @override
  Future<WorkerDoc?> open(String path,
      {String? password, void Function(String reason)? onRefused}) async {
    throw UnimplementedError('the suite never opens a document');
  }

  @override
  Future<Uint8List?> renderJpeg(String path, int page, double scale,
      {int rotation = 0,
      bool invert = false,
      List<double>? crop,
      bool annotations = true,
      int pri = 0}) async {
    throw UnimplementedError('the suite never walks the JPEG road');
  }

  @override
  Future<PdfRawTile?> renderRaw(String path, int page, double scale,
      {int rotation = 0,
      List<double>? crop,
      bool annotations = true,
      int pri = 0}) async {
    crops.add(List<double>.of(crop ?? const <double>[]));
    scales.add(scale);
    if (refuse) return null;
    if (defer) {
      final completer = Completer<PdfRawTile?>();
      pending.add(completer);
      return completer.future;
    }
    if (wrongSize) {
      return PdfRawTile(Uint8List.fromList(List.filled(16, 0)), 2, 2);
    }
    if (crop != null && crop.length == 4) {
      final w = (crop[2] * scale).round();
      final h = (crop[3] * scale).round();
      if (w < 1 || h < 1) return null;
      return PdfRawTile(Uint8List(w * h * 4), w, h);
    }
    return null;
  }
}

/// Pumps [frames] fixed steps: the wheel of the empty page turns
/// for ever, the settle of the suite never lands on an honest
/// answer, the fixed pumps walk the decode of the tiles instead.
Future<void> _pumpFrames(WidgetTester tester, int frames) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Waits until [finder] owns [count] widgets, pumping bounded
/// slices: the decode of a tile rides the real engine, a busy
/// runner answers later than the clock of the suite ( the
/// MacBook of the house builds the app beside its suite ), the
/// slice of REAL time of runAsync hands the engine its turn and
/// the bounded loop never hangs on the wheel that turns for ever.
Future<void> _waitForCells(WidgetTester tester, Finder finder,
    int count) async {
  for (var i = 0; i < 60; i++) {
    if (finder.evaluate().length >= count) return;
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)));
  }
  expect(finder.evaluate().length, count,
      reason: 'the cells landed inside the bounded wait');
}

void main() {
  testWidgets('the first ask walks after the frame, at the physical scale',
      (tester) async {
    tester.view.devicePixelRatio = 2.0;
    final client = _RecordingClient();
    final visible = ValueNotifier<Map<int, Rect>?>(
        const {1: Rect.fromLTWH(0, 0, 800, 600)});
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: VisiblePage(
          client: client,
          path: 'docs/a.pdf',
          page: 1,
          scale: 1.2,
          pageSize: const [595, 842],
          visible: visible,
        ),
      ),
    ));
    /* the page mounted inside its first frame: the cells asked
       AFTER it, at the density of the window ( 1.2 x 2.0 ),
       the lot 609 road asked inside initState and the read of
       the density threw the whole flight away */
    expect(client.crops.length, 2,
        reason: 'the two cells of the window asked after the frame');
    expect(client.scales, everyElement(closeTo(2.4, 1e-9)));
    /* the page box owns 714 x 1010 logical pixels: the window
       covers the cells ( 0, 0 ) and ( 0, 1 ) of the grid, the
       last column of the box starts beyond its width and never
       asks */
    final tops = client.crops.map((c) => c[1]).toList()..sort();
    expect(tops[0], closeTo(0, 1e-6));
    expect(tops[1], closeTo(600, 1e-6));
    for (final c in client.crops) {
      expect(c[0], closeTo(0, 1e-6));
      expect(c[2], closeTo(595, 1e-6));
    }
    /* the tiles land, the page paints its two cells, the wheel
       of the empty page left */
    await _waitForCells(tester, find.byType(RawImage), 2);
    expect(find.byType(RawImage), findsNWidgets(2));
    final images =
        tester.widgetList<RawImage>(find.byType(RawImage)).toList();
    expect(images.every((i) => i.scale == 2.0 && i.fit == BoxFit.none),
        isTrue);
    expect(find.byType(MockSpinner), findsNothing);
    /* the window never moved: no reconcile asked anything twice */
    expect(client.crops.length, 2);
  });

  testWidgets('the window that moves asks the cells it newly covers',
      (tester) async {
    final client = _RecordingClient();
    final visible = ValueNotifier<Map<int, Rect>?>(
        const {1: Rect.fromLTWH(0, 0, 800, 600)});
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: SizedBox(
          width: 900,
          height: 700,
          child: VisiblePage(
            client: client,
            path: 'docs/poster.pdf',
            page: 1,
            scale: 1.2,
            pageSize: const [2000, 2000],
            visible: visible,
          ),
        ),
      ),
    ));
    /* the box owns 2400 x 2400 logical pixels: the window plus
       its margin covers the cells ( 0..1, 0..1 ) of the grid */
    expect(client.crops.length, 4);
    await _waitForCells(tester, find.byType(RawImage), 4);
    expect(find.byType(RawImage), findsNWidgets(4));
    /* the travel: the window walks down to the rows 2 and 3 of
       the grid, the cells of the first row leave at once, the
       new rows ask their own crops */
    visible.value = const {1: Rect.fromLTWH(0, 1500, 800, 800)};
    await _waitForCells(tester, find.byType(RawImage), 6);
    expect(client.crops.length, 8,
        reason: 'the travel asked the four cells it newly covers');
    expect(find.byType(RawImage), findsNWidgets(6),
        reason: 'the kept row and the new rows paint, the first row left');
  });

  testWidgets('a refused ask keeps its seat honest', (tester) async {
    final client = _RecordingClient()..refuse = true;
    final visible = ValueNotifier<Map<int, Rect>?>(
        const {1: Rect.fromLTWH(0, 0, 800, 600)});
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: VisiblePage(
          client: client,
          path: 'docs/a.pdf',
          page: 1,
          scale: 1.2,
          pageSize: const [595, 842],
          visible: visible,
        ),
      ),
    ));
    await _pumpFrames(tester, 4);
    expect(client.crops.length, 2);
    /* nothing landed and every ask refused: the broken icon of
       the lot 423 tells the window, the wheel left */
    expect(find.byType(RawImage), findsNothing);
    expect(find.byType(MockSpinner), findsNothing);
    expect(find.byIcon(Icons.broken_image), findsOneWidget);
  });

  testWidgets('a fractional edge tile keeps integer pixels without fitting',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    final client = _RecordingClient();
    final visible = ValueNotifier<Map<int, Rect>?>(
        const {1: Rect.fromLTWH(0, 0, 1200, 800)});
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: VisiblePage(
          client: client,
          path: 'docs/landscape.pdf',
          page: 1,
          scale: 96.0 / 72.0,
          pageSize: const [841.888977, 595.275024],
          visible: visible,
        ),
      ),
    ));
    await _waitForCells(tester, find.byType(RawImage), 2);
    final images =
        tester.widgetList<RawImage>(find.byType(RawImage)).toList();
    expect(images, hasLength(2));
    /* The physical page extent floors to 1122 x 793. The last row owns
       the variable 73 px remainder, never a rounded bitmap stretched
       into the fractional logical edge. */
    final edge = images.singleWhere((i) => i.image!.height == 73);
    expect(edge.image!.width, 1122);
    expect(edge.fit, BoxFit.none);
    expect(edge.scale, 1.0);
    expect(edge.alignment, Alignment.topLeft);
    expect(edge.filterQuality, FilterQuality.none);
    expect(images.every((i) => i.fit == BoxFit.none), isTrue);
  });

  testWidgets('a bitmap of the wrong size is refused, never fitted',
      (tester) async {
    final client = _RecordingClient()..wrongSize = true;
    final visible = ValueNotifier<Map<int, Rect>?>(
        const {1: Rect.fromLTWH(0, 0, 50, 50)});
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: VisiblePage(
          client: client,
          path: 'docs/a.pdf',
          page: 1,
          scale: 1.0,
          pageSize: const [100, 100],
          visible: visible,
        ),
      ),
    ));
    await _pumpFrames(tester, 4);
    expect(client.crops.length, 1);
    expect(find.byType(RawImage), findsNothing);
    expect(find.byIcon(Icons.broken_image), findsOneWidget);
  });

  testWidgets('a late answer cannot populate the grid of a new zoom',
      (tester) async {
    final client = _RecordingClient()..defer = true;
    final visible = ValueNotifier<Map<int, Rect>?>(
        const {1: Rect.fromLTWH(0, 0, 50, 50)});
    Widget page(double scale) => MaterialApp(
          home: Center(
            child: VisiblePage(
              client: client,
              path: 'docs/a.pdf',
              page: 1,
              scale: scale,
              pageSize: const [100, 100],
              visible: visible,
            ),
          ),
        );
    await tester.pumpWidget(page(1.0));
    expect(client.pending.length, 1);
    await tester.pumpWidget(page(2.0));
    expect(client.pending.length, 2);
    client.pending[0].complete(
        PdfRawTile(Uint8List(100 * 100 * 4), 100, 100));
    await _pumpFrames(tester, 2);
    expect(find.byType(RawImage), findsNothing,
        reason: 'the old zoom cannot paint in the new grid');
    client.pending[1].complete(
        PdfRawTile(Uint8List(200 * 200 * 4), 200, 200));
    await _waitForCells(tester, find.byType(RawImage), 1);
    final image = tester.widget<RawImage>(find.byType(RawImage));
    expect(image.image!.width, 200);
    expect(image.image!.height, 200);
  });

  testWidgets('a page without a window stays quiet and honest',
      (tester) async {
    final client = _RecordingClient();
    final visible = ValueNotifier<Map<int, Rect>?>(null);
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: VisiblePage(
          client: client,
          path: 'docs/a.pdf',
          page: 1,
          scale: 1.2,
          pageSize: const [595, 842],
          visible: visible,
        ),
      ),
    ));
    await _pumpFrames(tester, 3);
    /* the map holds no rect of the page: the grid asks nothing,
       the wheel of the empty page tells the window the truth */
    expect(client.crops, isEmpty);
    expect(find.byType(MockSpinner), findsOneWidget);
  });
}
