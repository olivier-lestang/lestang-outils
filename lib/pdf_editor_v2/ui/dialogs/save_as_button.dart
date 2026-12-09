/* Lot 256: the Save as entry of the backstage: the same save
   semantics behind the interface, the entry keeps its own label
   and its own folder ( the two paths may drift apart later ). */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'entry_button.dart';
import '../../model/pdf_editor_actions.dart';
import '../../model/pdf_editor_state.dart';
import '../../io/pdf_view_log.dart';

/// The Save as entry of the backstage.
Widget buildSaveAsButton(Translator t, PdfEditorViewState s,
    PdfEditorActions a, VoidCallback onClose) {
  return backstageEntry(Icons.save_as_outlined,
      t('pdf-file-save-as'), !s.busy && s.hasDocument, () {
    pdfViewLog('save as: marks=${s.marksCount}');
    onClose();
    a.saveAs();
  });
}
