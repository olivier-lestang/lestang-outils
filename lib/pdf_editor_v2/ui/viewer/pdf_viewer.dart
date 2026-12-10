/* Lot 285: the page area of the editor window, the mockup's viewer:
   the empty state when no document is open, otherwise the pages of
   the active document in one of the three layout modes ( single,
   two pages, continuous scroll ). Every page lives in a box whose
   size follows the zoom of the status bar; the screen hands the
   rendered page widget through [pageOf].
   Lot 292: the empty state carries the identity of the mockup, the
   editor glyph of the title bar on the accent red of the ribbon,
   not the generic Material PDF page of the old editor.
   Lot 296: the visible scrollbars never lean on the shared
   PrimaryScrollController ( the rail and the viewer both hold a
   scroll zone and the Scrollbar asserts on more than one
   position ): every scroll zone owns its controller here.
   SPDX-License-Identifier: MIT. */

import 'dart:ui' show PointerPanZoomUpdateEvent;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import '../editor_style.dart';

/// Lot 356: the focal correction of one zoom step ( pure, the
/// tests walk it ): the point at [focal] inside the viewport
/// stays put on screen when the travel zooms by [factor].
double pinchOffset(double offset, double focal, double factor,
    double min, double max) {
  final v = (offset + focal) * factor - focal;
  if (v < min) return min;
  if (v > max) return max;
  return v;
}

/// The base width of an A4 page at zoom 100 %.
const double kPageBaseWidth = 595.0 * 1.2;

/// The base height of an A4 page at zoom 100 %.
const double kPageBaseHeight = 842.0 * 1.2;

/// The page area of the workspace.
class PdfViewer extends StatefulWidget {
  const PdfViewer({
    super.key,
    required this.translator,
    required this.dark,
    required this.layout,
    required this.zoomPercent,
    required this.pageCount,
    required this.currentPage,
    required this.onPage,
    required this.pageOf,
    required this.onOpen,
    this.pageSizeOf,
    this.onPinch,
  });

  final Translator translator;
  final bool dark;
  final int layout;
  final double zoomPercent;
  final int pageCount;
  final int currentPage;
  final ValueChanged<int> onPage;
  final Widget Function(int page) pageOf;
  final VoidCallback onOpen;

  /// The size of a 1-based page in PDF points [ width, height ],
  /// null when the screen has none ( the A4 box answers there ).
  final List<double> Function(int page)? pageSizeOf;
  /// Lot 356: one step of the trackpad pinch zoom ( the factor of
  /// THIS update alone, 1.05 answers +5 % ). The events arrive
  /// CONTINUOUSLY while the fingers travel, the hook fires on
  /// every update, the stage never waits for the release.
  final void Function(double factor)? onPinch;

  @override
  State<PdfViewer> createState() => _PdfViewerState();
}

class _PdfViewerState extends State<PdfViewer> {
  /* lot 296: the vertical controller serves the continuous list and
     the single page column ( they never live together ), the
     horizontal one serves the side travel of the single mode */
  final _vertical = ScrollController();
  final _horizontal = ScrollController();

  /* lot 356: the scale of the pointer pan zoom events counts
     from the START of the gesture, this holds the last one
     seen: the factor of one update answers the travel since
     the previous one */
  double _pinchLast = 1.0;

