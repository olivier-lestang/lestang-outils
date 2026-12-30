/* One shared module for the pixel grid of the whole app ( lot 607 ):
   every height that carries text or a frame - a badge, a pill, a
   line box, a thumbnail tile - is rounded to the nearest PHYSICAL
   pixel of the running window, so the ink of the letters and the
   edges of the frames never fall between two pixels of the
   screen. The screen owns the only grid that exists: at 100 % and
   200 % it is the whole logical pixel, at 150 % the step is 2/3
   of it. The module owns the arithmetic, the screens never repeat
   it. The pure arithmetic and the page paint wrapper share this module:
   one place to test, one place to evolve if the engine ever lands
   subpixel rendering ( flutter/flutter#63043 ).

   The two laws every caller follows ( ADR 0015 ):
   1. Chrome and the ORIGIN of a raster page snap: the PDF points,
      the zoom scale and the marks stay exact, only the physical
      placement of the page frame walks this grid.
   2. A page origin snaps at PAINT time, including while it moves:
      continuous subpixel travel and a one-to-one bitmap copy cannot
      both hold on every frame, so the page may advance in whole
      physical pixel steps. Other moving chrome keeps the engine's
      anti-aliasing.
   Build-time helpers never cache a geometry: a window that changes
   monitor gets a new devicePixelRatio and the next build or paint
   snaps to the new grid. */
library;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4;

import 'package:lestang_outils/core/style.dart' show kInkCenteredHeight;

/// Rounds [logical] to the nearest physical pixel of the window:
/// ( 12.375, 1.0 ) reads 12, ( 12.375, 1.5 ) reads 12.333... -
/// the closest point the screen can actually paint. A null, negative
/// or non-finite ratio ( a window between two monitors, a mock of a
/// test ) answers [logical] untouched: the snap never crashes a
/// screen on a ratio it cannot read.
double snapPx(double logical, double devicePixelRatio) =>
    devicePixelRatio <= 0 || !devicePixelRatio.isFinite
        ? logical
        : (logical * devicePixelRatio).roundToDouble() /
            devicePixelRatio;

/// The device pixel ratio of the window that paints [context].
double dprOf(BuildContext context) =>
    MediaQuery.devicePixelRatioOf(context);

/// The ink-centred line height of [fontSize] ( kInkCenteredHeight,
/// style.dart ) snapped to the pixel grid: 11 px reads a line of
/// 12.375 px that paints between pixels, this returns the factor
/// that lands the line box on 12 px ( 12 / 11 = 1.0909... ). The
/// ink stays centred within a tenth of a pixel, the letters stop
/// straddling two rows of the screen.
double snappedInkHeight(double fontSize, double devicePixelRatio) =>
    snapPx(fontSize * kInkCenteredHeight, devicePixelRatio) / fontSize;

/// The physical width of a one-row hairline: at DPR 2 a 0.5 px
/// logical line paints exactly one row of the screen, never two
/// blurred ones; at DPR 1.5 the 1 px logical line follows the
/// edge-snapping of the caller instead ( ADR 0015 ). A hairline is
/// the thinnest line the running screen can draw honestly.
double hairlineOf(double devicePixelRatio) => 1.0 / devicePixelRatio;

/// Paints [child] with its top-left corner on a whole PHYSICAL pixel.
///
/// The correction is measured against the root render view at every
/// paint, after every ancestor scroll transform has been applied. The
/// [repaint] listenables make the wrapper paint again when either scroll
/// controller moves, even when a RepaintBoundary sits between them.
/// Descendants receive the same correction in [applyPaintTransform] and
/// [hitTestChildren], so coordinates and pointer interactions follow the pixels.
class PhysicalPixelSnap extends StatefulWidget {
  const PhysicalPixelSnap({
    super.key,
    required this.child,
    this.repaint = const <Listenable>[],
  });

  final Widget child;
  final List<Listenable> repaint;

  @override
  State<PhysicalPixelSnap> createState() => _PhysicalPixelSnapState();
}

class _PhysicalPixelSnapState extends State<PhysicalPixelSnap> {
  static bool _sameList(List<Listenable> a, List<Listenable> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!identical(a[i], b[i])) return false;
    }
    return true;
  }

  void _updateListeners(List<Listenable> list, bool add) {
    for (final listenable in list) {
      if (add) {
        listenable.addListener(_handleRepaint);
      } else {
        listenable.removeListener(_handleRepaint);
      }
    }
  }

  void _handleRepaint() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _updateListeners(widget.repaint, true);
  }

  @override
  void didUpdateWidget(covariant PhysicalPixelSnap old) {
    super.didUpdateWidget(old);
    if (!_sameList(old.repaint, widget.repaint)) {
      _updateListeners(old.repaint, false);
      _updateListeners(widget.repaint, true);
    }
  }

  @override
  void dispose() {
    _updateListeners(widget.repaint, false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Deliberately non-const: every scroll notification must reach
    // updateRenderObject and mark the proxy needs paint, even when the
    // child widget itself is identical and does not need to rebuild.
    return _PhysicalPixelSnapRenderWidget(child: widget.child);
  }
}

class _PhysicalPixelSnapRenderWidget extends SingleChildRenderObjectWidget {
  const _PhysicalPixelSnapRenderWidget({required super.child});

  @override
  RenderPhysicalPixelSnap createRenderObject(BuildContext context) =>
      RenderPhysicalPixelSnap();

  @override
  void updateRenderObject(BuildContext context,
      covariant RenderPhysicalPixelSnap renderObject) {
    renderObject.markNeedsPaint();
  }
}

/// Render object behind [PhysicalPixelSnap]. The cached offset describes
/// the last painted frame only; it is recomputed from the live transform
/// on every paint, never from a build-time geometry cache.
class RenderPhysicalPixelSnap extends RenderProxyBox {
  Offset _correction = Offset.zero;

  @visibleForTesting
  Offset get paintCorrection => _correction;

  double get _rootDevicePixelRatio {
    RenderObject root = this;
    while (root.parent != null) {
      root = root.parent!;
    }
    if (root is RenderView && root.hasConfiguration) {
      final dpr = root.configuration.devicePixelRatio;
      if (dpr > 0 && dpr.isFinite) return dpr;
    }
    return 1.0;
  }

  Offset _measureCorrection() {
    final dpr = _rootDevicePixelRatio;
    final origin = localToGlobal(Offset.zero);
    final x = origin.dx * dpr;
    final y = origin.dy * dpr;
    if (!x.isFinite || !y.isFinite) return Offset.zero;
    return Offset((x.roundToDouble() - x) / dpr,
        (y.roundToDouble() - y) / dpr);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    _correction = _measureCorrection();
    context.paintChild(child!, offset + _correction);
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    super.applyPaintTransform(child, transform);
    transform.translate(_correction.dx, _correction.dy, 0.0);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    return result.addWithPaintOffset(
      offset: _correction,
      position: position,
      hitTest: (result, transformedPosition) =>
          super.hitTestChildren(result, position: transformedPosition),
    );
  }
}
