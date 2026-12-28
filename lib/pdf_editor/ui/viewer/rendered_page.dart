/* Lot 336: the rendered page of the editor, moved out of the
   screen ( past 2 500 lines ): the cache answers first, the
   worker renders once per path|page|scale. Lot 329: the view
   asks the page bare ( annotations: false ), the baked
   annotations of the file hide behind the imported marks of
   the store, the rail thumbnails ride the same road while the
   print dialog and the exports keep the annotated pages. Lot
   342: the cache walks the byte budget LRU of the lot 231 now,
   the page the user left first leaves first, the walk of a long
   document keeps its air. Lot 429: the caller names the
   priority of the render ( the rail rides at pri 2, behind the
   page on stage ). Lot 608: the ask walks the physical
   resolution of the window ( zoom x dpr ) and the key of the
   tile carries the dpr: a 150 % window keeps its pixels one
   to one, a window that changes monitor never serves the
   stale density, the old tiles age out of the byte budget (
   ADR 0016 ).
   Lot 609: the widget of the STAGE renders the visible area in
   RAW crops ( [VisiblePage], ADR 0017 ): the page never crosses
   the channel whole anymore, the cells of a grid cover the
   window plus one cell of margin, each cell asks its crop at
   the physical scale and paints its pixels one to one on the
   grid, the memory follows the window the way Chrome's tiling
   does. [RenderedPage] stays the JPEG road of the rail
   thumbnails and of the print dialog: their whole-page asks
   walk their OWN fit scale ( overviewScaleOf of the machine
   profile ), no protocol ceiling rides the ask anymore.
   Lot 614: the first ask of a page walks AFTER the mount. The
   lot 609 road built the seats inside initState: the ask read
   the dpr of the window through the inherited MediaQuery, the
   read threw inside initState ( an illegal dependency ) and the
   ask died in silence, its seat stayed blank for the whole life
   of the widget, the zoom answered white tiles and white pages
   while the raw road itself never failed. The first reconcile
   walks a post-frame callback now ( the viewer publishes the
   map of the window in its own post-frame, the parent registers
   first, the children run after: the seats always read the
   rect of their own document ), and the density read keeps an
   honest refusal: a failed read marks its seat, the log says
   it, the seat never lies blank again.
   Lot 615: the tripwire of the short answer. The wall of the
   worker reads the crop the ask names now ( never the page it
   lives in ): a bitmap that still lands smaller than its seat
   says so in the design log, the measure of a future wall
   stays honest, the seat paints what it owns and never
   stretches a short raster in silence.
    */
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:lestang_outils/core/machine_profile.dart'
    show kOverviewTilePixels, overviewScaleOf;
import 'package:lestang_outils/core/pixel_snap.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'package:lestang_outils/shared/mock_spinner.dart';
import 'package:lestang_outils/render_worker/pdf_render_client.dart'
    show PdfRenderClient;
import 'package:lestang_outils/render_worker/pdf_worker_protocol.dart'
    show PdfRawTile;
import 'package:lestang_outils/render_worker/pdf_tile_cache.dart'
    show TileLru;

/* lot 608: the key of one tile in the byte budget LRU. The zoom
   and the dpr ride the signature TOGETHER: the same zoom on two
   windows of two densities owns two tiles ( two windows, two
   dprs, two keys ), and a window that changes monitor asks a
   fresh key at once, the bitmap of the old density never serves
   the new screen. Pure string, the test suite walks it. */
String tileCacheKey(String path, int page, double zoom, double dpr) =>
    '$path|$page|${zoom.toStringAsFixed(3)}@${dpr.toStringAsFixed(2)}';

/* lot 609: the cell of the visible grid, in LOGICAL pixels of the
   page box. A cell owns 1280 x 720: about 3.7 mo of BGRA at dpr 2
   and 2.8 mo at dpr 1, a whole window plus its margin stays a
   handful of cells, the re-ask of the scroll lands while the
   margin still covers the window. The grid is ABSOLUTE: a cell
   never moves, the scroll asks only the cells that enter the
   margin and keeps the ones it already holds. */
