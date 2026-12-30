part of 'marks_store.dart';

/* Module: The MarksStore editing state and its undoable operations.
   This part shares the marks store library so private operations
   remain encapsulated. */

/// The store of the marks of one document.
class MarksStore {
  MarksStore({this.author = ''});

  /// The author stamped on every new mark ( the /T at the save ).
  String author;

  final List<PdfMarkModel> _marks = [];

  /* lot 298: the undo walks whole gestures. One op rides the
     stack per finished drag or per edit, never one per pixel:
     the resize of a handle drags a hundred updates a second and
     Ctrl+Z must land the mark back where the gesture began, not
     shave one pixel off it */
  final List<_MarkOp> _ops = [];

  /* lot 426: the wording of the gesture in force, the walk of the
     overlay lands it at the release ( a drag reads as a move until
     the handle of a rotation says otherwise ) */
  String _gestureOp = kOpMove;
  final List<_MarkOp> _redo = [];
  int _selected = -1;

  /* lot 419: the counter of the uids: every mark that seats in
     the store walks out of here with its own anchor, the thread
     of an object finds it again whatever the edits did. */
  int _uidSeq = 0;

  /* lot 332: every op the store lands tells the screen, the
     unified history of the document pushes one step per op (
     one gesture, one paste, one edit ). The walks of the store
     move an op between the stacks, they land nothing and stay
     silent; the store keeps its own stacks for its tests and
     the draft key of the screen. */
  void Function()? onOp;

  /* lot 426: the wording of the walk that landed last, the
     glossary key the screen hands to the history of the
     document right after onOp answers ( '' when the walk names
     nothing, the bar of the title falls back to its own word ) */
  String lastOp = '';

  /* lot 300: the Ctrl selection of the overlay, the global
     indices of every object the Ctrl tap added; the effective
     selection is the primary mark plus this set */
  final Set<int> _multi = {};

  /* lot 298: the snapshot of the selected mark at the start of a
     drag, endGesture pushes one op out of it ( the move and the
     resize coalesce into their gesture ). Lot 300 widens it to
     the whole Ctrl selection: one drag of N objects lands as
     ONE op on the undo stack. */
  List<int> _snapIdxs = const [];
  List<PdfMarkModel> _snapModels = const [];

  /* lot 331: the clipboard left the store. The clip travels
     between the documents of the tabs now, the screen owns one
     MarksClipboard and every store pastes it: the reach the
     clip of the pages already had. */

  /// Lot 298: the object numbers of the annotation seats the file
  /// already carries ( the import of a third party document ),
  /// the save drops them before it writes the marks back so no
  /// duplicate annotation ever lands.
  final List<int> importedNums = [];

  /// Lot 298: seeds the marks the import read from the file ( the
  /// annotations a third party wrote keep their metadata, nothing
  /// counts as a fresh edit, the selection stays empty ).
  /// Lot 420: the uids the import gave the marks answer the
  /// threads of the file ( a seat of the /Annots array seats the
  /// thread of its object ).
  List<int> seedImported(List<PdfMarkModel> ms, List<int> nums) {
    final uids = <int>[];
    for (final m in ms) {
      final uid = ++_uidSeq;
      uids.add(uid);
      _marks.add(m.withUid(uid));
    }
    importedNums.addAll(nums);
    _selected = -1;
    return uids;
  }

  /// Every mark, oldest first.
  List<PdfMarkModel> get marks => List.unmodifiable(_marks);

  /// The index of the selected mark, -1 when none.
  int get selected => _selected;

  set selected(int i) {
    _selected = i >= 0 && i < _marks.length ? i : -1;
  }

  /// Lot 295: the index of the selected mark inside its page list
  /// ( the list [ofPage] hands the overlay ), -1 when the
  /// selection is empty or lives on another page.
  int selectedOnPage(int page) {
    if (_selected < 0 || _selected >= _marks.length) return -1;
    var local = -1;
    for (var i = 0; i <= _selected; i++) {
      if (_marks[i].page == page) local++;
    }
    return _marks[_selected].page == page ? local : -1;
  }

  /// Lot 295: selects the [localIndex]-th mark of [page] ( the
  /// overlay counts inside the page ), -1 clears the selection.
  /// Lot 300: a plain selection drops the Ctrl set.
  void selectOnPage(int page, int localIndex) {
    _multi.clear();
    if (localIndex < 0) {
      _selected = -1;
      return;
    }
    var seen = -1;
    for (var i = 0; i < _marks.length; i++) {
      if (_marks[i].page == page) seen++;
      if (seen == localIndex) {
        _selected = i;
        return;
      }
    }
    _selected = -1;
  }

