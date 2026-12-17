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
   shift, the strut was the only road that parted them.
   Lot 456: the box walks the search bar of the CONJUGATIONS (
   ui/shared/search_bar.dart, the copy of the verb search ): the
   measured ink of the lots 439-455 walked out, the digits ride
   the natural line of their font and the row of the bar centres
   it on the frame.
   Lot 457: the machine of Olivier read the DIGITS a pixel or two
   left of the middle of the frame ( the tail of the "7" of the
   page, the " %" of the zoom read the widest right gap ): the
   recipe of the conjugations centres the LINE BOX of the font,
   the ink reads the bearings of its glyphs and never centres by
   itself. The field measures the HORIZONTAL ink of its own words
   now ( statusWordShift, the same bare paragraph of the engine
   the vertical probe of the 439 read, never the shared module )
   and hands its whole-pixel answer to the bar: the ink sits on
   the middle of the frame, the sub-pixel answers never move.
   Lot 458: the answer follows the typing itself. The build
   alone read the words once, a keystroke kept the seat of its
   predecessor for the frames the parent never rebuilt ( the
   digits of one, two, three places never sit the same ): the
   field listens to its controller and retells the bar at every
   change of its words.
   SPDX-License-Identifier: MIT. */

import 'dart:ui' as ui show BoxWidthStyle, ParagraphBuilder,
    ParagraphConstraints, ParagraphStyle, TextDirection, TextStyle;

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/search_bar.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// The height of every field of the status bar. Lot 295 read 38,
/// lot 430 brings it to 28: the frame of the mockup ( the fields of
/// the status bar of Edge and of Acrobat ), the bar of 45 keeps the
/// field on its middle.
const double kStatusFieldH = 28.0;

/* the configurations already told to the debug console ( one DIAG
   line per configuration and run ) */
final Set<String> _told = {};

/// Lot 457: the whole-pixel horizontal shift that puts the INK of
/// [text] on the middle of its line box, measured under
/// [fontSize] and [weight] the way the engine really lays the
/// words out. The centred line box of the font carries the
/// bearings of its glyphs ( the ink sits a pixel or two left on
/// the machine of Olivier ), a positive answer shifts the words
/// RIGHT ( the ink read left, the case of the digits of the
/// status bar ), a negative shifts them left, zero answers a
/// line whose ink already centres.
double statusWordShift(String text, double fontSize, FontWeight? weight) {
  final words = text.isEmpty ? '1' : text;
  final builder = ui.ParagraphBuilder(ui.ParagraphStyle(
    textDirection: ui.TextDirection.ltr,
    fontSize: fontSize,
    fontWeight: weight,
  ))
    ..pushStyle(ui.TextStyle(fontSize: fontSize, fontWeight: weight))
    ..addText(words);
  final paragraph = builder.build()
    ..layout(const ui.ParagraphConstraints(width: 10000));
  final boxes = paragraph.getBoxesForRange(0, words.length,
      boxWidthStyle: ui.BoxWidthStyle.tight);
  /* lot 457: the WIDTH of the paragraph answers the width of its
     CONSTRAINT ( the probe lays at 10000 ), the line box of the
     words is the LONGEST LINE of the engine alone: the first
     push read the constraint and the shift threw the words
     10000 px wide away from their frame */
  final lineW = paragraph.longestLine;
  var raw = 0.0;
  var left = 0.0;
  var right = 0.0;
  if (boxes.isNotEmpty) {
    left = boxes.first.left;
    right = boxes.first.right;
    for (final b in boxes) {
      if (b.left < left) left = b.left;
      if (b.right > right) right = b.right;
    }
    raw = lineW / 2 - (left + right) / 2;
  }
  if (kDebugMode) {
    final key = 'word|$fontSize|$weight';
    if (_told.add(key)) {
      debugPrint('DIAG word shift fs=$fontSize w=$weight '
          'text="$words" line=${lineW.toStringAsFixed(2)} '
          'ink=${left.toStringAsFixed(2)}..${right.toStringAsFixed(2)} '
          'shift=${raw.toStringAsFixed(2)}');
    }
  }
  paragraph.dispose();
  /* sub-pixel: the line already centres, the glyphs never blur */
  if (raw.abs() < 0.5) return 0;
  /* whole logical pixels: the shift stays crisp on the screen of
     the user ( his scale reads 100 % ) */
  return raw.roundToDouble();
}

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
    /* lot 458: the words retell their own seat at every
       keystroke, the measured shift never stays one step behind
       the words of the machine */
    _controller.addListener(_onWords);
  }

  @override
  void didUpdateWidget(covariant StatusNumberField old) {
    super.didUpdateWidget(old);
    /* the state walked under the field ( an arrow, the slider ):
       the words follow when the user does not type */
    if (!_focus.hasFocus && old.value != widget.value) {
      _controller.text = widget.value;
    }
    /* lot 458: the caller walks its words under another
       controller ( the zoom rides the node of its panel ), the
       listener follows the controller it listens to */
    final oldC = old.controller ?? _ownController;
    final newC = _controller;
    if (oldC != newC) {
      oldC?.removeListener(_onWords);
      newC.addListener(_onWords);
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    _controller.removeListener(_onWords);
    _ownFocus?.dispose();
    _ownController?.dispose();
    super.dispose();
  }

  /* lot 458: the words walked ( a keystroke, the state, the
     Escape road ), the field retells its measured seat to the
     bar */
  void _onWords() {
    if (mounted) setState(() {});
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
    /* lot 456: the box of the field is the search bar of the
       conjugations ( the copy of the verb search ): the frame (
       the accent while the field holds the focus ), the digits
       only keyboard, the words centred in the frame ( textAlign on
       the horizontal, the row of the bar on the vertical ). The
       paper of the field stays light in both themes, the digits
       walk the black ink of the charte: the light words of the
       dark chrome would vanish on it. */
    return SearchBarTemplate(
      controller: _controller,
      focusNode: _focus,
      hint: null,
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
      /* lot 457: the ink of the digits sits on the middle of the
         frame ( the line box of the font never centres it ), the
         bar moves the centring domain of the line by the measured
         answer */
      wordShift: statusWordShift(
          _controller.text, kFsCaption, FontWeight.w600),
      icon: null,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onSubmitted: (_) => _focus.unfocus(),
    );
  }
}
