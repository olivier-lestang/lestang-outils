/* Lot 284: the search box of the title bar, the mockup's searchbox
   cluster: one slim field that searches the open document ( lot 430:
   the bandeau of the stage walked out, the field of the bar is the
   ONE door of the search, Ctrl+F lands in it ).
   Lot 425: the words of the field sit on the MIDDLE of the box and
   the box on the middle of the bar. The old road padded the text
   6 px top and bottom under a 28 px seat, the content asked for 29
   and the eye read a field riding low.
   Lot 427: the box owns its own row. The decorated InputDecorator
   of the old road kept its own idea of the line ( its padding, its
   prefix seat, its dense minimum ) and the glyphs of the magnifier
   and of the hint rode high inside the seat whatever the height
   asked. The box is a plain frame ( a BoxDecoration ) around a Row
   of children, the Row CENTRES them on its own cross axis, and the
   field of the bar centres the box.
   Lot 430: the hint walks the shared module of the long labels
   ( FitText ) on a line box this file pins, so the words of the
   invite are centred in the frame BY CONSTRUCTION and never lose
   their letters in a narrow window. The invite lost its three dots:
   a text the user did not type does not trail off, it NAMES the
   field. The box also carries the tail of the search ( the rank of
   the hit the stage shows, "2/7" ) and answers its keys: Enter walks
   the hits on, Shift+Enter back, the screen owns the walk.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'package:lestang_outils/shared/fit_text.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// The height of the field; the bar centres it on its own height.
/// Lot 426: 24 px, not 28: the box read too tall in its bar of 40
/// ( Olivier saw it riding low whatever the centring of the words
/// inside it ). Lot 430: the frame keeps its 24 px and the words are
/// centred on it, the measurement of the screenshot of Olivier ( the
/// frame 8 px above, 8 below, the words 5 px low inside it ) closes
/// the question for good.
const double kTitleSearchHeight = 24;

/// Lot 430: the line box of the words of the box. The height is
/// PINNED ( the strut of the field forces it ) so the words of the
/// invite and the words the user types share one line, and the centre
/// of that line IS the centre of the frame, whatever the font of the
/// platform does with its leading.
const double kTitleSearchLine = 16;

/// The search box of the title bar.
class TitleSearchBox extends StatefulWidget {
  const TitleSearchBox({
    super.key,
    required this.translator,
    required this.palette,
    required this.actions,
    this.width = 200,
    this.controller,
    this.focusNode,
    this.tail = '',
    this.onChanged,
    this.onSubmitted,
  });

  final Translator translator;
  final Palette palette;
  final PdfEditorActions actions;
  final double width;

  /// Lot 430: the controller and the node of the screen when it owns
  /// the search of the document, null when the box stands alone ( the
  /// previews, the tests ): the box then builds its own pair and the
  /// field is a plain field of the bar.
  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// The words at the tail of the box, the rank of the hit the stage
  /// shows ( "2/7" ), empty when the search answers nothing.
  final String tail;

  /// The query of the user, as it is typed.
  final ValueChanged<String>? onChanged;

  /// Enter ( the screen walks the hits on, Shift walks back ).
  final VoidCallback? onSubmitted;

  @override
  State<TitleSearchBox> createState() => _TitleSearchBoxState();
}

class _TitleSearchBoxState extends State<TitleSearchBox> {
  TextEditingController? _ownCtrl;
  FocusNode? _ownFocus;
  bool _focused = false;

  TextEditingController get _ctrl =>
      widget.controller ?? (_ownCtrl ??= TextEditingController());
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
    _ctrl.addListener(_onText);
  }

  @override
  void didUpdateWidget(covariant TitleSearchBox old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _ownCtrl)?.removeListener(_onText);
      _ctrl.addListener(_onText);
    }
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _ownFocus)?.removeListener(_onFocus);
      _focus.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    (widget.controller ?? _ownCtrl)?.removeListener(_onText);
    (widget.focusNode ?? _ownFocus)?.removeListener(_onFocus);
    _ownCtrl?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (mounted) setState(() => _focused = _focus.hasFocus);
  }

  void _onText() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final t = widget.translator;
    /* lot 430: the invite reads while the field is empty AND asleep:
       a focused field shows its caret, the invite would sit under it */
    final showHint = _ctrl.text.isEmpty && !_focused;
    return SizedBox(
      width: widget.width,
      height: kTitleSearchHeight,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          pdfViewLog('title search box tapped');
          /* the frame around the words is a seat of the field: a tap
             there lands in the search, the gesture of every bar */
          widget.actions.toggleSearch();
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: p.border),
          ),
          child: Row(
            /* lot 430: the explicit centre of the cross axis, the row
               states the rule it reads ( it was the default before,
               and a default is what a reader doubts ) */
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(width: 6),
              Icon(Icons.search, size: 14, color: p.muted),
              const SizedBox(width: 4),
              Expanded(
                /* lot 430: the invite and the words of the user share ONE
                   line, the very line of the frame. The line is a box of
                   kTitleSearchLine whose width and height are EXPLICIT: a
                   stack whose children are all positioned answers the
                   smallest of its constraints, so the old road ( a bare
                   stack under a loose height ) measured a box 0 px wide
                   and the module answered its marker alone, the invite
                   invisible in the bar ( the run of the lot read ZERO
                   widget of "Rechercher dans le document" ). The invite
                   and the field fill that box, so both sit on the middle
                   of the frame by construction ( Olivier read the words
                   5 px low in his screenshot ). */
                child: SizedBox(
                  width: double.infinity,
                  height: kTitleSearchLine,
                  child: Stack(
                    children: [
                      if (showHint)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: LayoutBuilder(
                              builder: (ctx, c) => Align(
                                alignment: Alignment.centerLeft,
                                child: FitText(
                                  text: t('pdf-tb-search'),
                                  style: ts(kFsCaption, color: p.muted),
                                  maxWidth: c.maxWidth,
                                  textAlign: TextAlign.left,
                                ),
                              ),
                            ),
                          ),
                        ),
                      /* the words of the user on the SAME line as the
                         invite, and the field above the invite: a tap of
                         the line wakes the field */
                      Positioned.fill(
                        child: TextField(
                          controller: _ctrl,
                          focusNode: _focus,
                          style: ts(kFsCaption, color: p.text),
                          textAlign: TextAlign.left,
                          /* the line of the field on the middle of the
                             frame, the invite reads the same centre */
                          textAlignVertical: TextAlignVertical.center,
                          /* the strut pins the line to kTitleSearchLine:
                             the leading of the platform never moves the
                             words off the middle of the frame */
                          strutStyle: const StrutStyle(
                            fontSize: kFsCaption,
                            height: kTitleSearchLine / kFsCaption,
                            forceStrutHeight: true,
                          ),
                          decoration: const InputDecoration(
                            isCollapsed: true,
                            border: InputBorder.none,
                          ),
                          onChanged: widget.onChanged,
                          /* lot 430: Enter walks the hits ( Shift walks
                             back, the screen reads the modifier ); a box
                             that stands alone keeps the gesture of the old
                             road and opens the search */
                          onSubmitted: (_) => (widget.onSubmitted ??
                                  widget.actions.toggleSearch)
                              .call(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.tail.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(widget.tail,
                    style: ts(kFsMicro, color: p.muted),
                    maxLines: 1,
                    softWrap: false),
              ],
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }
}
