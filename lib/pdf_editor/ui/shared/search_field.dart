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
     - the line box of the invite and of the words reads the
       ink-centred height of the charter ( kInkCenteredHeight ), the
       very arithmetic the badges and the fields of the status bar
       validated: the caps and the digits land on the middle of the
       frame.
   Lot 438, two repairs born on the real machine of Olivier: the
   absolute 15 px line of the comments box sat the ink about one
   pixel low ( the line reads the height of the charter now ), and
   the invite kept the FIRST slot of the stack while the words kept
   the second: when the invite walked out ( the first letter of the
   user, the focus of the bar that hides it ), Flutter paired the
   two Positioned.fill slots by their type and rebuilt the words
   from scratch, the element, the input connection and the caret
   died with it, the typing stopped at the first letter and the
   caret of the bar never showed. The slot of the invite never
   leaves the stack now, the words keep their element, their
   connection and their focus, whatever the invite does.
   Lot 439: the words still read LOW in every field on the machine of
   Olivier, whatever the arithmetic of the strut promised: the field
   stops trusting the line box and MEASURES the ink of its words (
   the tight boxes of the glyphs, shared/ink_center.dart ), the
   measured shift puts the ink on the middle of the frame, a seat
   already centred answers zero.
   Lot 440: the DIAG of the machine told the last truth: the invite (
   a bare Text ) sat right and the words ( a strut-forced TextField )
   sat low under the very same measured shift, the strut was the only
   road that parted them. The strut walks out: the words render
   through the very line box of their style, the invite and the words
   share their baseline by construction, the measured shift carries
   them together.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/shared/fit_text.dart';
import 'package:lestang_outils/shared/ink_center.dart';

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
    /* lot 438: the line box of the invite and of the words reads the
       ink-centred height of the charter, the arithmetic that lands the
       caps and the digits on the middle of the frame: the two share the
       very same box, so their centres are the same by construction */
    const lineH = kInkCenteredHeight;
    final lineBox = widget.fontSize * kInkCenteredHeight;
    final lineStyle =
        ts(widget.fontSize, color: widget.ink).copyWith(height: lineH);
    final hintStyle =
        ts(widget.fontSize, color: widget.muted).copyWith(height: lineH);
    /* lot 440: NO strut: the words ride the very path of the invite (
       the engine sits the baseline of a forced strut lower than the
       baseline of a bare style, the DIAG of the machine of Olivier
       told it ), the two share the line box of the style, their
       baselines are the same by construction */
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
                height: lineBox,
                child: Stack(children: [
                  /* lot 438: the invite keeps its slot forever, an
                     empty box rides under the words when it walks
                     out: the words never change slot, their element,
                     their input connection and their caret survive
                     the first letter and the focus of the bar */
                  Positioned.fill(
                    child: IgnorePointer(
                      /* lot 439: the invite measures its own ink ( a
                         plain Text carries no strut, the probe walks
                         bare ), the shift puts it on the middle of
                         the frame on the machine of the user */
                      child: Transform.translate(
                        offset: Offset(
                            0,
                            showHint
                                ? inkCenterShift(widget.hint, hintStyle, null)
                                : 0),
                        child: showHint
                            ? LayoutBuilder(
                                builder: (ctx, c) => Align(
                                  alignment: Alignment.centerLeft,
                                  child: FitText(
                                    text: widget.hint,
                                    style: hintStyle,
                                    maxWidth: c.maxWidth,
                                    textAlign: TextAlign.left,
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    /* lot 440: the words measure their ink the very way
                       the invite does ( a bare style, no strut ), the
                       shift carries them together, their baselines
                       stay the same whatever the words say */
                    child: Transform.translate(
                      offset: Offset(
                          0,
                          inkCenterShift(
                              widget.controller.text, lineStyle, null)),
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
                        decoration: const InputDecoration(
                          isCollapsed: true,
                          border: InputBorder.none,
                        ),
                        onChanged: widget.onChanged,
                        onSubmitted: widget.onSubmitted,
                      ),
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
