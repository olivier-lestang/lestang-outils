/* The search bar of the conjugations, copied word for word in the
   directory of the PDF editor ( lot 456 ): the bar of the verb
   search reads its words CENTRED on the machine of Olivier since
   the first day, the framed boxes of the editor read them low (
   three lots of measured ink never healed them ). The module
   walks in with its recipe untouched: a plain TextField on the
   natural line of its font, the invite inside the field (
   InputDecoration.hintText ), the row of the bar that centres
   the line on its height, the animated frame, the tap of the
   whole bar that walks to the caller. NO strut, NO measured
   shift, NO transform, NO forced height: the ink machinery
   walked out with the module it served.
   The necessary additions of the editor alone: the colours of
   the frame ( fill, border, focusBorder, ink, muted ), the
   geometry of its boxes ( height, width, radius, padH ), the
   words at the right ( tail ), the digits keyboard, the centred
   digits, the invite that leaves with the focus.
   Lot 457 adds the last seat of the digits: the measured
   horizontal centre of the words ( wordShift ). The centred line
   box of the font reads the bearings of its glyphs, the INK sits
   a pixel or two left of the middle of the frame on the machine
   of Olivier ( the tail of the "7" of the page, the " %" of the
   zoom ): the padding of the bar moves the centring domain of
   the line, the frame never moves. Zero ( the default ) keeps
   the recipe of the conjugations untouched.
   Lot 458 seats the loupe of the invited fields on the same air
   each side: the gap after the icon reads padH itself, the air
   of its left ( the fixed 12 of the first day read 4 px wider
   than its left on the title bar and on the panel of the
   comments, both callers ride padH 8 ).
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:lestang_outils/core/style.dart';

/// The framed field of the editor, on the search bar of the
/// conjugations.
class SearchBarTemplate extends StatefulWidget {
  final TextEditingController controller;

  /// The invite of the bar; the numeric fields carry none.
  final String? hint;

  final FocusNode? focusNode;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;

  /// A tap on the frame of the bar ( the tap of the whole bar
  /// walks to the caller ).
  final VoidCallback? onTap;

  final IconData? icon;
  final double iconSize;

  /* the geometry of the frame */
  final double height;
  final double width;
  final double radius;
  final double padH;

  /* the colours of the frame */
  final Color fill;
  final Color border;
  final Color? focusBorder;
  final Color ink;
  final Color muted;

  /* the words */
  final double fontSize;
  final FontWeight? weight;
  final TextAlign textAlign;

  /// Lot 457: the measured whole-pixel horizontal lift of the
  /// words ( the numeric fields of the status bar ). The line box
  /// of the font centres, its INK reads the bearings of the
  /// glyphs and sits a pixel or two left of the middle of the
  /// frame; the padding of the bar moves the centring domain of
  /// the line the whole shift asks. Zero ( the default ) keeps
  /// the recipe of the conjugations untouched.
  final double wordShift;

  /// The words at the right of the bar ( the rank of the hit ).
  final String? tail;

  /// The numeric fields walk on digits alone.
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  /// The bar of the title hides the invite as soon as the field
  /// takes the focus.
  final bool hideHintOnFocus;

  const SearchBarTemplate(
      {super.key,
      required this.controller,
      required this.fill,
      required this.border,
      required this.ink,
      required this.muted,
      this.hint,
      this.focusNode,
      this.onSubmitted,
      this.onChanged,
      this.onTap,
      this.icon = Icons.search,
      this.iconSize = 22,
      this.height = 56,
      this.width = double.infinity,
      this.radius = 22,
      this.padH = 20,
      this.focusBorder,
      this.fontSize = kFsSubhead,
      this.weight,
      this.textAlign = TextAlign.left,
      this.wordShift = 0,
      this.tail,
      this.keyboardType,
      this.inputFormatters,
      this.hideHintOnFocus = false});

  @override
  State<SearchBarTemplate> createState() => _SearchBarTemplateState();
}

class _SearchBarTemplateState extends State<SearchBarTemplate> {
  final FocusNode _own = FocusNode();
  bool _focused = false;

  FocusNode get _focus => widget.focusNode ?? _own;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_listen);
    /* lot 456: the words of the editor wake the bar themselves: the
       invite walks out at the FIRST letter ( the callers of the
       editor pass no onChanged, the fade belongs to the bar ) */
    widget.controller.addListener(_listen);
  }

  @override
  void dispose() {
    _focus.removeListener(_listen);
    widget.controller.removeListener(_listen);
    _own.dispose();
    super.dispose();
  }

  void _listen() {
    if (mounted) setState(() => _focused = _focus.hasFocus);
  }

  @override
  Widget build(BuildContext context) {
    /* the invite answers an empty field the caller never hid with
       the focus */
    final showHint = widget.hint != null &&
        widget.controller.text.isEmpty &&
        !(widget.hideHintOnFocus && _focused);
    /* the recipe of the conjugation bar, untouched: a plain
       TextField on the natural line of its font, the invite inside
       the field, no strut, no forced height, no lift */
    final field = TextField(
      controller: widget.controller,
      focusNode: _focus,
      keyboardType: widget.keyboardType,
      inputFormatters: widget.inputFormatters,
      textAlign: widget.textAlign,
      decoration: InputDecoration(
        isCollapsed: true,
        border: InputBorder.none,
        hintStyle: TextStyle(color: widget.muted, fontSize: widget.fontSize),
        hintText: showHint ? widget.hint : null,
      ),
      style: TextStyle(
          fontSize: widget.fontSize,
          fontWeight: widget.weight,
          color: widget.ink),
      onSubmitted: widget.onSubmitted,
      onChanged: widget.onChanged,
    );
    final bar = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: widget.height,
      width: widget.width == double.infinity ? null : widget.width,
      padding: EdgeInsets.symmetric(horizontal: widget.padH)
          /* lot 457: the measured lift of the words rides the
             centring domain of the line ( twice the shift on the
             left alone ), the frame and the recipe of the
             conjugations never move */
          .add(EdgeInsets.only(left: widget.wordShift * 2)),
      decoration: BoxDecoration(
        color: widget.fill,
        border: Border.all(
            color: (_focused && widget.focusBorder != null)
                ? widget.focusBorder!
                : widget.border),
        borderRadius: BorderRadius.circular(widget.radius),
      ),
      child: Row(children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: widget.iconSize, color: widget.muted),
          /* lot 458: the air after the loupe reads padH itself,
             the air of its left, never the fixed 12 of the first
             day ( the invited fields of the title bar and of the
             panel of the comments ride 8 each side ) */
          SizedBox(width: widget.padH),
        ],
        Expanded(child: field),
        if (widget.tail != null && widget.tail!.isNotEmpty) ...[
          const SizedBox(width: 4),
          Text(widget.tail!,
              style: TextStyle(
                  fontSize: widget.fontSize - 1, color: widget.muted),
              maxLines: 1,
              softWrap: false),
        ],
      ]),
    );
    return widget.onTap == null
        ? bar
        : GestureDetector(
            /* lot 456: the tap of the frame wakes the field itself
               first ( the editor asked: the caret blinks in the
               empty box ), then walks to the caller */
            onTap: () {
              _focus.requestFocus();
              widget.onTap!();
            },
            behavior: HitTestBehavior.opaque,
            child: bar);
  }
}
