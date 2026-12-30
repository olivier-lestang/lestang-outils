part of 'pdf_viewer.dart';

/* Module: private viewer state, scrolling, zoom and page layout.
   This part shares the viewer library so the state remains encapsulated. */

class _PdfViewerState extends State<PdfViewer> with TickerProviderStateMixin {

  /* The horizontal centre gets a first build-time snap ( lot 607 ).
     _pagePixelSeat measures the final origin after BOTH scroll
     transforms at paint time, on the vertical axis too and during
     every pan. The PDF points and the zoom scale never round ( ADR
     0015 ); only this rigid physical placement can advance by one
     whole pixel while the page moves. */
  Widget _hSeat(BuildContext context,
      {required double width, required Widget child}) {
    return LayoutBuilder(builder: (context, c) {
      final left = snapPx((c.maxWidth - width) / 2, dprOf(context));
      return Padding(
        padding: EdgeInsets.only(left: left < 0 ? 0 : left),
        child: Align(
            alignment: AlignmentDirectional.topStart, child: child),
      );
    });
  }

  /* lot 296: the vertical controller serves the continuous list and
     the single page column ( they never live together ), the
     horizontal one serves the side travel of the single mode */
  final _vertical = ScrollController();
  final _horizontal = ScrollController();

  /// The whole decorated page shares one rigid physical translation.
  /// Both controllers are heard directly: nested RepaintBoundaries and
  /// scroll views cannot hide a wheel, scrollbar, hand or middle-button
  /// travel from this wrapper.
  Widget _pagePixelSeat(Widget child) => PhysicalPixelSnap(
      repaint: <Listenable>[_horizontal, _vertical], child: child);

  /* Container uses the border dimensions as its default padding. One
     PHYSICAL pixel of border therefore keeps the first tile one whole
     pixel inside the already snapped outer page origin; a logical 1 px
     border would reintroduce a fractional inset at DPR 1.25 or 1.5. */
  Border _pageBorder(BuildContext context) => Border.all(
      color: kPageFrame, width: hairlineOf(dprOf(context)));

  /* lot 356: the scale of the pointer pan zoom events counts
     from the START of the gesture, this holds the last one
     seen: the factor of one update answers the travel since
     the previous one */
  double _pinchLast = 1.0;

  /* lot 360: the arming of the pinch ( the noise band answers
     a pan alone ), the zoom target the badge announces, and
     the badge itself: a ValueNotifier walks the overlay, ONLY
     the badge rebuilds on every update, the page tree never
     moves during the travel */
  bool _pinchArmed = false;
  double? _pinchTarget;

  /* lot 426: the first page of the spread of the two page layout (
     the seat the caller asked for ), the page this viewer
     reported last ( the caller sends it back as currentPage, a
     change that matches it came from here and never moves the
     spread ), and the quiet of an animation of its own ( the
     frames of a reveal never write the page, the end of the
     travel does ) */
  int _pairStart = 1;
  int _reported = -1;
  bool _revealInFlight = false;
  final _pinchBadge =
      ValueNotifier<({double percent, double dx, double dy})?>(null);

  /* lot 450: the hand pan of the mouse: the pointer that holds
     the stage, the spot it last read, the flag that walks the
     cursor, and the focal point of the last ctrl + wheel zoom (
     the correction of the offsets reads it once the rebuild laid
     the new page boxes out ) */
  bool _panning = false;
  int? _panPointer;
  Offset? _panLast;
  Offset? _wheelZoomFocal;

  /* lot 501: one wheel controller per axis. Each controller owns one
     retargetable ScrollActivity; the viewer owns no second animation
     loop and no per-notch animateTo chain. */
  late final WheelScrollAxis _wheelHorizontal;
  late final WheelScrollAxis _wheelVertical;

  /* lot 455: the offsets the page report last checked: a travel
     shorter than kReportStep answers nothing, null forces the
     next walk ( the zoom, the layout and the count of pages move
     the rects without moving the offsets ) */
  double? _reportH;
  double? _reportV;

