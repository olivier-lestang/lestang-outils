/* Lot 319: the close confirm of a modified tab: the question and
   the wording of the pages panel already speak the seventeen languages,
   the decision itself stays a pure function so the tests pin it.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import '../../../core/l10n.dart';

/// True when the document of a tab holds unsaved work: the modified
/// flag the editor raises, or marks born after the last save. The
/// tab dot of the shell and the close confirm read the same truth.
bool docHasUnsavedChanges({
  bool modified = false,
  required int marksCount,
  required int savedMarks,
}) =>
    modified || marksCount != savedMarks;

/// Asks the user before a modified tab walks away. Returns true
/// when the tab may close, false when the user keeps it open.
Future<bool> showCloseConfirm(
  BuildContext context,
  Translator t,
  String name,
) async {
  final r = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialog) => AlertDialog(
      title: Text(t('pdf-pages-close-title')),
      content: Text(
        t('pdf-pages-close-body').replaceFirst('{name}', name),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(false),
          child: Text(t('cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialog).pop(true),
          child: Text(t('pdf-pages-without-saving')),
        ),
      ],
    ),
  );
  return r ?? false;
}
