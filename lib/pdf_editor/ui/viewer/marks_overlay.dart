/* Lot 287: the drawing layer of the v2 viewer, above the rendered
   page. The active ribbon tool draws here ( text, shapes, line,
   arrow, highlight, freehand, redact ), the eraser removes what
   the tap hits, the select tool picks and moves the marks. The pan
   handlers stay null in the plain select mode so the page keeps
   scrolling under the finger.
   Lot 295: the stage factor runs from PDF points to pixels ( it
   was inverted, a drawn box landed small and near the top left
   corner and the hit test missed it ), the drawing tools wear
   the precise cross of the mouse, the text tool drags a
   transparent box and asks its words inside, the hover of a mark
   shows its author, and the selection counts inside the page.
   SPDX-License-Identifier: MIT. */

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lestang_outils/pdf_editor/model/comment_threads.dart'
    show threadKindOfMark;
import 'package:flutter/gestures.dart' show PointerHoverEvent;
import 'package:flutter/services.dart' show HardwareKeyboard;
import 'package:lestang_outils/core/l10n.dart' show Translator;
import 'package:lestang_outils/pdf_editor/model/mark_runs.dart'
    show PdfRunStyleDelta, runsStyleInRange;
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';

import 'package:lestang_outils/shared/palette_editor.dart';
import 'package:lestang_outils/pdf_editor/model/marks_store.dart';

/// The default box of a text mark the plain tap drops, in PDF
/// points ( a drag draws its own box ).
const double kTextMarkDefaultW = 220.0;

/// The default height of the box of the plain tap.
const double kTextMarkDefaultH = 28.0;

/// The width the author tip asks for, stage pixels.
const double kAuthorTipW = 150.0;

/// Lot 316: the swatches of the colour ask of the format bar, the
/// palette of the annotation tools.
const List<int> kTextStyleColors = [
  0xffdc2626,
  0xff2563eb,
  0xff16a34a,
  0xffea580c,
  0xff7c3aed,
  0xff111827,
];

/// The height of the format bar of the inline editor, stage pixels.
const double kFormatBarH = 30.0;

/// The interactive marks layer of one page.
class MarksOverlay extends StatefulWidget {
  const MarksOverlay({
    super.key,
    required this.page,
    required this.pdfW,
    required this.pdfH,
    required this.tool,
    required this.marks,
    required this.selected,
    required this.onAdd,
    required this.onEraseAt,
    required this.onSelect,
    required this.onMoveSelected,
    required this.onTextAt,
    required this.onEditText,
    required this.onResizeSelected,
    required this.onRotateSelected,
    required this.onCommitText,
    required this.onAddComment,
    this.onOpenThread,
    required this.onGestureStart,
    required this.onGestureEnd,
    required this.translator,
    this.multi = const {},
    this.onToggleSelect,
    this.textEditing = false,
    this.textSelect = false,
    this.onStyleText,
  });

  final int page;
  final double pdfW;
  final double pdfH;
  final String tool;
  final List<PdfMarkModel> marks;

  /// The index of the selected mark INSIDE [marks] ( the list of
  /// the page ), -1 when none: the store owns the global index.
  final int selected;

  /// Lot 300: the local indices of the Ctrl-selected marks of the
  /// page, the painter frames them ( the primary mark keeps the
  /// grab handles ).
  final Set<int> multi;

  /// Lot 300: the Ctrl tap of a mark toggles it in the Ctrl
  /// selection, null when the screen has no store behind.
  final ValueChanged<int>? onToggleSelect;

  final void Function(PdfMarkModel) onAdd;
  final void Function(double, double) onEraseAt;
  final void Function(int) onSelect;
  final void Function(double, double) onMoveSelected;

  /// Lot 298: the store brackets a drag: one snapshot at the
  /// grab, one undo op at the release ( the whole gesture lands
  /// on the stack, never one entry per pixel ).
  final VoidCallback onGestureStart;
  final VoidCallback onGestureEnd;

  /// Asks the words of a text mark inside a box ( PDF points, the
  /// drag passes its box, the plain tap the default box ).
  final void Function(double x, double y, double w, double h) onTextAt;
  final void Function() onEditText;

  /// Lot 298: replaces the geometry of the selected mark while a
  /// grab handle drags ( PDF points, the freehand scales its ink ).
  final void Function(double x, double y, double w, double h,
      List<double> points) onResizeSelected;

  /// Lot 340: replaces the angle of the rotation handle of the
  /// selected framed mark ( whole degrees 0..359, the drag snaps
  /// to the multiples of 90 ), the store owns the undo op of the
  /// whole gesture.
  final ValueChanged<int> onRotateSelected;

  /// Lot 298: commits the words of the inline editor of the
  /// selected text mark, an empty answer drops the mark.
  final ValueChanged<String> onCommitText;

  /// Lot 298, lot 347: opens the comment entry of the selected
  /// mark ( the double tap of any object that is not an upright
  /// text box, the words walk into the comments panel ).
  final VoidCallback onAddComment;

  /// Lot 419: opens or creates the comment thread of the selected
  /// mark ( the double tap of the objects that carry one: the
  /// highlight, the shapes and the rest ), null when the screen
  /// wires no thread.
  final VoidCallback? onOpenThread;