const double kVisibleCellW = 1280.0;
const double kVisibleCellH = 720.0;

/// The cells that cover [visible] grown by one cell on every
/// side, clamped to the cells the page box [page] owns ( lot 609,
/// ADR 0017 ): the eviction walks this truth table, a cell outside
/// the grown window never stays. Pure, the test suite walks it.
Set<(int, int)> visibleCellsOf(Rect visible, Size page) {
  if (page.width <= 0 || page.height <= 0) return const <(int, int)>{};
  final pageRect = Rect.fromLTWH(0, 0, page.width, page.height);
  if (!visible.overlaps(pageRect)) return const <(int, int)>{};
  final v = visible.intersect(pageRect);
  var c0 = ((v.left - kVisibleCellW) / kVisibleCellW).floor();
  var c1 = ((v.right + kVisibleCellW) / kVisibleCellW).ceil() - 1;
  var r0 = ((v.top - kVisibleCellH) / kVisibleCellH).floor();
  var r1 = ((v.bottom + kVisibleCellH) / kVisibleCellH).ceil() - 1;
  final maxCol = (page.width / kVisibleCellW).ceil() - 1;
  final maxRow = (page.height / kVisibleCellH).ceil() - 1;
  if (c0 < 0) c0 = 0;
  if (r0 < 0) r0 = 0;
  if (c1 > maxCol) c1 = maxCol;
  if (r1 > maxRow) r1 = maxRow;
  final out = <(int, int)>{};
  for (var c = c0; c <= c1; c++) {
    for (var r = r0; r <= r1; r++) {
      out.add((c, r));
    }
  }
  return out;
}

/// The logical rect of one cell of the visible grid, clamped to the
/// page box ( lot 609 ): the cell never paints outside its page,
/// the crop of the last column and of the last row owns the edge
/// alone. Pure, the test suite walks it.
Rect cellRectOf(int col, int row, Size page) {
  final r = Rect.fromLTWH(col * kVisibleCellW, row * kVisibleCellH,
      kVisibleCellW, kVisibleCellH);
  final pageRect = Rect.fromLTWH(0, 0, page.width, page.height);
  if (!r.overlaps(pageRect)) return Rect.zero;
  return r.intersect(pageRect);
}

/// The display-point crop of one logical rect of the page box (
/// lot 609 ): the box owns pt x [scale] logical pixels, the worker
/// maps the rect back into the display points of the page, the
/// null of a degenerate rect never walks the ask. Pure, the test
/// suite walks it.
List<double>? cropPtsOf(Rect logical, double scale) {
  if (logical.isEmpty || scale <= 0) return null;
  return <double>[
    logical.left / scale,
    logical.top / scale,
    logical.width / scale,
    logical.height / scale,
  ];
}

/* lot 609: one cell of the visible grid. The image owns the
   decoded pixels of the BGRA answer ( dart:ui, disposed with the
   eviction ), the bytes feed the budget of the machine, a failed
   ask keeps its seat blank until the window moves again. */
class _VisibleCell {
  _VisibleCell({required this.onStage});

  /// The decoded pixels of the answer, null until the flight lands.
  ui.Image? image;

  /// The bytes of the BGRA answer, the budget of the eviction.
  int bytes = 0;

  /// True when the last reconcile refused the ask ( a dead worker,
  /// a refused crop ): the seat stays blank, the next move asks
  /// again.
  bool failed = false;

  /// True while the cell sits inside the visible rect itself: the
  /// budget never evicts it, the margin alone trims.
  bool onStage;
}

class VisiblePage extends StatefulWidget {
  const VisiblePage({
    super.key,
    required this.client,
    required this.path,
    required this.page,
    required this.scale,
    required this.pageSize,
    required this.visible,
    this.byteBudget = 96 * 1024 * 1024,
    this.pri = 0,
  });

  final PdfRenderClient client;
  final String path;
  final int page;