  /// Lot 300: the local indices ( inside the page list ) of the
  /// Ctrl-selected marks of [page], the painter frames them.
  Set<int> multiOnPage(int page) {
    final out = <int>{};
    if (_multi.isEmpty) return out;
    var local = -1;
    for (var i = 0; i < _marks.length; i++) {
      if (_marks[i].page != page) continue;
      local++;
      if (_multi.contains(i)) out.add(local);
    }
    return out;
  }

  /// Lot 300: the Ctrl tap of the overlay toggles the
  /// [localIndex]-th mark of [page] in the Ctrl selection, the
  /// last mark toggled in becomes the primary one.
  void toggleMultiOnPage(int page, int localIndex) {
    if (localIndex < 0) {
      _multi.clear();
      return;
    }
    var seen = -1;
    var hit = -1;
    for (var i = 0; i < _marks.length; i++) {
      if (_marks[i].page == page) seen++;
      if (seen == localIndex) {
        hit = i;
        break;
      }
    }
    if (hit < 0) return;
    if (!_multi.remove(hit)) {
      /* the mark joins the group: the primary mark stays part of
         it ( it moves into the set ), the new one becomes the
         primary so the handles follow the last toggle */
      if (_selected >= 0 && _selected != hit) _multi.add(_selected);
      _multi.add(hit);
      _selected = hit;
    }
  }

  /* lot 300: the effective selection, the primary mark plus the
     Ctrl set, sorted, every valid index once */
  List<int> _selection() {
    final s = <int>{};
    if (_selected >= 0 && _selected < _marks.length) s.add(_selected);
    for (final i in _multi) {
      if (i >= 0 && i < _marks.length) s.add(i);
    }
    return s.toList()..sort();
  }

  /// How many marks live on the document.
  int get count => _marks.length;

  bool get canUndo => _ops.isNotEmpty;

  bool get canRedo => _redo.isNotEmpty;

  /// Lot 332: one op lands on the undo stack, the redo branch
  /// dies and the listener of the screen hears about it.
  ///
  /// Lot 426: the op also lands its WORDING, the glossary key of
  /// the command the user just walked ( [kOpBold] and its
  /// siblings above ), so the history of the document can list
  /// "Mise en gras" where it used to count its steps. A walk
  /// that names nothing answers the wording of its kind.
  void _land(_MarkOp op, [String label = '']) {
    _ops.add(op);
    _redo.clear();
    lastOp = label.isNotEmpty ? label : _labelOfOp(op);
    onOp?.call();
  }

  /* lot 426: the wording of an op the caller never named: the
     kind of the walk tells it, the type of the mark for the
     births ( a typewriter reads as a text box, a shape as a
     draw ) */
  String _labelOfOp(_MarkOp op) {
    switch (op.kind) {
      case _MarkOpKind.add:
        return op.before.type == PdfMarkType.typewriter
            ? kOpTextBox
            : kOpDraw;
      case _MarkOpKind.remove:
        return kOpDelete;
      case _MarkOpKind.batch:
        return op.kids.isEmpty ? '' : _labelOfOp(op.kids.first);
      case _MarkOpKind.change:
        return _labelOfChange(op.before, op.after);
    }
  }

  /* lot 427: the wording of a CHANGE the caller never named, read
     on the two sides of the edit: the words, the ink, the fill, the
     size, the turn, the wash, the alignment, the leading, and the
     MOVED BODY of everything else. The old road answered nothing
     for a change, so a walk the store did not describe landed an
     nameless step and the list of the chevrons fell back to its
     count ( the "Annuler 2" Olivier kept reading ). A change that
     moves the body is the gesture of the stage: it reads as the
     move. */
  String _labelOfChange(PdfMarkModel? a, PdfMarkModel? b) {
    if (a == null || b == null) return kOpMove;
    if (a.text != b.text) return kOpText;
    if (a.color != b.color) return kOpColor;
    if (a.fillColor != b.fillColor) return kOpFill;
    if (a.fontSize != b.fontSize) return kOpText;
    if (a.rotation != b.rotation) return kOpRotate;
    if (a.opacity != b.opacity) return kOpOpacity;
    if (a.align != b.align) return kOpAlign;
    if (a.lineSpacing != b.lineSpacing) return kOpSpacing;
    return kOpMove;
  }

  /// Lot 321: the depth of the undo and redo stacks, the draft
  /// timer reads them to skip the writes nothing changed.
  int get opsCount => _ops.length;

  int get redoCount => _redo.length;

  /* lot 298: the overlay brackets a drag with these two, the
     per pixel updates ride without an op and the release pushes
     the whole gesture as one */
  void beginGesture() {
    _gestureOp = kOpMove;
    final sel = _selection();
    if (sel.isEmpty) return;
    _snapIdxs = List.of(sel);
    _snapModels = [for (final i in sel) _marks[i]];
  }

