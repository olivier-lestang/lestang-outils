/* Lot 437: the search box of the title bar walks the ONE search
   field of the editor, with the adaptations of the bar: a fixed
   width, the rank of the hit at its right, the tap of the frame
   that wakes the search, and the frame colour of the comments box.
   Lot 456: the box walks the search bar of the CONJUGATIONS
   ( shared/search_bar.dart of the editor, the copy of the verb
   search ): the bar reads its words centred on the machine of
   Olivier since the first day, the measured ink of the lots
   436-455 walked out with the module it served. No strut, no
   forced height, no lift: the plain field on the natural line of
   its font, the row of the bar centres it.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/comment_thread_view.dart'
    show threadButtonBorder, threadInputWash;
import 'package:lestang_outils/pdf_editor/ui/shared/search_bar.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// The height of the field; the bar centres it on its own height.
const double kTitleSearchHeight = 24;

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
    /* lot 456: the box calls the search bar of the conjugations,
       the copy the editor owns now ( see shared/search_bar.dart );
       the geometry of the bar stays the one of the old field */
    return SearchBarTemplate(
      controller: _ctrl,
      focusNode: _focus,
      hint: widget.translator('pdf-tb-search'),
      fill: threadInputWash(widget.dark),
      border: threadButtonBorder(widget.dark, p),
      ink: p.text,
      muted: p.muted,
      height: kTitleSearchHeight,
      width: widget.width,
      radius: 7,
      padH: 8,
      fontSize: kFsCaption,
      icon: Icons.search,
      iconSize: 11,
      tail: widget.tail,
      hideHintOnFocus: true,
      onChanged: widget.onChanged,
      onSubmitted: (_) {
        pdfViewLog('title search submitted');
        (widget.onSubmitted ?? widget.actions.toggleSearch).call();
      },
      onTap: () {
        pdfViewLog('title search box tapped');
        widget.actions.toggleSearch();
      },
    );
  }
}