  /// The logical scale of the page box ( 1.2 x zoom ): one PDF
  /// point owns [scale] logical pixels, the ask multiplies it by
  /// the dpr of the window ( the lot 608 road, ADR 0016 ) and
  /// every cell paints its pixels one to one on the physical grid.
  final double scale;

  /// The size of the page in PDF points [ width, height ].
  final List<double> pageSize;

  /// The page-local visible rect of every page on stage, in
  /// logical pixels: the viewer publishes the map ( the screen
  /// hands it here ), every widget of a page listens and walks its
  /// own reconcile. Null or an absent page keeps the cells of the
  /// last known window.
  final ValueListenable<Map<int, Rect>?> visible;

  /// The byte budget of the raw cells ( the budget of the tile
  /// cache of the machine ): the eviction trigger of the MARGIN,
  /// the cells the window shows stay whatever the budget says.
  final int byteBudget;

  /// The priority of the visible cells in the pool ( lot 429 ):
  /// the margin rides one step behind.
  final int pri;

  @override
  State<VisiblePage> createState() => _VisiblePageState();
}

class _VisiblePageState extends State<VisiblePage> {
  final Map<(int, int), _VisibleCell> _cells = {};

  /* lot 452 style: the design log carries the file name only */
  String get _name => widget.path.split(RegExp(r'[\\/]')).last;

  /* lot 608: the dpr the standing asks walked. The dependency on
     the MediaQuery of dprOf fires didChangeDependencies when the
     window changes monitor, the cells leave and the reconcile asks
     the grid at the new density at once. */
  double? _askedDpr;

  /* the honest empty state: the spinner while no cell of the
     page landed yet, the broken icon when every ask of the window
     died ( a dead pool, a refused channel ): the build reads the
     cells themselves, no shadow flag */

  Size get _box => Size(widget.pageSize[0] * widget.scale,
      widget.pageSize[1] * widget.scale);

