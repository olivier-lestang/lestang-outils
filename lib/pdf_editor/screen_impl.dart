part of 'screen.dart';

/// Concrete editor state: rendering, page widgets and comment actions.
class _PdfEditorScreenStateImpl extends _PdfEditorScreenView {

  /// Lot 328: rebuilds the marks digest after a store mutation.
  void _notifyMarks() => _signals.marks.value = _marksDigest();

  /// Lot 328: rebuilds the page selection digest of the rail.
  void _notifySelection() {
    final d = _doc;
    _signals.selection.value = EditorSelection(
      flags: d?.sel ?? const [],
      count: d == null ? 0 : selectedCountOf(d.sel),
    );
  }

  /* lot 423: the walk between the open documents ( Ctrl+Tab,
     Ctrl+Shift+Tab; lot 428: Ctrl+PageUp, Ctrl+PageDown ). The strip
     turns around: the last tab hands to the first, like the tabs
     of a browser. */
  void _stepDoc(int delta) {
    if (_docs.length < 2) return;
    final from = _active < 0 ? 0 : _active;
    final n = _docs.length;
    final next = ((from + delta) % n + n) % n;
    _selectDoc(next);
  }

  /* lot 424: Ctrl+1 to Ctrl+9 walk straight to the tab of that
     rank, the keys of the browsers and of Word. */
  void _selectDoc(int i) {
    if (i < 0 || i >= _docs.length || i == _active) return;
    setState(() => _active = i);
    _signals.editingText.value = false;
    _syncFromDoc();
  }

  /* lot 328: after a lifecycle walk ( an open, a close, a page
     operation, a tab switch ) the signals read the stores again,
     the zones and the screen stay honest with one another */
  void _syncFromDoc() {
    final d = _doc;
    _signals.page.value = d?.currentPage ?? 1;
    _notifySelection();
    _notifyMarks();
    _syncReadOnlyProbe();
    _syncStrandedProbe();
  }

  /* lot 355: the probe of a read only document. One polite pass
     asks the ORIGINAL whether its write came back: ten seconds
     on the local disk, sixty on a network share ( a UNC path ),
     each pass is one open and one close, nothing else. The pass
     that finds the write flips the badge of the status bar, the
     click of the badge answers the reload. */
  void _syncReadOnlyProbe() {
    final d = _doc;
    final want = !kIsWeb && d != null && d.readOnly && !d.freed;
    if (!want) {
      _readOnlyProbe?.cancel();
      _readOnlyProbe = null;
      return;
    }
    if (_readOnlyProbe != null) return;
    _readOnlyProbe = Timer.periodic(
        probeDelayOf(d.path), (_) => _probePass());
  }

  /* lot 364: the watcher of the homes a save left behind. The
     tab points its file elsewhere, the network home it left
     answered unreachable at the save ( strandedFrom ): one
     polite pass each minute asks only whether the old road
     answered again, the toast of the come back tells the user,
     the watcher stops once every tab came home */
  void _syncStrandedProbe() {
    final want = !kIsWeb && _docs.any((d) => d.strandedFrom != null);
    if (!want) {
      _strandedProbe?.cancel();
      _strandedProbe = null;
      return;
    }
    if (_strandedProbe != null) return;
    _strandedProbe = Timer.periodic(const Duration(seconds: 60),
        (_) => _probeStranded());
  }

  Future<void> _probeStranded() async {
    if (_strandedBusy) return;
    _strandedBusy = true;
    try {
      for (final d in List<_EditorDoc>.of(_docs)) {
        final p = d.strandedFrom;
        if (p == null) continue;
        if (await File(p).exists()) {
          _rerender(() => d.strandedFrom = null);
          _toastServerBack(pdfFileBaseName(p));
        }
      }
    } finally {
      _strandedBusy = false;
      if (mounted) _syncStrandedProbe();
    }
  }

  /* lot 364: the toast of the server come back walks the native
     notifier of the platform, the click shows the window, one
     toast by file by episode of cut */
  void _toastServerBack(String name) {
    try {
      final n = LocalNotification(
          title: 'Lestang Outils',
          body: serverBackToastBody(name, widget.translator.call));
      n.onClick = () {
        windowManager.show();
        windowManager.focus();
      };
      unawaited(n.show());
    } catch (_) {
      /* a platform that refuses answers the log alone */
    }
  }

