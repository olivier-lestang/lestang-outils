/* Lot 285: the page area of the editor window, the mockup's viewer:
   the empty state when no document is open, otherwise the pages of
   the active document in one of the three layout modes ( single,
   two pages, continuous scroll ). Every page lives in a box whose
   size follows the zoom of the status bar; the screen hands the
   rendered page widget through [pageOf].
   Lot 292: the empty state carries the identity of the mockup, the
   editor glyph of the title bar on the accent red of the ribbon,
   not the generic Material PDF page of the old editor.
   Lot 296: the visible scrollbars never lean on the shared
   PrimaryScrollController ( the rail and the viewer both hold a
   scroll zone and the Scrollbar asserts on more than one
   position ): every scroll zone owns its controller here.
   Lot 360: the trackpad pinch arms. The noise of the pad ( the
   micro scales that never leave 1.02 ) travels as pan alone,
   an armed gesture announces its target in a badge beside the
   pointer ( a ValueNotifier walks the badge, the page tree
   never rebuilds during the travel ), the settle applies the
   target ONCE at the release, a release outside the viewer
   cancels instead of applying the last known focal.
   Lot 450: the hand tool rides the stage. The drag of the
   mouse pans both axes at once ( the middle button answers
   under every tool, the way the big readers do ), the wheel
   lands on the smooth glide of the shared scroll area instead
   of the native line jumps, Shift trades the axes, Ctrl +
   wheel zooms on the point under the pointer, and the touch
   keeps its native drag with its fling physics ( the docs of
   ScrollBehavior keep the mouse out of dragDevices on purpose:
   the hand tool arms the drag, the plain tools never travel
   the page by accident ).

   Lot 451: the wheel glide becomes a critically damped spring. The
   docs of the framework answer a wheel notch with an instant jump
   ( pointerScroll, no animation ) and every ScrollController.animateTo
   starts a NEW DrivenScrollActivity from the current position with
   the curve applied from scratch, so the old per-notch easeOut
   restarted its velocity on every notch and chained notches jerked.
   The notches now accumulate into a moving target per axis and a
   Ticker walks a spring ( velocity continuous across the notches,
   one settle at the end ). The continuous layout also scrolls on
   BOTH axes: a page wider than the window walks to the right
   instead of being clamped to the width of the list ( the clamp
   stretched the white box and left the bitmap at the top of it ).

   Lot 454: the stage wears the window itself. The grey wash of
   the canvas walks out ( the pages sit on the blue of the window
   directly, one layer less under the sheet ), a page narrower
   than the window reads at its CENTRE ( the old road pinned the
   scroll content to the left edge ), the vertical scrollbar rides
   the right edge of the WINDOW ( it rode the right edge of the
   page column: the column answers the width of the window
   whenever the pages ask less ), the continuous list keeps its
   tiles alive two pages beyond the window ( cacheExtent: the
   bitmap of the next page renders and decodes while it still
   sits far off screen, the decode hitch that landed on the last
   notches of every glide walks out ), the spring reads its
   elapsed in microseconds ( the millisecond truncation shook
   the step of the ~5 ms frames of the desktop ) and it settles
   under looser bounds ( the 0.05 px tail of the lot 451 kept
   the ticker walking ~400 ms after the last notch ).

   Lot 455: the ground answers PLAIN and the pages answer FRAMED.
   The shadow the stage lent every page walks out, every page wears
   the plain kGray500 frame of the charte instead ( the sheet of
   the other readers floats on a shadow, Olivier asked the flat
   frame on the blue of the window ). The wheel spring SOFTENS
   ( the pulse of one notch of the lot 451 read ~150 ms: the
   notches of the end of a burst, spaced by the work of the
   machine, landed as separate pulses, the glide stopped and
   walked again; the softer spring stretches the pulse of one
   notch past the spacing of the late notches and chained crans
   merge into ONE continuous glide ), the spring reads its OWN
   seat ( an outside walk of the stage, a correction of the
   sliver, rebases the seat and kills the speed: the stage never
   fights the hand that moved it, the backward hitch of a desynced
   speed walks out ), and the page report walks only after the
   stage really moved ( the spring ticks ~400 times a second and
   every tick rebuilt the rects of every page ).

   Lot 457: the wheel sits SEALED above the stage. The tile
   listeners read the whole seat of their tiles ( the margin under
   a page, the gutters beside it answered nothing before ), a cran
   that fell under the cursor in those bands reached the scrollable
   itself: the native line jump threw the stage a whole 100 px at
   once ( the log read the rebase of a full cran at every page
   change, the à-coups rode the page changes ), and the rebase
   that followed killed the speed of the flywheel mid-burst while
   its landing target kept walking a gap no dead speed ever
   closed ( the log read settle ticks=56817 ). The listeners walk
   OPAQUE now, the rebase abandons its target: every cran reaches
   the flywheel, the decay of the speed alone carries the stage.
   SPDX-License-Identifier: MIT. */

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'package:lestang_outils/shared/visible_page.dart';