  /// Lot 298: true while the selected text mark takes its words
  /// inline: the box carries its caret, Enter or a click away
  /// commits.
  final bool textEditing;

  /// Lot 401: the page carries the words of the OCR, the select
  /// tool wears the beam of the text over the stage.
  final bool textSelect;

  /// Lot 316: the glossary of the tooltips of the format bar.
  final Translator translator;

  /// Lot 316: styles a range of the words of the inline editor (
  /// the format bar above the box ): the words of the editor walk
  /// along, the covered fragments split at the boundaries. Null
  /// hides the bar.
  final void Function(int start, int end, String text,
      PdfRunStyleDelta delta)? onStyleText;

  @override
  State<MarksOverlay> createState() => _MarksOverlayState();
}

class _MarksOverlayState extends State<MarksOverlay> {
  bool _drawing = false;
  bool _moving = false;
  double _x1 = 0, _y1 = 0, _mx = 0, _my = 0;
  final List<double> _points = [];
  PdfMarkModel? _draft;

  /* lot 298: the grab handle a pan holds ( the ids of
     [handleCenters] ), the mark frozen at the grab, and the two
     pieces of the inline text editor */
  int _resizeHandle = -1;
  PdfMarkModel? _resizeBase;
  /* lot 340: the rotation drag: the mark frozen at the grab, the
     angle of the pointer at the grab, the handle follows the
     pointer without a jump whatever the angle it starts from */
  bool _rotating = false;
  PdfMarkModel? _rotateBase;
  double _rotateGrab = 0;
  final _textCtl = TextEditingController();
  final _focus = FocusNode();