  @override
  void initState() {
    super.initState();
    widget.visible.addListener(_reconcile);
    /* Lot 614: the first reconcile walks AFTER the first frame.
       The ask of a cell reads the dpr of the window through the
       inherited MediaQuery: inside initState the read throws (
       an illegal dependency ), the ask died in silence and its
       seat stayed blank for the whole life of the widget ( the
       white tiles of the zoom, the white first page of a switch
       of document ). The post-frame callback runs once the
       element mounted: the map may already hold the rect of
       this page, the viewer publishes the map of the window in
       its own post-frame ( the parent registers first, the
       children run after ), the cells ask right after the
       first paint, at the density of the window. */
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reconcile(notify: false);
    });
  }

  @override
  void didUpdateWidget(covariant VisiblePage old) {
    super.didUpdateWidget(old);
    if (!identical(old.visible, widget.visible)) {
      old.visible.removeListener(_reconcile);
      widget.visible.addListener(_reconcile);
    }
    if (old.path != widget.path ||
        old.page != widget.page ||
        old.scale != widget.scale) {
      _dropAll();
      _reconcile();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    /* lot 608: a change of the dpr of the window ( the move to a
       monitor of another density ) resets the grid: the cells of
       the old density never paint the new grid. */
    if (_askedDpr != null && dprOf(context) != _askedDpr) {
      _dropAll();
      _reconcile();
    }
  }

  @override
  void dispose() {
    widget.visible.removeListener(_reconcile);
    _dropAll();
    super.dispose();
  }

  void _dropAll() {
    for (final c in _cells.values) {
      c.image?.dispose();
    }
    _cells.clear();
  }

  /* lot 609: the reconcile of the window. The cells outside the
     grown window leave at once ( the memory follows the window ),
     the bytes of the margin trim under the budget of the machine
     ( the budget stays the eviction trigger, ADR 0017 ), the
     missing cells start their flight at the priority of the
     stage. */
  void _reconcile({bool notify = true}) {
    final box = _box;
    final rect = widget.visible.value?[widget.page];
    final needed =
        rect == null ? const <(int, int)>{} : visibleCellsOf(rect, box);
    var changed = false;
    /* the eviction: a cell outside the needed set leaves, its
       image dies with it */
    final gone = _cells.keys.where((k) => !needed.contains(k)).toList();
    for (final k in gone) {
      _cells.remove(k)?.image?.dispose();
      changed = true;
    }
    /* the budget: the bytes of the MARGIN walk under the budget,
       the oldest ask leaves first, the cells on stage stay */
    var held = 0;
    for (final c in _cells.values) {
      held += c.bytes;
    }
    if (held > widget.byteBudget) {
      final margin = <(int, int), _VisibleCell>{};
      _cells.forEach((k, c) {
        if (!c.onStage) margin[k] = c;
      });
      for (final k in margin.keys) {
        if (held <= widget.byteBudget) break;
        final c = _cells.remove(k);
        held -= c?.bytes ?? 0;
        c?.image?.dispose();
        changed = true;
      }
    }
    /* the asks: every needed cell keeps its seat, the missing ones
       start their flight, the cells inside the visible rect ride
       at the priority of the stage, the margin one step behind */
    for (final k in needed) {
      final r = cellRectOf(k.$1, k.$2, box);
      if (r.isEmpty) continue;
      final onStage = rect != null && r.overlaps(rect);
      final existing = _cells[k];
      if (existing != null) {
        existing.onStage = onStage;
        continue;
      }
      _cells[k] = _VisibleCell(onStage: onStage);
      changed = true;
      unawaited(_askCell(k, r, onStage));
    }
    if (changed && notify && mounted) {
      setState(() {});
    }
  }

  Future<void> _askCell((int, int) k, Rect r, bool onStage) async {
    /* Lot 614: the density reads an inherited widget: the read
       never dies in silence again ( the lot 609 road lost whole
       tiles to a throw nobody logged ), a failed read keeps its
       seat marked, the broken icon tells the window and the
       design log says it. */
    final double dpr;
    try {
      dpr = dprOf(context);
    } catch (e) {
      final seat = _cells[k];
      if (seat != null) seat.failed = true;
      pdfViewLog('visible error $_name page=${widget.page} '
          'cell=${k.$1},${k.$2} error=$e');
      if (mounted) setState(() {});
      return;
    }
    _askedDpr = dpr;
    final phys = widget.scale * dpr;
    final crop = cropPtsOf(r, widget.scale);
    if (crop == null) return;
    /* lot 452 style: the ask line walks the design log with the
       seat, the zoom, the physical ask, the dpr and the crop, the
       measure of the lot reads the raw road at once */
    pdfViewLog('visible ask $_name page=${widget.page} '
        'cell=${k.$1},${k.$2} zoom=${widget.scale} '
        'phys=${phys.toStringAsFixed(3)} dpr=${dpr.toStringAsFixed(2)} '
        'crop=${crop.map((v) => v.toStringAsFixed(1)).join(',')}');
    final t = await widget.client.renderRaw(widget.path, widget.page,
        phys, crop: crop, annotations: false,
        pri: onStage ? widget.pri : widget.pri + 1);
    if (!mounted) return;
    final cell = _cells[k];
    if (cell == null || cell.image != null) return;
    if (t == null) {
      cell.failed = true;
      pdfViewLog('visible refused $_name page=${widget.page} '
          'cell=${k.$1},${k.$2}');
      if (mounted) setState(() {});
      return;
    }
    /* Lot 615: the tripwire of the honest seat: the ask walks the
       physical scale of the window, a bitmap that lands smaller
       than its seat says so in the design log ( a wall that
       came back, a clamp nobody announced ), the seat paints
       the raster it owns. */
    final wantW = (r.width * dpr).round();
    final wantH = (r.height * dpr).round();
    if (t.width < wantW - 2 || t.height < wantH - 2) {
      pdfViewLog('visible short $_name page=${widget.page} '
          'cell=${k.$1},${k.$2} want=${wantW}x$wantH '
          'px=${t.width}x${t.height}');
    }
    final image = await _decode(t);
    if (!mounted) {
      image.dispose();
      return;
    }
    final live = _cells[k];
    if (live == null || live.image != null) {
      image.dispose();
      return;
    }
    live.image = image;
    live.bytes = t.pixels.length;
    pdfViewLog('visible done $_name page=${widget.page} '
        'cell=${k.$1},${k.$2} bytes=${t.pixels.length} '
        'px=${t.width}x${t.height}');
    if (mounted) setState(() {});
  }

  /* lot 609: the BGRA buffer of the worker lifts into a dart:ui
     image: no encode ever rode the raw road, the descriptor owns
     the pixels, the decode walks the gpu, the cell paints them
     one to one. */
  Future<ui.Image> _decode(PdfRawTile t) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(t.pixels);
    final descriptor = ui.ImageDescriptor.raw(buffer,
        width: t.width, height: t.height,
        pixelFormat: ui.PixelFormat.bgra8888);
    final codec = await descriptor.instantiateCodec();
    final frame = await codec.getNextFrame();
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
    return frame.image;
  }

  @override
  Widget build(BuildContext context) {
    final box = _box;
    final tiles = <Widget>[];
    var failed = 0;
    var landed = 0;
    for (final e in _cells.entries) {
      final image = e.value.image;
      if (image == null) {
        if (e.value.failed) failed++;
        continue;
      }
      landed++;
      final r = cellRectOf(e.key.$1, e.key.$2, box);
      tiles.add(Positioned(
        left: r.left,
        top: r.top,
        width: r.width,
        height: r.height,
        /* lot 451 road: the bitmap fills its box, the tight
           constraints of the seat stretch the pixels of the crop
           one to one on the physical grid */
        child: RawImage(image: image),
      ));
    }
    return Stack(children: [
      /* the seat of the page: the stack owns the exact box, the
         cells position inside it */
      SizedBox(width: box.width, height: box.height),
      ...tiles,
      if (landed == 0 && failed == 0)
        /* lot 423: the wheel of the mockup, one gabarit */
        const Center(child: MockSpinner(size: 24))
      else if (landed == 0 && _cells.isNotEmpty && failed > 0)
        const Center(child: Icon(Icons.broken_image)),
    ]);
  }
}

