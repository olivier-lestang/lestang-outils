/* Lot 283: one category of the ribbon strip, in the four modes of
   the mockup: normal ( full buttons, label below ), compact and
   compact2 ( icon squares on two rows ), menu ( a chip that opens
   the full tools in a popup, for the crowded categories ). The
   compaction levels themselves are computed by the pure model.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_state.dart';
import 'ribbon_dispatch.dart';
import 'ribbon_model.dart';
import 'package:lestang_outils/views/palette_editor.dart';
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
  });

  final RibbonCategorySpec category;
  final RibbonCategoryMode mode;
  final bool last;
  final Translator translator;
  final Palette palette;
  final PdfEditorViewState state;
  final PdfEditorActions actions;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final label = category.labelKey == null
        ? ''
        : translator(category.labelKey!);
    final content = mode == RibbonCategoryMode.menu
        ? _menuChip(label, p)
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              mode == RibbonCategoryMode.normal
                  ? _stackedRow()
                  : _iconGrid(),
              const SizedBox(height: 3),
              SizedBox(
                height: 15,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(kFsMicro, color: p.muted),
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
              Icon(ribbonIcon(b.icon), size: 18, color: p.text2),
              const SizedBox(width: 10),
              Text(translator(b.labelKey),
                  style: ts(kFsBody, color: p.text2)),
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
                style: ts(kFsCaption, color: p.text2)),
          ),
          Icon(Icons.arrow_drop_down, size: 14, color: p.muted),
        ]),
      ),
    );
  }
}
