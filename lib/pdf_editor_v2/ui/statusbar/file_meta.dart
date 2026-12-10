/* Lot 284: the file meta of the status bar, the mockup's size and
   protection clusters: the human-readable size of the open file,
   then the lock badge ( protected or not ) whose menu travels the
   runCommand door ( b_password, b_protRestrict ... ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_actions.dart';
import '../editor_style.dart';

/// The size plus the protection badge of the status bar.
class FileMeta extends StatelessWidget {
  const FileMeta({
    super.key,
    required this.translator,
    required this.palette,
    required this.actions,
    required this.fileSizeLabel,
    required this.isProtected,
    required this.isReadOnly,
  });

  final Translator translator;
  final EditorPalette palette;
  final PdfEditorActions actions;
  final String fileSizeLabel;
  final bool isProtected;

  /// Lot 354: the original refuses its write today, the badge
  /// answers beside the protection badge.
  final bool isReadOnly;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (fileSizeLabel.isNotEmpty)
        Text(fileSizeLabel, style: statusText(palette)),
      if (fileSizeLabel.isNotEmpty) const SizedBox(width: 10),
      PopupMenuButton<String>(
        tooltip: translator(isProtected
            ? 'pdf-sb-protected'
            : 'pdf-sb-unprotected'),
        onSelected: (id) => actions.runCommand(id),
        itemBuilder: (context) => [
          PopupMenuItem(
              value: 'b_password',
              child: Text(translator('pdf-sb-prot-password'))),
          PopupMenuItem(
              value: 'b_protRestrict',
              child: Text(translator('pdf-sb-prot-restrict'))),
          PopupMenuItem(
              value: 'b_protSigs',
              child: Text(translator('pdf-sb-prot-sign'))),
          const PopupMenuDivider(),
          PopupMenuItem(
              value: 'b_protMore',
              child: Text(translator('pdf-sb-prot-more'))),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: isProtected ? palette.accentSoft : null,
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(isProtected ? Icons.lock : Icons.lock_open_outlined,
                size: kStatusIcon, color: palette.text2),
            const SizedBox(width: 4),
            Text(
                translator(isProtected
                    ? 'pdf-sb-protected'
                    : 'pdf-sb-unprotected'),
                style: statusText(palette)),
          ]),
        ),
      ),
      /* lot 354: the read only badge rides beside the protection
         badge, the file refuses its write today */
      if (isReadOnly) const SizedBox(width: 10),
      if (isReadOnly)
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: palette.accentSoft,
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.edit_off,
                size: kStatusIcon, color: palette.text2),
            const SizedBox(width: 4),
            Text(translator('pdf-sb-readonly'),
                style: statusText(palette)),
          ]),
        ),
    ]);
  }
}