class RenderedPage extends StatefulWidget {
  const RenderedPage({
    super.key,
    required this.client,
    required this.path,
    required this.page,
    required this.scale,
    required this.cache,
    this.pageSize,
    this.pri = 0,
  });

  final PdfRenderClient client;
  final String path;
  final int page;
  final double scale;
  final TileLru cache;

  /// Lot 609: the size of the page in PDF points [ width, height ],
  /// null keeps the raw scale of the ask. The whole-page JPEG road
  /// of the rail and of the print dialog owns its fit: a giant
  /// page asks the scale that fits its own pixel budget (
  /// overviewScaleOf of the machine profile ), never the scale of
  /// the box alone.
  final List<double>? pageSize;

  /// The priority of the render in the pool ( lot 429 ): 0 is the
  /// page on stage, 1 its neighbours, 2 the rail and the print
  /// dialog, which render behind the stage.
  final int pri;

  @override
  State<RenderedPage> createState() => _RenderedPageState();
}

class _RenderedPageState extends State<RenderedPage> {
  Future<Uint8List?>? _future;

  /* lot 451: the decoded bitmap of the page as it stands in the
     image cache. At 370 % one page decodes to ~40 MB in the UI
     isolate: when the zoom walks, the bitmap of the previous zoom
     leaves the cache AT ONCE instead of waiting for the LRU budget */
  MemoryImage? _provider;

  /* lot 608: the dpr the standing ask walked. The dependency on
     the MediaQuery of dprOf fires didChangeDependencies when the
     window changes monitor, the ask walks the new density at
     once ( the keys differ, the caches hold both, the byte
     budget ages the old one out ). */
  double? _askedDpr;

  /* lot 452: the design log carries the file name only, never the
     folder of the user */
  String get _name => widget.path.split(RegExp(r'[\\/]')).last;