  Future<void> _probePass() async {
    final d = _doc;
    if (d == null || !d.readOnly || d.freed) {
      _syncReadOnlyProbe();
      return;
    }
    /* lot 359: the pass takes the deny-write handle itself:
       the file stays ours between the badge and the click of the
       reload, no writer sneaks in between */
    final lock = FileWriteLock.acquire(d.path);
    if (lock == null) return;
    if (!mounted || d != _doc || !d.readOnly || d.freed) {
      lock.release();
      return;
    }
    pdfViewLog('read only probe: the write came back');
    _readOnlyProbe?.cancel();
    _readOnlyProbe = null;
    setState(() {
      d.lock = lock;
      d.freed = true;
    });
  }

  // ------------------------------------------------------ snapshot

  PdfEditorViewState _snapshot(bool dark) {
    final d = _doc;
    /* lot 328: the interaction fields read the signals ( the
       digests answer the marks and the selection ), the lifecycle
       fields stay with the screen */
    final marks = _signals.marks.value;
    final sel = _signals.selection.value;
    return PdfEditorViewState(
      busy: _busy,
      hasDocument: d != null,
      documentPath: d?.path,
      pageCount: d?.pageCount ?? 0,
      selectedCount: sel.count,
      pageSelected: sel.flags,
      comments: marks.comments,
      marksCount: marks.count,
      canUndo: marks.canUndo,
      canRedo: marks.canRedo,
      /* lot 425: the depth of the two stacks of the history, read
         by the lists of the chevrons of the title bar ( the base of
         the open never counts as a step ) */
      undoDepth: d == null ? 0 : (d.history.undoCount - 1).clamp(0, 999).toInt(),
      redoDepth: d == null ? 0 : d.history.redoCount,
      recentPaths: _recents,
      canMakeDefault: !kIsWeb && Platform.isWindows,
      /* lot 347: a mark under the plain select tool wakes the
         Format tab too, the categories follow the kind */
      formatVisible: d != null &&
          (_signals.tool.value != 'select' ||
              _signals.marks.value.selKind != 'none'),
      formatSelKind: _signals.marks.value.selKind,
      searchOpen: _signals.searchOn.value,
      outlineOpen: _signals.railOn.value &&
          _signals.railPanel.value == RailPanel.bookmarks,
      railOpen: _signals.railOn.value,
      viewMode: _signals.layout.value,
      dpi: _dpi,
      quality: _quality,
      activeTool: _signals.tool.value,
      docName: d == null ? null : _docLabel(d.name),
      modified: d != null && docHasUnsavedChanges(
            modified: d.modified,
            marksCount: d.marks.count,
            savedMarks: d.savedMarks,
          ),
      zoomPercent: _signals.zoom.value,
      currentPage: _signals.page.value,
      fileSizeLabel: d?.sizeLabel ?? '',
      isProtected: d?.isProtected ?? false,
      isReadOnly: d?.readOnly ?? false,
      isFreed: d != null && d.readOnly && d.freed,
      cryptKey: _cryptKeyOf(d),
      sigStatus: d?.sigStatus ?? 'none',
      certified: d?.certified ?? false,
      interfaceLang: widget.translator.language,
    );
  }

