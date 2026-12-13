/* Lot 256: the Open entry of the backstage: the file picker of the
   platform ( the picking stays behind the interface, the screen
   owns it ). */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'entry_button.dart';
import '../../model/pdf_editor_actions.dart';
import '../../model/pdf_editor_state.dart';
import '../../io/pdf_view_log.dart';

/// The Open entry of the backstage.
Widget buildOpenButton(Translator t, PdfEditorViewState s,
    PdfEditorActions a, VoidCallback onClose) {
  return backstageEntry(
      Icons.folder_open, t('open'), !s.busy, () {
    pdfViewLog('backstage: open picker');
    onClose();
    a.open();
  });
}
