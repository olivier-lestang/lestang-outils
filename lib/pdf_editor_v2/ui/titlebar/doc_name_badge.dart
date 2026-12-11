/* Lot 284: the document name of the title bar, the mockup's
   doc-name cluster: the file name next to the quick access row,
   with the modified badge while the document holds unsaved
   changes.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_state.dart';
import 'package:lestang_outils/views/palette_editor.dart';

/// The document name plus the modified badge of the title bar.
class DocNameBadge extends StatelessWidget {
  const DocNameBadge({
    super.key,
    required this.translator,
    required this.palette,
    required this.state,
  });

  final Translator translator;
  final Palette palette;
  final PdfEditorViewState state;

  @override
  Widget build(BuildContext context) {
    final name = state.docName;
    if (name == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(left: 10),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(kFsBody, color: palette.text2)),
        ),
        if (state.modified) ...[
          const SizedBox(width: 6),
          Tooltip(
            message: translator('pdf-tb-modified-tip'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: palette.accentSoft,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(translator('pdf-tb-modified'),
                  style: ts(kFsMicro,
                      weight: FontWeight.w600, color: palette.accent)),
            ),
          ),
        ],
      ]),
    );
  }
}
