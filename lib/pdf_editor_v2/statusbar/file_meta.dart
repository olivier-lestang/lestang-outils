/* Lot 284: the file meta of the status bar, the mockup's size and
   protection clusters: the human-readable size of the open file,
   then the lock badge ( protected or not ) whose menu travels the
   runCommand door ( b_password, b_protRestrict ... ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor_view/pdf_editor_actions.dart';
import '../ribbon/ribbon_style.dart';

/// The size plus the protection badge of the status bar.
class FileMeta extends StatelessWidget {
  const FileMeta({
    super.key,
    required this.translator,
    required this.palette,
    required this.actions,
    required this.fileSizeLabel,
    required this.isProtected,
  });

  final Translator translator;
  final RibbonPalette palette;
  final PdfEditorActions actions;
  final String fileSizeLabel;
  final bool isProtected;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (fileSizeLabel.isNotEmpty)
        Text(fileSizeLabel, style: ts(kFsMicro, color: palette.muted)),
      if (fileSizeLabel.isNotEmpty) const SizedBox(width: 10),
      PopupMenuButton<String>(
        tooltip: translator(isProtected
            ? 'pdf-sb-protege'
            : 'pdf-sb-non-protege'),
        onSelected: (id) => actions.runCommand(id),
        itemBuilder: (context) => [
          PopupMenuItem(
              value: 'b_password',
              child: Text(translator('pdf-sb-prot-mdp'))),
          PopupMenuItem(
              value: 'b_protRestrict',
              child: Text(translator('pdf-sb-prot-restreindre'))),
          PopupMenuItem(
              value: 'b_protSigs',
              child: Text(translator('pdf-sb-prot-signer'))),
          const PopupMenuDivider(),
          PopupMenuItem(
              value: 'b_protMore',
              child: Text(translator('pdf-sb-prot-plus'))),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: isProtected ? palette.accentSoft : null,
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(isProtected ? Icons.lock : Icons.lock_open_outlined,
                size: 13, color: palette.muted),
            const SizedBox(width: 4),
            Text(
                translator(isProtected
                    ? 'pdf-sb-protege'
                    : 'pdf-sb-non-protege'),
                style: ts(kFsMicro, color: palette.muted)),
          ]),
        ),
      ),
    ]);
  }
}
