/* Lot 453: the ONE framed text box of the application, the simple
   road Olivier asked for: a box ( its dimensions, its corner radius,
   its fill, its border ), a text zone inside it ( vertically
   centred, left aligned by default, the caret blinks as soon as the
   field takes the focus ), and an invite ( the hint ) that leaves
   the moment the field is active ( focused, or words typed ). The
   four fields of the PDF editor call it: the title search, the
   comments search, the page number, the zoom.
   The arguments of the constructor:
     - width / height / radius / padH: the geometry of the box;
     - fill / border / focusBorder / ink / muted: the colors of the
       wash, of the frame ( the accent while the field holds the
       focus when focusBorder is set ), of the words, of the invite
       and of the icon;
     - icon / iconSize: the icon at the left of the box, none when the
       icon is null;
     - tail: the words at the right of the box ( the rank of the
       hit of the title search );
     - hint, controller, focusNode, onChanged, onSubmitted: the field;
     - fontSize, weight, textAlign: the words;
     - caretH, caretW, caretColor: the blinking bar of the caret;
     - keyboardType, inputFormatters: the numeric fields ride on
       digits;
     - onFrameTap: a tap on the frame wakes the field itself;
     - hideHintOnFocus: the invite leaves as soon as the focus walks
       in, so the caret never sits under the grey words.
   Lot 454: the line box centred is not the ink centred. The real
   font of the machine sits its glyphs LOW inside the line box (
   the story of the lots 436-440 ), the measured probe of
   ink_center.dart reads the shift back and the box lifts the
   line the whole pixels the engine really left it low: the
   words of every field land on the middle of the frame on the
   machine of the user, a machine whose seat already centres
   answers zero ( the sub-pixel offsets never move, the glyphs
   never blur ).
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lestang_outils/core/numerals.dart' show kLatinFont;
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/shared/ink_center.dart';

/// One framed text box, the shared module of the fields.
class BoxField extends StatefulWidget {
  const BoxField({
    super.key,
    required this.controller,
    required this.fill,
    required this.border,
    required this.ink,
    required this.muted,
    this.hint,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.height = 28,
    this.width = double.infinity,
    this.radius = 4,
    this.padH = 8,
    this.fontSize = kFsCaption,
    this.weight = FontWeight.normal,
    this.textAlign = TextAlign.left,
    this.icon,
    this.iconSize = 11,
    this.tail,
    this.onFrameTap,
    this.hideHintOnFocus = false,
    this.caretH = 14,
    this.caretW = 1.4,
    this.caretColor,
    this.focusBorder,
    this.keyboardType,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final String? hint;

  /// The wash of the frame, its border, its border while the field
  /// holds the focus ( null keeps the plain border ), the ink of the
  /// words, the grey of the invite and of the icon.
  final Color fill;
  final Color border;
  final Color? focusBorder;
  final Color ink;
  final Color muted;

  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  final double height;
  final double width;
  final double radius;
  final double padH;
  final double fontSize;
  final FontWeight weight;
  final TextAlign textAlign;

  /// The icon at the left of the box, none when null.
  final IconData? icon;
  final double iconSize;

  /// The words at the right of the box ( the rank of the hit ).
  final String? tail;

  /// A tap on the frame itself ( the padding around the words ).
  final VoidCallback? onFrameTap;

  final bool hideHintOnFocus;

  final double caretH;
  final double caretW;
  final Color? caretColor;

  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<BoxField> createState() => _BoxFieldState();
}

class _BoxFieldState extends State<BoxField> {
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

  /* lot 454: the ink lifts already measured, one probe per size
     and weight ( the paragraph measure is cheap but the build of
     a field walks often ) */
  static final Map<String, double> _inkShifts = {};

  /// Lot 454: the whole-pixel lift that puts the INK of the words
  /// on the middle of the frame, measured under the very size,
  /// weight and font of the field and scaled with the text scaler
  /// of the machine.
  double _inkLift(BuildContext context) {
    final key = '${widget.fontSize}|${widget.weight.index}';
    final base = _inkShifts[key] ??= inkCenterShift(
        '1',
        ts(widget.fontSize, weight: widget.weight).copyWith(
            height: kInkCenteredHeight, fontFamily: kLatinFont),
        null);
    return base * MediaQuery.textScalerOf(context).scale(1.0);
  }

  @override
  Widget build(BuildContext context) {
    /* the invite answers an empty field the user never activated: the
       moment the field is active ( focus, or words typed ), the
       invite walks out and the caret alone stays */
    final showHint = widget.hint != null &&
        widget.controller.text.isEmpty &&
        !(widget.hideHintOnFocus && _focused);
    final box = Container(
      width: widget.width == double.infinity ? null : widget.width,
      height: widget.height,
      padding: EdgeInsets.symmetric(horizontal: widget.padH),
      decoration: BoxDecoration(
        color: widget.fill,
        borderRadius: BorderRadius.circular(widget.radius),
        border: Border.all(
            color: (_focused && widget.focusBorder != null)
                ? widget.focusBorder!
                : widget.border),
      ),
      child: Row(children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: widget.iconSize, color: widget.muted),
          const SizedBox(width: 5),
        ],
        Expanded(
          /* the Align centres the natural line of the field on the
             height of the frame, whatever the text scaler of the
             system: the line box is never forced taller than the
             frame, the words never read at the bottom of it.
             Lot 454: the line box centred is not the ink centred,
             the measured lift of _inkLift walks the line the whole
             pixels the real font of the machine left it low */
          child: Transform.translate(
            offset: Offset(0, _inkLift(context)),
            child: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: double.infinity,
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  style: ts(widget.fontSize,
                          weight: widget.weight, color: widget.ink)
                      .copyWith(height: kInkCenteredHeight),
                  textAlign: widget.textAlign,
                  textAlignVertical: TextAlignVertical.center,
                  cursorHeight: widget.caretH,
                  cursorWidth: widget.caretW,
                  cursorColor: widget.caretColor ?? widget.ink,
                  keyboardType: widget.keyboardType,
                  inputFormatters: widget.inputFormatters,
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: showHint ? widget.hint : null,
                    hintStyle: ts(widget.fontSize, color: widget.muted)
                        .copyWith(height: kInkCenteredHeight),
                  ),
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                ),
              ),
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
    );
    if (widget.onFrameTap == null) return box;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        /* the tap of the frame wakes the field itself: the caret
           blinks in an empty box */
        _focus.requestFocus();
        widget.onFrameTap!.call();
      },
      child: box,
    );
  }
}