  // -------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final state = _snapshot(dark);
    return LayoutBuilder(builder: (context, c) {
      _viewW = c.maxWidth;
      _viewH = c.maxHeight;
      final shell = PdfEditorShell(
        translator: widget.translator,
        dark: dark,
        state: state,
        signals: _signals,
        zoneFocusNodes: _zoneFocus,
        actions: this,
        wheelMode: _wheelMode,
        onWheelModeChanged: (mode) =>
            setState(() => _wheelMode = mode),
        onSelectRibbonTab: (t) => _signals.tab.value = t,
        /* lot 383: the backstage pre-warms the pool too, a recent
           walks the open without the file dialog */
        onOpenFile: () {
          unawaited(_ensureClient());
          setState(() => _backstage = true);
        },
        backstageOpen: _backstage,
        docs: [
          for (final d in _docs)
            DocTabData(
              d.path,
              /* lot 326: the tab shows the extension of the file */
              _docLabel(d.name),
              /* lot 319: the tab dot reads the same truth as the
                 close confirm, marks included */
              modified: docHasUnsavedChanges(
                modified: d.modified,
                marksCount: d.marks.count,
                savedMarks: d.savedMarks,
              ),
            )
        ],
        activeDoc: _active,
        onSelectDoc: _selectDoc,
        onCloseDoc: (i) => unawaited(_closeDocAt(i)),
        onAddDoc: open,
        onSelectPanel: (p) => _signals.railPanel.value = p,
        onToggleRail: toggleRail,
        /* lot 325: the click log of the stage lives inside the
           zone of the viewer ( lot 328 ) */
        viewer: _viewerZone(state, dark),
        layerMarks: _doc == null
            ? const <PdfMarkModel>[]
            : _doc!.marks.ofPage(_doc!.currentPage),
        selectedLayerUid: _doc == null || _doc!.marks.selected < 0
            ? null
            : _doc!.marks.marks[_doc!.marks.selected].uid,
        onSelectLayer: (uid) {
          final d = _doc;
          if (d == null) return;
          final index = d.marks.marks.indexWhere((m) => m.uid == uid);
          if (index < 0) return;
          d.marks.selected = index;
          _notifySelection();
        },
        outlineRows: _outline,
        onOutlineGo: goToPage,
        /* lot 320: a comment row walks the stage to its page and
           selects its mark */
        onOpenComment: (page, mark) {
          goToPage(page);
          final d = _doc;
          if (d == null) return;
          d.marks.selected = mark;
          _notifyMarks();
        },
        /* lot 419: the comment threads of the rail walk the store
           of the active document */
        commentActions: _commentActionsOf(),
        onDragWindow: kDesktopWindow
            ? () => unawaited(windowManager.startDragging())
            : null,
        onOpenTools: widget.onOpenTools,
        /* lot 425: the chevrons of the history of the title bar */
        onUndoSteps: undoSteps,
        onRedoSteps: redoSteps,
        /* lot 430: the search of the document, the box of the title
           bar is its ONE door ( Ctrl+F lands in the field ) */
        findController: _findCtrl,
        findFocus: _findFocus,
        findTail: _findTail,
        onFindChanged: (q) => unawaited(_findRun(q)),
        onFindSubmitted: _findSubmitted,
        thumbOf: _doc == null ? null : _thumbOf,
        pageSizeOf: _doc == null ? null : _pageSizeOf,
        /* lot 326: the rail selects spans, copies a dragged tile
           and stamps its tiles with the file state */
        onRangeSelect: _selectPageRange,
        onCopyPage: copyPage,
        onUndoRealign: (pages) => unawaited(_undoRealignPages(pages)),
        realignUndoablePages:
            _doc?.realignUndo.undoablePages ?? const <int>[],
        thumbNamespace: _doc?.path,
        backstage: FileBackstage(
          translator: widget.translator,
          dark: dark,
          state: state,
          actions: this,
          onClose: () => setState(() => _backstage = false),
        ),
      );

      /* lot 333: the raw side buttons of the mouse ride the undo
         and the redo over the whole window ( back walks back,
         forward walks the traded branch again ), the same answer
         as the Ctrl+Z and the Ctrl+Y of the keys; a mouse that
         speaks the keyboard rides the key handler already */
      return ClientStartGate<PdfRenderClient>(
        future: _clientFlight.pending,
        busy: _busy,
        busyTitle: widget.translator('pdf-status-busy'),
        busyDialog: _realignProgress == null || _realignCancel == null
            ? null
            : RealignProgressDialog(
                translator: widget.translator,
                dark: dark,
                progress: _realignProgress!,
                onCancel: _realignCancel!,
              ),
        translator: widget.translator,
        dark: dark,
        child: Listener(
          onPointerDown: (e) {
            if (_signals.editingText.value) return;
            final ride = sideRideOf(e.buttons);
            if (ride < 0) {
              undoMark();
            } else if (ride > 0) {
              redoMark();
            }
          },
          child: shell,
        ),
      );
    });
  }

  /* lot 328: the stage zone, the only place of the shell that
     answers the zoom, the layout and the walk of the pages: the
     subscriber rebuilds alone, the ribbon never hears about it */
  Widget _viewerZone(PdfEditorViewState state, bool dark) {
    final s = _signals;
    return AnimatedBuilder(
      animation: Listenable.merge([
        s.zoom,
        s.layout,
        s.page,
        s.marks,
        s.editingText,
        s.tool,
      ]),
      builder: (context, _) => Stack(children: [
        Listener(
          onPointerDown: (e) => pdfViewLog(
              'pointer down window ${e.position.dx.round()}'
              ' ${e.position.dy.round()}'),
          child: PdfViewer(
            /* Lot 614: the viewer owns the key of the open
               document. A switch of document walks a fresh viewer
               state: its own post-frame publishes the map of the
               NEW window BEFORE the pages on stage mount their
               seats ( the parent registers its callback first,
               the children run after ), the cells of the stale
               rect of the previous document never hold a blank
               seat any more, the first frame of a new document
               asks its own cells. The reveal of the remembered
               page keeps its road, the offsets of the previous
               document never walk into the new one. */
            key: ValueKey(_doc?.path ?? ''),
            translator: widget.translator,
            dark: dark,
            /* lot 450: the viewer follows the active tool, the
               hand pans the stage with the mouse */
            tool: s.tool.value,
            wheelMode: _wheelMode,
            layout: s.layout.value,
            zoomPercent: s.zoom.value,
            pageCount: state.pageCount,
            currentPage: s.page.value,
            onPage: goToPage,
            /* lot 426: the scroll of the stage tells the window
               which page it shows, the rail and the status bar
               follow the ONE door of the page */
            onVisiblePage: _showVisiblePage,
            /* lot 609: the window of the stage feeds the raw cells
               of the visible area ( ADR 0017 ): every page the
               viewport touches reads its local rect, the grid asks
               its crops and evicts behind the travel */
            onStageVisible: (m) => _stageVisible.value = m,
            pageOf: _pageOf,
            onOpen: open,
            onPinchSettle: setZoomPercent,
            pageSizeOf: _doc == null ? null : _pageSizeOf,
          ),
        ),
      ]),
    );
  }

  /// The real size of a 1-based page in PDF points, the A4 box
  /// when the document does not tell ( lot 293: the page boxes of
  /// the viewer and the thumbnails follow it ).
  List<double> _pageSizeOf(int page) {
    final d = _doc;
    if (d != null &&
        page >= 1 &&
        page <= d.sizes.length &&
        d.sizes[page - 1].length >= 2) {
      return d.sizes[page - 1];
    }
    return [595.0, 842.0];
  }

  /// The thumbnail of a page for the rail, rendered small. Lot
  /// 295: the tiles fill the rail now, the render walks to 0.5 of
  /// the page so the wide tiles stay crisp on the hi-dpi screens (
  /// the rows stay lazy, only the visible tiles ask the worker ).
  Widget _thumbOf(int page) {
    final d = _doc;
    final client = _client;
    if (d == null || client == null) return const SizedBox.shrink();
    final size = page >= 1 && page <= d.sizes.length &&
            d.sizes[page - 1].length >= 2
        ? d.sizes[page - 1]
        : [595.0, 842.0];
    /* lot 326: the vignette tells the story of the page, its
       marks ride above the bitmap, read only */
    return Stack(children: [
      RenderedPage(
          client: client,
          path: d.path,
          page: page,
          scale: 0.5,
          /* lot 429: the rail rides at pri 2, the routing sends
             the thumbnail behind the page on stage */
          pri: 2,
          /* lot 609: the vignette owns its fit: a giant page asks
             the scale that fits its own pixel budget ( ADR 0017 ),
             never the 0.5 of the box alone */
          pageSize: size,
          cache: _pageCache),
      Positioned.fill(child: _thumbMarksOf(page, size)),
    ]);
  }

  /* lot 326: the marks of a thumbnail, read only: no handle, no
     caret, no hover, the painter draws the plain shapes of the
     page at the scale of the vignette */
  Widget _thumbMarksOf(int page, List<double> size) {
    final d = _doc;
    if (d == null) return const SizedBox.shrink();
    return IgnorePointer(
        child: MarksOverlay(
      page: page,
      pdfW: size[0],
      pdfH: size[1],
      tool: 'select',
      marks: d.marks.ofPage(page),
      selected: -1,
      multi: const {},
      translator: widget.translator,
      onAdd: (_) {},
      onEraseAt: (x, y) {},
      onSelect: (i) {},
      onMoveSelected: (dx, dy) {},
      onTextAt: (x, y, w, h) {},
      onEditText: () {},
      onResizeSelected: (x, y, w, h, pts) {},
      onRotateSelected: (deg) {},
      onCommitText: (_) {},
      onAddComment: () {},
      onGestureStart: () {},
      onGestureEnd: () {},
    ));
  }

  /* lot 326: the title bar and the tab show the extension of the
     file, the suggestions of the save keep the bare name */
  String _docLabel(String name) =>
      name.toLowerCase().endsWith('.pdf') ? name : '$name.pdf';

  /// The rendered page widget, the bytes come from the cache or the
  /// worker; the marks layer rides above it ( lot 287 ).
  Widget _pageOf(int page) {
    final d = _doc;
    final client = _client;
    if (d == null || client == null) {
      /* lot 423: the wheel of the mockup, one gabarit */
      return const Center(child: MockSpinner(size: 28));
    }
    final scale = 1.2 * _signals.zoom.value / 100.0;
    final size = page >= 1 &&
            page <= d.sizes.length &&
            d.sizes[page - 1].length >= 2
        ? d.sizes[page - 1]
        : [595.0, 842.0];
    /* lot 451: the page rides a key of its own scale, a new zoom gets
       a fresh state and a fresh render, never the bitmap of the
       previous zoom stretched in the box.
       Lot 609: the stage renders the visible area in RAW crops (
       ADR 0017 ): the widget asks the crop of every cell of the
       window at the physical scale and paints its pixels one to
       one, the page never crosses the channel whole anymore, the
       budget of the byte cache stays the eviction trigger of the
       margin. */
    final rendered = VisiblePage(
        key: ValueKey('${d.path}|$page|$scale'),
        client: client,
        path: d.path,
        page: page,
        scale: scale,
        pageSize: size,
        visible: _stageVisible,
        byteBudget: _pageCache.budgetBytes,
        pri: 0);
    /* lot 325: each page keeps its own raster layer: the hover and
       the drag of the marks repaint the overlay alone, the page
       bitmap behind stays cached */
    return RepaintBoundary(
        child: Stack(children: [
      /* lot 451: the bitmap fills the page box ( tight constraints,
         BoxFit.fill stretches it ): a non-positioned child of the
         stack kept the intrinsic size of the bitmap, and a bitmap
         smaller than the box ( a clamp of the worker, a light dpi
         scale ) left the white of the page bare at the bottom and
         the right of the content */
      Positioned.fill(child: rendered),
      /* lot 401: the words of the OCR ride ABOVE the marks:
         the stack stops at the first child that claims, the
         translucent gestures of the marks starve a layer
         riding below, the gate of the layer claims the boxes
         of the words alone, an armed tool or the inline
         editor ignores the words */
      Positioned.fill(
          child: IgnorePointer(
              ignoring: _signals.tool.value != 'select' ||
                  _signals.editingText.value,
              child: OcrTextLayer(
                  words: d.ocrWords[page] ?? const [],
                  marks: [
                    for (final m in d.marks.ofPage(page))
                      Rect.fromLTWH(m.x, m.y, m.w, m.h),
                  ],
                  pdfW: size[0],
                  pdfH: size[1]))),
      Positioned.fill(child: MarksOverlay(
        page: page,
        pdfW: size[0],
        pdfH: size[1],
        tool: _signals.tool.value,
        /* lot 401: the beam of the text answers the pages that carry
           the words of the OCR, the reader sees the drag coming */
        textSelect: _signals.tool.value == 'select' &&
            (d.ocrWords[page]?.isNotEmpty ?? false),
        marks: d.marks.ofPage(page),
        selected: d.marks.selectedOnPage(page),
        multi: d.marks.multiOnPage(page),
        /* lot 300: the Ctrl tap toggles the mark in the Ctrl
           selection, the whole set moves, copies and drops at
           once */
        onToggleSelect: (i) {
          d.marks.toggleMultiOnPage(page, i);
          _signals.editingText.value = false;
          _notifyMarks();
        },
        textEditing: _signals.editingText.value,
        translator: widget.translator,
        onStyleText: (start, end, text, delta) {
          /* lot 316: the format bar of the inline editor styles
             the range of the selection, the words and the style
             land ONE undo op */
          if (d.marks.styleSelectedText(text, start, end, delta)) {
            _notifyMarks();
            pdfViewLog('v2 mark styled on page $page');
          }
        },
        onAdd: (m) {
          /* lot 347: a shape is born with the frozen criteria of
             the Définir par défaut, the colour and the dash of the
             objects walk into the store */
          d.marks.add(m.styled(
              color: _markDefaults.color, dashed: _markDefaults.dashed));
          _notifyMarks();
          pdfViewLog('v2 mark ${m.type.name} on page $page');
        },
        onEraseAt: (x, y) {
          if (d.marks.eraseAt(x, y)) {
            _notifyMarks();
            pdfViewLog('v2 mark erased on page $page');
          }
        },
        onSelect: (i) {
          d.marks.selectOnPage(page, i);
          _signals.editingText.value = false;
          _notifyMarks();
        },
        onMoveSelected: (dx, dy) {
          d.marks.moveSelected(dx, dy);
          _notifyMarks();
        },
        /* lot 298: the text box lands on the page at once, its
           words walk inline inside its box, the double tap of any
           other object opens its comment entry ( lot 347 ) */
        onTextAt: (x, y, w, h) {
          /* lot 347: the words of a fresh text box wear the frozen
             colour and size of the Définir par défaut */
          d.marks.add(PdfMarkModel(
              type: PdfMarkType.typewriter,
              page: page,
              x: x,
              y: y,
              w: w,
              h: h,
              color: _markDefaults.color,
              fontSize: _markDefaults.fontSize));
          _signals.editingText.value = true;
          _notifyMarks();
          pdfViewLog('v2 text mark on page $page');
        },
        onEditText: () => _signals.editingText.value = true,
        onResizeSelected: (x, y, w, h, pts) {
          d.marks.resizeSelected(x, y, w, h, pts);
          _notifyMarks();
        },
        /* lot 340: the rotation handle walks the angle of the
           selected frame, one undo op per gesture */
        onRotateSelected: (deg) {
          d.marks.rotateSelected(deg);
          _notifyMarks();
        },
        /* lot 298: the drag of a move or a grab handle brackets
           itself, the release pushes one undo op for the whole
           gesture */
        onGestureStart: () => d.marks.beginGesture(),
        onGestureEnd: () {
          d.marks.endGesture();
          _notifyMarks();
        },
        onCommitText: (text) {
          _signals.editingText.value = false;
          if (text.isEmpty) {
            d.marks.removeSelected();
          } else {
            d.marks.updateSelectedText(text);
          }
          _notifyMarks();
          pdfViewLog('v2 text mark committed on page $page');
        },
        onAddComment: () => _openMarkComment(d),
        /* lot 419: the carriers of a thread open or create theirs,
           the flow walks the rail on the comments tab */
        onOpenThread: () => _openThreadOfSelected(d),
      )),
      /* lot 401: the words of the OCR ride ABOVE the marks:
         the stack stops at the first child that claims, the
         translucent gestures of the marks starve a layer
         riding below, the gate of the layer claims the boxes
         of the words alone, an armed tool or the inline
         editor ignores the words */
      Positioned.fill(
          child: IgnorePointer(
              ignoring: _signals.tool.value != 'select' ||
                  _signals.editingText.value,
              child: OcrTextLayer(
                  words: d.ocrWords[page] ?? const [],
                  marks: [
                    for (final m in d.marks.ofPage(page))
                      Rect.fromLTWH(m.x, m.y, m.w, m.h),
                  ],
                  pdfW: size[0],
                  pdfH: size[1]))),
    ]));
  }

  /* Lot 287, lot 295, lot 298: the words of a text box walk
     inline inside its own box ( the caret of the editor, Enter or
     a click away commits ), the double tap of any other object
     opens its info dialog: the tool it wears, its author, its
     dates and its words ride next to the field, the save writes
     everything back on the mark. */
  /// Lot 347: the bold and the italic of the Format tab walk the
  /// words of the selected typewriter as ONE undo op, the flag
  /// toggles: the whole words wear it or drop it together.
  /* lot 358: the palette of the border and of the fill: the
     picked swatch lands on the selection, the store answers
     one undo op per object the way the move does */
  Future<void> _pickMarkColor(bool fill) async {
    final dm = _doc;
    if (dm == null) return;
    final t = widget.translator;
    final picked = await showColorPalette(
        context,
        t,
        t(fill ? 'pdf-ribbon-fill-color' : 'pdf-ribbon-border-color'));
    if (picked == null || !mounted) return;
    final landed = fill
        ? dm.marks.fillSelected(picked)
        : dm.marks.colorSelected(picked);
    if (landed) _notifyMarks();
  }

  void _toggleRunFlag(bool bold) {
    final d = _doc;
    final i = d?.marks.selected ?? -1;
    if (d == null || i < 0 || i >= d.marks.marks.length) return;
    final m = d.marks.marks[i];
    if (m.type != PdfMarkType.typewriter || m.text.isEmpty) return;
    final runs = m.runs.isEmpty ? [PdfMarkRun(text: m.text)] : m.runs;
    final all = runs.every((r) => bold ? r.bold : r.italic);
    d.marks.styleSelectedText(
        m.text,
        0,
        m.text.length,
        bold ? PdfRunStyleDelta(bold: !all) : PdfRunStyleDelta(italic: !all));
    _notifyMarks();
    pdfViewLog('v2 mark ${bold ? 'bold' : 'italic'} ${!all}');
  }

  /// Lot 347: Définir par défaut reads the selected mark and
  /// freezes its criteria ( the colour, the size of the words, the
  /// dash ): the next marks are born with them, the freeze walks
  /// the preferences and lives past the sessions.
  void _freezeMarkDefaults() {
    final d = _doc;
    final i = d?.marks.selected ?? -1;
    if (d == null || i < 0 || i >= d.marks.marks.length) return;
    final next = MarkDefaults.ofMark(d.marks.marks[i]);
    setState(() => _markDefaults = next);
    unawaited(SharedPreferences.getInstance().then(
        (sp) => sp.setString(kMarkDefaultsPrefKey, markDefaultsEncode(next))));
    pdfViewLog('v2 mark defaults frozen: ${markDefaultsEncode(next)}');
  }

  /* lot 347: the double tap of an object opens the comment entry
     ( the rotated text box walks here too, its words never edit
     inline ), the info line of the metadata stays, the words walk
     into the comments panel of the rail. Lot 384: the box of the
     template replaces the raw SDK one, the controller lives in the
     state of the box ( the lot 291 box never disposed it ) and the
     OK action reads the template button, no Material blue. */
  Future<void> _openMarkComment(_EditorDoc d) async {
    final t = widget.translator;
    final i = d.marks.selected;
    if (i < 0 || i >= d.marks.marks.length) return;
    final m = d.marks.marks[i];
    /* the pointer to the object: the author, the creation and the
       modification dates of the ISO 32000-1 metadata */
    final info = [
      if (m.author != null && m.author!.isNotEmpty) m.author!,
      if (m.created != null) m.created!,
      if (m.modified != null) m.modified!,
    ].join(' · ');
    final text = await showPdfEditorComment(context, t,
        title: t('pdf-mark-add-comment'),
        info: info.isEmpty ? null : info,
        initial: m.text,
        hint: t('pdf-pages-text-placeholder'));
    if (text == null || !mounted) return;
    d.marks.updateSelectedText(text);
    _notifyMarks();
    pdfViewLog('v2 mark info edited on page ${m.page}');
  }

  /* lot 419: the double tap of a carrier object ( and the Nouveau
     commentaire button ) opens the thread the object already owns
     or births its empty root: the thread inherits the kind, the
     colour and the page of its object, the words of a highlight
     ride as its quote, the other kinds seat their pin at the
     heart of the box. The rail walks on the comments tab, the
     composer owns the words of the root, the object stays
     selected. */
  void _openThreadOfSelected(_EditorDoc d) {
    final i = d.marks.selected;
    if (i < 0 || i >= d.marks.marks.length) return;
    final m = d.marks.marks[i];
    final kind = threadKindOfMark(m.type);
    if (kind == null) {
      unawaited(_openMarkComment(d));
      return;
    }
    final thread = d.threads.openOrCreate(
      markUid: m.uid,
      kind: kind,
      color: m.color,
      page: m.page,
      quote: m.text.isEmpty ? null : m.text,
      pin: kind == PdfThreadKind.highlight
          ? null
          : [m.x + m.w / 2, m.y + m.h / 2],
    );
    _signals.railPanel.value = RailPanel.comments;
    _signals.railOn.value = true;
    _notifyMarks();
    pdfViewLog(
        'v2 comment thread ${thread.id} of the ${kind.name} on page ${m.page}');
  }

  /* lot 419: the bundle of the rail of the ACTIVE document,
     null on the empty stage ( the tab switch rebuilds the shell
     and the bundle walks the new document ). */
  CommentPanelActions? _commentActionsOf() {
    final d = _doc;
    return d == null ? null : _commentActions(d);
  }

  /* lot 419: the bundle the rail calls: every walk lands on the
     store of its document then the digest rebuilds, the panel
     stays dumb. */
  CommentPanelActions _commentActions(_EditorDoc d) {
    /* lot 420: the words, the states, the locks and the markings
       of the threads live in the FILE now, a walk leaves the tab
       unsaved; the fold alone never does ( it stays in the
       session, no reader has a word for it ) */
    void changed() {
      d.modified = true;
      _notifyMarks();
    }

    return CommentPanelActions(
        onNewComment: () => _openThreadOfSelected(d),
        onLocate: (thread) {
          final marks = d.marks.marks;
          for (var i = 0; i < marks.length; i++) {
            if (marks[i].uid == thread.markUid) {
              goToPage(marks[i].page);
              d.marks.selected = i;
              _notifyMarks();
              return;
            }
          }
          goToPage(thread.page);
        },
        onSendRoot: (id, text) {
          if (d.threads.sendRoot(id, text)) changed();
        },
        onCancelRoot: (id) {
          d.threads.cancelRoot(id);
          _notifyMarks();
        },
        onReply: (id, parentId, text) {
          if (d.threads.reply(id, text, messageId: parentId) != null) {
            changed();
          }
        },
        onEditMessage: (id, messageId, text) {
          if (d.threads.editMessage(id, messageId, text)) changed();
        },
        onSetStatus: (id, messageId, state) {
          if (d.threads.setStatus(id, messageId, state)) changed();
        },
        onToggleLock: (id, messageId) {
          if (d.threads.toggleLock(id, messageId)) changed();
        },
        onToggleMarked: (id, messageId) {
          if (d.threads.toggleMarked(id, messageId)) changed();
        },
        onToggleCollapse: (id) {
          d.threads.toggleCollapse(id);
          _notifyMarks();
        },
        onDeleteMessage: (id, messageId) {
          if (d.threads.removeMessage(id, messageId)) changed();
        });
  }
}