  /* lot 298: the stage point of the last tap, the double tap
     reads it to find the mark under the click */
  Offset? _lastTap;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _focus.dispose();
    _textCtl.dispose();
    super.dispose();
  }

  /* lot 298: the editor commits when its caret leaves ( Enter,
     a click anywhere on the page ), the screen owns the truth of
     the editing session */
  void _onFocusChange() {
    if (!widget.textEditing) return;
    if (!_focus.hasFocus) _commitText();
  }

  @override
  void didUpdateWidget(MarksOverlay old) {
    super.didUpdateWidget(old);
    if (widget.textEditing && !old.textEditing) {
      final m = _editingMark();
      if (m != null) {
        _textCtl.text = m.text;
        _focus.requestFocus();
      }
    }
  }

  void _commitText() {
    if (!widget.textEditing) return;
    widget.onCommitText(_textCtl.text.trim());
  }

  /* the selected mark of the page when it is a text box, null
     otherwise */
  PdfMarkModel? _editingMark() {
    final i = widget.selected;
    if (i < 0 || i >= widget.marks.length) return null;
    final m = widget.marks[i];
    /* lot 340: the inline editor stays upright, a turned text
       box answers its words through the info dialog */
    return m.type == PdfMarkType.typewriter && m.rotation == 0 ? m : null;
  }

  /* lot 295: stage pixels per PDF point, both axes: the pointer
     divides, the painter multiplies, one factor each way */
  double _sx = 1, _sy = 1;
  double _w = 0;

  /* lot 295: the author tip follows the hover, anchored where the
     hover of the mark begins */
  String? _hoverAuthor;
  bool _hoverHit = false;
  double _hoverX = 0, _hoverY = 0;

  bool get _draws => widget.tool != 'select' && widget.tool != 'hand';

  bool get _canMove => widget.tool == 'select' && widget.selected >= 0;

  double _px(Offset o) => o.dx / _sx;

  double _py(Offset o) => o.dy / _sy;

  /* lot 298: the id of the grab handle under one point of the
     stage, -1 when none: the handles answer before the move */
  int _handleHit(Offset stage) {
    final i = widget.selected;
    if (i < 0 || i >= widget.marks.length) return -1;
    final cs = handleCenters(widget.marks[i], _sx, _sy);
    for (var h = 0; h < cs.length; h++) {
      if ((stage - cs[h]).distance <= 7) return h;
    }
    return -1;
  }

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(
        Theme.of(context).brightness == Brightness.dark);
    return LayoutBuilder(builder: (context, constraints) {
      _sx = constraints.maxWidth > 0
          ? constraints.maxWidth / widget.pdfW
          : 1;
      _sy = constraints.maxHeight > 0
          ? constraints.maxHeight / widget.pdfH
          : 1;
      _w = constraints.maxWidth;
      return MouseRegion(
        /* lot 450: under the hand tool the page never answers
           with its own cursor, the open hand of the viewer wins */
        cursor: widget.tool == 'hand' ? MouseCursor.defer : _cursor,
        onHover: _onHover,
        onExit: (_) => _clearHover(),
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          /* lot 298: the gestures sleep while the inline editor of
             a text box holds the caret, a click anywhere commits */
          onPanStart: widget.textEditing
              ? null
              : _draws
                  ? _onPanStart
                  : _canMove
                      ? _onMoveStart
                      : null,
          onPanUpdate: widget.textEditing
              ? null
              : _draws
                  ? _onPanUpdate
                  : _canMove
                      ? _onMoveUpdate
                      : null,
          onPanEnd: widget.textEditing
              ? null
              : _draws
                  ? _onPanEnd
                  : _canMove
                      ? _onMoveEnd
                      : null,
          onTapUp: _onTapUp,
          /* lot 298: the double tap answers under every tool, the
             info dialog and the inline editor walk from the mark
             the click lands on */
          onDoubleTap: widget.textEditing ? null : _onDoubleTap,
          child: Stack(children: [
            CustomPaint(
              painter: _MarksPainter(
                marks: widget.marks,
                selected: widget.selected,
                multi: widget.multi,
                draft: _draft,
                sx: _sx,
                sy: _sy,
                skipImages: true,
              ),
              child: const SizedBox.expand(),
            ),
            ...[
              for (final m in widget.marks)
                if (m.type == PdfMarkType.image &&
                    m.imageBytes != null && m.imageBytes!.isNotEmpty)
                  Positioned(
                    left: m.x * _sx,
                    top: m.y * _sy,
                    width: m.w * _sx,
                    height: m.h * _sy,
                    child: IgnorePointer(
                      child: Transform.rotate(
                        angle: norm360(m.rotation) * math.pi / 180,
                        alignment: Alignment.center,
                        child: Opacity(
                          opacity: m.opacity,
                          child: Image.memory(
                            Uint8List.fromList(m.imageBytes!),
                            fit: BoxFit.fill,
                            gaplessPlayback: true,
                          ),
                        ),
                      ),
                    ),
                  ),
            ],
            CustomPaint(
              painter: _MarksPainter(
                marks: widget.marks,
                selected: widget.selected,
                multi: widget.multi,
                sx: _sx,
                sy: _sy,
                imageFramesOnly: true,
              ),
              child: const SizedBox.expand(),
            ),
            if (widget.textEditing && _editingMark() != null)
              _inlineTextEditor(p),
            /* lot 316: the format bar of the rich words sits above
               the editing box, it sleeps without a selection */
            if (widget.textEditing &&
                _editingMark() != null &&
                widget.onStyleText != null)
              _formatBar(p),
            if (_hoverAuthor != null) _authorTip(p),
          ]),
        ),
      );
    });
  }

  /* lot 298: the drawing tools wear the big cross of the
     spreadsheet cell, the select tool moves the mark under the
     pointer, the plain stage keeps the arrow of the platform */
  MouseCursor get _cursor {
    if (widget.textEditing) return SystemMouseCursors.text;
    if (_draws) return SystemMouseCursors.cell;
    if (widget.tool == 'select' && _hoverHit) {
      return SystemMouseCursors.move;
    }
    /* lot 401: the beam of the text tells the reader the page
       carries the words of the OCR, the drag sweeps them */
    if (widget.tool == 'select' && widget.textSelect) {
      return SystemMouseCursors.text;
    }
    return SystemMouseCursors.basic;
  }

  /* lot 298: the inline editor of the selected text box: the box
     of the mark carries its own caret, the words wrap inside its
     width and the editor grows as tall as the lines it holds, no
     dialog ever asks them */
  Widget _inlineTextEditor(Palette p) {
    final m = _editingMark()!;
    final w = math.max(m.w * _sx, 24.0);
    return Positioned(
      left: m.x * _sx,
      top: m.y * _sy,
      width: w,
      child: TextField(
        controller: _textCtl,
        focusNode: _focus,
        autofocus: true,
        maxLines: null,
        keyboardType: TextInputType.multiline,
        style: TextStyle(
          color: Color(m.color),
          fontSize: m.fontSize * _sy,
        ),
        onSubmitted: (_) => _commitText(),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.85),
          contentPadding: const EdgeInsets.symmetric(horizontal: 2),
          border: InputBorder.none,
          hintStyle: TextStyle(color: p.muted, fontSize: m.fontSize * _sy),
        ),
      ),
    );
  }

  /* lot 316: the selection of the inline editor, normalized (
     base before extent whatever the drag direction ), collapsed
     when the caret wears no range */
  int _selStart() {
    final s = _textCtl.selection;
    return math.min(s.base.offset, s.extent.offset);
  }

  int _selEnd() {
    final s = _textCtl.selection;
    return math.max(s.base.offset, s.extent.offset);
  }

  /* lot 316: the format bar of the rich words: the toggles read
     the uniform style of the selection ( the tri-state of the
     runs: on when the whole range wears the style, off when none
     does, off too when the range mixes, the next tap turns it on
     ), the size steps walk one point at a time, the colour asks
     its swatch menu. A collapsed caret styles nothing, the bar
     stays but the asks sleep. */
  Widget _formatBar(Palette p) {
    final m = _editingMark()!;
    final t = widget.translator;
    final sel = runsStyleInRange(m.runs, _selStart(), _selEnd());
    final top = m.y * _sy >= kFormatBarH + 4
        ? m.y * _sy - kFormatBarH - 2
        : m.y * _sy + m.h * _sy + 4;
    return Positioned(
      left: m.x * _sx,
      top: top,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: p.chrome,
          border: Border.all(color: p.borderStrong),
          borderRadius: BorderRadius.circular(6),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.25), blurRadius: 6),
          ],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _styleToggle(p, Icons.format_bold, 'pdf-v2-style-bold',
              sel.bold == true, (v) => PdfRunStyleDelta(bold: v)),
          _styleToggle(p, Icons.format_italic, 'pdf-v2-style-italic',
              sel.italic == true, (v) => PdfRunStyleDelta(italic: v)),
          _styleToggle(p, Icons.format_underlined, 'pdf-v2-style-underline',
              sel.underline == true,
              (v) => PdfRunStyleDelta(underline: v)),
          _styleToggle(p, Icons.strikethrough_s, 'pdf-v2-style-strike',
              sel.strike == true, (v) => PdfRunStyleDelta(strike: v)),
          _sizeStep(p, false, t('pdf-v2-style-size-down')),
          _sizeStep(p, true, t('pdf-v2-style-size-up')),
          _colorMenu(p),
        ]),
      ),
    );
  }

  Widget _styleToggle(
      Palette p,
      IconData icon,
      String key,
      bool on,
      PdfRunStyleDelta Function(bool value) deltaOf) {
    return Tooltip(
      message: widget.translator(key),
      child: InkWell(
        onTap: () => _askStyle(deltaOf(!on)),
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(icon,
              size: 15,
              color: on ? p.accent : p.text2),
        ),
      ),
    );
  }

  /* the size steps read the uniform size of the selection, the
     size of the mark when the range wears none, one point at a
     time inside 6..72 */
  Widget _sizeStep(Palette p, bool up, String tooltip) {
    final m = _editingMark()!;
    final sel = runsStyleInRange(m.runs, _selStart(), _selEnd());
    final base = sel.fontSize ?? m.fontSize;
    final next = (base + (up ? 1 : -1)).clamp(6.0, 72.0);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: () =>
            _askStyle(PdfRunStyleDelta(fontSize: next.toDouble())),
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Text(up ? 'A+' : 'A-',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: p.text2)),
        ),
      ),
    );
  }

  Widget _colorMenu(Palette p) {
    return PopupMenuButton<int>(
      tooltip: widget.translator('pdf-v2-style-color'),
      icon: Icon(Icons.palette_outlined, size: 15, color: p.text2),
      onSelected: (c) => _askStyle(PdfRunStyleDelta(color: c)),
      itemBuilder: (_) => [
        for (final c in kTextStyleColors)
          PopupMenuItem(
            value: c,
            height: 34,
            child: Row(children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: Color(c),
                  border: Border.all(color: p.borderStrong),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ]),
          ),
      ],
    );
  }

  /* the ask walks the words of the editor and the range of the
     selection to the screen, the store commits the merge and the
     style in ONE undo op; a collapsed caret styles nothing */
  void _askStyle(PdfRunStyleDelta delta) {
    final ask = widget.onStyleText;
    if (ask == null) return;
    final start = _selStart();
    final end = _selEnd();
    if (start >= end) return;
    ask(start, end, _textCtl.text, delta);
  }

  void _onHover(PointerHoverEvent e) {
    final x = _px(e.localPosition), y = _py(e.localPosition);
    var hit = false;
    String? author;
    for (var i = widget.marks.length - 1; i >= 0; i--) {
      if (widget.marks[i].hits(x, y)) {
        hit = true;
        final a = widget.marks[i].author;
        author = a == null || a.isEmpty ? null : a;
        break;
      }
    }
    if (hit == _hoverHit && author == _hoverAuthor) return;
    setState(() {
      _hoverHit = hit;
      _hoverAuthor = author;
      _hoverX = e.localPosition.dx;
      _hoverY = e.localPosition.dy;
    });
  }

  void _clearHover() {
    if (_hoverAuthor == null && !_hoverHit) return;
    setState(() {
      _hoverAuthor = null;
      _hoverHit = false;
    });
  }

  /* the name of the author rides near the pointer while it stays
     on the mark: the standard /T the save writes, shown the way
     the readers do */
  Widget _authorTip(Palette p) {
    final top = _hoverY >= 34 ? _hoverY - 30 : _hoverY + 14;
    final maxLeft = _w > kAuthorTipW ? _w - kAuthorTipW : 0.0;
    var left = _hoverX + 12;
    if (left > maxLeft) left = maxLeft;
    if (left < 0) left = 0;
    return Positioned(
      left: left,
      top: top,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: p.chrome,
            border: Border.all(color: p.borderStrong),
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 4),
            ],
          ),
          child: Text(_hoverAuthor!,
              style: TextStyle(fontSize: kAuthorTipFs, color: p.text)),
        ),
      ),
    );
  }

  void _onPanStart(DragStartDetails d) {
    _drawing = true;
    if (widget.tool == 'freehand') {
      _points
        ..clear()
        ..add(_px(d.localPosition))
        ..add(_py(d.localPosition));
    } else {
      _x1 = _px(d.localPosition);
      _y1 = _py(d.localPosition);
    }
    _draft = null;
    setState(() {});
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (!_drawing) return;
    if (widget.tool == 'freehand') {
      final x = _px(d.localPosition), y = _py(d.localPosition);
      final n = _points.length;
      if (n < 2 ||
          (x - _points[n - 2]).abs() + (y - _points[n - 1]).abs() >=
              kMarkFreehandStep) {
        _points..add(x)..add(y);
      }
      _draft = markFromDrag(
        tool: widget.tool,
        page: widget.page,
        x1: _points.first,
        y1: _points[1],
        x2: x,
        y2: y,
        points: List.of(_points),
      );
    } else {
      _draft = markFromDrag(
        tool: widget.tool,
        page: widget.page,
        x1: _x1,
        y1: _y1,
        x2: _px(d.localPosition),
        y2: _py(d.localPosition),
      );
    }
    setState(() {});
  }

  void _onPanEnd(DragEndDetails d) {
    if (!_drawing) return;
    _drawing = false;
    final m = _draft;
    _draft = null;
    setState(() {});
    if (m == null) return;
    if (widget.tool == 'text') {
      /* lot 295: the text tool draws its transparent box, the
         words ask inside it */
      widget.onTextAt(m.x, m.y, m.w, m.h);
    } else {
      widget.onAdd(m);
    }
  }

  /* lot 340: the centre of the frozen mark on the stage, the
     angle of the drag walks around it */
  Offset _rotateCenter(PdfMarkModel m) =>
      Offset((m.x + m.w / 2) * _sx, (m.y + m.h / 2) * _sy);

  double _angleAt(Offset stage, Offset c) =>
      math.atan2(stage.dy - c.dy, stage.dx - c.dx) * 180 / math.pi;

  void _onMoveStart(DragStartDetails d) {
    /* lot 298: the grab handles answer first, the plain drag of
       the body moves the mark. Lot 340: the rotation handle
       answers before the eight of the resize */
    final h = _handleHit(d.localPosition);
    if (h == 8) {
      _rotating = true;
      _rotateBase = widget.marks[widget.selected];
      _rotateGrab = _angleAt(d.localPosition, _rotateCenter(_rotateBase!));
      widget.onGestureStart();
      return;
    }
    if (h >= 0) {
      _resizeHandle = h;
      _resizeBase = widget.marks[widget.selected];
      widget.onGestureStart();
      return;
    }
    _moving = true;
    _mx = _px(d.localPosition);
    _my = _py(d.localPosition);
    widget.onGestureStart();
  }

  void _onMoveUpdate(DragUpdateDetails d) {
    final rotBase = _rotateBase;
    if (_rotating && rotBase != null) {
      /* lot 340: the angle walks whole degrees around the frozen
         mark, the snap of the quarter turns magnetises the drag */
      final ang = _angleAt(d.localPosition, _rotateCenter(rotBase));
      widget.onRotateSelected(
          snappedRotation(rotBase.rotation + ang - _rotateGrab));
      return;
    }
    final base = _resizeBase;
    if (base != null) {
      _applyResize(base, _px(d.localPosition), _py(d.localPosition));
      return;
    }
    if (!_moving) return;
    final x = _px(d.localPosition), y = _py(d.localPosition);
    widget.onMoveSelected(x - _mx, y - _my);
    _mx = x;
    _my = y;
  }

  void _onMoveEnd(DragEndDetails d) {
    if (_moving || _resizeBase != null || _rotating) {
      widget.onGestureEnd();
    }
    _moving = false;
    _resizeHandle = -1;
    _resizeBase = null;
    _rotating = false;
    _rotateBase = null;
  }

  /* lot 298: one handle drag reads the mark frozen at the grab and
     walks the edges its handle owns, the opposite edges stay put;
     the freehand scales its ink inside the new box, the line kinds
     walk the grabbed end alone */
  void _applyResize(PdfMarkModel b, double px, double py) {
    /* lot 340: a turned frame resizes on its upright box, the
       pointer walks back through the inverse turn first */
    if (b.rotation != 0 && markRotatable(b.type)) {
      final p =
          rotatedPoint(px, py, -b.rotation, b.x + b.w / 2, b.y + b.h / 2);
      px = p[0];
      py = p[1];
    }
    if (_resizeHandle >= 9) {
      /* the two ends of a line kind: the grabbed end walks to the
         pointer, the box grows around the run */
      final pts = b.points.length >= 4
          ? b.points
          : [b.x, b.y, b.x + b.w, b.y + b.h];
      final x1 = _resizeHandle == 9 ? px : pts[0];
      final y1 = _resizeHandle == 9 ? py : pts[1];
      final x2 = _resizeHandle == 10 ? px : pts[2];
      final y2 = _resizeHandle == 10 ? py : pts[3];
      widget.onResizeSelected(
          math.min(x1, x2),
          math.min(y1, y2),
          (x2 - x1).abs(),
          (y2 - y1).abs(),
          [x1, y1, x2, y2]);
      return;
    }
    var x1 = b.x, y1 = b.y, x2 = b.x + b.w, y2 = b.y + b.h;
    /* the ids walk the frame: 0 top left, 1 top middle, 2 top
       right, 3 middle right, 4 bottom right, 5 bottom middle,
       6 bottom left, 7 middle left */
    const leftHandles = {0, 6, 7};
    const rightHandles = {2, 3, 4};
    const topHandles = {0, 1, 2};
    const bottomHandles = {4, 5, 6};
    if (leftHandles.contains(_resizeHandle)) {
      x1 = math.min(px, x2 - kMarkMinSize);
    }
    if (rightHandles.contains(_resizeHandle)) {
      x2 = math.max(px, x1 + kMarkMinSize);
    }
    if (topHandles.contains(_resizeHandle)) {
      y1 = math.min(py, y2 - kMarkMinSize);
    }
    if (bottomHandles.contains(_resizeHandle)) {
      y2 = math.max(py, y1 + kMarkMinSize);
    }
    var points = b.points;
    if (points.isNotEmpty && b.w > 0 && b.h > 0) {
      /* the ink of the freehand and the polygon scales inside the
         new box */
      points = [
        for (var i = 0; i + 1 < points.length; i += 2) ...[
          x1 + (points[i] - b.x) * (x2 - x1) / b.w,
          y1 + (points[i + 1] - b.y) * (y2 - y1) / b.h,
        ]
      ];
    }
    widget.onResizeSelected(x1, y1, x2 - x1, y2 - y1, points);
  }

  void _onTapUp(TapUpDetails d) {
    final x = _px(d.localPosition), y = _py(d.localPosition);
    /* lot 325: every tap tells what the layer understands: the
       page, the spot in view pixels and PDF points, the tool and
       the in-app marks it can reach. The annotations of the file
       live inside the rendered bitmap, they never show here: the
       log says so when a click lands on a stamp of the file and
       nothing answers. */
    pdfViewLog('tap page ${widget.page} tool ${widget.tool} view '
        '${d.localPosition.dx.round()} ${d.localPosition.dy.round()} '
        'pdf ${x.toStringAsFixed(1)} ${y.toStringAsFixed(1)} '
        'in-app marks ${widget.marks.length}');
    if (widget.textEditing) {
      /* a click anywhere on the page drops the caret, the words
         commit */
      _focus.unfocus();
      return;
    }
    _lastTap = d.localPosition;
    switch (widget.tool) {
      case 'text':
        /* lot 298: a tap that lands on an existing text box picks
           it, a tap on the bare page drops a fresh box. Lot 300:
           a Ctrl tap toggles the box in the Ctrl selection */
        for (var i = widget.marks.length - 1; i >= 0; i--) {
          if (widget.marks[i].hits(x, y)) {
            if (HardwareKeyboard.instance.isControlPressed &&
                widget.onToggleSelect != null) {
              widget.onToggleSelect!(i);
            } else {
              widget.onSelect(i);
            }
            return;
          }
        }
        widget.onTextAt(x, y, kTextMarkDefaultW, kTextMarkDefaultH);
        break;
      case 'eraser':
        widget.onEraseAt(x, y);
        break;
      case 'select':
        var hit = -1;
        for (var i = widget.marks.length - 1; i >= 0; i--) {
          if (widget.marks[i].hits(x, y)) {
            hit = i;
            break;
          }
        }
        /* lot 325: the tap log says what the select tool found:
           the mark of the store answers, the stamp of the file
           stays silent */
        pdfViewLog(hit >= 0
            ? 'select picks in-app mark $hit'
            : 'select finds no in-app mark at the spot');
        /* lot 300: the Ctrl tap toggles the hit mark in the Ctrl
           selection, a plain tap still picks it alone */
        if (hit >= 0 && HardwareKeyboard.instance.isControlPressed &&
            widget.onToggleSelect != null) {
          widget.onToggleSelect!(hit);
        } else {
          widget.onSelect(hit);
        }
        break;
      default:
        /* lot 298: a plain tap of a drawing tool carries no
           creation, it drops the selection of the object the
           last drag left behind */
        widget.onSelect(-1);
        break;
    }
  }

  /* lot 298: the double tap answers under every tool: the mark
     under the click is picked first, a text box opens its inline
     editor, any other object opens the comment entry ( lot 347 ). */
  void _onDoubleTap() {
    final t = _lastTap;
    if (t == null) return;
    final x = _px(t), y = _py(t);
    var hit = -1;
    for (var i = widget.marks.length - 1; i >= 0; i--) {
      if (widget.marks[i].hits(x, y)) {
        hit = i;
        break;
      }
    }
    if (hit < 0) return;
    widget.onSelect(hit);
    final kind = threadKindOfMark(widget.marks[hit].type);
    /* lot 340: the inline editor stays upright, a turned text
       box opens the info dialog instead. Lot 419: the words of
       the typewriter keep their double tap ( the inline editor
       owns them ), every other carrier opens or creates its
       comment thread, the rest keeps the info entry. */
    if (widget.marks[hit].type == PdfMarkType.typewriter &&
        widget.marks[hit].rotation == 0) {
      widget.onEditText();
    } else if (kind != null && widget.onOpenThread != null) {
      widget.onOpenThread!();
    } else {
      widget.onAddComment();
    }
  }
}

