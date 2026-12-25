/* Lot 336: the rendered page of the editor, moved out of the
   screen ( past 2 500 lines ): the cache answers first, the
   worker renders once per path|page|scale. Lot 329: the view
   asks the page bare ( annotations: false ), the baked
   annotations of the file hide behind the imported marks of the
   store, the rail thumbnails ride the same road while the print
   dialog and the exports keep the annotated pages. Lot 342:
   the cache walks the byte budget LRU of the lot 231 now, the
   page the user left first leaves first, the walk of a long
   document keeps its air. Lot 429: the caller names the
   priority of the render ( the rail rides at pri 2, behind the
   page on stage ). Lot 608: the ask walks the physical
   resolution of the window ( zoom x dpr ) and the key of the
   tile carries the dpr: a 150 % window keeps its pixels one
   to one, a window that changes monitor never serves the
   stale density, the old tiles age out of the byte budget (
   ADR 0016 ).
    */
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/pixel_snap.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'package:lestang_outils/shared/mock_spinner.dart';
import 'package:lestang_outils/render_worker/pdf_render_client.dart'
    show PdfRenderClient;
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

class RenderedPage extends StatefulWidget {
  const RenderedPage({
    super.key,
    required this.client,
    required this.path,
    required this.page,
    required this.scale,
    required this.cache,
    this.pri = 0,
  });

  final PdfRenderClient client;
  final String path;
  final int page;
  final double scale;
  final TileLru cache;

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
       the bitmap lands one pixel of ink per pixel of screen ( the
       machine profile still walks its dpiScale behind the pool, the
       weak machines trade density for air, ADR 0016 ). */
    final phys = widget.scale * dpr;
    final key = tileCacheKey(widget.path, widget.page, widget.scale, dpr);
    final hit = widget.cache.get(key);
    if (hit != null) return Future.value(hit);
    /* lot 452: the design log walks the render asks and their bytes.
       Lot 607: the DPR of the window rides the ask line, the regime
       of the window reads at once when a bug report walks.
       Lot 608: the zoom and the physical ask read together, the
       density of the answer follows at once. */
    pdfViewLog('render ask $_name page=${widget.page} '
        'zoom=${widget.scale} phys=${phys.toStringAsFixed(3)} '
        'pri=${widget.pri} dpr=${dpr.toStringAsFixed(2)}');
    return widget.client
        .renderJpeg(widget.path, widget.page, phys,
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