/* Lot 298: the glossary key of the name of the tool one mark
   wears, the info dialog reads it as its title. */
String markToolKey(PdfMarkType type) {
  switch (type) {
    case PdfMarkType.typewriter:
      /* lot 310: the mark answers the typewriter of the readers,
         the text box key waits for the real zone tool */
      return 'pdf-ribbon-typewriter';
    case PdfMarkType.rect:
      return 'pdf-pages-tool-rectangle';
    case PdfMarkType.ellipse:
      return 'pdf-pages-tool-ellipse';
    case PdfMarkType.line:
      return 'pdf-pages-tool-line';
    case PdfMarkType.arrow:
    case PdfMarkType.arrow2:
      return 'pdf-pages-tool-arrow';
    case PdfMarkType.highlight:
      return 'pdf-pages-tool-highlight';
    case PdfMarkType.freehand:
      return 'pdf-ribbon-pencil';
    case PdfMarkType.redact:
      return 'pdf-pages-tool-redaction';
    case PdfMarkType.stamp:
      return 'pdf-ribbon-stamp';
    case PdfMarkType.cloud:
      return 'pdf-tool-cloud';
    case PdfMarkType.polygon:
      return 'pdf-tool-polygon';
    case PdfMarkType.image:
      return 'pdf-ribbon-image-from-file';
  }
}

