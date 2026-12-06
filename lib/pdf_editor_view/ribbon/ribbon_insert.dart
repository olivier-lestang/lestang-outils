/* Lot 256: the Insert strip: a blank page, the pages of another
   PDF, both after the last selected tile. */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import '../pdf_editor_actions.dart';
import '../pdf_editor_state.dart';
import 'pdf_ribbon.dart';

Widget ribbonInsert(
    Translator t, PdfEditorViewState s, PdfEditorActions a) {
  final enabled = !s.busy && s.hasDocument;
  return Wrap(spacing: 10, runSpacing: 8, children: [
    ribbonButton(t,
        icon: Icons.note_add,
        labelKey: 'pdf-pages-page-blanche',
        enabled: enabled,
        onTap: () {
          a.insertBlank();
        }),
    ribbonButton(t,
        icon: Icons.post_add,
        labelKey: 'pdf-pages-inserer-pdf',
        enabled: enabled,
        onTap: () {
          a.insertPdf();
        }),
  ]);
}
