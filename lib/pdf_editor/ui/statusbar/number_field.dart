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
import 'package:lestang_outils/shared/box_field.dart';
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
    /* lot 453: the box of the field is the shared BoxField ( the
       framed text box of the app ): the frame ( the accent while
       the field holds the focus ), the caret, the digits only
       keyboard, the words centred in the frame ( textAlign on the
       horizontal, the Align of the box on the vertical ). The
       paper of the field stays light in both themes, the digits
       walk the black ink of the charte: the light words of the
       dark chrome would vanish on it. */
    return BoxField(
      controller: _controller,
      focusNode: _focus,
      fill: kGray100,
      border: kGray400,
      focusBorder: p.accent,
      ink: kBlack900,
      muted: kGray400,
      height: kStatusFieldH,
      width: widget.width,
      radius: 4,
      padH: 0,
      fontSize: kFsCaption,
      weight: FontWeight.w600,
      textAlign: TextAlign.center,
      caretH: kStatusCaret,
      caretW: kStatusCaretWidth,
      caretColor: kBlack900,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onSubmitted: (_) => _focus.unfocus(),
    );
  }
}
