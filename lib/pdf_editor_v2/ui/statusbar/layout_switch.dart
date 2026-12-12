/* Lot 284: the layout switch of the status bar, the mockup's three
   mode buttons: single page, two pages, continuous. The active
   mode wears the accent, the tap walks setLayoutMode ( 0, 1, 2 ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_v2/io/pdf_view_log.dart';
import 'package:lestang_outils/views/palette_editor.dart';

/// One layout mode of the switch.
class LayoutMode {
  const LayoutMode(this.mode, this.icon, this.labelKey);

  /// The mode code ( 0 single, 1 two, 2 continuous ).
  final int mode;

  /// The icon of the button.
  final IconData icon;

  /// The glossary key of the tooltip.
  final String labelKey;
}

/// The three layout modes of the mockup.
const kLayoutModes = [
  LayoutMode(0, Icons.looks_one, 'pdf-sb-mode-single'),
  LayoutMode(1, Icons.looks_two, 'pdf-sb-mode-double'),
  LayoutMode(2, Icons.reorder, 'pdf-sb-mode-continuous'),
];

/// The layout switch of the status bar.
class LayoutSwitch extends StatelessWidget {
  const LayoutSwitch({
    super.key,
    required this.translator,
    required this.palette,
    required this.actions,
    required this.viewMode,
  });

  final Translator translator;
  final Palette palette;
  final PdfEditorActions actions;
  final int viewMode;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (final m in kLayoutModes)
        Tooltip(
          message: translator(m.labelKey),
          child: SizedBox(
            width: 26,
            height: 24,
            child: InkWell(
              borderRadius: BorderRadius.circular(4),
              /* lot 366: the shared feedback language of the
                 buttons of the bar */
              hoverColor: palette.hover,
              highlightColor: palette.accent,
              splashColor: Colors.transparent,
              onTap: () {
                pdfViewLog('layout mode: ${m.mode}');
                actions.setLayoutMode(m.mode);
              },
              child: Icon(m.icon,
                  size: kStatusIcon,
                  color: viewMode == m.mode ? palette.accent : palette.muted),
            ),
          ),
        ),
    ]);
  }
}
