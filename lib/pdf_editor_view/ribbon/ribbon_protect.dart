/* Lot 256: the Protect strip: the trust panel of the document (
   the worker scans the raw file inside the sandbox ) and the
   diagnostics of the app itself. */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import '../pdf_editor_actions.dart';
import '../pdf_editor_state.dart';
import 'pdf_ribbon.dart';

Widget ribbonProtect(
    Translator t, PdfEditorViewState s, PdfEditorActions a) {
  final enabled = !s.busy && s.hasDocument;
  return Wrap(spacing: 10, runSpacing: 8, children: [
    ribbonButton(t,
        icon: Icons.info_outline,
        labelKey: 'pdf-infos',
        enabled: enabled,
        onTap: () {
          a.showDocInfo();
        }),
    ribbonButton(t,
        icon: Icons.analytics_outlined,
        labelKey: 'pdf-diag-titre',
        enabled: !s.busy,
        onTap: () {
          a.showDiagnostics();
        }),
  ]);
}