  void endGesture() {
    final idxs = _snapIdxs;
    final m0s = _snapModels;
    _snapIdxs = const [];
    _snapModels = const [];
    final kids = <_MarkOp>[];
    for (var k = 0; k < idxs.length; k++) {
      final i = idxs[k];
      if (i < 0 || i >= _marks.length) continue;
      if (identical(_marks[i], m0s[k])) continue;
      kids.add(_MarkOp.change(i, m0s[k], _marks[i]));
    }
    if (kids.isEmpty) return;
    _land(kids.length == 1 ? kids.first : _MarkOp.batch(kids), _gestureOp);
  }

  /* lot 426: the wording of an ask of the run bar, the field the
     ask carries names the command */
  String _styleOpOf(PdfRunStyleDelta delta) {
    if (delta.bold != null) return kOpBold;
    if (delta.italic != null) return kOpItalic;
    if (delta.underline != null) return kOpUnderline;
    if (delta.strike != null) return kOpStrike;
    if (delta.color != null) return kOpColor;
    if (delta.fontSize != null) return kOpText;
    return '';
  }

  /* lot 298: one op of the undo stack, the change keeps both
     sides of the edit, the add and the remove keep the mark and
     the seat it owned */
  void _pushChange(int i, PdfMarkModel before, [String label = '']) {
    if (_snapModels.isNotEmpty) return;
    _land(_MarkOp.change(i, before, _marks[i]), label);
  }

  /// Lot 299: freezes the selection onto the clipboard; lot 300
  /// freezes the whole Ctrl selection. Lot 331: the clip rides
  /// out with the caller, the screen keeps the single clipboard
  /// every open document pastes.
  MarksClipboard? copySelection() {
    final sel = _selection();
    if (sel.isEmpty) return null;
    return MarksClipboard([for (final i in sel) _marks[i]]);
  }

  /// Lot 299: copies then drops the selection ( the drop rides
  /// the undo stack, a paste never brings it back ); lot 300:
  /// the drop of N objects is ONE op. Lot 331: the clip rides
  /// out with the caller, null when the selection was empty.
  MarksClipboard? cutSelection() {
    final clip = copySelection();
    if (clip == null) return null;
    removeSelected();
    return clip;
  }

  /// Lot 299: pastes [clip] as fresh marks: new metadata ( the
  /// author of the store, the dates of now ), a small step right
  /// and down from the previous paste of the same clip, [page]
  /// overrides the page of the source ( the screen hands the
  /// page on stage ). Lot 300: the whole clip pastes, the
  /// relative offsets between the objects survive, one undo op
  /// drops the whole paste. Lot 331: the clip walks in, the
  /// clipboard of another document lands the same walk.
  bool paste(MarksClipboard clip, {int? page}) {
    if (clip.models.isEmpty) return false;
    final shift = clip.takeShift();
    final kids = <_MarkOp>[];
    for (final c in clip.models) {
      _addFresh(PdfMarkModel(
        type: c.type,
        page: page ?? c.page,
        x: c.x + 14.0 * shift,
        y: c.y + 10.0 * shift,
        w: c.w,
        h: c.h,
        points: List.of(c.points),
        text: c.text,
        color: c.color,
        fontSize: c.fontSize,
        dashed: c.dashed,
        opacity: c.opacity,
        align: c.align,
        lineSpacing: c.lineSpacing,
        fillColor: c.fillColor,
        rotation: c.rotation,
        runs: List.of(c.runs),
        imageBytes: c.imageBytes,
        imageWidth: c.imageWidth,
        imageHeight: c.imageHeight,
        layerName: c.layerName,
        annotFlags: c.annotFlags,
      ));
      kids.add(_MarkOp.add(_marks.length - 1, _marks.last));
    }
    _land(kids.length == 1 ? kids.first : _MarkOp.batch(kids), kOpPaste);
    _selected = _marks.length - 1;
    _multi.clear();
    return true;
  }

  /// The marks of one page ( 1-based ), drawing order.
  List<PdfMarkModel> ofPage(int page) =>
      [for (final m in _marks) if (m.page == page) m];

