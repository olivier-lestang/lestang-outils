/* Lot 437: the search box of the title bar now walks the ONE search
   field of the editor ( shared/search_field.dart ), the gabarit the
   "Rechercher dans les commentaires" box of the rail already was,
   with the adaptations of the bar: a fixed width, the rank of the
   hit at its right, the tap of the frame that wakes the search, and
   the frame colour of the comments box.
   Lot 436: the caret of an EMPTY field reads its own height, the
   strut is forced, and the invite and the words share the line of
   the ink, so the hint is centred in the frame by construction and
   the caret blinks as soon as the box is active.
   Lot 438: the caret of the box never showed on the machine of
   Olivier: the focus hid the invite and the swap of the stack ( see
   search_field.dart ) ate the words with it. The shared field keeps
   its slots stable now, the caret blinks in the empty focused box,
   and the line of the words reads the ink-centred height of the
   charter ( the field computes it, the bar passes no line anymore ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/comment_thread_view.dart'
    show threadButtonBorder, threadInputWash;
import 'package:lestang_outils/pdf_editor/ui/shared/search_field.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// The height of the field; the bar centres it on its own height.
const double kTitleSearchHeight = 24;

/// The height of the caret of the box, 12 px inside the line of the
/// field: the blink never rides out of the frame.
const double kTitleSearchCaret = 12;

/// The width of that caret.
const double kTitleSearchCaretWidth = 1.6;

/// The search box of the title bar, on the shared search field.
class TitleSearchBox extends StatefulWidget {
  const TitleSearchBox({
    super.key,
    required this.translator,
    required this.palette,
    required this.actions,
    this.dark = false,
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

  /// Lot 437: the brightness of the window, the frame colour of the
  /// box reads the one of the comments search box.
  final bool dark;

  final double width;

  /// The controller and the node of the screen when it owns the
  /// search of the document, null when the box stands alone.
  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// The words at the tail of the box, the rank of the hit.
  final String tail;

  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;

  @override
  State<TitleSearchBox> createState() => _TitleSearchBoxState();
}

class _TitleSearchBoxState extends State<TitleSearchBox> {
  TextEditingController? _ownCtrl;
  FocusNode? _ownFocus;

  TextEditingController get _ctrl =>
      widget.controller ?? (_ownCtrl ??= TextEditingController());
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void dispose() {
    _ownCtrl?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return EditorSearchField(
      controller: _ctrl,
      focusNode: _focus,
      hint: widget.translator('pdf-tb-search'),
      fill: threadInputWash(widget.dark),
      border: threadButtonBorder(widget.dark, p),
      ink: p.text,
      muted: p.muted,
      height: kTitleSearchHeight,
      width: widget.width,
      fontSize: kFsCaption,
      tail: widget.tail,
      caretH: kTitleSearchCaret,
      caretColor: p.text,
      hideHintOnFocus: true,
      onChanged: widget.onChanged,
      onSubmitted: (_) {
        pdfViewLog('title search submitted');
        (widget.onSubmitted ?? widget.actions.toggleSearch).call();
      },
      onFrameTap: () {
        pdfViewLog('title search box tapped');
        widget.actions.toggleSearch();
      },
    );
  }
}
