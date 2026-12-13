/* Lot 256: the Optimize PDF entry of the backstage: the compressed
   copy of the document ( the same pipeline the Convert strip
   offers ). */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'entry_button.dart';
import '../../model/pdf_editor_actions.dart';
import '../../model/pdf_editor_state.dart';
import '../../io/pdf_view_log.dart';

/// The Optimize PDF entry of the backstage.
Widget buildOptimizeButton(Translator t, PdfEditorViewState s,
    PdfEditorActions a, VoidCallback onClose) {
  return backstageEntry(Icons.compress, t('pdf-file-optimize'),
      !s.busy && s.hasDocument, () {
    pdfViewLog('optimize');
    onClose();
    a.optimize();
  });
}