  /// Moves one stable mark uid inside the drawing order of [page].
  /// The reorder lands as change operations on the existing global
  /// seats, so the ordinary DocHistory undo/redo walks it back and
  /// forth without a second history of its own. The PDF base never
  /// leaves the bottom: only annotation uids appear in [LayerOrder].
  bool reorderLayer(int page, int uid, LayerMove move) {
    final seats = <int>[
      for (var i = 0; i < _marks.length; i++)
        if (_marks[i].page == page) i,
    ];
    if (seats.isEmpty || uid < 0) return false;
    final models = [for (final i in seats) _marks[i]];
    for (final m in models) {
      if (m.uid == uid && m.locked) return false;
    }
    final order = LayerOrder([for (final m in models) '${m.uid}']);
    final next = order.move('$uid', move);
    var changed = false;
    for (var i = 0; i < order.ids.length; i++) {
      if (next.ids[i] != order.ids[i]) {
        changed = true;
        break;
      }
    }
    if (!changed) return false;
    final byUid = <int, PdfMarkModel>{
      for (final m in models) m.uid: m,
    };
    final reordered = [
      for (final id in next.ids) byUid[int.parse(id)]!,
    ];
    final kids = <_MarkOp>[];
    for (var i = 0; i < seats.length; i++) {
      if (identical(models[i], reordered[i])) continue;
      kids.add(_MarkOp.change(seats[i], models[i], reordered[i]));
    }
    if (kids.isEmpty) return false;
    for (var i = 0; i < seats.length; i++) {
      _marks[seats[i]] = reordered[i];
    }
    _multi.clear();
    for (var i = 0; i < seats.length; i++) {
      if (reordered[i].uid == uid) _selected = seats[i];
    }
    _land(kids.length == 1 ? kids.first : _MarkOp.batch(kids), kOpLayer);
    return true;
  }

  int? _layerSeat(int page, int uid) {
    for (var i = 0; i < _marks.length; i++) {
      final m = _marks[i];
      if (m.page == page && m.uid == uid) return i;
    }
    return null;
  }

  /// Lot 636: renames one layer. A locked layer refuses the edit;
  /// the ordinary change op lands one undo step.
  bool renameLayer(int page, int uid, String name) {
    final i = _layerSeat(page, uid);
    if (i == null) return false;
    final m = _marks[i];
    if (m.locked) return false;
    final next = name.trim();
    if (next == m.layerName) return false;
    _marks[i] = m.styled(
        layerName: next, modified: pdfAnnotDateTz(DateTime.now()));
    _pushChange(i, m, kOpLayer);
    return true;
  }

  /// Toggles Hidden and NoView together, one undo step.
  bool toggleLayerVisibility(int page, int uid) {
    final i = _layerSeat(page, uid);
    if (i == null) return false;
    final m = _marks[i];
    if (m.locked) return false;
    _marks[i] = m.styled(
        annotFlags: m.visible
            ? (m.annotFlags | 0x22)
            : (m.annotFlags & ~0x22),
        modified: pdfAnnotDateTz(DateTime.now()));
    _pushChange(i, m, kOpLayer);
    return true;
  }

  /// Toggles ReadOnly and Locked together. Unlocking stays allowed,
  /// the other layer commands refuse a locked layer.
  bool toggleLayerLock(int page, int uid) {
    final i = _layerSeat(page, uid);
    if (i == null) return false;
    final m = _marks[i];
    _marks[i] = m.styled(
        annotFlags: m.locked
            ? (m.annotFlags & ~0xc0)
            : (m.annotFlags | 0xc0),
        modified: pdfAnnotDateTz(DateTime.now()));
    _pushChange(i, m, kOpLayer);
    return true;
  }

  /// Adds a mark, stamps its metadata, selects it, clears redo.
  void add(PdfMarkModel m) {
    _addFresh(m);
    _land(_MarkOp.add(_marks.length - 1, _marks.last),
        m.type == PdfMarkType.typewriter ? kOpTextBox : kOpDraw);
    _selected = _marks.length - 1;
    _multi.clear();
  }

  /* lot 300: the body of add ( the stamp of the metadata )
     without the op, paste builds its batch out of it */
  void _addFresh(PdfMarkModel m) {
    final now = pdfAnnotDateTz(DateTime.now());
    _marks.add(PdfMarkModel(
      type: m.type,
      page: m.page,
      uid: ++_uidSeq,
      x: m.x,
      y: m.y,
      w: m.w,
      h: m.h,
      points: m.points,
      text: m.text,
      color: m.color,
      fontSize: m.fontSize,
      dashed: m.dashed,
      opacity: m.opacity,
      align: m.align,
      lineSpacing: m.lineSpacing,
      fillColor: m.fillColor,
      rotation: m.rotation,
      runs: m.runs,
      imageBytes: m.imageBytes,
      imageWidth: m.imageWidth,
      imageHeight: m.imageHeight,
      author: author.isEmpty ? m.author : author,
      created: m.created ?? now,
      modified: m.modified ?? now,
      layerName: m.layerName,
      annotFlags: m.annotFlags,
    ));
  }

