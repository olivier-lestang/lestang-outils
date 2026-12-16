/* Lot 425: the chevron of the history and its list, right of the
   Undo and of the Redo of the title bar, the gesture of Word and
   of Excel ( the small arrow that opens every step the stack
   holds ).
   Lot 426: the list NAMES its steps. The history of the document
   keeps one wording per state ( page_undo_stack.dart ), the store
   of the marks names every walk it lands ( "Mettre en gras",
   "Saisie de texte", "Coller" ), and the store hands the
   glossary key of the command to the step. The bar translates
   the keys here, so the list reads in the language of the window
   and a walk to another language renames the whole history. A
   step that names nothing keeps the count of the lot 425 (
   "Annuler 3" ), the honest fallback of a walk the engine never
   described. A tap on a row walks the steps of its rank at once,
   the newest first, the way Excel lists them.
   The list rides the scrollbar of the gabarit ( MockScrollbar ),
   never the native bar of the platform: the thumb floats in its
   margin, it does not cut the frame of the popup, the very defect
   Olivier saw on the first attempt.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'package:lestang_outils/shared/mock_scrollbar.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'qat_style.dart';

/// Lot 425: the small chevron that opens the steps of a stack. It
/// wears the height of a quick access button, a narrow seat, and
/// sleeps with its button ( no step, no list ).
class QatChevron extends StatefulWidget {
  const QatChevron({
    super.key,
    required this.palette,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
    this.width = kQatChevronWidth,
  });

  final Palette palette;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;
  final double width;

  @override
  State<QatChevron> createState() => _QatChevronState();
}

class _QatChevronState extends State<QatChevron> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final on = widget.enabled;
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: on ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) {
          if (!_hover) setState(() => _hover = true);
        },
        onExit: (_) {
          if (_hover) setState(() => _hover = false);
        },
        child: SizedBox(
          width: widget.width,
          height: kQatButtonHeight,
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            hoverColor: p.hover,
            highlightColor: p.accent,
            splashColor: Colors.transparent,
            onTap: on
                ? () {
                    pdfViewLog('qat history: ${widget.tooltip}');
                    widget.onTap();
                  }
                : null,
            child: DecoratedBox(
              /* the wash of a sleeping button, like its neighbour */
              decoration: BoxDecoration(
                color: !on && _hover ? p.hover : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                child: Icon(Icons.arrow_drop_down,
                    size: 17, color: on ? p.text2 : p.muted),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the list of the steps of a stack under [anchor]. [rows]
/// holds the wording of the steps, the NEWEST first; a row that
/// names nothing falls back to [fallback] and the rank of its
/// step ( "Annuler 3" ). The answer walks through [onPick] with
/// the number of steps the user asked for ( 1 for the last one,
/// [rows].length for all of them ).
Future<void> showQatHistoryMenu({
  required BuildContext context,
  required GlobalKey anchor,
  required Palette palette,
  required bool dark,
  required String fallback,
  required List<String> rows,
  required ValueChanged<int> onPick,
}) async {
  final steps = rows.length;
  if (steps < 1) return;
  final box = anchor.currentContext?.findRenderObject() as RenderBox?;
  if (box == null || !box.hasSize) return;
  final origin = box.localToGlobal(Offset.zero);
  final media = MediaQuery.of(context);
  final height = (steps * kQatHistoryRow + 8)
      .clamp(0.0, kQatHistoryMaxHeight)
      .toDouble();
  var left = origin.dx + box.size.width - kQatHistoryWidth;
  final maxLeft = media.size.width - kQatHistoryWidth - 8;
  if (left > maxLeft) left = maxLeft;
  if (left < 8) left = 8;
  var top = origin.dy + box.size.height + 2;
  if (top + height + 8 > media.size.height) top = origin.dy - height - 6;
  if (top < 8) top = 8;
  final picked = await showGeneralDialog<int>(
    context: context,
    barrierDismissible: true,
    barrierLabel: fallback,
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 90),
    pageBuilder: (ctx, _, _) => Stack(children: [
      Positioned(
        left: left,
        top: top,
        width: kQatHistoryWidth,
        height: height,
        child: _QatHistoryPanel(
          palette: palette,
          dark: dark,
          fallback: fallback,
          rows: rows,
        ),
      ),
    ]),
    transitionBuilder: (ctx, anim, _, child) =>
        FadeTransition(opacity: anim, child: child),
  );
  if (picked != null) onPick(picked);
}

/// The panel of the list: the frame of the gabarit, the rows, the
/// scrollbar of the gabarit.
class _QatHistoryPanel extends StatefulWidget {
  const _QatHistoryPanel({
    required this.palette,
    required this.dark,
    required this.fallback,
    required this.rows,
  });

  final Palette palette;
  final bool dark;

  /// The word of the button ( "Annuler", "Rétablir" ), the
  /// fallback of a step that names nothing.
  final String fallback;

  /// The wording of the steps, the newest first.
  final List<String> rows;

  @override
  State<_QatHistoryPanel> createState() => _QatHistoryPanelState();
}

class _QatHistoryPanelState extends State<_QatHistoryPanel> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: p.chrome,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: p.borderStrong),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1F000000),
                blurRadius: 14,
                offset: Offset(0, 6)),
          ],
        ),
        child: MockScrollbar(
          controller: _scroll,
          dark: widget.dark,
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemExtent: kQatHistoryRow,
            itemCount: widget.rows.length,
            itemBuilder: (ctx, i) => _row(ctx, p, i),
          ),
        ),
      ),
    );
  }

  /* lot 426: one row, the wording of the step or the count of its
     rank, a tap walks the steps of that rank at once */
  Widget _row(BuildContext ctx, Palette p, int i) {
    final n = i + 1;
    final label = i < widget.rows.length ? widget.rows[i] : '';
    final words = label.isEmpty ? '${widget.fallback} $n' : label;
    return InkWell(
      onTap: () => Navigator.of(ctx).pop(n),
      hoverColor: p.hover,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            words,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: p.text),
          ),
        ),
      ),
    );
  }
}
