/* Lot 284: the search box of the title bar, the mockup's searchbox
   cluster: one slim field that opens the search bar of the stage
   ( the same road the ribbon's find button walks ). The text the
   user types travels the search of the screen through the action,
   the box itself stays stateless.
   Lot 425: the words of the field sit on the MIDDLE of the box and
   the box on the middle of the bar. The old road padded the text
   6 px top and bottom under a 28 px seat, the content asked for 29
   and the eye read a field riding low: the field reads a centre
   alignment, no vertical padding, and a prefix icon held in its
   own 26 px seat, so nothing pushes the line down.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// The height of the field; the bar centres it on its own height.
/// Lot 426: 24 px, not 28: the box read too tall in its bar of 40
/// ( Olivier saw it riding low whatever the centring of the words
/// inside it ). The line of 11 px plus its frame sits on the
/// middle of the 24, the row of the bar centres the box.
const double kTitleSearchHeight = 24;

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
      height: kTitleSearchHeight,
      child: TextField(
        style: ts(kFsCaption, color: palette.text),
        /* lot 425: the line of the field on the middle of the box */
        textAlignVertical: TextAlignVertical.center,
        decoration: InputDecoration(
          isDense: true,
          hintText: translator('pdf-tb-search'),
          hintStyle: ts(kFsCaption, color: palette.muted),
          /* lot 426: the seat of the glyph follows the height of
             the box, it never pushes the line down */
          prefixIcon: Icon(Icons.search, size: 14, color: palette.muted),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 22, minHeight: 22),
          /* no vertical padding: the centre alignment owns it */
          contentPadding: const EdgeInsets.only(left: 2, right: 8),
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