/// The size of the words of the author tip.
const double kAuthorTipFs = 11.0;

/* Lot 298: the grab handles of one mark, stage pixels: the box
   kinds answer eight ( the corners and the middles of the
   selection frame, the ids walk 0 top left, then clockwise ),
   the line kinds answer their two ends ( 9 the start, 10 the
   end of the run ). */
List<Offset> handleCenters(PdfMarkModel m, double sx, double sy) {
  if (m.type == PdfMarkType.line ||
      m.type == PdfMarkType.arrow ||
      m.type == PdfMarkType.arrow2) {
    final pts = m.points.length >= 4
        ? m.points
        : [m.x, m.y, m.x + m.w, m.y + m.h];
    return [
      Offset(pts[0] * sx, pts[1] * sy),
      Offset(pts[2] * sx, pts[3] * sy),
    ];
  }
  final r = Rect.fromLTWH(m.x * sx, m.y * sy, m.w * sx, m.h * sy).inflate(4);
  /* lot 340: the turned frames wear their handles on their
     rotated spots, the squares never turn on the screen */
  Offset turned(Offset o) {
    if (m.rotation == 0) return o;
    final c = Offset(m.x * sx + m.w * sx / 2, m.y * sy + m.h * sy / 2);
    final a = norm360(m.rotation) * math.pi / 180;
    final dx = o.dx - c.dx, dy = o.dy - c.dy;
    return Offset(c.dx + dx * math.cos(a) - dy * math.sin(a),
        c.dy + dx * math.sin(a) + dy * math.cos(a));
  }

  return [
    turned(r.topLeft), /* 0 */
    turned(Offset(r.center.dx, r.top)), /* 1 */
    turned(r.topRight), /* 2 */
    turned(Offset(r.right, r.center.dy)), /* 3 */
    turned(r.bottomRight), /* 4 */
    turned(Offset(r.center.dx, r.bottom)), /* 5 */
    turned(r.bottomLeft), /* 6 */
    turned(Offset(r.left, r.center.dy)), /* 7 */
    /* lot 340: the rotation handle sits above the top middle of
       every framed kind, outside the frame the way the editors
       draw it */
    turned(Offset(r.center.dx, r.top - 16)), /* 8 */
  ];
}

