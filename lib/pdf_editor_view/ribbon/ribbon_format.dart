/* Lot 256: the Format strip: walk the marks back and forward, the
   fine tuning of the selected item lives on the palette of the
   zoomed page ( the note says so ). The tab itself only shows
   while a zoomed page holds an active tool or a selected mark. */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import '../pdf_editor_actions.dart';
import '../pdf_editor_state.dart';
import 'pdf_ribbon.dart';

Widget ribbonFormat(
    Translator t, PdfEditorViewState s, PdfEditorActions a) {
  final enabled = s.formatVisible && !s.busy;
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(spacing: 10, runSpacing: 8, children: [
        ribbonButton(t,
            icon: Icons.undo,
            labelKey: 'annuler',
            enabled: enabled && s.marksCount > 0,
            onTap: () {
              a.undoMark();
            }),
        ribbonButton(t,
            icon: Icons.redo,
            labelKey: 'pdf-retablir',
            enabled: enabled && s.marksCount > 0,
            onTap: () {
              a.redoMark();
            }),
      ]),
      const SizedBox(height: 4),
      Text(t('pdf-format-note'),
          style:
              const TextStyle(fontSize: kFsMicro, color: Colors.grey)),
    ],
  );
}
