part of 'marks_overlay.dart';

/* Module: private mark interaction, dragging, editing and selection.
   This part shares the overlay library so private implementation
   types remain encapsulated. */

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
        /* lot 638: in the plain select tool the overlay must not
           block the OCR SelectionArea riding below it. A non-opaque
           region keeps its own hover while the hit test continues
           to the words; the mark painter and the blocked word boxes
           still give the marks their priority. */
        opaque: widget.tool != 'select' || widget.textEditing,
        /* lot 450: under the hand tool the page never answers
           with its own cursor, the open hand of the viewer wins */
        cursor: widget.tool == 'hand' ? MouseCursor.defer : _cursor,
        onHover: _onHover,
        onExit: (_) => _clearHover(),
        child: GestureDetector(
          /* lot 635: the plain select tool lets a blank click fall
             through to the OCR words below; the painter claims only
             the marks and their handles. Every other tool keeps the
             full-page claim of the drawing surface. */
          behavior: widget.tool == 'select' && !widget.textEditing
              ? HitTestBehavior.deferToChild
              : HitTestBehavior.translucent,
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
                selectOnly:
                    widget.tool == 'select' && !widget.textEditing,
              ),
              child: IgnorePointer(child: const SizedBox.expand()),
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
                selectOnly:
                    widget.tool == 'select' && !widget.textEditing,
              ),
              child: IgnorePointer(child: const SizedBox.expand()),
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
              size: 16,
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
      icon: Icon(Icons.palette_outlined, size: 16, color: p.text2),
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
    final x = _px(d.localPosition), y = _py(d.localPosition);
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
    /* The click lands on a mark other than the selected one:
       select it and drag it in the same gesture, instead of
       moving the previously selected mark. */
    var hit = -1;
    for (var i = widget.marks.length - 1; i >= 0; i--) {
      if (widget.marks[i].hits(x, y)) {
        hit = i;
        break;
      }
    }
    if (hit >= 0 && hit != widget.selected) {
      widget.onSelect(hit);
      _moving = true;
      _mx = x;
      _my = y;
      widget.onGestureStart();
      return;
    }
    _moving = true;
    _mx = x;
    _my = y;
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