  @override
  void dispose() {
    _vertical.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  /* lot 356: one update of the trackpad pinch. The factor rides
     the zoom hook of the screen, the scroll offsets follow the
     focal point: the page under the fingers stays put on
     screen, the pan of the trackpad keeps travelling with it */
  void _onPanZoom(PointerPanZoomUpdateEvent e) {
    final factor = e.scale / _pinchLast;
    _pinchLast = e.scale;
    if ((factor - 1.0).abs() < 0.001) return;
    widget.onPinch?.call(factor);
    if (_vertical.hasClients) {
      final pos = _vertical.position;
      final focal =
          e.localPosition.dy.clamp(0.0, pos.viewportDimension);
      final zoomed = pinchOffset(
          _vertical.offset, focal, factor, 0.0, double.maxFinite);
      _vertical.jumpTo(pinchOffset(
          zoomed - e.localPanDelta.dy, 0.0, 1.0,
          pos.minScrollExtent, pos.maxScrollExtent));
    }
    if (_horizontal.hasClients) {
      final pos = _horizontal.position;
      final focal =
          e.localPosition.dx.clamp(0.0, pos.viewportDimension);
      _horizontal.jumpTo(pinchOffset(
          _horizontal.offset, focal, factor,
          pos.minScrollExtent, pos.maxScrollExtent));
    }
  }

  /* lot 298: the thumbnail tiles, the page field of the status bar
     and the outline rows all walk goToPage, but the continuous list
     never listened to the page number: the reveal brings the asked
     page into view. A page already on screen stays where it is, so
     the tap of a visible page keeps the list quiet */
  @override
  void didUpdateWidget(PdfViewer old) {
    super.didUpdateWidget(old);
    if (widget.layout == 2 &&
        widget.currentPage != old.currentPage &&
        widget.pageCount > 0 &&
        _vertical.hasClients) {
      _revealPage(widget.currentPage);
    }
  }

  /// The size of a 1-based page in PDF points, the A4 box when the
  /// document has none ( lot 293 ).
  List<double> _boxOf(int page) {
    final size = widget.pageSizeOf?.call(page);
    if (size != null && size.length >= 2 && size[0] > 0 && size[1] > 0) {
      return size;
    }
    return [595.0, 842.0];
  }

  /// The height of one tile of the continuous list: the page box
  /// scaled, plus its bottom margin.
  double _tileH(int page, double scale) =>
      _boxOf(page)[1] * 1.2 * scale + 16;

  void _revealPage(int page) {
    final scale = widget.zoomPercent / 100.0;
    var top = 16.0; /* the top padding of the list */
    for (var p = 1; p < page; p++) {
      top += _tileH(p, scale);
    }
    final pos = _vertical.position;
    final bottom = top + _tileH(page, scale);
    if (top >= pos.pixels && bottom <= pos.pixels + pos.viewportDimension) {
      return; /* the page already sits on screen */
    }
    _vertical.animateTo(top.clamp(0.0, pos.maxScrollExtent),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final pages = _buildBody(context);
    /* lot 356: the trackpad pinch zooms the stage while pages
       sit under the fingers; the empty stage has nothing to
       zoom */
    if (widget.onPinch == null || widget.pageCount <= 0) {
      return pages;
    }
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerPanZoomStart: (e) => _pinchLast = 1.0,
      onPointerPanZoomUpdate: _onPanZoom,
      child: pages,
    );
  }

  Widget _buildBody(BuildContext context) {
    final p = editorPalette(widget.dark);
    final t = widget.translator;
    if (widget.pageCount <= 0) {
      return ColoredBox(
        color: p.canvas,
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SvgPicture.asset('assets/icon/app-icon-editor.svg',
                width: 44, height: 44),
            const SizedBox(height: 12),
            Text(t('pdf-v2-empty-title'),
                style: ts(kFsTitle, color: p.text)),
            const SizedBox(height: 6),
            Text(t('pdf-v2-empty-text'),
                style: ts(kFsBody, color: p.text2)),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: widget.onOpen,
              style: FilledButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.folder_open, size: 16),
              label: Text(t('pdf-v2-empty-button')),
            ),
          ]),
        ),
      );
    }
    final scale = widget.zoomPercent / 100.0;

    if (widget.layout == 2) {
      /* lot 295: the scrollbars stay visible, the mockup and the
         classic readers never hide them */
      return ColoredBox(
        color: p.canvas,
        child: Scrollbar(
          controller: _vertical,
          thumbVisibility: true,
          child: ListView.builder(
            controller: _vertical,
            padding: const EdgeInsets.symmetric(vertical: 16),
            itemCount: widget.pageCount,
            itemBuilder: (context, i) {
              final page = i + 1;
              final box = _boxOf(page);
              return Center(
                child: GestureDetector(
                  onTap: () => widget.onPage(page),
                  child: Container(
                    width: box[0] * 1.2 * scale,
                    height: box[1] * 1.2 * scale,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.35),
                            blurRadius: 6,
                            offset: const Offset(0, 2)),
                      ],
                    ),
                    child: ClipRect(child: widget.pageOf(page)),
                  ),
                ),
              );
            },
          ),
        ),
      );
    }
    final pages = widget.layout == 1
        ? [widget.currentPage, widget.currentPage + 1]
        : [widget.currentPage];
    return ColoredBox(
      color: p.canvas,
      child: Scrollbar(
        controller: _horizontal,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _horizontal,
          scrollDirection: Axis.horizontal,
          child: Scrollbar(
            controller: _vertical,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _vertical,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final page in pages)
                      if (page <= widget.pageCount)
                        GestureDetector(
                          onTap: () => widget.onPage(page),
                          child: () {
                            final box = _boxOf(page);
                            return Container(
                              width: box[0] * 1.2 * scale,
                              height: box[1] * 1.2 * scale,
                              margin: const EdgeInsets.only(right: 16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black
                                          .withValues(alpha: 0.35),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2)),
                                ],
                              ),
                              child: ClipRect(child: widget.pageOf(page)),
                            );
                          }(),
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