  void _evictProvider() {
    final p = _provider;
    _provider = null;
    if (p != null) {
      PaintingBinding.instance.imageCache.evict(p);
      /* lot 452: the design log reads the eviction and the budget of
         the image cache left behind */
      final cache = PaintingBinding.instance.imageCache;
      pdfViewLog('render evict $_name page=${widget.page} '
          'scale=${widget.scale} cache=${cache.currentSizeBytes}/'
          '${cache.maximumSizeBytes}B');
    }
  }

  @override
  void didUpdateWidget(covariant RenderedPage old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path ||
        old.page != widget.page ||
        old.scale != widget.scale) {
      _evictProvider();
      _future = null;
    }
  }

  /* lot 608: a change of the dpr of the window ( the move to a
     monitor of another density ) resets the ask: the bitmap of
     the old density never paints the new grid. */
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_askedDpr != null && dprOf(context) != _askedDpr) {
      _evictProvider();
      _future = null;
    }
  }

  @override
  void dispose() {
    _evictProvider();
    super.dispose();
  }

  Future<Uint8List?> _load() {
    final dpr = dprOf(context);
    _askedDpr = dpr;
    /* lot 608: the ask walks the physical resolution of the window,
       zoom x dpr: the box of the page owns page x zoom logical
       points, the screen paints page x zoom x dpr physical pixels,
       the bitmap lands one pixel of ink per pixel of screen.
       Lot 609: the whole-page road owns its fit: a giant page asks
       the scale that fits its own pixel budget, an adjustment
       CHOSEN by this caller, never a ceiling of the protocol. */
    final phys = widget.scale * dpr;
    final fit = widget.pageSize == null
        ? phys
        : overviewScaleOf(widget.pageSize![0], widget.pageSize![1],
            phys, kOverviewTilePixels);
    final key = tileCacheKey(widget.path, widget.page, widget.scale, dpr);
    final hit = widget.cache.get(key);
    if (hit != null) return Future.value(hit);
    /* lot 452: the design log walks the render asks and their bytes.
       Lot 607: the DPR of the window rides the ask line, the regime
       of the window reads at once when a bug report walks.
       Lot 608: the zoom and the physical ask read together, the
       density of the answer follows at once. Lot 609: the fit of the
       overview reads its own field, a giant page never hides its
       adjustment again. */
    pdfViewLog('render ask $_name page=${widget.page} '
        'zoom=${widget.scale} phys=${phys.toStringAsFixed(3)} '
        'fit=${fit.toStringAsFixed(3)} '
        'pri=${widget.pri} dpr=${dpr.toStringAsFixed(2)}');
    return widget.client
        .renderJpeg(widget.path, widget.page, fit,
            annotations: false, pri: widget.pri)
        .then((j) {
      if (j != null) widget.cache.put(key, j);
      pdfViewLog('render done $_name page=${widget.page} '
          'zoom=${widget.scale} phys=${phys.toStringAsFixed(3)} '
          'bytes=${j?.length ?? 0} dpr=${dpr.toStringAsFixed(2)}');
      return j;
    });
  }

  @override
  Widget build(BuildContext context) {
    _future ??= _load();
    return FutureBuilder<Uint8List?>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          /* lot 423: the wheel of the mockup, one gabarit */
          return const Center(child: MockSpinner(size: 24));
        }
        final j = snap.data;
        if (j == null) {
          return const Center(child: Icon(Icons.broken_image));
        }
        /* lot 451: the provider is kept so the bitmap of a replaced
           tile leaves the image cache at once ( see _evictProvider ) */
        final old = _provider;
        final prov = MemoryImage(j);
        _provider = prov;
        if (old != null && !identical(old.bytes, j)) {
          PaintingBinding.instance.imageCache.evict(old);
          /* lot 452: the bitmap of the previous zoom leaves the cache
             at once, the design log reads it */
          pdfViewLog('render evict-old $_name page=${widget.page} '
              'scale=${widget.scale} bytes=${j.length}');
        }
        return Image(image: prov, fit: BoxFit.fill, gaplessPlayback: true);
      },
    );
  }
}
