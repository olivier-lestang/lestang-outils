/* Lot 256: the Save entry of the backstage. The save semantics
   live behind the interface: the annotated copy when marks exist,
   the original bytes otherwise, the destination always asked (
   the app never writes over the file it reads ). */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'entry_button.dart';
import '../../model/pdf_editor_actions.dart';
import '../../model/pdf_editor_state.dart';
import '../../io/pdf_view_log.dart';

/// The Save entry of the backstage.
Widget buildSaveButton(Translator t, PdfEditorViewState s,
    PdfEditorActions a, VoidCallback onClose) {
  return backstageEntry(Icons.save_outlined, t('save'),
      !s.busy && s.hasDocument, () {
    pdfViewLog('save: marks=${s.marksCount}');
    onClose();
    a.save();
  });
}