/* lot 354: the honest dialog picks its words by the reason of
   the refusal, the password keeps its own loop above */
String openRefusalTitleKey(String refusal) {
  switch (refusal) {
    case 'locked':
      return 'pdf-open-locked';
    case 'denied':
      return 'pdf-open-denied';
    case 'unreachable':
      return 'pdf-open-unreachable';
    /* lot 462: the worker that timed out or died answers the engine,
       never the file. The two reasons answered 'pdf-open-refused'
       once, so a killed 173 MB open read "the file refuses to open"
       and the user looked for a fault of his own document */
    case 'timeout':
    case 'dead':
      return 'pdf-open-slow';
    /* lot 414: a certificate lock is a refusals of ours, the statement
       of the box says so and the cause rides under it ( the certificate
       scheme of the crypt panel, one key of the seventeen glossaries ) */
    case 'certificate':
    /* lot 471: the scheme of the standard handler the core does not
       implement is a refusal of OURS, and the cause under the statement
       is the name of the scheme, never a password the box would ask */
    case 'unsupported':
      return 'pdf-open-refused';
    default:
      return 'pdf-open-refused';
  }
}

/* Lot 414: the cause a refusal of the OPEN owns, under the statement
   of the box. A certificate-encrypted file ( Adobe.PubSec, the
   /Recipients of a PKCS#7 envelope ) has no password at all: the
   reader needs the private key of its recipient, which no password
   dialog ever asks. Null for every other reason, the box keeps its
   single statement ( lot 384 ). */
