/* Lot 256: the Settings entry of the backstage. The honest v1:
   the two settings the editor owns today ( the Windows default
   viewer, the toolbox window where the full settings live ); the
   backstage stays open under the dialog, the deep settings screen
   needs the shell of the toolbox and stays there. */
// SPDX-License-Identifier: MIT.

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'entry_button.dart';
import '../../model/pdf_editor_actions.dart';
import '../../model/pdf_editor_state.dart';
import '../../io/pdf_view_log.dart';

/// The Settings entry of the backstage ( opens the settings
/// dialog, keeps the backstage open ).
Widget buildSettingsButton(BuildContext context, Translator t,
    PdfEditorViewState s, PdfEditorActions a) {
  return backstageEntry(Icons.settings_outlined, t('parameters'), true,
      () {
    pdfViewLog('settings dialog');
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t('parameters')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (s.canMakeDefault)
              OutlinedButton.icon(
                onPressed: () {
                  a.makeDefault();
                },
                icon: const Icon(Icons.app_registration),
                label: Text(t('pdf-pages-default')),
              ),
            if (s.canMakeDefault) const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                a.openToolbox();
              },
              icon: const Icon(Icons.construction_outlined),
              label: Text(t('pdf-file-toolbox')),
            ),
            const SizedBox(height: 12),
            Text(t('pdf-file-settings-note'),
                style: const TextStyle(
                    fontSize: kFsMicro, color: Colors.grey)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t('pdf-file-back')),
          ),
        ],
      ),
    );
  });
}
