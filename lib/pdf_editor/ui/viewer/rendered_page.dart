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
   page on stage ).
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lestang_outils/render_worker/pdf_render_client.dart'
    show PdfRenderClient;
import 'package:lestang_outils/render_worker/pdf_tile_cache.dart'
    show TileLru;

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

  String get _key => '${widget.path}|${widget.page}|${widget.scale}';

  @override
  void didUpdateWidget(covariant RenderedPage old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path ||
        old.page != widget.page ||
        old.scale != widget.scale) {
      _future = null;
    }
  }

  Future<Uint8List?> _load() {
    final hit = widget.cache.get(_key);
    if (hit != null) return Future.value(hit);
    return widget.client
        .renderJpeg(widget.path, widget.page, widget.scale,
            annotations: false, pri: widget.pri)
        .then((j) {
      if (j != null) widget.cache.put(_key, j);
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
          return const Center(
              child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2)));
        }
        final j = snap.data;
        if (j == null) {
          return const Center(child: Icon(Icons.broken_image));
        }
        return Image.memory(j, fit: BoxFit.fill, gaplessPlayback: true);
      },
    );
  }
}