  @override
  void initState() {
    super.initState();
    _pairStart = widget.currentPage;
    _reported = widget.currentPage;
    _wheelHorizontal = WheelScrollAxis(_horizontal,
        vsync: this, onSettled: () => _wheelSettled('horizontal'));
    _wheelVertical = WheelScrollAxis(_vertical,
        vsync: this, onSettled: () => _wheelSettled('vertical'));
    /* lot 426: every travel of the two scroll zones asks which page
       the stage shows now */
    _vertical.addListener(_reportVisible);
    _horizontal.addListener(_reportVisible);
    /* lot 609: the same travels publish the visible window to the
       raw cells of the stage ( every tick: the window of the crop
       walks with the travel, the epsilon of the page report would
       starve the grid of a slow glide ) */
    _vertical.addListener(_reportGeometry);
    _horizontal.addListener(_reportGeometry);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      /* the seat of the open: a document that came back on page 7
         reads page 7 in the continuous layout too, without a
         travel the user never asked for */
      if (widget.layout == 2) _revealPage(widget.currentPage, animate: false);
      _reportVisible();
      _reportGeometry();
    });
  }

  @override
  void dispose() {
    _pinchBadge.dispose();
    _vertical.removeListener(_reportVisible);
    _horizontal.removeListener(_reportVisible);
    _vertical.removeListener(_reportGeometry);
    _horizontal.removeListener(_reportGeometry);
    _wheelHorizontal.dispose();
    _wheelVertical.dispose();
    _vertical.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  /* lot 426: the width and the height of the stage, the window the
     scrolls see ( read on the render object of the viewer, the
     controllers answer the scrolled part of it ) */
  double get _stageW {
    final box = context.findRenderObject();
    return box is RenderBox && box.hasSize ? box.size.width : 1;
  }

  double get _stageH {
    final box = context.findRenderObject();
    return box is RenderBox && box.hasSize ? box.size.height : 1;
  }

  /* lot 426: the pages the spread holds, in the order of the row:
     the seat of the caller and its neighbour at the two page
     layout, the seat alone at the single page one */
  List<int> _spread() {
    if (widget.pageCount <= 0) return const [];
    final a = _pairStart.clamp(1, widget.pageCount);
    return [a, if (widget.layout == 1 && a + 1 <= widget.pageCount) a + 1];
  }

  /* lot 426: the rect of every page on the stage, in the frame of
     the scrolled content ( the same arithmetic the tiles draw
     with: the 16 px padding of the list, the 16 px gaps, the box
     of the page times the zoom ) */
  List<Rect> _pageRects() {
    final scale = widget.zoomPercent / 100.0;
    final out = <Rect>[];
    if (widget.layout == 2) {
      /* lot 451: the continuous list scrolls on both axes, the page
         rects read the REAL width of the page ( the seat of the tile
         inside the list of the width of the widest page + 32 ) */
      var top = 16.0;
      for (var p = 1; p <= widget.pageCount; p++) {
        final box = _boxOf(p);
        final w = box[0] * kZoomBaseScale * scale;
        final h = box[1] * kZoomBaseScale * scale;
        out.add(Rect.fromLTWH(16, top, w, h));
        top += h + 16;
      }
      return out;
    }
    var x = 16.0;
    for (final p in _spread()) {
      final box = _boxOf(p);
      final w = box[0] * kZoomBaseScale * scale;
      final h = box[1] * kZoomBaseScale * scale;
      out.add(Rect.fromLTWH(x, 16, w, h));
      x += w + 16;
    }
    return out;
  }

  /* lot 426: the window of the stage on that content, the offsets
     of the two scroll zones and their viewports */
  Rect _viewport() {
    final dx = _horizontal.hasClients ? _horizontal.offset : 0.0;
    final dy = _vertical.hasClients ? _vertical.offset : 0.0;
    final w = _horizontal.hasClients
        ? _horizontal.position.viewportDimension
        : _stageW;
    final h =
        _vertical.hasClients ? _vertical.position.viewportDimension : _stageH;
    return Rect.fromLTWH(dx, dy, w, h);
  }

  /* lot 426: the ONE answer of the scroll: the page with the
     greatest ratio of itself on screen. The travel of an animation
     of the viewer itself stays quiet ( its frames walk every page
     of the way ), the end of the travel answers once */
  void _reportVisible() {
    final cb = widget.onVisiblePage;
    if (cb == null || widget.pageCount <= 0 || _revealInFlight) return;
    /* lot 455: the walk runs only after the stage really moved
       ( the spring walks hundreds of ticks a second and every
       tick rebuilt the rects of every page ), the zoom, the
       layout and the count of pages reset the anchors: their
       rects move without the offsets moving */
    final h = _horizontal.hasClients ? _horizontal.position.pixels : 0.0;
    final v = _vertical.hasClients ? _vertical.position.pixels : 0.0;
    if (_reportH != null &&
        _reportV != null &&
        (h - _reportH!).abs() < kReportStep &&
        (v - _reportV!).abs() < kReportStep) {
      return;
    }
    _reportH = h;
    _reportV = v;
    final i = mostVisiblePage(_pageRects(), _viewport());
    if (i < 0) return;
    final page = widget.layout == 2 ? i + 1 : _spread()[i];
    if (page == _reported) return;
    _reported = page;
    cb(page);
  }

  /* lot 609: the report of the VISIBLE WINDOW ( ADR 0017 ): the
     viewport intersected with the rect of every page it touches,
     shifted into the page-local frame of the page box, published
     to the raw cells of the stage through onStageVisible. The
     walk owns no epsilon and no quiet of a reveal: the window of
     the crop moves on every tick of every travel, and the grid
     asks its cells the moment they enter the margin. */
  void _reportGeometry() {
    final cb = widget.onStageVisible;
    if (cb == null || widget.pageCount <= 0) return;
    final rects = _pageRects();
    final vp = _viewport();
    final spread = widget.layout == 2 ? null : _spread();
    final out = <int, Rect>{};
    for (var i = 0; i < rects.length; i++) {
      final r = rects[i];
      if (!r.overlaps(vp)) continue;
      final page = spread == null ? i + 1 : spread[i];
      out[page] = r.intersect(vp).translate(-r.left, -r.top);
    }
    cb(out);
  }

  /* lot 360: one update of the trackpad pinch. The pan travels
     in direct ( the scroll is cheap ), the ZOOM never touches
     the stage during the travel: the noise band keeps the
     factor at 1, an armed gesture accumulates its target and
     the badge alone follows, the settle applies ONCE at the
     end */
  void _onPanZoom(PointerPanZoomUpdateEvent e) {
    if (!_pinchArmed && pinchArmed(e.scale)) _pinchArmed = true;
    var factor = e.scale / _pinchLast;
    _pinchLast = e.scale;
    if (_pinchArmed) {
      _pinchTarget = pinchTarget(
          _pinchTarget ?? widget.zoomPercent, factor,
          kZoomMinPercent, kZoomMaxPercent);
      _pinchBadge.value = _pinchBadgeAt(e.localPosition);
    } else {
      factor = 1.0; /* the noise band: a pan, never a zoom */
    }
    if (_vertical.hasClients) {
      final pos = _vertical.position;
      final focal =
          e.localPosition.dy.clamp(0.0, pos.viewportDimension);
      final zoomed = pinchOffset(
          _vertical.offset, focal, factor, 0.0, double.maxFinite);
      _vertical.jumpTo(pinchOffset(
          zoomed - e.localPanDelta.dy, 0.0, 1.0,
          pos.minScrollExtent, pos.maxScrollExtent));
    }
    if (_horizontal.hasClients) {
      final pos = _horizontal.position;
      final focal =
          e.localPosition.dx.clamp(0.0, pos.viewportDimension);
      _horizontal.jumpTo(pinchOffset(
          _horizontal.offset, focal, factor,
          pos.minScrollExtent, pos.maxScrollExtent));
    }
  }

  /* lot 360: the badge position of one armed update: beside
     the pointer, clamped inside the viewer so the label never
     leaves the stage. The box sizes stay rough estimates of
     the badge, the label is short and the clamp forgiving */
  ({double percent, double dx, double dy}) _pinchBadgeAt(Offset at) {
    final box = context.findRenderObject();
    final w = box is RenderBox ? box.size.width : at.dx + 96.0;
    final h = box is RenderBox ? box.size.height : at.dy + 64.0;
    final maxX = w < 96.0 ? 0.0 : w - 96.0;
    final maxY = h < 40.0 ? 0.0 : h - 40.0;
    return (
      percent: _pinchTarget!,
      dx: (at.dx + 18).clamp(0.0, maxX),
      dy: (at.dy - 36).clamp(0.0, maxY),
    );
  }

  /* lot 360: the end of the pinch. The settle applies the
     announced target ONCE ( one rebuild of the stage ), a
     release OUTSIDE the viewer cancels instead: the fingers
     that lift over another land never move the zoom, the
     cancel reads more predictable than a jump applied to the
     last focal the viewer saw */
  void _onPanZoomEnd(PointerPanZoomEndEvent e) {
    final target = _pinchTarget;
    _pinchArmed = false;
    _pinchTarget = null;
    _pinchLast = 1.0;
    _pinchBadge.value = null; /* the badge falls at the release */
    if (target == null) return; /* never armed: a plain pan */
    final box = context.findRenderObject();
    if (box is RenderBox) {
      final local = box.globalToLocal(e.position);
      if (local.dx < 0 ||
          local.dy < 0 ||
          local.dx >= box.size.width ||
          local.dy >= box.size.height) {
        return; /* out of the zone: the cancel keeps the zoom */
      }
    }
    widget.onPinchSettle?.call(target);
  }

  /* lot 450: the hand pan of the mouse and the middle button. The
     docs of ScrollBehavior keep the mouse out of dragDevices on
     purpose ( a click must select, never travel ), so the drag
     arms here, under the hand tool or the middle button alone; a
     touch pointer never passes ( its native drag glides with its
     fling physics ) */
  bool _panWanted(PointerEvent e) {
    if (e.kind != PointerDeviceKind.mouse &&
        e.kind != PointerDeviceKind.trackpad) {
      return false;
    }
    return (e.buttons & kMiddleMouseButton) != 0 ||
        (widget.tool == 'hand' && (e.buttons & kPrimaryButton) != 0);
  }

  void _onPanDown(PointerDownEvent e) {
    if (!_panWanted(e)) return;
    setState(() {
      _panning = true;
      _panPointer = e.pointer;
      _panLast = e.localPosition;
    });
  }

  void _onPanMove(PointerMoveEvent e) {
    if (!_panning || e.pointer != _panPointer) return;
    _panBy(e.localPosition - (_panLast ?? e.localPosition));
    _panLast = e.localPosition;
  }

  void _onPanUp(PointerEvent e) {
    if (!_panning || e.pointer != _panPointer) return;
    setState(() {
      _panning = false;
      _panPointer = null;
      _panLast = null;
    });
  }

  /* the paper travels WITH the hand: the drag walks the content,
     the offsets read the opposite of the delta, clamped on both
     axes the way the readers do */
  void _panBy(Offset delta) {
    if (_vertical.hasClients) {
      final pos = _vertical.position;
      _vertical.jumpTo((pos.pixels - delta.dy)
          .clamp(pos.minScrollExtent, pos.maxScrollExtent));
    }
    if (_horizontal.hasClients) {
      final pos = _horizontal.position;
      _horizontal.jumpTo((pos.pixels - delta.dx)
          .clamp(pos.minScrollExtent, pos.maxScrollExtent));
    }
  }

  /* lot 501: the deepest listener registers first in the pointer signal
     resolver. A plain mouse notch is sealed here in the custom modes; the
     native mode and the high-frequency trackpad pan are left to Flutter. */
  void _onWheelSignal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    final keyboard = HardwareKeyboard.instance;
    final modified = keyboard.isControlPressed || keyboard.isShiftPressed;
    if (!modified) {
      if (widget.wheelMode == WheelScrollMode.native) return;
      if (e.kind == PointerDeviceKind.trackpad) return;
    }
    GestureBinding.instance.pointerSignalResolver.register(e, _onWheel);
  }

  /* the resolver picked the stage: Ctrl zooms one notch on the point under
     the pointer, Shift trades the axes, the plain mouse wheel walks the
     temporary mode of the two wheel axes. */
  void _onWheel(PointerSignalEvent signal) {
    final e = signal as PointerScrollEvent;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed) {
      if (e.scrollDelta.dy == 0) return;
      final zoomIn = e.scrollDelta.dy < 0;
      final target = wheelZoomTarget(widget.zoomPercent,
          zoomIn ? kWheelZoomStep : 1.0 / kWheelZoomStep);
      if (target != widget.zoomPercent && widget.onPinchSettle != null) {
        _wheelZoomFocal = _stageLocal(e.position);
        widget.onPinchSettle!.call(target);
        pdfViewLog('viewer wheel ctrl+zoom -> ${target.round()}% '
            'focal=$_wheelZoomFocal');
      }
      return;
    }

    final horizontalViewport = _horizontal.hasClients
        ? _horizontal.position.viewportDimension
        : _stageW;
    final verticalViewport = _vertical.hasClients
        ? _vertical.position.viewportDimension
        : _stageH;
    final delta = wheelScrollDelta(
      e.scrollDelta,
      viewportWidth: horizontalViewport,
      viewportHeight: verticalViewport,
      shiftPressed: keyboard.isShiftPressed,
      kind: e.kind,
    );
    if (delta.dx == 0 && delta.dy == 0) return;

    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final mode = widget.wheelMode == WheelScrollMode.native
        ? WheelScrollMode.direct
        : widget.wheelMode;
    if (reduce) {
      pdfViewLog('viewer wheel jump dx=${delta.dx} dy=${delta.dy} '
          '(reduced motion)');
    }
    _wheelHorizontal.scrollBy(delta.dx, mode: mode, reducedMotion: reduce);
    _wheelVertical.scrollBy(delta.dy, mode: mode, reducedMotion: reduce);
    pdfViewLog('viewer wheel notch mode=${widget.wheelMode.name} '
        'dx=${delta.dx.toStringAsFixed(1)} '
        'dy=${delta.dy.toStringAsFixed(1)} shift=${keyboard.isShiftPressed} '
        'targetH=${_wheelHorizontal.pending.toStringAsFixed(1)} '
        'targetV=${_wheelVertical.pending.toStringAsFixed(1)}');
  }

  void _wheelSettled(String axis) {
    if (!mounted) return;
    pdfViewLog('viewer wheel settle axis=$axis mode=${widget.wheelMode.name} '
        'v=${_vertical.hasClients ? _vertical.position.pixels.toStringAsFixed(1) : '-'} '
        'h=${_horizontal.hasClients ? _horizontal.position.pixels.toStringAsFixed(1) : '-'}');
  }

  /* the spot of a global point inside the stage ( the viewport of
     the two scrolls ), the focal of the ctrl + wheel zoom */
  Offset _stageLocal(Offset global) {
    final box = context.findRenderObject();
    if (box is RenderBox) return box.globalToLocal(global);
    return Offset.zero;
  }

  /* lot 298: the thumbnail tiles, the page field of the status bar
     and the outline rows all walk goToPage, but the continuous list
     never listened to the page number: the reveal brings the asked
     page into view. A page already on screen stays where it is, so
     the tap of a visible page keeps the list quiet */
  @override
  void didUpdateWidget(PdfViewer old) {
    super.didUpdateWidget(old);
    if (old.wheelMode != widget.wheelMode) {
      _wheelHorizontal.reset();
      _wheelVertical.reset();
    }
    /* lot 452: the design log walks every zoom change ( the slider,
       the field, the ctrl + wheel and the pinch all land here ) */
    if (old.zoomPercent != widget.zoomPercent) {
      pdfViewLog('viewer zoom ${old.zoomPercent.round()}% -> '
          '${widget.zoomPercent.round()}% layout=${widget.layout}');
    }
    /* lot 426: a change of the page that came from HERE never moves
       the spread ( the scroll of the stage just told the window
       which page it shows ); a change of the caller does, and the
       continuous list brings that page into the field */
    final fromHere = widget.currentPage == _reported;
    if (widget.layout != old.layout) {
      _pairStart = widget.currentPage.clamp(1, _pageCountOr1);
    } else if (widget.currentPage != old.currentPage && !fromHere) {
      _pairStart = widget.currentPage.clamp(1, _pageCountOr1);
      if (widget.layout == 2 && _vertical.hasClients) {
        _revealPage(widget.currentPage);
      }
    }
    /* lot 450: the ctrl + wheel zoom keeps the point under the
       pointer on screen: the focal walks through the rebuild, the
       offsets read it once the frame laid the new page boxes out */
    if (old.zoomPercent != widget.zoomPercent &&
        _wheelZoomFocal != null) {
      final focal = _wheelZoomFocal!;
      final factor = widget.zoomPercent / old.zoomPercent;
      _wheelZoomFocal = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_vertical.hasClients) {
          final pos = _vertical.position;
          _vertical.jumpTo(pinchOffset(_vertical.offset, focal.dy,
              factor, pos.minScrollExtent, pos.maxScrollExtent));
        }
        if (_horizontal.hasClients) {
          final pos = _horizontal.position;
          _horizontal.jumpTo(pinchOffset(_horizontal.offset, focal.dx,
              factor, pos.minScrollExtent, pos.maxScrollExtent));
        }
      });
    }
    if (old.layout != widget.layout ||
        old.zoomPercent != widget.zoomPercent ||
        old.pageCount != widget.pageCount) {
      /* the page boxes moved under the scroll: the answer walks
         after the frame that laid them out */
      _reportH = null;
      _reportV = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _reportVisible();
          _reportGeometry();
        }
      });
    }
  }

  int get _pageCountOr1 => widget.pageCount < 1 ? 1 : widget.pageCount;

  /// The size of a 1-based page in PDF points, the A4 box when the
  /// document has none ( lot 293 ).
  List<double> _boxOf(int page) {
    final size = widget.pageSizeOf?.call(page);
    if (size != null && size.length >= 2 && size[0] > 0 && size[1] > 0) {
      return size;
    }
    return [595.0, 842.0];
  }

  /// The height of one tile of the continuous list: the page box
  /// scaled, plus its bottom margin.
  double _tileH(int page, double scale) =>
      _boxOf(page)[1] * kZoomBaseScale * scale + 16;

  /* Lot 426: [animate] false seats the open at once ( the page the
     draft remembered reads first, the list never opens on page 1 ),
     the animations of a navigation keep their travel and stay
     quiet: the frames of the way never write the page of the
     window, the end of the travel answers once.
     Lot 427: the page asked must READ first once the travel lands,
     not merely touch the window. The old seat stopped as soon as
     the page showed a sliver: the page above it kept the greatest
     slice of itself on screen, the report of the scroll named that
     page back, and the field of the bar, the vignette and the frame
     of the rail walked away from the tile the user had just
     clicked ( Olivier saw two pages framed at once, the one he
     chose and the one the stage still read ). The travel seats the
     top of the page on the top of the window, the gesture of every
     reader, clamped to the end of the list. */
  void _revealPage(int page, {bool animate = true}) {
    if (!_vertical.hasClients) return;
    final scale = widget.zoomPercent / 100.0;
    var top = 16.0; /* the top padding of the list */
    for (var p = 1; p < page; p++) {
      top += _tileH(p, scale);
    }
    final pos = _vertical.position;
    final target = top.clamp(0.0, pos.maxScrollExtent);
    if ((pos.pixels - target).abs() < 0.5) {
      /* the page already reads at the top of the window: the report
         of the scroll keeps its name, the list stays quiet */
      _reported = page;
      return;
    }
    /* lot 463: a jump of more than three pages seats AT ONCE. The
       250 ms travel built every page it crossed ( the cacheExtent of
       the list ) and asked a render for each one at pri 0: the page
       the user asked for waited behind dozens of pages flown over
       ( the log of the 17/12 read 2.0 s for the page 37 and 7.2 s
       for the page 66 of one travel ). A short step keeps its
       travel, the eye follows it. */
    final away = _reported <= 0 ? page : (page - _reported).abs();
    if (!animate || away > 3) {
      pdfViewLog('viewer reveal page=$page far=$away road=jump');
      _vertical.jumpTo(target);
      _reported = page;
      return;
    }
    pdfViewLog('viewer reveal page=$page far=$away road=travel');
    _revealInFlight = true;
    _vertical
        .animateTo(target,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic)
        .whenComplete(() {
      _revealInFlight = false;
      if (mounted) _reportVisible();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = _buildBody(context);
    /* lot 360: the empty stage has nothing to travel */
    if (widget.pageCount <= 0) return pages;
    /* lot 450: the hand tool and the middle button pan the stage
       under the mouse ( the touch keeps its native drag ): the
       translucent listener reads every pointer above the pages */
    Widget stage = Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPanDown,
      onPointerMove: _onPanMove,
      onPointerUp: _onPanUp,
      onPointerCancel: _onPanUp,
      child: pages,
    );
    /* lot 360: the trackpad pinch zooms the stage at the release
       of an armed gesture; the badge rides the same stack, a
       stage without a settle hook never sees it */
    if (widget.onPinchSettle != null) {
      stage = Listener(
        behavior: HitTestBehavior.translucent,
        onPointerPanZoomStart: (e) {
          _pinchLast = 1.0;
          _pinchArmed = false;
          _pinchTarget = null;
        },
        onPointerPanZoomUpdate: _onPanZoom,
        onPointerPanZoomEnd: _onPanZoomEnd,
        child: Stack(children: [
          stage,
          /* lot 360: the badge of the armed pinch. The ValueNotifier
             walks it: ONLY the badge rebuilds on every update, the
             page tree under it never moves during the travel, the
             badge falls at the release */
          Positioned.fill(
            child: IgnorePointer(
              child: ValueListenableBuilder<
                  ({double percent, double dx, double dy})?>(
                valueListenable: _pinchBadge,
                builder: (context, badge, _) => badge == null
                    ? const SizedBox.shrink()
                    : Stack(children: [
                        Positioned(
                          left: badge.dx,
                          top: badge.dy,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black87,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text('${badge.percent.round()} %',
                                style: ts(
                                    kFsLabel, color: Colors.white)),
                          ),
                        ),
                      ]),
              ),
            ),
          ),
        ]),
      );
    }
    /* lot 608: the debug pixel grid rides above the stage behind
       the compile flag of the overlay ( --dart-define=
       PIXEL_GRID_DEBUG=true ): the painter shades one physical
       row of two, a border on the grid and a border between two
       rows read at once on a capture. The flag stays false in
       the shipped builds, the tree shakes the painter out. */
    if (kPixelGridDebug) {
      stage = Stack(children: [
        stage,
        const Positioned.fill(child: PixelGridDebug()),
      ]);
    }
    /* lot 450: the cursor of the hand: the open hand asks the
       drag, the closed hand travels, the other tools defer to
       the layers above the pages */
    return MouseRegion(
      cursor: _panning
          ? SystemMouseCursors.grabbing
          : widget.tool == 'hand'
              ? SystemMouseCursors.grab
              : MouseCursor.defer,
      child: stage,
    );
  }

  Widget _buildBody(BuildContext context) {
    final p = editorPalette(widget.dark);
    final t = widget.translator;
    if (widget.pageCount <= 0) {
      /* lot 454: the grey wash of the canvas walks out here too,
         the empty stage sits on the blue of the window itself */
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SvgPicture.asset('assets/icon/app-icon-editor.svg',
              width: 44, height: 44),
          const SizedBox(height: 12),
          Text(t('pdf-v2-empty-title'),
              style: ts(kFsTitle, color: p.text)),
          const SizedBox(height: 6),
          Text(t('pdf-v2-empty-text'),
              style: ts(kFsBody, color: p.text2)),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: widget.onOpen,
            style: FilledButton.styleFrom(
              backgroundColor: p.accent,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.folder_open, size: 16),
            label: Text(t('pdf-v2-empty-button')),
          ),
        ]),
      );
    }
    final scale = widget.zoomPercent / 100.0;

    if (widget.layout == 2) {
      /* lot 295: the scrollbars stay visible, the mockup and the
         classic readers never hide them.
         Lot 451: the continuous list scrolls on BOTH axes, the way the
         continuous view of the big readers does: a page wider than
         the window walks to the right. The list sits in a box of
         the width of the widest page ( + 32 of side seats ): the
         old road let the list clamp every tile to the width of the
         window, the white box kept the full zoomed height and the
         bitmap of the page ( aspect preserved ) stayed at the top
         of it, a white band stretched under the content. */
      var maxW = 32.0;
      for (var pg = 1; pg <= widget.pageCount; pg++) {
        final w = _boxOf(pg)[0] * kZoomBaseScale * scale + 32;
        if (w > maxW) maxW = w;
      }
      /* lot 454: the grey wash of the canvas walks out ( the pages
         sit on the blue of the window itself ) and the column
         answers at least the width of the window: a page narrower
         than the window reads at its CENTRE ( the old road pinned
         the column to the left edge of the scroll view ) and the
         vertical scrollbar rides the right edge of the WINDOW (
         it rode the right edge of the page column before ) */
      return LayoutBuilder(builder: (context, constraints) {
        final contentW =
            maxW > constraints.maxWidth ? maxW : constraints.maxWidth;
        return Scrollbar(
          controller: _horizontal,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _horizontal,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: contentW,
              child: Scrollbar(
                controller: _vertical,
                thumbVisibility: true,
                child: ListView.builder(
                  controller: _vertical,
                  padding: EdgeInsets.zero,
                  /* lot 454: the tiles stay warm about two pages
                     beyond the window, the render ask and the
                     bitmap decode of the next page land while it
                     still sits far off screen, the hitch of the
                     last notches of every glide walks out */
                  cacheExtent: kPageCacheExtent,
                  itemCount: widget.pageCount,
                  itemBuilder: (context, i) {
                    final page = i + 1;
                    final box = _boxOf(page);
                    /* lot 501: the opaque listener covers the whole tile,
                       including its margins and the first/last padding.
                       The list itself has no padding band where a wheel
                       event could fall through to the native scrollable. */
                    return Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerSignal: _onWheelSignal,
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: i == 0 ? 16 : 0,
                          bottom: i == widget.pageCount - 1 ? 16 : 0,
                        ),
                        /* lot 607: the snapped seat replaces the
                           bare Centre of the lot 454 */
                        child: _hSeat(context,
                            width: box[0] * kZoomBaseScale * scale,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: _pagePixelSeat(GestureDetector(
                                onTap: () => widget.onPage(page),
                                child: Container(
                                  width: box[0] * kZoomBaseScale * scale,
                                  height: box[1] * kZoomBaseScale * scale,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: _pageBorder(context),
                                  ),
                                  child: ClipRect(
                                      child: widget.pageOf(page)),
                                ),
                              )),
                            ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      });
    }
    /* lot 426: the pair of the two page layout reads the SEAT of
       the caller, never the page the scroll just reported: the
       spread would jump under the wheel */
    final pages = widget.layout == 1
        ? [_pairStart.clamp(1, widget.pageCount), _pairStart + 1]
        : [_pairStart.clamp(1, widget.pageCount)];
    /* lot 454: the width the spread really asks, the padding of
       16 on both sides plus every page box and its 16 of side
       seats ( 8 on each edge of every page: the spread reads
       symmetric, a single page lands on the exact middle ) */
    var spreadW = 32.0;
    for (final page in pages) {
      if (page > widget.pageCount) continue;
      spreadW += _boxOf(page)[0] * kZoomBaseScale * scale + 16;
    }
    /* lot 454: the grey wash of the canvas walks out ( the page
       sits on the blue of the window itself ) and the column
       answers at least the width of the window: the page reads at
       the CENTRE of the screen when it asks less than it ( the
       old road pinned it to the left edge ) and the vertical
       scrollbar rides the right edge of the WINDOW */
    return LayoutBuilder(builder: (context, constraints) {
      final contentW =
          spreadW > constraints.maxWidth ? spreadW : constraints.maxWidth;
      return Scrollbar(
        controller: _horizontal,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _horizontal,
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: contentW,
            child: Scrollbar(
              controller: _vertical,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _vertical,
                /* lot 450: the wheel listener rides inside the
                   content, above the padding: the deep registration
                   wins the resolver over the native line jumps */
                /* lot 457: opaque here too, the padding band around
                   the pages rode outside the child before, the crans
                   that fell under it jumped natively */
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerSignal: _onWheelSignal,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    /* lot 454: the spread sits at the middle of the
                       window whenever it asks less than it ( the old
                       road pinned the pages to the left edge of the
                       scroll ). Lot 607: the seat walks the physical
                       grid ( _hSeat, core/pixel_snap.dart ), the
                       pages keep their exact zoomed size */
                    child: _hSeat(context,
                        width: spreadW - 32,
                        child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        /* lot 454: the row asks its own width: the
                           row fills its seat by default and the
                           pages hug the left edge of the window, the
                           Center seats the spread at the exact
                           middle whenever it asks less than it */
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final page in pages)
                            if (page <= widget.pageCount)
                              Padding(
                                /* The margin stays OUTSIDE the snap
                                   wrapper: its origin is the exact
                                   top-left corner of the page border. */
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8),
                                child: _pagePixelSeat(GestureDetector(
                                  onTap: () => widget.onPage(page),
                                  child: () {
                                    final box = _boxOf(page);
                                    return Container(
                                      width:
                                          box[0] * kZoomBaseScale * scale,
                                      height:
                                          box[1] * kZoomBaseScale * scale,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        border: _pageBorder(context),
                                      ),
                                      child: ClipRect(
                                          child: widget.pageOf(page)),
                                    );
                                  }(),
                                )),
                              ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}