/// Lot 356: the focal correction of one zoom step ( pure, the
/// tests walk it ): the point at [focal] inside the viewport
/// stays put on screen when the travel zooms by [factor].
double pinchOffset(double offset, double focal, double factor,
    double min, double max) {
  final v = (offset + focal) * factor - focal;
  if (v < min) return min;
  if (v > max) return max;
  return v;
}

/// Lot 360: the lowest and the highest zoom of the status bar:
/// the badge never announces a target the field would refuse.
const double kZoomMinPercent = 25.0;

const double kZoomMaxPercent = 400.0;

/// Lot 360: the arm threshold of the trackpad pinch. A scale
/// this close to 1 is the noise of the pad ( the Windows
/// Precision pads emit micro variations around 1.0005 in
/// permanence ): the gesture stays a plain pan until the
/// fingers really travel.
const double kPinchArmThreshold = 0.02;

/// Lot 360: true once the scale of the gesture leaves the noise
/// band ( pure, the tests walk it ).
bool pinchArmed(double scale,
        [double threshold = kPinchArmThreshold]) =>
    (scale - 1.0).abs() >= threshold;

/// Lot 360: one step of the zoom target of an armed pinch. The
/// clamp keeps the badge honest: it never announces 400 % when
/// the ceiling of the field sits lower ( pure, the tests walk
/// it ).
double pinchTarget(double current, double factor,
    double min, double max) {
  final v = current * factor;
  if (v < min) return min;
  if (v > max) return max;
  return v;
}

/// Lot 450: one notch of the ctrl + wheel zoom of the mouse: the
/// step matches the big readers, every turn walks ten percent.
const double kWheelZoomStep = 1.1;

/// Lot 450: the zoom target of one notch of the ctrl + wheel (
/// pure, the tests walk it ): the ceiling and the floor of the
/// status bar answer, the same bounds the pinch reads.
double wheelZoomTarget(double current, double factor) =>
    pinchTarget(current, factor, kZoomMinPercent, kZoomMaxPercent);

/// Lot 456: the flywheel of the wheel. The design log of the
/// machine of Olivier answers the truth: the crans of a burst
/// land every 25-30 ms and the SPRING tracks its walking target
/// that tightly ( a ramp of 3300 px/s sits under 1 px behind it ),
/// the stage advanced by the PULSE of each cran, the hitch rode
/// the very notch, never the glide between them. The flywheel
/// trades the target spring for a VELOCITY: each cran pours its
/// dy/tau of speed in the wheel, the position integrates the
/// speed and the speed decays by exp( -dt/tau ): a burst rides a
/// constant speed ( the crans blend ), the last cran walks out
/// into the logarithmic slowdown Olivier asks for. The exact
/// landing rides the arithmetic itself: one cran of dy pours
/// dy/tau of speed whose whole tail travels dy, the seat plus
/// every tail equals the target.
const double kWheelGlideTau = 0.10;

/// Lot 465: the impulse window of the wheel, the recipe of the
/// browsers ( Chromium above all, ~200 ms there, Olivier asked
/// for its contract ): a cran never stacks a free speed anymore,
/// it lands its queue inside the window. The old tail read
/// tau * ln( queue / settle ): a cran of 100 px landed in ~0.5 s
/// and a long burst kept gliding ~0.7 s after its last cran, the
/// pages decoded under a wheel that never knew when to stop.
const double kWheelFlight = 0.25;

