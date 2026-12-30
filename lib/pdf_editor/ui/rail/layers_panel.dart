/* Lot 634: the layers panel of the side rail. The list is the
   drawing order of the annotations of the current page, bottom
   first in the model and top first on screen. The panel only
   renders that order and sends the four commands; the store owns
   the reorder and its undo step. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/layer_order.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// The annotations of one page, with their stable uids and the four
/// reordering commands. No PDF or worker call lives here.
class LayersPanel extends StatelessWidget {
  const LayersPanel({
    super.key,
    required this.translator,
    required this.dark,
    required this.marks,
    required this.selectedUid,
    required this.onSelect,
    required this.onMove,
  });

  final Translator translator;
  final bool dark;

  /// Bottom first, exactly like MarksStore.ofPage.
  final List<PdfMarkModel> marks;
  final int? selectedUid;
  final ValueChanged<int> onSelect;
  final ValueChanged<LayerMove> onMove;

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(dark);
    final t = translator;
    final selected = selectedUid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _command(Icons.vertical_align_top, 'pdf-layers-front',
                  LayerMove.front, selected != null, p),
              _command(Icons.arrow_upward, 'pdf-layers-forward',
                  LayerMove.forward, selected != null, p),
              _command(Icons.arrow_downward, 'pdf-layers-backward',
                  LayerMove.backward, selected != null, p),
              _command(Icons.vertical_align_bottom, 'pdf-layers-back',
                  LayerMove.back, selected != null, p),
            ],
          ),
        ),
        Divider(height: 1, color: p.border),
        Expanded(
          child: marks.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(t('pdf-layers-empty'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.muted)),
                  ),
                )
              : ListView.builder(
                  itemCount: marks.length,
                  itemBuilder: (context, row) {
                    /* Top first on screen; the displayed number is
                       recomputed from the model, never stored. */
                    final index = marks.length - 1 - row;
                    final mark = marks[index];
                    final on = mark.uid == selected;
                    return InkWell(
                      onTap: () => onSelect(mark.uid),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: on ? p.accentSoft : Colors.transparent,
                          border: Border(
                            bottom: BorderSide(color: p.border),
                          ),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 28,
                              child: Text('#${index + 1}',
                                  style: TextStyle(color: p.muted)),
                            ),
                            Icon(Icons.layers_outlined,
                                size: 17, color: on ? p.accent : p.ink),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${t('pdf-layers-layer')} ${index + 1}',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: on ? p.accent : p.ink),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _command(IconData icon, String labelKey, LayerMove move,
      bool enabled, Palette p) {
    return Tooltip(
      message: translator(labelKey),
      child: IconButton(
        icon: Icon(icon, size: 18,
            color: enabled ? p.ink : p.muted.withValues(alpha: .45)),
        onPressed: enabled ? () => onMove(move) : null,
      ),
    );
  }
}
