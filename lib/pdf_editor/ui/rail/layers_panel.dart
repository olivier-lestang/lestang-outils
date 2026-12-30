/* Lot 636: the layers panel of the side rail. The list is the
   drawing order of the annotations of the current page, bottom
   first in the model and top first on screen. The panel renders
   the order and the layer attributes; the store owns every change
   and its undo step. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/layer_order.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// The annotations of one page, with their stable uids, their names,
/// their visibility and lock, and the four reordering commands.
class LayersPanel extends StatelessWidget {
  const LayersPanel({
    super.key,
    required this.translator,
    required this.dark,
    required this.marks,
    required this.selectedUid,
    required this.onSelect,
    required this.onMove,
    required this.onRename,
    required this.onToggleVisibility,
    required this.onToggleLock,
  });

  final Translator translator;
  final bool dark;

  /// Bottom first, exactly like MarksStore.ofPage.
  final List<PdfMarkModel> marks;
  final int? selectedUid;
  final ValueChanged<int> onSelect;
  final ValueChanged<LayerMove> onMove;
  final void Function(int uid, String name) onRename;
  final ValueChanged<int> onToggleVisibility;
  final ValueChanged<int> onToggleLock;

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(dark);
    final t = translator;
    final selected = selectedUid;
    final selectedMarks = marks.where((m) => m.uid == selected).toList();
    final selectedMark = selectedMarks.isEmpty ? null : selectedMarks.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _command(Icons.vertical_align_top, 'pdf-layers-front',
                  LayerMove.front, selectedMark != null && !selectedMark.locked, p),
              _command(Icons.arrow_upward, 'pdf-layers-forward',
                  LayerMove.forward, selectedMark != null && !selectedMark.locked, p),
              _command(Icons.arrow_downward, 'pdf-layers-backward',
                  LayerMove.backward, selectedMark != null && !selectedMark.locked, p),
              _command(Icons.vertical_align_bottom, 'pdf-layers-back',
                  LayerMove.back, selectedMark != null && !selectedMark.locked, p),
              Tooltip(
                message: t('pdf-layers-rename'),
                child: IconButton(
                  icon: Icon(Icons.edit_outlined, size: 20,
                      color: selectedMark != null && !selectedMark.locked
                          ? p.ink
                          : p.muted.withValues(alpha: .45)),
                  onPressed: selectedMark == null || selectedMark.locked
                      ? null
                      : () => _rename(context, selectedMark),
                ),
              ),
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
                    final name = mark.layerName.isEmpty
                        ? '${t('pdf-layers-layer')} ${index + 1}'
                        : mark.layerName;
                    return InkWell(
                      onTap: () => onSelect(mark.uid),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 4),
                        decoration: BoxDecoration(
                          color: on ? p.accentSoft : Colors.transparent,
                          border: Border(
                            bottom: BorderSide(color: p.border),
                          ),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 24,
                              child: Text('#${index + 1}',
                                  style: TextStyle(color: p.muted)),
                            ),
                            Icon(
                                mark.locked
                                    ? Icons.lock_outline
                                    : Icons.layers_outlined,
                                size: 16,
                                color: on ? p.accent : p.ink),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                name,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: on ? p.accent : p.ink,
                                    decoration: mark.visible
                                        ? null
                                        : TextDecoration.lineThrough),
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                mark.visible
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 16,
                                color: mark.locked ? p.muted : p.ink),
                              tooltip: t(mark.visible
                                  ? 'pdf-layers-hide'
                                  : 'pdf-layers-show'),
                              onPressed: mark.locked
                                  ? null
                                  : () => onToggleVisibility(mark.uid),
                            ),
                            IconButton(
                              icon: Icon(
                                mark.locked
                                    ? Icons.lock_outline
                                    : Icons.lock_open_outlined,
                                size: 16,
                                color: mark.locked ? p.accent : p.ink),
                              tooltip: t(mark.locked
                                  ? 'pdf-thread-unlock'
                                  : 'pdf-thread-lock'),
                              onPressed: () => onToggleLock(mark.uid),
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

  Future<void> _rename(BuildContext context, PdfMarkModel mark) async {
    final controller = TextEditingController(text: mark.layerName);
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(translator('pdf-layers-rename')),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
              labelText: translator('pdf-layers-layer')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(MaterialLocalizations.of(dialogContext)
                .cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text),
            child: Text(MaterialLocalizations.of(dialogContext)
                .okButtonLabel),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name != null) onRename(mark.uid, name);
  }

  Widget _command(IconData icon, String labelKey, LayerMove move,
      bool enabled, Palette p) {
    return Tooltip(
      message: translator(labelKey),
      child: IconButton(
        icon: Icon(icon, size: 20,
            color: enabled ? p.ink : p.muted.withValues(alpha: .45)),
        onPressed: enabled ? () => onMove(move) : null,
      ),
    );
  }
}
