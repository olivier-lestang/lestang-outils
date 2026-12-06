/* Lot 256: the Comment strip: the annotated export ( the marks of
   the run bake into the copy ) and the short help that says where
   the marks come from. */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import '../pdf_editor_actions.dart';
import '../pdf_editor_state.dart';
import 'pdf_ribbon.dart';

Widget ribbonComment(
    Translator t, PdfEditorViewState s, PdfEditorActions a) {
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(spacing: 10, runSpacing: 8, children: [
        ribbonButton(t,
            icon: Icons.draw,
            labelKey: 'pdf-pages-annoter',
            filled: true,
            enabled: !s.busy && s.marksCount > 0,
            onTap: () {
              a.exportAnnotated();
            }),
      ]),
      const SizedBox(height: 4),
      Text(t('pdf-annoter-aide-court'),
          style:
              const TextStyle(fontSize: kFsMicro, color: Colors.grey)),
    ],
  );
}
