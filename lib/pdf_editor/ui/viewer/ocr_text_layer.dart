/* Lot 400: the selectable text of the OCR over the page bitmap.
   The recognition reads its words with their boxes, the viewer
   walks them where the page printed them: every word rides a
   transparent text at the scale of the page, the selection of
   the reader sweeps the words of the page itself and the copy
   answers the text at its place. The layer sits UNDER the marks
   overlay: the translucent gestures of the marks keep their taps
   and their double taps, the drag of a selection walks when no
   tool holds the pan.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SelectedContent;

import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart'
    show PageOcrWord, ocrLayerPositions;

/// The invisible selectable words of one page.
class OcrTextLayer extends StatelessWidget {
  const OcrTextLayer({
    super.key,
    required this.words,
    required this.pdfW,
    required this.pdfH,
    this.onSelectionChanged,
  });

  /// The OCR words of the page, their boxes in points.
  final List<PageOcrWord> words;

  /// The width of the page in points.
  final double pdfW;

  /// The height of the page in points.
  final double pdfH;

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
      /* the words ride the reading order of the recognition, the
         selection follows the flow of the page */
      return SelectionArea(
        onSelectionChanged: onSelectionChanged,
        child: Stack(
          children: [
            for (final p in placed)
              Positioned(
                left: p.left,
                top: p.top,
                width: p.width,
                height: p.height,
                child: Text(
                  p.word.text,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                  style: TextStyle(
                    fontSize: p.fontSize,
                    height: 1.0,
                    color: Colors.transparent,
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }
}