String? openRefusalMessageKey(String refusal) => switch (refusal) {
      'certificate' => 'pdf-crypt-pubsec',
      /* lot 471: /V 4 /CFM /None, /V 3, an unmapped crypt filter: the
         box names the scheme it cannot read instead of asking a word */
      'unsupported' => 'pdf-crypt-unknown',
      _ => null,
    };

/* lot 355: the polite cadence of the probe of a read only
   document: ten seconds on the local disk, sixty on a network
   share ( a UNC path ), each pass is one open and one close */
Duration probeDelayOf(String path) =>
    isUncPath(path)
        ? const Duration(seconds: 60)
        : const Duration(seconds: 10);

/* lot 363: the network home of a path, the UNC road of Windows
   ( the double backslash or the double slash ) */
bool isUncPath(String path) =>
    path.startsWith('\\\\') || path.startsWith('//');

/* lot 363: the memory of the home the tab left behind arms only
   when the old home answers unreachable: a plain copy elsewhere,
   a server alive, never arms a watcher */
String? strandedFromOf(
        String oldPath, String dest, bool oldReachable) =>
    !oldReachable && oldPath != dest && isUncPath(oldPath)
        ? oldPath
        : null;

/* lot 364: the body of the toast of the server come back: the
   name of the file walks in front, the translator answers the
   words of the language of the user */
String serverBackToastBody(String name, String Function(String) t) =>
    '$name ${t('pdf-toast-server-back')}';

/// "1,2 Mo" and friends, locale-free ( the status bar shows it raw ).
String _sizeLabel(int bytes) {
  if (bytes < 1024) return '$bytes o';
  if (bytes < 1048576) return '${(bytes / 1024).toStringAsFixed(1)} Ko';
  return '${(bytes / 1048576).toStringAsFixed(1)} Mo';
}
