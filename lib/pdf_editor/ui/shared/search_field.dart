/* Lot 437: the ONE search field of the editor, the gabarit the
   "Rechercher dans les commentaires" box of the rail already was. The
   bar of the title walks it too now, with the adaptations of its
   own ( a fixed width, the rank of the hit at its right, the tap of
   the frame that wakes the search ), and it wears the frame colour
   of the comments box.
   The recipe of the box, the one Olivier validated on the
   comments panel:
     - a fixed height frame, the magnifier at the left, the field
       takes the rest;
     - the invite ( hint ) and the words of the user share ONE line
       box of an explicit height, so both read the same centre, by
       construction, whatever the width of the rail;
     - the field forces its strut and carries its own caret height,
       so an EMPTY but FOCUSED field still blinks its vertical bar;
     - the line box of the invite and of the words is [lineH] tall, the
       caller reads the ink-centred height there ( the title bar passes
       kFsCaption * kInkCenteredHeight, the comments box its 15 px ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/shared/fit_text.dart';

/// The height of the line the invite and the words share.
/// Lot 437: the comments box reads 15 px on a 10.5 px font, the bar of
/// the title reads kTitleSearchInk ( the caller passes it ).
const double kSearchLineDefault = 15.0;

/// The caret of the field: its own height, never the line of a strut
/// that an empty text answers with nothing.
const double kSearchCaretDefault = 12.0;
const double kSearchCaretWidth = 1.6;

/// One framed search field of the editor.
class EditorSearchField extends StatefulWidget {
  const EditorSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.fill,
    required this.border,
    required this.ink,
    required this.muted,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.height = 24,
    this.width = double.infinity,
    this.fontSize = 10.5,
    this.lineH = kSearchLineDefault,
    this.padH = 8,
    this.radius = 7,
    this.iconSize = 11,
    this.tail,
    this.onFrameTap,
    this.hideHintOnFocus = false,
    this.caretH = kSearchCaretDefault,
    this.caretColor,
  });

  final TextEditingController controller;
  final String hint;

  /// The wash of the frame, its border, the ink of the words, the
  /// grey of the magnifier and of the invite.
  final Color fill;
  final Color border;
  final Color ink;
  final Color muted;

  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  final double height;
  final double width;
  final double fontSize;
  final double lineH;
  final double padH;
  final double radius;
  final double iconSize;

  /// The words at the right of the field ( the rank of the hit ).
  final String? tail;

  /// A tap on the frame itself ( the padding around the words ).
  final VoidCallback? onFrameTap;

  /// The bar of the title hides the invite as soon as the field is
  /// focused, so the caret never sits under the grey words.
  final bool hideHintOnFocus;

  final double caretH;
  final Color? caretColor;

  @override
  State<EditorSearchField> createState() => _EditorSearchFieldState();
}

class _EditorSearchFieldState extends State<EditorSearchField> {
  FocusNode? _own;
  bool _focused = false;

  FocusNode get _focus => widget.focusNode ?? (_own ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_listen);
    widget.controller.addListener(_listen);
  }

  @override
  void dispose() {
    _focus.removeListener(_listen);
    widget.controller.removeListener(_listen);
    _own?.dispose();
    super.dispose();
  }

  void _listen() {
    if (mounted) setState(() => _focused = _focus.hasFocus);
  }

  @override
  Widget build(BuildContext context) {
    final showHint = widget.controller.text.isEmpty &&
        !(widget.hideHintOnFocus && _focused);
    /* the line box IS [lineH] tall for the invite and for the words
       alike ( the title bar passes kFsCaption * kInkCenteredHeight,
       the comments box its 15 px on a 10.5 px font ): the two then share
       the very same box, so their centres are the same by construction */
    final lineH = widget.lineH / widget.fontSize;
    final lineStyle =
        ts(widget.fontSize, color: widget.ink).copyWith(height: lineH);
    final hintStyle =
        ts(widget.fontSize, color: widget.muted).copyWith(height: lineH);
    final field = SizedBox(
      width: widget.width == double.infinity ? null : widget.width,
      height: widget.height,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: widget.padH),
        decoration: BoxDecoration(
          color: widget.fill,
          borderRadius: BorderRadius.circular(widget.radius),
          border: Border.all(color: widget.border),
        ),
        child: Row(children: [
          Icon(Icons.search, size: widget.iconSize, color: widget.muted),
          const SizedBox(width: 5),
          Expanded(
            child: Align(
              alignment: Alignment.center,
              child: SizedBox(
                width: double.infinity,
                height: widget.lineH,
                child: Stack(children: [
                  if (showHint)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: LayoutBuilder(
                          builder: (ctx, c) => Align(
                            alignment: Alignment.centerLeft,
                            child: FitText(
                              text: widget.hint,
                              style: hintStyle,
                              maxWidth: c.maxWidth,
                              textAlign: TextAlign.left,
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focus,
                      style: lineStyle,
                      textAlign: TextAlign.left,
                      textAlignVertical: TextAlignVertical.center,
                      cursorHeight: widget.caretH,
                      cursorWidth: kSearchCaretWidth,
                      cursorRadius: const Radius.circular(1),
                      cursorColor: widget.caretColor ?? widget.ink,
                      strutStyle: StrutStyle(
                        fontSize: widget.fontSize,
                        height: lineH,
                        forceStrutHeight: true,
                      ),
                      decoration: const InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                      ),
                      onChanged: widget.onChanged,
                      onSubmitted: widget.onSubmitted,
                    ),
                  ),
                ]),
              ),
            ),
          ),
          if (widget.tail != null && widget.tail!.isNotEmpty) ...[
            const SizedBox(width: 4),
            Text(widget.tail!,
                style: ts(kFsMicro, color: widget.muted),
                maxLines: 1,
                softWrap: false),
          ],
        ]),
      ),
    );
    if (widget.onFrameTap == null) return field;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        /* the tap of the frame wakes the field itself: the caret
           blinks in an empty box, the search answers */
        _focus.requestFocus();
        widget.onFrameTap!.call();
      },
      child: field,
    );
  }
}
