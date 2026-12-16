/* Lot 327: the shared numeric field of the status bar, the
   gabarit the page and the zoom clusters read: a fixed box,
   digits only, centered words, the typed number applies on Enter
   and on the blur, Escape leaves with the value of the state and
   never asks the screen anything.
   Lot 430: the box measures 28 px ( Olivier asked the frame of the
   mockup back, the bar keeps its 45 ), the frame is CENTRED in the
   bar and the digits are centred in the frame, horizontally and
   vertically, by construction ( see the build ).
   Lot 439: the construction centred the LINE BOX, the machine of
   Olivier kept reading the digits LOW: the field measures the INK of
   its words now ( shared/ink_center.dart ) and lifts them the whole
   pixels the engine really left them low.
   Lot 440: the DIAG of the machine told the last truth: the invite of
   the search fields ( a bare Text ) sat right and the words ( a
   strut-forced TextField ) sat low under the very same measured
   shift, the strut was the only road that parted them. The strut
   walks out: the engine scales the ascent of a forced strut by the
   height ratio and sits its baseline under the middle, the digits
   ride the BARE line box of their style, the frame centres it and
   their ink lands on its middle by construction.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// The height of every field of the status bar. Lot 295 read 38,
/// lot 430 brings it to 28: the frame of the mockup ( the fields of
/// the status bar of Edge and of Acrobat ), the bar of 45 keeps the
/// field on its middle.
const double kStatusFieldH = 28.0;

/// Lot 436: the caret of the numeric fields, its width and its height.
/// The fields of the bar read their caret the way the box of the search
/// does: an explicit height, never the line of a strut that an empty
/// text leaves at zero.
const double kStatusCaret = 14;
const double kStatusCaretWidth = 1.4;

/// The numeric input field of the status bar.
class StatusNumberField extends StatefulWidget {
  const StatusNumberField({
    super.key,
    required this.palette,
    required this.width,
    required this.value,
    required this.min,
    required this.max,
    required this.onApply,
    this.format,
    this.focusNode,
    this.controller,
    this.onFocusGained,
    this.onFocusLost,
  });

  final Palette palette;

  /// The width of the box, 34 for the page, 46 for the zoom.
  final double width;

  /// The words of the field when the user does not type, the
  /// value of the state ( "2", "100 %" ).
  final String value;

  /// The range the typed number clamps to, the count of pages,
  /// the range of the zoom.
  final int min;
  final int max;

  /// The typed number on Enter and on the blur, already clamped.
  final ValueChanged<int> onApply;

  /// The words of the field once a number applied, the " %"
  /// tail of the zoom; the plain number when the caller reads
  /// none.
  final String Function(int v)? format;

  /// The node of the caller when it owns the focus ( the zoom
  /// panel rides the focus ), null when the field owns it.
  final FocusNode? focusNode;

  /// The controller of the caller when it owns the words ( the
  /// zoom preset writes the field before it unfocuses ), null
  /// when the field owns it.
  final TextEditingController? controller;

  /// The focus walked in: the zoom opens its panel.
  final VoidCallback? onFocusGained;

  /// The focus walked out: the zoom closes its panel. The typed
  /// number applies right after the call.
  final VoidCallback? onFocusLost;

  @override
  State<StatusNumberField> createState() => _StatusNumberFieldState();
}

class _StatusNumberFieldState extends State<StatusNumberField> {
  FocusNode? _ownFocus;
  TextEditingController? _ownController;
  bool _canceling = false;
  /* lot 366: the border of the shell reads the focus, the field
     itself carries no decoration anymore */
  bool _focused = false;

  FocusNode get _focus =>
      widget.focusNode ??
      (_ownFocus ??= FocusNode(
          onKeyEvent: (node, event) => _onKey(event)));

  TextEditingController get _controller =>
      widget.controller ??
      (_ownController ??= TextEditingController(text: widget.value));

  /* Escape leaves the field with the words of the state, the
     typed number never reaches the screen */
  KeyEventResult _onKey(KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      _canceling = true;
      _controller.text = widget.value;
      _focus.unfocus();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void initState() {
    super.initState();
    /* the node of the caller rides the same Escape road: the
       gabarit wires its handler on the borrowed node the way it
       wires its own, the handler the caller set walks after
       whenever the road is not the Escape */
    if (widget.focusNode != null) {
      final prior = widget.focusNode!.onKeyEvent;
      widget.focusNode!.onKeyEvent = (node, event) {
        final r = _onKey(event);
        if (r == KeyEventResult.handled) return r;
        return prior?.call(node, event) ?? KeyEventResult.ignored;
      };
    }
    _focus.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(covariant StatusNumberField old) {
    super.didUpdateWidget(old);
    /* the state walked under the field ( an arrow, the slider ):
       the words follow when the user does not type */
    if (!_focus.hasFocus && old.value != widget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    _ownFocus?.dispose();
    _ownController?.dispose();
    super.dispose();
  }

  /* the blur applies the typed number the way Enter does: the
     field never swallows a value the user believed in, except on
     the Escape road, the words already read the state again */
  void _onFocus() {
    /* lot 366: the shell repaints its border the moment the focus
       walks in or out */
    if (mounted) setState(() => _focused = _focus.hasFocus);
    if (_focus.hasFocus) {
      _canceling = false;
      widget.onFocusGained?.call();
      return;
    }
    widget.onFocusLost?.call();
    if (_canceling) {
      _canceling = false;
      return;
    }
    _apply();
  }

  void _apply() {
    final m = RegExp(r'\d+').firstMatch(_controller.text);
    if (m == null) {
      _controller.text = widget.value;
      return;
    }
    final v = int.parse(m.group(0)!).clamp(widget.min, widget.max);
    widget.onApply(v);
    _controller.text = widget.format?.call(v) ?? '$v';
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    /* lot 426: the ground and the frame of the charte ( kGray100
       and kGray400, the accent of the window while the field
       holds the focus ), the digits centred in the box. The paper
       of the field stays light in both themes, so the digits walk
       the black ink of the charte: the light words of the dark
       chrome would vanish on it. */
    /* lot 436: the digits read the size of the mockup ( 11.5 px, the
       .pgval and the .zoomval of the charte ) in semibold, and they
       carry kInkCenteredHeight: the line box is tall enough for the
       caps to land on the middle of the frame, the descender space of
       the font stays under the baseline and pushes nothing ( a line of
       the whole em box read one pixel low, Olivier counted it ) */
    final digits = ts(kFsCaption, weight: FontWeight.w600, color: kBlack900)
        .copyWith(height: kInkCenteredHeight);
    /* lot 440: NO strut any more: the engine scales the ascent of a
       forced strut by the height ratio, the baseline of the digits
       fell under the middle of their frame on the real machine ( the
       DIAG told it: same measured shift, the invite of the search
       fields sat right, the words sat low ). The style alone carries
       the height, the line box of the digits centres in the frame
       and their ink lands on its middle by construction. */
    /* lot 366: the frame and the centering split their jobs. The
       shell draws the border, the box and its center; the field
       inside keeps a collapsed input ( one line, no padding, no
       decoration ): its line box wears the very metrics of the
       words beside it, the center of the shell sits it on the
       baseline of the labels, whatever the leading of the
       platform does. The old road ( textAlignVertical inside a
       decorated InputDecorator ) sat the digits one to two
       pixels low on Windows. */
    /* lot 427: the digits walk the WHOLE width of the box. The old
       road handed the field to an Align: the loose constraints let
       the editable shrink-wrap its words, the decorator sat that
       small box on the left of the field and textAlign had no room
       left to centre anything, so a one digit page read at the left
       of its frame ( Olivier saw it twice ). The seat below is a
       TIGHT width, the width of the box minus its two pixels of
       frame: the editable spans it and the centre of the words is
       the centre of the field, whatever the number of digits. */
    return Container(
      width: widget.width,
      height: kStatusFieldH,
      decoration: BoxDecoration(
        color: kGray100,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: _focused ? p.accent : kGray400),
      ),
      /* lot 430: the frame is centred in the bar by the Row of the
         status bar, the field is centred in the frame by this Center,
         the digits are centred in the field by textAlign. Each seat
         answers ONE question, so no padding of a decoration can push
         the words off the middle again ( Olivier saw them left of
         their frame, then riding high ). */
      child: Center(
        child: SizedBox(
          width: widget.width - 2,
          /* lot 437: the seat keeps the WHOLE width of the inner box
             ( the width minus its two pixels of frame ) and the Center
             above centres the line box of the digits on the height of
             the frame: the centre of the words is the centre of the
             frame on both axes by construction, whatever the padding
             of a decoration or the leading of the platform */
          /* lot 440: the digits ride the BARE line box of their style:
             the strut sat their baseline low ( the engine scales the
             ascent of a forced strut by the height ratio, the DIAG of
             the machine of Olivier told it ), the measured shift of
             the font box centred the empty descent under digits that
             never descend. The line box centres here, the baseline
             sits half a cap above its middle, the digits land on the
             middle of the frame by construction */
          child: TextField(
            controller: _controller,
            focusNode: _focus,
            textAlign: TextAlign.center,
            textAlignVertical: TextAlignVertical.center,
            /* Lot 436: the digits walk the box of their INK alone. The
               strut of the old road forced a line of the whole font
               ( ascent, leading, descent ): the box of the field was
               taller than the digits and its centre sat above their
               ink, so the numbers read high in their frame however the
               seats above centred it ( Olivier counted the same defect
               three times ). The style carries kInkCenteredHeight now
               ( see the digits above ) and the behaviour stays the
               DEFAULT one, the flags that drop the first ascent would
               undo the arithmetic: the box of the line IS the box that
               puts the caps on the middle, and textAlign does the same
               work on the horizontal axis. */
            style: digits,
            /* lot 440: no strut: the line of an EMPTY field exists
               through the height of the style, the caret blinks, and
               the words render through the very path of the invite of
               the search fields */
            cursorColor: kBlack900,
            cursorWidth: kStatusCaretWidth,
            cursorHeight: kStatusCaret,
            /* a collapsed input owns no padding and no decorator: the
               shell above owns the geometry. Lot 366: border none keeps
               the InputDecorator from drawing its underline under the
               digits ( it covers the enabled and the focused states ) */
            decoration: const InputDecoration(
                isCollapsed: true, border: InputBorder.none),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onSubmitted: (_) => _focus.unfocus(),
          ),
        ),
      ),
    );
  }
}
