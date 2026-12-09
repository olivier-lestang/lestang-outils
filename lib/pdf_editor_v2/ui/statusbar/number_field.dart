/* Lot 327: the shared numeric field of the status bar, the
   gabarit the page and the zoom clusters read: a fixed 38 px box
   ( the lot 295 geometry ), digits only, centered words, the
   typed number applies on Enter and on the blur, Escape leaves
   with the value of the state and never asks the screen
   anything.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../editor_style.dart';

/// The height of every field of the status bar ( lot 295 ).
const double kStatusFieldH = 38.0;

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

  final EditorPalette palette;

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
    final style = statusText(p);
    return SizedBox(
      width: widget.width,
      height: kStatusFieldH,
      child: TextField(
        controller: _controller,
        focusNode: _focus,
        textAlign: TextAlign.center,
        textAlignVertical: TextAlignVertical.center,
        style: style,
        /* the strut pins the line of the editable to the very
           metrics of the words beside it: the digits read the
           same baseline as the labels of the bar, whatever the
           font of the platform does with the leading */
        strutStyle: StrutStyle.fromTextStyle(style,
            forceStrutHeight: true),
        decoration: InputDecoration(
          isDense: true,
          /* lot 325: zero padding: the box is 38 px tall, the 12
             px of the old padding ate the room and sat the glyphs
             low, the center needs the free height to work */
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: BorderSide(color: p.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: BorderSide(color: p.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: BorderSide(color: p.accent),
          ),
        ),
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onSubmitted: (_) => _focus.unfocus(),
      ),
    );
  }
}