/// Lot 465: the cran reads the window, the percent-based scrolling
/// of the browsers: the reference cran ( the 100 px notch of the
/// machine of Olivier ) walks kWheelNotchFrac of the visible
/// height of the stage, the delta of the OS rides the ratio. The
/// feel stays the same on the screen of the author, a smaller
/// window and a deeper zoom walk the same FRACTION of what they
/// show ( the raw delta crawled at 370 % zoom: the pixels of the
/// controller are stage pixels, a cran read 27 px on the screen ).
const double kWheelNotchFrac = 0.10;
const double kWheelCranRefPx = 100.0;

/// Lot 451: the wheel settles under these bounds ( px and px/s ).
/// Lot 454: half a pixel and eight px per s. The 0.05 px and
/// 1 px per s of the lot 451 kept the ticker walking ~400 ms
/// after the last notch of a burst, the tail of the glide rode
/// the moment the next page decoded and read as a hitch on the
/// last notches of every scroll; these bounds stop the stage
/// ~150 ms sooner, both stay invisible to the eye.
const double kWheelSettlePx = 0.5;
const double kWheelSettleVel = 8.0;

/// Lot 455: the page report walks only after the stage moved this
/// many pixels. The wheel spring ticks ~400 times a second and the
/// listener of the controller ran the rects of every page on
/// every tick: the walk of a glide rebuilt the whole document on
/// each frame for nothing, the page only changes after a real
/// travel ( the seat of a page walks ~1000 px at the zoom of the
/// reader, the epsilon stays a hundred times shorter ).
const double kReportStep = 8.0;

/// Lot 465: the tau of the flight that lands its [queue] inside
/// kWheelFlight ( pure, the tests walk it ): the remaining of the
/// approach walks e^(-t/tau), the settle bound answers exactly at
/// the window; a longer queue rides a tighter tau ( the speed per
/// event is capped by construction, a burst asks the speed of the
/// hand and never the stacked speed of its whole history ), the
/// cap of the first day answers a queue already inside the settle
/// bound: nothing ever rides slower than the 456.
double flightTauOf(double queue) {
  if (queue <= kWheelSettlePx) return kWheelGlideTau;
  final t = kWheelFlight / math.log(queue / kWheelSettlePx);
  return t < kWheelGlideTau ? t : kWheelGlideTau;
}

/// Lot 456: one step of the wheel flywheel ( pure, the tests walk
/// it ): the position integrates the velocity, the velocity decays
/// by exp( -dt/tau ). Each slice walks the EXACT
/// integral of the decayed speed ( v*tau*( 1-e^-h/tau ), an Euler
/// slice overshot by the slice ratio and the guard had to snap ),
/// the step is cut in slices of at most 1/120 s ( the lot 453 ): a
/// long frame walks the decay in slices, never in one leap.
/// Lot 465: the tau of the decay rides the parameter, the impulse
/// window sets it at every cran; the cap of the first day answers
/// the default.
({double pos, double vel}) wheelGlideStep(double pos, double vel,
    [double dt = 0, double tau = kWheelGlideTau]) {
  if (dt <= 0) return (pos: pos, vel: vel);
  const maxStep = 1 / 120.0;
  final n = (dt / maxStep).ceil();
  final h = dt / n;
  var p = pos;
  var v = vel;
  for (var i = 0; i < n; i++) {
    final k = math.exp(-h / tau);
    p += v * tau * (1 - k);
    v *= k;
  }
  return (pos: p, vel: v);
}

/// Lot 426: the shadow the stage lent every page. Olivier asked
/// for a strong one: the sheet reads clearly above the canvas of
/// the workspace, the way the paper of the other readers does.
/// Lot 455: the shadow walked out, every page wears the plain
/// kGray500 frame of the charte instead ( #6B7280, the frame of
/// the file tabs ), the flat answer Olivier asked for on the blue
/// of the window.
const Color kPageFrame = kGray500;

/// The base width of an A4 page at zoom 100 %.
const double kPageBaseWidth = 595.0 * 1.2;

/// The base height of an A4 page at zoom 100 %.
const double kPageBaseHeight = 842.0 * 1.2;

/// Lot 454: the reach of the continuous list beyond the window,
/// on both ends of the scroll: about two pages of the A4 box at
/// 100 %. The default 250 px answered the render ask and the
/// bitmap decode of a page a couple of notches before it entered
/// the window, the decode hitch landed on the last notches of
/// every glide; two pages ahead the bitmap reads warm long
/// before the window shows it, the glide keeps its air.
const double kPageCacheExtent = 2400.0;

