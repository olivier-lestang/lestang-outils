/* Lot 256: the Share entry of the backstage: the share sheet of
   Android, the save dialog everywhere else ( the copy carries the
   annotations when marks exist, the semantics sit behind the
   interface like the save ones ). */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import '../../entry_button.dart';
import '../../pdf_editor_actions.dart';
import '../../pdf_editor_state.dart';
import '../../pdf_view_log.dart';

/// The Share entry of the backstage.
Widget buildShareButton(Translator t, PdfEditorViewState s,
    PdfEditorActions a, VoidCallback onClose) {
  return backstageEntry(Icons.share_outlined, t('pdf-file-partager'),
      !s.busy && s.hasDocument, () {
    pdfViewLog('share: marks=${s.marksCount}');
    onClose();
    a.share();
  });
}
