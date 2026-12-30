/* Lot 400: the selectable text of the OCR over the page bitmap.
   The recognition reads its words with their boxes, the viewer
   walks them where the page printed them: every word rides a
   transparent text at the scale of the page, the selection of
   the reader sweeps the words of the page itself and the copy
   answers the text at its place. Lot 401 + lot 635: the layer
   rides BELOW the marks overlay. In the plain select tool the
   overlay claims only real marks and their handles, so the gate
   of this layer claims the boxes of the words alone and a blank
   click reaches the text. An armed tool or the inline editor
   ignores the layer. Lot 507: a realigned word rides its affine
   quad and the gate claims the polygon, not the corners of its
   bounding rectangle. Lot 635: a redacted word leaves the
   SelectionArea entirely.
    */

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show BoxHitTestResult, RenderProxyBox, SelectedContent;

import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart'
    show
        PageOcrWord,
        kOcrWordHitPadding,
        ocrLayerFrame,
        ocrLayerPositions,
        ocrLayerReadingOrder,
        ocrLayerStrings,
        ocrQuadContainsPadded;

/// The OCR words that no redaction box touches. The test uses the
/// word bounding box, including an inclined quad: a partially covered
/// word is removed as a whole, never copied in part.
List<PageOcrWord> ocrWordsOutsideRedactions(
    List<PageOcrWord> words, List<Rect> redactions) {
  if (words.isEmpty || redactions.isEmpty) return words;
  return [
    for (final w in words)
      if (!redactions.any((r) =>
          r.width > 0 &&
          r.height > 0 &&
          Rect.fromLTWH(w.x, w.y, w.w, w.h).overlaps(r)))
        w,
  ];
}

/// The invisible selectable words of one page.
class OcrTextLayer extends StatelessWidget {
  const OcrTextLayer({
    super.key,
    required this.words,
    required this.pdfW,
    required this.pdfH,
    this.marks = const [],
    this.redactions = const [],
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

  /// Lot 635: the opaque redaction boxes of the page, in points.
  /// A word touched by one leaves the SelectionArea entirely: the
  /// copied text can never recover what the black box hides.
  final List<Rect> redactions;

  /// Lot 401: the content the reader swept over the words of the
  /// page, the tests of the layer walk it.
  final ValueChanged<SelectedContent?>? onSelectionChanged;

  @override
  Widget build(BuildContext context) {
    final visibleWords = ocrWordsOutsideRedactions(words, redactions);
    if (visibleWords.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, c) {
      final placed = ocrLayerPositions(
          visibleWords, c.maxWidth, c.maxHeight, pdfW, pdfH);
      if (placed.isEmpty) return const SizedBox.shrink();
      final sx = c.maxWidth / pdfW;
      final sy = c.maxHeight / pdfH;
      final order = ocrLayerReadingOrder(placed);
      final ordered = [for (final i in order) placed[i]];
      /* lot 423: the text of every span, its separator included */
      final texts = ocrLayerStrings(ordered);

      Widget tile(int i) {
        final frame = ocrLayerFrame(ordered[i]);
        final visible = texts[i].trim();
        final baseStyle = TextStyle(
          fontSize: frame.fontSize,
          height: 1.0,
          color: Colors.transparent,
        );
        var letterSpacing = 0.0;
        if (visible.length > 1) {
          final painter = TextPainter(
            text: TextSpan(text: visible, style: baseStyle),
            textDirection: TextDirection.ltr,
            textScaler: TextScaler.noScaling,
            maxLines: 1,
          )..layout();
          if (painter.width > 0) {
            letterSpacing =
                (frame.width - painter.width) / (visible.length - 1);
          }
        }
        Widget child = Text(
          texts[i],
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.clip,
          textScaler: TextScaler.noScaling,
          style: baseStyle.copyWith(letterSpacing: letterSpacing),
        );
        if (frame.hasQuad) {
          /* vector_math stores columns: x axis at 0/1, y axis at 4/5. */
          final matrix = Matrix4.identity();
          matrix.storage[0] = frame.xAxisX;
          matrix.storage[1] = frame.xAxisY;
          matrix.storage[4] = frame.yAxisX;
          matrix.storage[5] = frame.yAxisY;
          child = Transform(
            alignment: Alignment.topLeft,
            transform: matrix,
            child: child,
          );
        }
        return Positioned(
          left: frame.left,
          top: frame.top,
          width: frame.width,
          height: frame.height,
          child: child,
        );
      }

      /* lot 401 + lot 635: the gate claims the boxes of the
         words, the boxes of the marks ( padded for their grab
         handles ) keep answering the overlay riding above */
      return _WordHitGate(
        rects: [
          for (final p in ordered)
            Rect.fromLTWH(p.left, p.top, p.width, p.height),
        ],
        quads: [for (final p in ordered) p.quad],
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
              for (var i = 0; i < ordered.length; i++) tile(i),
            ],
          ),
        ),
      );
    });
  }
}

/* Lot 401 + lot 635: the gate answers the child only inside a
   box of a word that no mark covers. The select overlay rides
   above and claims only real marks and handles, so the drag that
   starts on a word sweeps the text while the marks keep their
   pointer. An armed tool ignores this layer. Lot 507: an inclined
   word answers inside its quad alone. */
class _WordHitGate extends SingleChildRenderObjectWidget {
  const _WordHitGate({
    required this.rects,
    required this.quads,
    required this.blocked,
    super.child,
  });

  /// The bounding boxes of the words, in the coordinates of the layer.
  final List<Rect> rects;

  /// The inclined polygons, null for an ordinary rectangular word.
  final List<List<double>?> quads;

  /// The boxes ( padded ) the marks own, the words under them
  /// answer the marks overlay.
  final List<Rect> blocked;

  @override
  _RenderWordHitGate createRenderObject(BuildContext context) =>
      _RenderWordHitGate(rects, quads, blocked);

  @override
  void updateRenderObject(
      BuildContext context, covariant _RenderWordHitGate renderObject) {
    renderObject
      ..rects = rects
      ..quads = quads
      ..blocked = blocked;
  }
}

class _RenderWordHitGate extends RenderProxyBox {
  _RenderWordHitGate(this._rects, this._quads, this._blocked);

  List<Rect> _rects;
  List<List<double>?> _quads;
  List<Rect> _blocked;

  set rects(List<Rect> value) => _rects = value;

  set quads(List<List<double>?> value) => _quads = value;

  set blocked(List<Rect> value) => _blocked = value;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    /* the marks answer before the words they cover */
    for (final b in _blocked) {
      if (b.contains(position)) return false;
    }
    for (var i = 0; i < _rects.length; i++) {
      final quad = i < _quads.length ? _quads[i] : null;
      final rect = _rects[i];
      final inside = quad == null
          ? Rect.fromLTRB(
                  rect.left - kOcrWordHitPadding,
                  rect.top - kOcrWordHitPadding,
                  rect.right + kOcrWordHitPadding,
                  rect.bottom + kOcrWordHitPadding)
              .contains(position)
          : ocrQuadContainsPadded(
              quad, position.dx, position.dy, kOcrWordHitPadding);
      if (inside) {
        return child.hitTest(result, position: position);
      }
    }
    return false;
  }
}

