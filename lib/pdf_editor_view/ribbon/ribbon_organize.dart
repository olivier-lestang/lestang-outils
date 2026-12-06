/* Lot 256: the Organize strip: select every page, or drop the
   selection when every page already wears the frame. */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import '../pdf_editor_actions.dart';
import '../pdf_editor_state.dart';
import 'pdf_ribbon.dart';

Widget ribbonOrganize(
    Translator t, PdfEditorViewState s, PdfEditorActions a) {
  final enabled = !s.busy && s.hasDocument && s.pageCount > 0;
  return Wrap(spacing: 10, runSpacing: 8, children: [
    ribbonButton(t,
        icon: s.selectedCount > 0 ? Icons.deselect : Icons.select_all,
        labelKey: s.selectedCount > 0
            ? 'pdf-pages-aucun'
            : 'pdf-pages-tout',
        enabled: enabled,
        onTap: () {
          a.toggleSelectAll();
        }),
  ]);
}
