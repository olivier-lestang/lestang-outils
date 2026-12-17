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
     - the invite ( hint ) and the words of the user answer ONE
       renderer ( lot 441 ): the invite rides INSIDE the field, the
       two sit on the very baseline of the very same editable,
       whatever the width of the rail;
     - the field carries its own caret height, so an EMPTY but
       FOCUSED field still blinks its vertical bar;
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
   caret of the bar never showed.
   Lot 439: the words still read LOW in every field on the machine of
   Olivier, whatever the arithmetic of the strut promised: the field
   stopped trusting the line box and MEASURED the ink of its words (
   the tight boxes of the glyphs, shared/ink_center.dart ), the
   measured shift put the ink on the middle of the frame.
   Lot 440: the strut walked out ( the DIAG of the machine told that
   the invite and the words never sat together whatever the shared
   measured shift ), the words rendered through the very line box of
   their style.
   Lot 441: the truth the source of the framework tells: a Text and a
   TextField are TWO renderers and they never promise the same
   baseline ( flutter/flutter#184240, still open ). The overlay of
   the lots 437-440 asked two engines to agree on their own, the
   machine of Olivier answered no four times, no measured shift
   could ever join them. The overlay walks out: the invite rides
   INSIDE the field now ( InputDecoration.hintText ), the
   InputDecorator of the framework sits the hint on the very
   alphabetic baseline of the input ( baselineLayout in its source ),
   the invite and the words cannot part any more, whatever the engine
   does with the line boxes. The fit of the invite keeps its road (
   fitText measures under the exact style, the invite shrinks a
   little or loses its letters with the three points ), the seat
   keeps the line box of the charter centred in the frame, and the
   DIAG reads the REAL render of the machine: the caret of the
   editable itself, never a proxy paragraph that lied twice.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show RenderBox, RenderEditable, RenderObject;
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/shared/fit_text.dart';

/// The caret of the field: its own height, never the line of a strut
/// that an empty text answers with nothing.
const double kSearchCaretDefault = 12.0;
const double kSearchCaretWidth = 1.6;

/* lot 441: the configurations already told to the debug console (
   one DIAG line per configuration and run ) */
final Set<String> _rideTold = {};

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

  /* lot 441: the seat of the DIAG, the field itself */
  final GlobalKey _fieldKey = GlobalKey();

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

  /* lot 441: the numbers of the REAL render, one line per
     configuration: where the engine of the machine sits the line and
     the caret of the field, inside the frame. The probe of the lots
     439-440 measured a bare paragraph that never matched the
     editable; this one walks the render tree and asks the editable
     itself. */
  void _rideDiag() {
    if (!kDebugMode) return;
    if (!_rideTold.add('fs' + widget.fontSize.toString())) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final fieldBox = context.findRenderObject();
      final seat = _fieldKey.currentContext?.findRenderObject();
      if (fieldBox is! RenderBox || seat is! RenderObject) return;
      RenderEditable? editable;
      void walk(RenderObject o) {
        if (editable != null) return;
        if (o is RenderEditable) {
          editable = o;
          return;
        }
        o.visitChildren(walk);
      }
      walk(seat);
      final e = editable;
      if (e == null) return;
      final top = e.localToGlobal(Offset.zero, ancestor: fieldBox).dy;
      final caret = e.getLocalRectForCaret(const TextPosition(offset: 0));
      final caretTop =
          e.localToGlobal(caret.topLeft, ancestor: fieldBox).dy;
      debugPrint('DIAG ride fs=' + widget.fontSize.toString() +
          ' fieldH=' + fieldBox.size.height.toStringAsFixed(1) +
          ' lineTop=' + top.toStringAsFixed(2) +
          ' caret=' + caretTop.toStringAsFixed(2) + '..' +
          (caretTop + caret.height).toStringAsFixed(2));
    });
  }

  @override
  Widget build(BuildContext context) {
    final showHint = widget.controller.text.isEmpty &&
        !(widget.hideHintOnFocus && _focused);
    /* lot 438: the line box of the invite and of the words reads the
       ink-centred height of the charter, the arithmetic that lands the
       caps and the digits on the middle of the frame */
    const lineH = kInkCenteredHeight;
    final lineStyle =
        ts(widget.fontSize, color: widget.ink).copyWith(height: lineH);
    final hintBase =
        ts(widget.fontSize, color: widget.muted).copyWith(height: lineH);
    _rideDiag();
    /* lot 441: NO overlay any more, NO strut, NO measured shift: the
       invite rides inside the field, the InputDecorator of the
       framework sits it on the very alphabetic baseline of the input,
       the words and the invite cannot part */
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
              child: LayoutBuilder(
                builder: (ctx, c) {
                  /* lot 441: the invite keeps its fit: the whole
                     sentence when it fits, a little shrunk when it
                     almost fits, the three points when it does not */
                  final ambient = MediaQuery.textScalerOf(ctx);
                  final fit = fitText(widget.hint, hintBase, c.maxWidth,
                      scaler: ambient);
                  final hintStyle = fit.scale >= 1
                      ? hintBase
                      : hintBase.copyWith(
                          fontSize: widget.fontSize * fit.scale);
                  /* lot 451: NO fixed line box any more: the box read
                     fontSize * kInkCenteredHeight WITHOUT the text
                     scaler of the system, and a line scaled above it
                     ( the accessibility zoom of Windows ) was squeezed
                     into the box and read at the bottom of the frame,
                     invite included. The field now takes its NATURAL
                     line height ( the style carries kInkCenteredHeight,
                     the scaler scales it ) and the Align above
                     centres it in the frame, whatever the zoom of the
                     system */
                  return SizedBox(
                    width: c.maxWidth,
                    child: TextField(
                      key: _fieldKey,
                      controller: widget.controller,
                      focusNode: _focus,
                      style: lineStyle,
                      textAlign: TextAlign.left,
                      textAlignVertical: TextAlignVertical.center,
                      cursorHeight: widget.caretH,
                      cursorWidth: kSearchCaretWidth,
                      cursorRadius: const Radius.circular(1),
                      cursorColor: widget.caretColor ?? widget.ink,
                      /* lot 441: the invite walks INTO the field: the
                         InputDecorator sits it on the very baseline of
                         the input; the bar of the title hides it by
                         taking the hint away the moment the focus
                         walks in */
                      decoration: InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                        hintText: showHint ? fit.text : null,
                        hintStyle: hintStyle,
                      ),
                      onChanged: widget.onChanged,
                      onSubmitted: widget.onSubmitted,
                    ),
                  );
                },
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