/// The page area of the workspace.
class PdfViewer extends StatefulWidget {
  const PdfViewer({
    super.key,
    required this.translator,
    required this.dark,
    required this.layout,
    required this.zoomPercent,
    required this.pageCount,
    required this.currentPage,
    required this.onPage,
    required this.pageOf,
    required this.onOpen,
    this.onVisiblePage,
    this.pageSizeOf,
    this.onPinchSettle,
    this.tool = 'select',
  });

  final Translator translator;
  final bool dark;
  final int layout;
  final double zoomPercent;
  final int pageCount;
  final int currentPage;
  final ValueChanged<int> onPage;
  final Widget Function(int page) pageOf;
  final VoidCallback onOpen;

  /// Lot 426: the page the stage really SHOWS, told after every
  /// travel of the scroll ( the page with the greatest ratio of
  /// itself on screen, the ties to the first of the spread ). The
  /// screen walks its ONE door of the page with it, so the
  /// thumbnail in force and the number of the status bar follow
  /// the scroll and never stay on the last page the user asked
  /// for. Null when the caller reads nothing ( the previews, the
  /// tests of the row ).
  final ValueChanged<int>? onVisiblePage;

  /// The size of a 1-based page in PDF points [ width, height ],
  /// null when the screen has none ( the A4 box answers there ).
  final List<double> Function(int page)? pageSizeOf;
  /// Lot 450: the active ribbon tool: 'hand' pans the stage with
  /// the mouse, every other tool keeps the plain scroll. The
  /// screen owns the tool, the viewer follows it.
  final String tool;

  /// Lot 360: the settle of an armed trackpad pinch: the zoom
  /// percent the badge announced, applied ONCE at the release (
  /// the travel itself never rebuilds the page tree, the badge
  /// alone follows the fingers ). The hook never fires when the
  /// fingers lift outside the viewer: an out of zone release
  /// cancels, the zoom of the stage stays.
  final void Function(double percent)? onPinchSettle;

  @override
  State<PdfViewer> createState() => _PdfViewerState();
}

