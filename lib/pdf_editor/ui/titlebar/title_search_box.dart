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
   Lot 427: the box owns its own row. The decorated InputDecorator
   of the old road kept its own idea of the line ( its padding, its
   prefix seat, its dense minimum ) and the glyphs of the magnifier
   and of the hint rode high inside the 24 px seat whatever the
   height asked; Olivier saw the box riding high three lots in a
   row. The box is now a plain frame ( a BoxDecoration ) around a
   Row of three children, the glyph, the words and the tail: the
   Row CENTRES them on its own cross axis, so the seat of the words
   IS the middle of the box, and the field of the bar centres the
   box. The field inside is collapsed ( no padding, no decoration )
   like the digits of the status bar, and it takes the rest of the
   row.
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
/// inside it ). Lot 427: the words ride the middle of that 24 by
/// construction, the Row of the box centres them.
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
    final p = palette;
    return SizedBox(
      width: width,
      height: kTitleSearchHeight,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          pdfViewLog('title search box tapped');
          actions.toggleSearch();
        },
        child: DecoratedBox(
          /* lot 427: the frame of the box, drawn by the box itself:
             the field inside wears no decoration at all */
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: p.border),
          ),
          child: Row(children: [
            const SizedBox(width: 6),
            Icon(Icons.search, size: 14, color: p.muted),
            const SizedBox(width: 4),
            /* the words take the rest of the row, the centre of the
               row centres them on the middle of the box */
            Expanded(
              child: TextField(
                style: ts(kFsCaption, color: p.text),
                /* lot 427: a collapsed input owns no padding and no
                   decorator: the Row above owns the geometry, exactly
                   the way the digits of the status bar read it */
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: translator('pdf-tb-search'),
                  hintStyle: ts(kFsCaption, color: p.muted),
                ),
                textAlignVertical: TextAlignVertical.center,
                onTap: () {
                  pdfViewLog('title search box tapped');
                  actions.toggleSearch();
                },
                onSubmitted: (_) => actions.toggleSearch(),
              ),
            ),
            const SizedBox(width: 8),
          ]),
        ),
      ),
    );
  }
}