/// Paints the marks of the page and the live draft of the drag,
/// scaled from the PDF points to the stage pixels.
class _MarksPainter extends CustomPainter {
  _MarksPainter({
    required this.marks,
    required this.selected,
    required this.multi,
    this.draft,
    required this.sx,
    required this.sy,
    this.skipImages = false,
    this.imageFramesOnly = false,
  });

  final List<PdfMarkModel> marks;
  final int selected;

  /// Lot 300: the local indices of the Ctrl-selected marks; they
  /// wear the frame, the primary mark keeps the grab handles.
  final Set<int> multi;
  final PdfMarkModel? draft;
  final double sx;
  final double sy;
  final bool skipImages;
  final bool imageFramesOnly;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < marks.length; i++) {
      final m = marks[i];
      if (skipImages && m.type == PdfMarkType.image) continue;
      if (imageFramesOnly && m.type != PdfMarkType.image) continue;
      _paintMark(canvas, m, i == selected,
          frame: multi.contains(i), framesOnly: imageFramesOnly);
    }
    if (draft != null && !skipImages && !imageFramesOnly) {
      _paintMark(canvas, draft!, false, live: true);
    }
  }

  void _paintMark(Canvas canvas, PdfMarkModel m, bool isSel,
      {bool live = false, bool frame = false, bool framesOnly = false}) {
    /* lot 351: the paint reads the opacity of the mark, the
       live draft keeps its 0.6 of the gesture */
    final paint = Paint()
      ..color = Color(m.color).withValues(alpha: live ? 0.6 : m.opacity)
      ..strokeWidth = kMarkStroke * sx
      ..style = PaintingStyle.stroke;
    final rect = Rect.fromLTWH(m.x * sx, m.y * sy, m.w * sx, m.h * sy);
    /* lot 340: a turned frame draws inside the turn, the words
       and the shapes follow the handle */
    final turned = m.rotation != 0 && markRotatable(m.type);
    if (turned) {
      final c = rect.center;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(norm360(m.rotation) * math.pi / 180);
      canvas.translate(-c.dx, -c.dy);
    }
    switch (m.type) {
      case PdfMarkType.typewriter:
      case PdfMarkType.stamp:
        if (live && m.type == PdfMarkType.typewriter && m.text.isEmpty) {
          /* lot 295: the draft of the text tool shows the
             transparent box the drag draws */
          canvas.drawRect(rect, paint);
          break;
        }
        /* lot 312: the styled fragments paint as their own spans,
           the runs of an imported annotation wear their bold,
           their oblique, their rules and their superscript; the
           plain words keep the single span of before */
        final runSpans = m.runs.isEmpty
            ? null
            : [
                for (final r in m.runs)
                  TextSpan(
                    text: r.text,
                    style: TextStyle(
                      color: Color(r.color ?? m.color)
                          .withValues(alpha: m.opacity),
                      fontSize: (r.fontSize ?? m.fontSize) *
                          sy *
                          (r.sup ? 0.662 : 1.0),
                      fontWeight:
                          r.bold ? FontWeight.bold : FontWeight.normal,
                      fontStyle:
                          r.italic ? FontStyle.italic : FontStyle.normal,
                      decoration: (r.underline || r.strike)
                          ? TextDecoration.combine([
                              if (r.underline) TextDecoration.underline,
                              if (r.strike) TextDecoration.lineThrough,
                            ])
                          : TextDecoration.none,
                    ),
                  ),
              ];
        final tp = TextPainter(
          text: TextSpan(
            style: TextStyle(
                color: Color(m.color).withValues(alpha: m.opacity),
                fontSize: m.fontSize * sy,
                /* lot 358: the line spacing of the paragraph */
                height: m.lineSpacing),
            children: runSpans ?? [TextSpan(text: m.text)],
          ),
          textDirection: TextDirection.ltr,
          /* lot 358: the justification of the paragraph */
          textAlign: m.align == 1
              ? TextAlign.center
              : m.align == 2
                  ? TextAlign.right
                  : TextAlign.left,
        )..layout(
            /* lot 298: the words wrap inside the width of the box,
               the line breaks of the editor survive the commit */
            maxWidth: m.type == PdfMarkType.typewriter && rect.width > 1
                ? rect.width
                : double.infinity);
        tp.paint(canvas, Offset(m.x * sx, m.y * sy));
        if (m.type == PdfMarkType.stamp) canvas.drawRect(rect, paint);
        break;
      case PdfMarkType.rect:
        /* lot 358: the fill colour of the shape paints under
           the stroke */
        if (m.fillColor != null) {
          final fill = Paint()
            ..color = Color(m.fillColor!)
                .withValues(alpha: m.opacity)
            ..style = PaintingStyle.fill;
          canvas.drawRect(rect, fill);
        }
        canvas.drawRect(rect, paint);
        break;
      case PdfMarkType.ellipse:
        if (m.fillColor != null) {
          final fill = Paint()
            ..color = Color(m.fillColor!)
                .withValues(alpha: m.opacity)
            ..style = PaintingStyle.fill;
          canvas.drawOval(rect, fill);
        }
        canvas.drawOval(rect, paint);
        break;
      case PdfMarkType.line:
      case PdfMarkType.arrow:
      case PdfMarkType.arrow2:
        final pts = m.points.length >= 4
            ? m.points
            : [m.x, m.y, m.x + m.w, m.y + m.h];
        final p1 = Offset(pts[0] * sx, pts[1] * sy);
        final p2 = Offset(pts[2] * sx, pts[3] * sy);
        canvas.drawLine(p1, p2, paint);
        if (m.type != PdfMarkType.line) {
          _arrowHead(canvas, p1, p2, paint, m.type == PdfMarkType.arrow2);
        }
        break;
      case PdfMarkType.highlight:
        final hp = Paint()
          ..color = Color(m.color).withValues(alpha: 0.35)
          ..style = PaintingStyle.fill;
        canvas.drawRect(rect, hp);
        break;
      case PdfMarkType.freehand:
      case PdfMarkType.polygon:
        _strokePoints(canvas, m.points, paint,
            close: m.type == PdfMarkType.polygon);
        break;
      case PdfMarkType.cloud:
        _strokePoints(
            canvas, cloudPoints(m.x, m.y, m.w, m.h), paint,
            close: true);
        break;
      case PdfMarkType.image:
        /* the JPEG widget of the Stack paints the pixels; the painter
           keeps the selection frame and the hit test of the mark. */
        if (!framesOnly) canvas.drawRect(rect, paint);
        break;
      case PdfMarkType.redact:
        final rp = Paint()
          ..color = const Color(0xff000000)
          ..style = PaintingStyle.fill;
        canvas.drawRect(rect, rp);
        break;
    }
    /* lot 300: the frame of the Ctrl selection, without the grab
       handles ( only the primary mark resizes ) */
    if (frame && !isSel) {
      final f = Paint()
        ..color = const Color(0xff2563eb)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      canvas.drawRect(rect.inflate(4), f);
    }
    if (isSel) {
      final sel = Paint()
        ..color = const Color(0xff2563eb)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      canvas.drawRect(rect.inflate(4), sel);
    }
    if (turned) canvas.restore();
    /* lot 298: the grab handles of the selected mark, the white
       squares of the classic editors. Lot 340: nine around the
       box kinds ( the eight of the frame plus the rotation one ),
       two on the ends of the line kinds, every square sits on
       its turned spot, the bodies never turn on the screen */
    if (isSel && !live) {
      final fill = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      final sel = Paint()
        ..color = const Color(0xff2563eb)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      for (final c in handleCenters(m, sx, sy)) {
        final hr = Rect.fromCenter(center: c, width: 7, height: 7);
        canvas.drawRect(hr, fill);
        canvas.drawRect(hr, sel);
      }
    }
  }

  void _arrowHead(Canvas canvas, Offset from, Offset to, Paint paint,
      bool both) {
    final angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
    const len = 10.0;
    for (final a in [angle + math.pi - 0.45, angle + math.pi + 0.45]) {
      canvas.drawLine(
          to,
          Offset(to.dx + math.cos(a) * len, to.dy + math.sin(a) * len),
          paint);
    }
    if (both) {
      for (final a in [angle - 0.45, angle + 0.45]) {
        canvas.drawLine(
            from,
            Offset(from.dx + math.cos(a) * len,
                from.dy + math.sin(a) * len),
            paint);
      }
    }
  }

  void _strokePoints(Canvas canvas, List<double> pts, Paint paint,
      {required bool close}) {
    if (pts.length < 4) return;
    final path = Path()..moveTo(pts[0] * sx, pts[1] * sy);
    for (var i = 2; i + 1 < pts.length; i += 2) {
      path.lineTo(pts[i] * sx, pts[i + 1] * sy);
    }
    if (close) path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MarksPainter old) =>
      old.marks != marks ||
      old.selected != selected ||
      old.multi.length != multi.length ||
      !multi.containsAll(old.multi) ||
      old.draft != draft ||
      old.sx != sx ||
      old.sy != sy ||
      old.skipImages != skipImages ||
      old.imageFramesOnly != imageFramesOnly;
}
