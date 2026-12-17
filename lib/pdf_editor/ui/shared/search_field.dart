/* Lot 453: the search field of the editor is a BoxField now ( the
   shared framed box, lib/shared/box_field.dart ): the box, the
   vertically centred left aligned text zone, the blinking caret and
   the invite that leaves when the field is active. The shrinking
   measure of the invite, the debug probe of the render tree and the
   intermediate layout builder of the lots 437-451 walk out: the
   Align of the box centres the natural line of the field on the
   height of the frame, whatever the text scaler of the system.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';
import 'package:lestang_outils/shared/box_field.dart';

/// The caret of the field: its own height, never the line of a strut
/// that an empty text answers with nothing.
const double kSearchCaretDefault = 12.0;
const double kSearchCaretWidth = 1.6;

/// One framed search field of the editor.
class EditorSearchField extends StatelessWidget {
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
  Widget build(BuildContext context) => BoxField(
        controller: widget.controller,
        hint: widget.hint,
        fill: widget.fill,
        border: widget.border,
        ink: widget.ink,
        muted: widget.muted,
        focusNode: widget.focusNode,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        height: widget.height,
        width: widget.width,
        radius: widget.radius,
        padH: widget.padH,
        fontSize: widget.fontSize,
        icon: Icons.search,
        iconSize: widget.iconSize,
        tail: widget.tail,
        onFrameTap: widget.onFrameTap,
        hideHintOnFocus: widget.hideHintOnFocus,
        caretH: widget.caretH,
        caretW: kSearchCaretWidth,
        caretColor: widget.caretColor,
      );
}
