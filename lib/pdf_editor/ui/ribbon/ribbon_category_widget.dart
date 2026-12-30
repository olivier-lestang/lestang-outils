/* Lot 283: one category of the ribbon strip, in the four modes of
   the mockup: normal ( full buttons, label below ), compact and
   compact2 ( icon squares on two rows ), menu ( a chip that opens
   the full tools in a popup, for the crowded categories ). The
   compaction levels themselves are computed by the pure model.
    */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/pixel_snap.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'ribbon_dispatch.dart';
import 'ribbon_model.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'ribbon_style.dart';
import 'ribbon_tool_button.dart';

/// One category of the strip, [last] drops the right separator.
class RibbonCategoryWidget extends StatelessWidget {
  const RibbonCategoryWidget({
    super.key,
    required this.category,
    required this.mode,
    required this.last,
    required this.translator,
    required this.palette,
    required this.state,
    required this.actions,
    this.keyTips = const <String, String>{},
    this.selectedKeyTipTarget,
  });

  final RibbonCategorySpec category;
  final RibbonCategoryMode mode;
  final bool last;
  final Translator translator;
  final Palette palette;
  final PdfEditorViewState state;
  final PdfEditorActions actions;

  /// Lot 633: command id -> Alt letter, and the arrow-key selection.
  final Map<String, String> keyTips;
  final String? selectedKeyTipTarget;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final label = category.labelKey == null
        ? ''
        : translator(category.labelKey!);
    final content = mode == RibbonCategoryMode.menu
        ? _menuChip(label, p)
        : Column(
            /* lot 436: the title of the category sits at the BOTTOM of its
               group, the way the .grp of the mockup reads it ( a column
               with justify-content: space-between ). The old road stacked
               the title 3 px under the tools, so a group of tall buttons
               carried its title lower than a group of compact squares and
               the strip read a jagged line of titles. The title now reads
               on its own band at the bottom of the group and sits CENTRED
               on it, so every category of the strip answers one horizontal
               alignment ( Olivier read the row of titles as unaligned ). */
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            /* the cross axis stays the default one: the row of the
               ribbon hands its categories an UNBOUNDED width ( the
               width of a category comes from its tools ), and a column
               that stretches its children would ask for an infinite
               one ( the run of lot 436 threw
               "BoxConstraints forces an infinite width" ). The centre
               answers the same alignment without the infinity. */
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              /* lot 436: the tools take the room they need at the TOP
                 of the group ( the space between of the column pushes
                 them there ). No Align around them: an Align under
                 loose constraints expands to the biggest width it is
                 handed, which is the whole strip of the ribbon, so the
                 groups each asked for the full width, the wrap put one
                 group per row and the ribbon grew four rows tall ( the
                 stage of the run of lot 436 lost 340 px ). */
              Flexible(
                fit: FlexFit.loose,
                child: mode == RibbonCategoryMode.normal
                    ? _stackedRow()
                    : _iconGrid(),
              ),
              /* the label reads on a band of its own height, CENTRED in
                 it on both axes: the ink of the words sits on the
                 middle of the band the way the buttons sit on the
                 middle of theirs, and the band of the label closes the
                 group at the same place for every category. The band
                 keeps the width of its words ( widthFactor 1 ): an
                 expanded band would widen the group the same way the
                 Align of the tools did */
              SizedBox(
                height: kRibbonLabelHeight,
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: ts(kFsMicro, color: p.ink).copyWith(
                        /* lot 607: the category title lands on the
                           physical grid ( core/pixel_snap.dart ) */
                        height: snappedInkHeight(kFsMicro, dprOf(context))),
                  ),
                ),
              ),
            ],
          );
    return Container(
      height: kRibbonHeight,
      padding: const EdgeInsets.fromLTRB(10, 3, 10, 2),
      decoration: last
          ? null
          : BoxDecoration(
              border: Border(
                  right: BorderSide(color: p.border))),
      /* lot 294: no FittedBox scaleDown, it squished and cut the
         buttons on narrow windows; the buttons keep their gabarit,
         the strip wraps instead */
      child: content,
    );
  }

  Widget _buttonOf(RibbonButtonSpec spec) {
    final selected = toolButtonOf(state.activeTool) == spec.id;
    return RibbonToolButton(
      spec: spec,
      mode: mode,
      label: translator(spec.labelKey),
      palette: palette,
      enabled: ribbonEnabled(spec.id, state),
      selected: selected,
      onTap: ribbonHandler(spec.id, actions, state),
      keyTip: keyTips[spec.id],
      keyTipSelected: selectedKeyTipTarget == spec.id,
    );
  }

  /// Normal mode: the buttons in one row, the stacked pair in its
  /// own column.
  Widget _stackedRow() {
    final stacked = category.buttons
        .every((b) => b.kind == RibbonButtonKind.stack);
    if (stacked) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final b in category.buttons) ...[
            _buttonOf(b),
            if (b != category.buttons.last) const SizedBox(height: 6),
          ],
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [for (final b in category.buttons) _buttonOf(b)],
    );
  }

  /// Compact modes: icon squares wrapped on two rows.
  Widget _iconGrid() {
    return Wrap(
      spacing: 4,
      runSpacing: 2,
      children: [for (final b in category.buttons) _buttonOf(b)],
    );
  }

  /// Menu mode: the chip opens every tool of the category.
  Widget _menuChip(String label, Palette p) {
    return PopupMenuButton<String>(
      tooltip: label,
      onSelected: (id) {
        final h = ribbonHandler(id, actions, state);
        h?.call();
      },
      itemBuilder: (context) => [
        for (final b in category.buttons)
          PopupMenuItem<String>(
            value: b.id,
            enabled: ribbonEnabled(b.id, state),
            child: Row(children: [
              Icon(ribbonIcon(b.icon), size: 20, color: p.ink),
              const SizedBox(width: 10),
              Text(translator(b.labelKey),
                  style: ts(kFsBody, color: p.ink)),
            ]),
          ),
      ],
      child: Container(
        height: 30,
        margin: const EdgeInsets.only(top: 58),
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: p.border),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(kFsCaption, color: p.ink)),
          ),
          Icon(Icons.arrow_drop_down, size: 16, color: p.muted),
        ]),
      ),
    );
  }
}
