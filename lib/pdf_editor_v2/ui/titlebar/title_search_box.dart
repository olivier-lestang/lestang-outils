/* Lot 284: the search box of the title bar, the mockup's searchbox
   cluster: one slim field that opens the search bar of the stage
   ( the same road the ribbon's find button walks ). The text the
   user types travels the search of the screen through the action,
   the box itself stays stateless.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_v2/io/pdf_view_log.dart';
import 'package:lestang_outils/views/palette_editor.dart';

/// The search box of the title bar.
class TitleSearchBox extends StatelessWidget {
  const TitleSearchBox({
    super.key,
    required this.translator,
    required this.palette,
    required this.actions,
    this.width = 200,
  });

  final Translator translator;
  final Palette palette;
  final PdfEditorActions actions;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 28,
      child: TextField(
        style: ts(kFsCaption, color: palette.text),
        decoration: InputDecoration(
          isDense: true,
          hintText: translator('pdf-tb-search'),
          hintStyle: ts(kFsCaption, color: palette.muted),
          prefixIcon: Icon(Icons.search, size: 15, color: palette.muted),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: palette.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: palette.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: palette.accent),
          ),
        ),
        onTap: () {
          pdfViewLog('title search box tapped');
          actions.toggleSearch();
        },
        onSubmitted: (_) => actions.toggleSearch(),
      ),
    );
  }
}
