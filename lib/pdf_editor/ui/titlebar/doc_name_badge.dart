/* Lot 284: the document name of the title bar, the mockup's
   doc-name cluster: the file name next to the quick access row,
   with the modified badge while the document holds unsaved
   changes.
   Lot 424: the name takes every pixel the bar can lend it and
   stops 45 px before the frame of the search box ( the seat of
   Word: the name of the document runs until the search field ).
   Lot 425: the name walks the shared module of the long labels
   ( lib/shared/fit_text.dart, FitText ): the whole name while it
   fits, the same name a hair smaller when it overflows a little,
   the fewest letters lost behind the marker when it overflows a
   lot. The tab of the document reads the very same module, so the
   two never answer two different shortenings of one name.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/shared/fit_text.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// Lot 424: the room the search box keeps in front of the name.
const double kDocNameGap = 45;

/// Lot 436: the air between the name and its badge, and the box of the
/// badge itself ( the words of 10 px, weight 700, centred ).
const double kDocBadgeGap = 6;
const double kDocBadgeHeight = 16;
const double kDocBadgePad = 6;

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
      padding: const EdgeInsets.only(left: 10, right: kDocNameGap),
      child: Row(
        /* lot 430: the cluster HUGS its words. The Expanded of the old
           road handed the whole bar to the name and pushed the badge to
           the far right of that seat, so the badge sat at a fixed place
           in front of the search box whatever the length of the name
           ( Olivier asked it to follow the name ). The name is a LOOSE
           flex now: it takes its own width, up to the room the badge
           leaves, and the badge rides right AFTER it. */
        mainAxisSize: MainAxisSize.min,
        children: [
          /* lot 425: the text folds before the badge, never after it */
          Flexible(
            fit: FlexFit.loose,
            child: LayoutBuilder(
              builder: (ctx, c) => FitText(
                text: name,
                style: ts(kFsBody, color: palette.text2),
                maxWidth: c.maxWidth,
              ),
            ),
          ),
          if (state.modified) ...[
            const SizedBox(width: kDocBadgeGap),
            Tooltip(
              message: translator('pdf-tb-modified-tip'),
              child: Container(
                /* lot 436: the pastille reads a HEIGHT, not a padding: the
                   box of 16 px is centred in the bar by the row, its words
                   are centred in the box by the alignment, so the label
                   never rides high on the line of a font again ( Olivier
                   read it off the middle of its pastille ). The frame is
                   the kRedPrimary of the charte, one pixel. */
                height: kDocBadgeHeight,
                padding:
                    const EdgeInsets.symmetric(horizontal: kDocBadgePad),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.accentSoft,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: kRedPrimary),
                ),
                /* the ink of the words on the middle of the pastille:
                   kInkCenteredHeight gives the line the height that puts
                   its caps on the centre ( a line of the whole em box
                   reads one pixel low, the descender space of a word is
                   empty ), so the label never rides high again */
                child: Text(translator('pdf-tb-modified'),
                    maxLines: 1,
                    softWrap: false,
                    style: ts(kFsMicro,
                            weight: FontWeight.w700, color: palette.accent)
                        .copyWith(height: kInkCenteredHeight)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
