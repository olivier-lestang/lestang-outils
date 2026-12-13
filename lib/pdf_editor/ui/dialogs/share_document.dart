/* Lot 256: the Share entry of the backstage: the share sheet of
   Android, the save dialog everywhere else ( the copy carries the
   annotations when marks exist, the semantics sit behind the
   interface like the save ones ). */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'entry_button.dart';
import '../../model/pdf_editor_actions.dart';
import '../../model/pdf_editor_state.dart';
import '../../io/pdf_view_log.dart';

/// The Share entry of the backstage.
Widget buildShareButton(Translator t, PdfEditorViewState s,
    PdfEditorActions a, VoidCallback onClose) {
  return backstageEntry(Icons.share_outlined, t('pdf-file-share'),
      !s.busy && s.hasDocument, () {
    pdfViewLog('share: marks=${s.marksCount}');
    onClose();
    a.share();
  });
}
