/* Lot 256: the Print entry of the backstage: the printing pipeline
   of the screen ( the pages of the current tab travel to the
   system dialog ). */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'entry_button.dart';
import '../../model/pdf_editor_actions.dart';
import '../../model/pdf_editor_state.dart';
import '../../io/pdf_view_log.dart';

/// The Print entry of the backstage.
Widget buildPrintButton(Translator t, PdfEditorViewState s,
    PdfEditorActions a, VoidCallback onClose) {
  return backstageEntry(Icons.print_outlined, t('pdf-print'),
      !s.busy && s.pageCount > 0, () {
    pdfViewLog('print: ${s.pageCount} pages');
    onClose();
    a.printDocument();
  });
}