  /// Undoes the last whole gesture ( an add, an erase, a move,
  /// a resize, a text edit, or a batch op of lot 300 ).
  bool undo() {
    if (_ops.isEmpty) return false;
    final op = _ops.removeLast();
    _undoOne(op);
    _multi.clear();
    _snapIdxs = const [];
    _snapModels = const [];
    if (_selected >= _marks.length) _selected = -1;
    _redo.add(op);
    return true;
  }

  void _undoOne(_MarkOp op) {
    if (op.kind == _MarkOpKind.batch) {
      final kids = op.kids;
      /* the removes undo FORWARD: each insert rebuilds the list
         at its recorded seat, the ascending order lands every
         object back where it sat; the adds and the changes undo
         BACKWARDS */
      if (kids.isNotEmpty && kids.first.kind == _MarkOpKind.remove) {
        for (final k in kids) {
          _undoOne(k);
        }
      } else {
        for (var k = kids.length - 1; k >= 0; k--) {
          _undoOne(kids[k]);
        }
      }
      return;
    }
    switch (op.kind) {
      case _MarkOpKind.add:
        _marks.removeAt(op.index);
        break;
      case _MarkOpKind.remove:
        _marks.insert(op.index, op.before);
        break;
      case _MarkOpKind.change:
        if (op.index < _marks.length) _marks[op.index] = op.before;
        break;
      default:
        break;
    }
  }

  /// Redoes the last undo.
  bool redo() {
    if (_redo.isEmpty) return false;
    final op = _redo.removeLast();
    _redoOne(op);
    _multi.clear();
    _snapIdxs = const [];
    _snapModels = const [];
    _ops.add(op);
    _selected = op.index < _marks.length ? op.index : _selected;
    if (_selected >= _marks.length) _selected = -1;
    return true;
  }

  void _redoOne(_MarkOp op) {
    if (op.kind == _MarkOpKind.batch) {
      final kids = op.kids;
      /* mirror of the undo: the adds redo FORWARD ( each insert
         lands at its recorded seat ), the removes redo BACKWARDS */
      if (kids.isNotEmpty && kids.first.kind == _MarkOpKind.add) {
        for (final k in kids) {
          _redoOne(k);
        }
      } else {
        for (var k = kids.length - 1; k >= 0; k--) {
          _redoOne(kids[k]);
        }
      }
      return;
    }
    switch (op.kind) {
      case _MarkOpKind.add:
        _marks.insert(op.index, op.before);
        break;
      case _MarkOpKind.remove:
        _marks.removeAt(op.index);
        break;
      case _MarkOpKind.change:
        if (op.index < _marks.length) _marks[op.index] = op.after!;
        break;
      default:
        break;
    }
  }

  /// Erases the topmost mark hit by ( x, y ), display points.
  bool eraseAt(double x, double y) {
    for (var i = _marks.length - 1; i >= 0; i--) {
      if (_marks[i].hits(x, y)) {
        _land(_MarkOp.remove(i, _marks[i]), kOpDelete);
        _marks.removeAt(i);
        _multi.clear();
        if (_selected >= _marks.length) _selected = -1;
        return true;
      }
    }
    return false;
  }

  /// Moves the selected mark by ( dx, dy ), display points;
  /// lot 300: the whole Ctrl selection moves together.
  bool moveSelected(double dx, double dy) {
    final sel = _selection();
    if (sel.isEmpty) return false;
    for (final i in sel) {
      final before = _marks[i];
      if (before.locked) continue;
      _marks[i] = before.moved(dx, dy);
      _pushChange(i, before, kOpMove);
    }
    return true;
  }

  /// Lot 298: replaces the geometry of the selected mark ( the
  /// drag of a grab handle ), refreshes its modification date and
  /// clears the redo stack.
  bool resizeSelected(
      double x, double y, double w, double h, List<double> points) {
    if (_selected < 0 || _selected >= _marks.length) return false;
    final m = _marks[_selected];
    if (m.locked) return false;
    _marks[_selected] = PdfMarkModel(
      type: m.type,
      page: m.page,
      uid: m.uid,
      x: x,
      y: y,
      w: w,
      h: h,
      points: points,
      rotation: m.rotation,
      text: m.text,
      color: m.color,
      fontSize: m.fontSize,
      dashed: m.dashed,
      opacity: m.opacity,
      align: m.align,
      lineSpacing: m.lineSpacing,
      fillColor: m.fillColor,
      runs: m.runs,
      imageBytes: m.imageBytes,
      imageWidth: m.imageWidth,
      imageHeight: m.imageHeight,
      author: m.author,
      created: m.created,
      modified: pdfAnnotDateTz(DateTime.now()),
      layerName: m.layerName,
      annotFlags: m.annotFlags,
    );
    _pushChange(_selected, m, kOpMove);
    return true;
  }