class _PdfViewerState extends State<PdfViewer>
    with SingleTickerProviderStateMixin {
  /* lot 296: the vertical controller serves the continuous list and
     the single page column ( they never live together ), the
     horizontal one serves the side travel of the single mode */
  final _vertical = ScrollController();
  final _horizontal = ScrollController();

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

  /* lot 451: the wheel glide: the landing target, the velocity
     and the SEAT of each axis ( lot 455: the glide reads its own
     seat, the jumpTo of the tick writes it back; lot 456: the
     velocity is the flywheel the crans fill ), the ticker that
     walks them, the elapsed of its last tick ( the Ticker
     callback reads the time since its start ) */
  double _wheelHt = 0;
  double _wheelVt = 0;
  double _wheelHv = 0;
  double _wheelVv = 0;
  double _wheelHp = 0;
  double _wheelVp = 0;
  /* lot 465: the tau of the flight of each axis, the impulse
     window sets it at every cran */
  double _wheelHtau = kWheelGlideTau;
  double _wheelVtau = kWheelGlideTau;
  Ticker? _wheelTicker;

  /* lot 453: null until the first tick primed it, the first tick
     integrates a dt of ZERO ( the leap of 50 ms of the old road
     snapped the wheel on every new gesture ) */
  Duration? _wheelLast;

  /* lot 452: the ticks since the spring woke, the settle line of the
     design log counts them */
  int _wheelTicks = 0;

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
    /* lot 426: every travel of the two scroll zones asks which page
       the stage shows now */
    _vertical.addListener(_reportVisible);
    _horizontal.addListener(_reportVisible);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      /* the seat of the open: a document that came back on page 7
         reads page 7 in the continuous layout too, without a
         travel the user never asked for */
      if (widget.layout == 2) _revealPage(widget.currentPage, animate: false);
      _reportVisible();
    });
  }

  @override
  void dispose() {
    _pinchBadge.dispose();
    _vertical.removeListener(_reportVisible);
    _horizontal.removeListener(_reportVisible);
    _vertical.dispose();
    _horizontal.dispose();
    _wheelTicker?.dispose();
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
        final w = box[0] * 1.2 * scale;
        final h = box[1] * 1.2 * scale;
        out.add(Rect.fromLTWH(16, top, w, h));
        top += h + 16;
      }
      return out;
    }
    var x = 16.0;
    for (final p in _spread()) {
      final box = _boxOf(p);
      final w = box[0] * 1.2 * scale;
      final h = box[1] * 1.2 * scale;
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

  /* lot 450: the wheel of the mouse rides the smooth glide of the
     shared scroll area ( lot 211 ): the listener sits DEEP inside
     the content, the pointer signal resolver keeps the first
     registrar, so the stage wins over the native line jumps of
     the scrollable */
  void _onWheelSignal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(e, _onWheel);
  }

  /* the resolver picked the stage: Ctrl zooms one notch on the
     point under the pointer ( the settle of the pinch applies it,
     the focal walks through the rebuild ), Shift trades the axes
     the way the editors do, the plain wheel glides both axes */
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
        /* lot 452: the design log walks the ctrl + wheel zoom */
        pdfViewLog('viewer wheel ctrl+zoom -> ${target.round()}% '
            'focal=${_wheelZoomFocal}');
      }
      return;
    }
    var dx = e.scrollDelta.dx;
    var dy = e.scrollDelta.dy;
    if (keyboard.isShiftPressed) {
      dx += e.scrollDelta.dy;
      dy = 0;
    }
    /* lot 465: the cran reads the window ( the percent-based
       scrolling of the browsers ): the delta of the OS rides the
       ratio of the visible height of the stage, the reference
       cran keeps the notch of the machine of Olivier whatever the
       zoom and the size of the window read, the shift trades the
       axes before the window walks its own cran */
    if (_horizontal.hasClients) {
      dx *= _horizontal.position.viewportDimension *
          kWheelNotchFrac /
          kWheelCranRefPx;
    }
    if (_vertical.hasClients) {
      dy *= _vertical.position.viewportDimension *
          kWheelNotchFrac /
          kWheelCranRefPx;
    }
    if (dx == 0 && dy == 0) return;
    /* lot 451: the reduced motion of the system keeps the instant
       jump, the wheel otherwise accumulates into the moving target
       of the spring ( the velocity carries across the notches, the
       old per-notch animateTo restarted its curve on every notch
       and chained notches jerked ) */
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      /* lot 452: the design log walks the reduced motion jump */
      pdfViewLog('viewer wheel jump dx=$dx dy=$dy (reduced motion)');
      _wheelJump(dx, dy);
      return;
    }
    if (!(_wheelTicker?.isActive ?? false)) {
      /* the flywheel sleeps: the targets wake on the current offsets */
      _wheelHt = _horizontal.hasClients ? _horizontal.position.pixels : 0;
      _wheelVt = _vertical.hasClients ? _vertical.position.pixels : 0;
      _wheelHv = 0;
      _wheelVv = 0;
      _wheelHp = _wheelHt;
      _wheelVp = _wheelVt;
    }
    /* lot 465: the cran lands its queue inside the impulse window:
       the queue sets the tau of its own bounded flight, the speed
       reads queue/tau ( the stacking of the first flywheel walked
       out, a burst asks the speed of the hand and never the
       stacked speed of its whole history ), the landing target
       keeps the accounting for the settle snap */
    if (dx != 0 && _horizontal.hasClients) {
      final pos = _horizontal.position;
      _wheelHt = (_wheelHt + dx)
          .clamp(pos.minScrollExtent, pos.maxScrollExtent);
      _wheelHtau = flightTauOf((_wheelHt - _wheelHp).abs());
      _wheelHv = (_wheelHt - _wheelHp) / _wheelHtau;
    }
    if (dy != 0 && _vertical.hasClients) {
      final pos = _vertical.position;
      _wheelVt = (_wheelVt + dy)
          .clamp(pos.minScrollExtent, pos.maxScrollExtent);
      _wheelVtau = flightTauOf((_wheelVt - _wheelVp).abs());
      _wheelVv = (_wheelVt - _wheelVp) / _wheelVtau;
    }
    /* lot 452: one line per notch, the design log reads the moving
       target of the spring */
    pdfViewLog('viewer wheel notch dx=$dx dy=$dy shift='
        '${keyboard.isShiftPressed} targetH=${_wheelHt.toStringAsFixed(1)} '
        'targetV=${_wheelVt.toStringAsFixed(1)}');
    final t = _wheelTicker ??= Ticker(_wheelTick);
    if (!t.isActive) {
      _wheelLast = null;
      _wheelTicks = 0;
      t.start();
    }
  }

  /* lot 451: the reduced motion answers the wheel with the instant
     jump, clamped on both axes */
  void _wheelJump(double dx, double dy) {
    if (dx != 0 && _horizontal.hasClients) {
      final pos = _horizontal.position;
      _horizontal.jumpTo((pos.pixels + dx)
          .clamp(pos.minScrollExtent, pos.maxScrollExtent));
    }
    if (dy != 0 && _vertical.hasClients) {
      final pos = _vertical.position;
      _vertical.jumpTo((pos.pixels + dy)
          .clamp(pos.minScrollExtent, pos.maxScrollExtent));
    }
  }

  /* lot 451: one tick of the wheel glide on both axes: the flywheel
     integrates its own speed and decays it ( lot 456 ), the guard
     and the clamps kill the speed at the extents and at the
     landing target, the settle snaps exactly and stops the
     ticker ( a sleeping ticker never schedules frames ) */
  void _wheelTick(Duration elapsed) {
    final last = _wheelLast;
    /* lot 454: the elapsed reads in MICROSECONDS. The desktop
       frames of Windows walk in ~5 ms, the millisecond
       truncation shook every step of the spring by a fifth of
       its dt on that rate */
    final dt = last == null
        ? 0.0
        : ((elapsed - last).inMicroseconds /
                Duration.microsecondsPerSecond)
            .clamp(0.0, 0.05);
    _wheelLast = elapsed;
    _wheelTicks++;
    var settled = true;
    if (_vertical.hasClients) {
      final pos = _vertical.position;
      /* lot 455: the spring reads its OWN seat. An outside walk of
         the stage ( a correction of the sliver, a travel the
         caller asked ) rebases the seat and kills the speed: the
         stored velocity never fights the hand that moved the
         stage, the backward hitch of a desynced spring walks out */
      if ((pos.pixels - _wheelVp).abs() > 0.5) {
        /* lot 457: the rebase abandons the LANDING TARGET too: the
           old target kept walking its gap with a dead speed, the
           settle never came and the ticker spun for ever ( the log
           read settle ticks=56817 ); the next cran re-targets from
           the new seat */
        pdfViewLog('viewer wheel rebase v '
            'seat=${_wheelVp.toStringAsFixed(1)} '
            'stage=${pos.pixels.toStringAsFixed(1)} '
            'target=${_wheelVt.toStringAsFixed(1)}');
        _wheelVp = pos.pixels;
        _wheelVt = pos.pixels;
        _wheelVv = 0;
      }
      /* lot 456: the flywheel walks its own speed, the guard keeps
         the float of the sliced decay from walking past the
         landing target */
      final dirV = (_wheelVt - _wheelVp).sign;
      final s = wheelGlideStep(_wheelVp, _wheelVv, dt, _wheelVtau);
      _wheelVv = s.vel;
      var p = s.pos.clamp(pos.minScrollExtent, pos.maxScrollExtent);
      if (dirV != 0 && (_wheelVt - p).sign != dirV) {
        p = _wheelVt;
        _wheelVv = 0;
      }
      /* lot 456: the extent kills the speed only when it pushes
         AGAINST the wall: a wheel seated AT the wall keeps the
         speed that walks it back inside ( the first tick of the
         flywheel rides dt zero at the seat, a blind kill left the
         wheel dead at the left edge and the glide never landed,
         the spring woke again on its own, the flywheel never ) */
      if ((p <= pos.minScrollExtent && _wheelVv <= 0) ||
          (p >= pos.maxScrollExtent && _wheelVv >= 0)) {
        _wheelVv = 0;
      }
      if ((_wheelVt - p).abs() > kWheelSettlePx ||
          _wheelVv.abs() > kWheelSettleVel) {
        settled = false;
      }
      _wheelVp = p;
      _vertical.jumpTo(p);
    }
    if (_horizontal.hasClients) {
      final pos = _horizontal.position;
      /* lot 455: the seat of the horizontal axis rebases the very
         same way */
      if ((pos.pixels - _wheelHp).abs() > 0.5) {
        /* lot 457: the horizontal rebase abandons its target the
           very same way */
        pdfViewLog('viewer wheel rebase h '
            'seat=${_wheelHp.toStringAsFixed(1)} '
            'stage=${pos.pixels.toStringAsFixed(1)} '
            'target=${_wheelHt.toStringAsFixed(1)}');
        _wheelHp = pos.pixels;
        _wheelHt = pos.pixels;
        _wheelHv = 0;
      }
      final dirH = (_wheelHt - _wheelHp).sign;
      final s = wheelGlideStep(_wheelHp, _wheelHv, dt, _wheelHtau);
      _wheelHv = s.vel;
      var p = s.pos.clamp(pos.minScrollExtent, pos.maxScrollExtent);
      if (dirH != 0 && (_wheelHt - p).sign != dirH) {
        p = _wheelHt;
        _wheelHv = 0;
      }
      if ((p <= pos.minScrollExtent && _wheelHv <= 0) ||
          (p >= pos.maxScrollExtent && _wheelHv >= 0)) {
        _wheelHv = 0;
      }
      if ((_wheelHt - p).abs() > kWheelSettlePx ||
          _wheelHv.abs() > kWheelSettleVel) {
        settled = false;
      }
      _wheelHp = p;
      _horizontal.jumpTo(p);
    }
    if (settled) {
      /* lot 452: the design log reads the landing of the glide */
      pdfViewLog('viewer wheel settle ticks=$_wheelTicks '
          'v=${_vertical.hasClients ? _vertical.position.pixels.toStringAsFixed(1) : '-'} '
          'h=${_horizontal.hasClients ? _horizontal.position.pixels.toStringAsFixed(1) : '-'}');
      if (_vertical.hasClients) {
        final pos = _vertical.position;
        _vertical.jumpTo(
            _wheelVt.clamp(pos.minScrollExtent, pos.maxScrollExtent));
        _wheelVv = 0;
        _wheelVp = _vertical.position.pixels;
      }
      if (_horizontal.hasClients) {
        final pos = _horizontal.position;
        _horizontal.jumpTo(
            _wheelHt.clamp(pos.minScrollExtent, pos.maxScrollExtent));
        _wheelHv = 0;
        _wheelHp = _horizontal.position.pixels;
      }
      _wheelTicker?.stop();
    }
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
        if (mounted) _reportVisible();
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
      _boxOf(page)[1] * 1.2 * scale + 16;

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
        final w = _boxOf(pg)[0] * 1.2 * scale + 32;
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
                  padding: const EdgeInsets.symmetric(vertical: 16),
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
                    /* lot 450: the wheel listener rides every tile of
                       the list, the deep registration wins the resolver
                       over the native line jumps of the scrollable */
                    /* lot 457: the listener answers OPAQUE. The seat
                       of the tile ( the margin under the page, the
                       gutters beside it ) rode outside the child
                       before: a cran that fell under the cursor in
                       those bands reached the scrollable itself and
                       the native line jump threw the stage a whole
                       100 px at once ( the log read the rebase of a
                       full cran at every page change ), the flywheel
                       died mid-burst and the à-coups rode the page
                       changes */
                    return Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerSignal: _onWheelSignal,
                      child: Center(
                        child: GestureDetector(
                          onTap: () => widget.onPage(page),
                          child: Container(
                            width: box[0] * 1.2 * scale,
                            height: box[1] * 1.2 * scale,
                            margin: const EdgeInsets.only(bottom: 16),
                            /* lot 455: Border.all is a factory, the
                               frame never sits inside a const */
                            decoration: BoxDecoration(
                              color: Colors.white,
                              border: Border.all(color: kPageFrame),
                            ),
                            child:
                                ClipRect(child: widget.pageOf(page)),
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
      spreadW += _boxOf(page)[0] * 1.2 * scale + 16;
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
                    /* lot 454: the Center sits the spread at the
                       middle of the window whenever it asks less
                       than it ( the old road pinned the pages to
                       the left edge of the scroll ) */
                    child: Center(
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
                              GestureDetector(
                                onTap: () => widget.onPage(page),
                                child: () {
                                  final box = _boxOf(page);
                                  return Container(
                                    width: box[0] * 1.2 * scale,
                                    height: box[1] * 1.2 * scale,
                                    /* lot 454: 8 on each edge, the
                                       seat between two pages
                                       still reads 16 and the
                                       spread sits symmetric */
                                    margin: const EdgeInsets
                                        .symmetric(horizontal: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      border: Border.all(color: kPageFrame),
                                    ),
                                    child: ClipRect(
                                        child: widget.pageOf(page)),
                                  );
                                }(),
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
