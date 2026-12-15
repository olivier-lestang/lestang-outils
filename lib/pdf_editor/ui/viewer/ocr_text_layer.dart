/* Lot 400: the selectable text of the OCR over the page bitmap.
   The recognition reads its words with their boxes, the viewer
   walks them where the page printed them: every word rides a
   transparent text at the scale of the page, the selection of
   the reader sweeps the words of the page itself and the copy
   answers the text at its place. Lot 401: the layer rides ABOVE
   the marks overlay behind a gate that claims the boxes of the
   words alone: the stack of the page stops at the first child
   that claims, the translucent gestures of the marks would
   starve a layer riding below, the blank of the page and the
   boxes of the marks keep answering the marks overlay.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show BoxHitTestResult, RenderProxyBox, SelectedContent;

import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart'
    show PageOcrWord, ocrLayerPositions, ocrLayerStrings;

/// The invisible selectable words of one page.
class OcrTextLayer extends StatelessWidget {
  const OcrTextLayer({
    super.key,
    required this.words,
    required this.pdfW,
    required this.pdfH,
    this.marks = const [],
    this.onSelectionChanged,
  });

  /// The OCR words of the page, their boxes in points.
  final List<PageOcrWord> words;

  /// The width of the page in points.
  final double pdfW;

  /// The height of the page in points.
  final double pdfH;

  /// Lot 401: the boxes of the marks of the page, in points: a
  /// word under a mark answers the mark, the reader moves its
  /// objects before it sweeps their text.
  final List<Rect> marks;

  /// Lot 401: the content the reader swept over the words of the
  /// page, the tests of the layer walk it.
  final ValueChanged<SelectedContent?>? onSelectionChanged;

  @override
  Widget build(BuildContext context) {
    if (words.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, c) {
      final placed =
          ocrLayerPositions(words, c.maxWidth, c.maxHeight, pdfW, pdfH);
      if (placed.isEmpty) return const SizedBox.shrink();
      final sx = c.maxWidth / pdfW;
      final sy = c.maxHeight / pdfH;
      /* lot 423: the text of every span, its separator included */
      final texts = ocrLayerStrings(placed);
      /* lot 401: the gate claims the boxes of the words, the
         boxes of the marks ( padded for their grab handles )
         answer the marks overlay riding below */
      return _WordHitGate(
        rects: [
          for (final p in placed)
            Rect.fromLTWH(p.left, p.top, p.width, p.height),
        ],
        blocked: [
          for (final m in marks)
            Rect.fromLTWH(m.left * sx - 8, m.top * sy - 8,
                m.width * sx + 16, m.height * sy + 16),
        ],
        /* the words ride the reading order of the recognition, the
           selection follows the flow of the page. Lot 423: every
           span carries its own separator ( a space, or a newline
           at the end of a line ), the sweep of the reader
           concatenates the paragraphs without inventing one, and
           the copied page answers the spaces and the lines of the
           print. The separator rides inside the clipped box, it
           never widens the layout. */
        child: SelectionArea(
          onSelectionChanged: onSelectionChanged,
          child: Stack(
            children: [
              for (var i = 0; i < placed.length; i++)
                Positioned(
                  left: placed[i].left,
                  top: placed[i].top,
                  width: placed[i].width,
                  height: placed[i].height,
                  child: Text(
                    texts[i],
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.clip,
                    style: TextStyle(
                      fontSize: placed[i].fontSize,
                      height: 1.0,
                      color: Colors.transparent,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }
}

/* Lot 401: the stack of the page stops at the first child that
   claims the hit: the translucent detector of the marks overlay
   claims the whole page, a layer riding under it never sees the
   pointer. The gate rides above the marks but answers the child
   only inside a box of a word that no mark covers: the drag that
   starts on a word sweeps the text, the blank and the marks keep
   answering the marks overlay. */
class _WordHitGate extends SingleChildRenderObjectWidget {
  const _WordHitGate({
    required this.rects,
    required this.blocked,
    super.child,
  });

  /// The boxes of the words, in the coordinates of the layer.
  final List<Rect> rects;

  /// The boxes ( padded ) the marks own, the words under them
  /// answer the marks overlay.
  final List<Rect> blocked;

  @override
  _RenderWordHitGate createRenderObject(BuildContext context) =>
      _RenderWordHitGate(rects, blocked);

  @override
  void updateRenderObject(
      BuildContext context, covariant _RenderWordHitGate renderObject) {
    renderObject
      ..rects = rects
      ..blocked = blocked;
  }
}

class _RenderWordHitGate extends RenderProxyBox {
  _RenderWordHitGate(this._rects, this._blocked);

  List<Rect> _rects;
  List<Rect> _blocked;

  set rects(List<Rect> value) => _rects = value;

  set blocked(List<Rect> value) => _blocked = value;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    /* the marks answer before the words they cover */
    for (final b in _blocked) {
      if (b.contains(position)) return false;
    }
    for (final r in _rects) {
      if (r.contains(position)) {
        return child.hitTest(result, position: position);
      }
    }
    return false;
  }
}