  /// Lot 340: replaces the angle of the rotation handle of the
  /// selected mark ( whole degrees 0..359, the upright frame
  /// never moves ), refreshes its modification date. The drag of
  /// the handle brackets itself the way the resize does (
  /// [beginGesture] then [endGesture] ), one undo op lands per
  /// gesture, never one per degree.
  bool rotateSelected(int degrees) {
    if (_selected < 0 || _selected >= _marks.length) return false;
    final m = _marks[_selected];
    if (m.locked) return false;
    final rot = norm360(degrees);
    if (rot == m.rotation) return false;
    /* lot 426: the release of the drag lands the wording of the
       rotation, not the plain move of the gesture */
    _gestureOp = kOpRotate;
    _marks[_selected] = PdfMarkModel(
      type: m.type,
      page: m.page,
      x: m.x,
      y: m.y,
      w: m.w,
      h: m.h,
      points: m.points,
      text: m.text,
      color: m.color,
      fontSize: m.fontSize,
      dashed: m.dashed,
      opacity: m.opacity,
      align: m.align,
      lineSpacing: m.lineSpacing,
      fillColor: m.fillColor,
      uid: m.uid,
      rotation: rot,
      runs: m.runs,
      imageBytes: m.imageBytes,
      imageWidth: m.imageWidth,
      imageHeight: m.imageHeight,
      author: m.author,
      created: m.created,
      modified: pdfAnnotDateTz(DateTime.now()),
      layerName: m.layerName,
      annotFlags: m.annotFlags,
    );
    _pushChange(_selected, m, kOpRotate);
    return true;
  }

  /// Lot 353: cycles the opacity of the selected mark through the
  /// four steps of the ribbon ( 100, 75, 50, 25 % ), one undo op
  /// lands the whole tap whatever the step.
  bool stepOpacitySelected() {
    if (_selected < 0 || _selected >= _marks.length) return false;
    final m = _marks[_selected];
    if (m.locked) return false;
    _marks[_selected] = PdfMarkModel(
      type: m.type,
      page: m.page,
      x: m.x,
      y: m.y,
      w: m.w,
      h: m.h,
      points: m.points,
      uid: m.uid,
      text: m.text,
      color: m.color,
      fontSize: m.fontSize,
      dashed: m.dashed,
      opacity: nextOpacity(m.opacity),
      align: m.align,
      lineSpacing: m.lineSpacing,
      fillColor: m.fillColor,
      rotation: m.rotation,
      imageBytes: m.imageBytes,
      imageWidth: m.imageWidth,
      imageHeight: m.imageHeight,
      author: m.author,
      created: m.created,
      modified: pdfAnnotDateTz(DateTime.now()),
      layerName: m.layerName,
      annotFlags: m.annotFlags,
      runs: m.runs,
    );
    _pushChange(_selected, m, kOpOpacity);
    return true;
  }

  /// Lot 298: drops the selected mark ( an empty inline text box
  /// never stays on the page ); lot 300: N selected objects drop
  /// as ONE op of the undo stack.
  bool removeSelected() {
    final sel = _selection();
    if (sel.isEmpty) return false;
    final kids = <_MarkOp>[];
    for (var k = sel.length - 1; k >= 0; k--) {
      final i = sel[k];
      kids.insert(0, _MarkOp.remove(i, _marks[i]));
      _marks.removeAt(i);
    }
    _land(kids.length == 1 ? kids.first : _MarkOp.batch(kids), kOpDelete);
    _selected = -1;
    _multi.clear();
    return true;
  }

  /// Replaces the words of the selected text mark and refreshes
  /// its modification date.
  ///
  /// Lot 316: the inline editor writes plain words, the merge
  /// keeps the styles around the edit: the typed words inherit
  /// the style of the char before the caret, plain words alone
  /// answer no runs ( the legacy shape of a plain mark ).
  bool updateSelectedText(String text) {
    if (_selected < 0 || _selected >= _marks.length) return false;
    final m = _marks[_selected];
    if (m.locked) return false;
    _marks[_selected] = PdfMarkModel(
      type: m.type,
      page: m.page,
      uid: m.uid,
      x: m.x,
      y: m.y,
      w: m.w,
      h: m.h,
      points: m.points,
      text: text,
      color: m.color,
      fontSize: m.fontSize,
      dashed: m.dashed,
      opacity: m.opacity,
      align: m.align,
      lineSpacing: m.lineSpacing,
      fillColor: m.fillColor,
      rotation: m.rotation,
      runs: text == m.text
          ? m.runs
          : normalizeRuns(runsMergedIntoText(
              m.runs.isEmpty ? [PdfMarkRun(text: m.text)] : m.runs,
              text)),
      imageBytes: m.imageBytes,
      imageWidth: m.imageWidth,
      imageHeight: m.imageHeight,
      author: m.author,
      created: m.created,
      modified: pdfAnnotDateTz(DateTime.now()),
      layerName: m.layerName,
      annotFlags: m.annotFlags,
    );
    _pushChange(_selected, m, kOpText);
    return true;
  }

  /// Lot 316: styles [start, end) of the words of the selected
  /// text mark, the format bar of the inline editor. The words of
  /// the editor commit first ( the same merge as
  /// [updateSelectedText] ), the covered fragments split at the
  /// boundaries, ONE undo op lands the whole ask.
  bool styleSelectedText(
      String text, int start, int end, PdfRunStyleDelta delta) {
    if (_selected < 0 || _selected >= _marks.length) return false;
    if (delta.isEmpty) return false;
    final m = _marks[_selected];
    if (m.locked) return false;
    var runs = m.runs.isEmpty
        ? [PdfMarkRun(text: m.text)]
        : List<PdfMarkRun>.of(m.runs);
    runs = runsMergedIntoText(runs, text);
    runs = runsStyledInRange(runs, start, end, delta);
    _marks[_selected] = PdfMarkModel(
      type: m.type,
      page: m.page,
      uid: m.uid,
      x: m.x,
      y: m.y,
      w: m.w,
      h: m.h,
      points: m.points,
      text: text,
      color: m.color,
      fontSize: m.fontSize,
      dashed: m.dashed,
      opacity: m.opacity,
      align: m.align,
      lineSpacing: m.lineSpacing,
      fillColor: m.fillColor,
      runs: normalizeRuns(runs),
      rotation: m.rotation,
      imageBytes: m.imageBytes,
      imageWidth: m.imageWidth,
      imageHeight: m.imageHeight,
      author: m.author,
      created: m.created,
      modified: pdfAnnotDateTz(DateTime.now()),
      layerName: m.layerName,
      annotFlags: m.annotFlags,
    );
    _pushChange(_selected, m, _styleOpOf(delta));
    return true;
  }

  /* lot 358: the justification of the selected text box (
     0 left, 1 centre, 2 right ), one undo op answers the
     ask */
  bool alignSelected(int align) {
    if (_selected < 0 || _selected >= _marks.length) return false;
    final m = _marks[_selected];
    if (m.locked) return false;
    if (m.align == align) return false;
    _marks[_selected] = m.styled(
        align: align, modified: pdfAnnotDateTz(DateTime.now()));
    _pushChange(_selected, m, kOpAlign);
    return true;
  }

  /// Lot 358: the line spacing of the selected text box
  /// cycles through the four steps of the paragraph.
  bool stepLineSpacingSelected() {
    if (_selected < 0 || _selected >= _marks.length) return false;
    const steps = [1.0, 1.3, 1.6, 2.0];
    final m = _marks[_selected];
    if (m.locked) return false;
    final next =
        steps[(steps.indexOf(m.lineSpacing) + 1) % steps.length];
    if (next == m.lineSpacing) return false;
    _marks[_selected] = m.styled(
        lineSpacing: next, modified: pdfAnnotDateTz(DateTime.now()));
    _pushChange(_selected, m, kOpSpacing);
    return true;
  }

  /// Lot 358: the border colour of the selection ( the Ctrl
  /// selection walks object by object the way the move does ).
  bool colorSelected(int color) {
    final sel = _selection();
    if (sel.isEmpty) return false;
    var landed = false;
    for (final i in sel) {
      final before = _marks[i];
      if (before.color == color) continue;
      _marks[i] = before.styled(color: color);
      _pushChange(i, before, kOpColor);
      landed = true;
    }
    return landed;
  }

  /// Lot 358: the fill colour of the selected shapes ( the
  /// rectangle and the ellipse ), the other kinds answer
  /// false.
  bool fillSelected(int color) {
    final sel = _selection();
    if (sel.isEmpty) return false;
    var landed = false;
    for (final i in sel) {
      final before = _marks[i];
      if (before.type != PdfMarkType.rect &&
          before.type != PdfMarkType.ellipse) {
        continue;
      }
      if (before.fillColor == color) continue;
      _marks[i] = before.styled(fillColor: color);
      _pushChange(i, before, kOpFill);
      landed = true;
    }
    return landed;
  }

  /// Forgets every mark ( a closed document ).
  void clear() {
    _marks.clear();
    _ops.clear();
    _redo.clear();
    _selected = -1;
    _multi.clear();
    _snapIdxs = const [];
    _snapModels = const [];
    importedNums.clear();
  }

  /* Lot 311: the undo of a page operation puts the whole mark
     list back. The snapshot owns deep copies, the store takes
     them as its own; the undo stacks empty ( their indices point
     into a list that no longer exists ) and the seats the
     import once read belong to the file the walk left behind:
     the idempotent save reads the seats of the CURRENT file
     itself, the numbers never matter again. */
  void restore(List<PdfMarkModel> ms) {
    _marks
      ..clear()
      ..addAll(ms);
    _ops.clear();
    _redo.clear();
    _selected = -1;
    _multi.clear();
    _snapIdxs = const [];
    _snapModels = const [];
    importedNums.clear();
  }

  /* The one copy the remaps share: every field of the mark rides
     along, the mark lands on [page]. One helper, no field ever
     left behind when a field joins the model. */
  static PdfMarkModel _copyOnPage(PdfMarkModel mk, int page) => PdfMarkModel(
        type: mk.type,
        page: page,
        uid: mk.uid,
        x: mk.x,
        y: mk.y,
        w: mk.w,
        h: mk.h,
        points: List.of(mk.points),
        text: mk.text,
        color: mk.color,
        fontSize: mk.fontSize,
        dashed: mk.dashed,
        opacity: mk.opacity,
        align: mk.align,
        lineSpacing: mk.lineSpacing,
        fillColor: mk.fillColor,
        rotation: mk.rotation,
        runs: List.of(mk.runs),
        imageBytes: mk.imageBytes,
        imageWidth: mk.imageWidth,
        imageHeight: mk.imageHeight,
        author: mk.author,
        created: mk.created,
        modified: mk.modified,
        layerName: mk.layerName,
        annotFlags: mk.annotFlags,
      );

  /// Lot 288: the pages walk through a page plan ( a reorder, a
  /// deletion ): every mark lands on the new index of its page, a
  /// mark whose page left the plan drops out, the metadata of the
  /// mark ( author, dates ) rides along.
  void remapPages(Map<int, int> oldToNew) {
    final kept = <PdfMarkModel>[];
    for (final mk in _marks) {
      final np = oldToNew[mk.page];
      if (np == null) continue;
      kept.add(_copyOnPage(mk, np));
    }
    _marks
      ..clear()
      ..addAll(kept);
    _ops.clear();
    _redo.clear();
    _multi.clear();
    _snapIdxs = const [];
    _snapModels = const [];
    if (_selected >= _marks.length) _selected = -1;
  }

  /* Lot 311: the faithful paste. The legacy remap kept the first
     occurrence of every page only, so a duplicated or pasted page
     answered an empty copy: its marks never traveled. This walk
     maps EVERY seat a page of the plan owns: the first occurrence
     moves the mark, each further occurrence lands a fresh copy
     ( its own /NM at the save ), the marks of a page absent from
     the plan drop out. The undo stacks empty with the walk, the
     indices of their ops point into a list that no longer
     exists. */
  void remapPagesOfPlan(List<PageRef> plan) {
    final seats = <int, List<int>>{};
    for (var i = 0; i < plan.length; i++) {
      final e = plan[i];
      if (e.doc != 0) continue;
      seats.putIfAbsent(e.page, () => []).add(i + 1);
    }
    final kept = <PdfMarkModel>[];
    for (final mk in _marks) {
      final targets = seats[mk.page];
      if (targets == null) continue;
      for (final np in targets) {
        kept.add(_copyOnPage(mk, np));
      }
    }
    _marks
      ..clear()
      ..addAll(kept);
    _ops.clear();
    _redo.clear();
    _multi.clear();
    _snapIdxs = const [];
    _snapModels = const [];
    if (_selected >= _marks.length) _selected = -1;
  }

  /* Lot 302: the plan baked a quarter turn into a page ( the
     rotation of the rail ): the display of that page turns, the
     marks follow the turn so they sit on the same ink. [pageW]
     and [pageH] are the display sizes of the page BEFORE the
     operation, [delta] the degrees of the turn. No undo entry:
     the plan the screen applies always calls remapPages right
     after, and remapPages empties the stacks anyway. The metadata
     ( /M, /CreationDate, /NM ) rides along untouched, the
     doctrine of Foxit and PDF-XChange: a rotation never rewrites
     an annotation. */
  void rotatePageDisplay(int page, int delta, double pageW, double pageH) {
    final k = (((delta % 360) + 360) % 360) ~/ 90;
    if (k == 0 || pageW <= 0 || pageH <= 0) return;
    for (var i = 0; i < _marks.length; i++) {
      final m = _marks[i];
      if (m.page != page) continue;
      _marks[i] = turnMark(m, k, pageW, pageH);
    }
  }
}
