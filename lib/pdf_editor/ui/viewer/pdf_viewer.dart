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

   Lot 501: the mouse wheel lives in wheel_scroll.dart: one retargetable
   Flutter ScrollActivity per axis, an accumulated impulse target and
   temporary native, direct and animated comparison modes. The deep opaque
   listeners cover every tile and margin so the native line jump cannot run
   in parallel with the custom wheel. The previous viewer-owned flywheel
   walks out; Ctrl + wheel, Shift, the trackpad and reduced motion stay.
   The private state lives in pdf_viewer_state.dart, a part of this library:
   the public widget, pure zoom helpers and constants keep their existing
   imports while the implementation remains encapsulated.
    */

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/pixel_snap.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'package:lestang_outils/shared/visible_page.dart';

import 'pixel_grid_debug.dart';
import 'wheel_scroll.dart';

export 'wheel_scroll.dart';

part 'pdf_viewer_state.dart';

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

/* Lot 609: the ceiling of the zoom walks to 1000 % ( ADR 0017 ):
   the raw road of the visible area renders the window whatever
   the zoom says, a big zoom asks the same crop of the size of
   the window, so the ceiling of 400 % of the JPEG road ( a
   whole-page bitmap stretched on screen ) has no reason to stay:
   the bitmap never grows with the zoom anymore. */
const double kZoomMaxPercent = 1000.0;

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

/// Lot 455: the page report walks only after the stage moved this
/// many pixels. The wheel spring ticks ~400 times a second and the
/// listener of the controller ran the rects of every page on
/// every tick: the walk of a glide rebuilt the whole document on
/// each frame for nothing, the page only changes after a real
/// travel ( the seat of a page walks ~1000 px at the zoom of the
/// reader, the epsilon stays a hundred times shorter ).
const double kReportStep = 8.0;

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
    this.onStageVisible,
    this.pageSizeOf,
    this.onPinchSettle,
    this.tool = 'select',
    this.wheelMode = WheelScrollMode.impulse,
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

  /// Lot 609: the visible WINDOW of the stage ( ADR 0017 ): the
  /// page-local rect of every page the viewport touches, in the
  /// logical pixels of the page box, published after every travel
  /// of the scroll and after every move of the layout, the zoom or
  /// the count of pages. The raw cells of the stage listen: the
  /// window tells the grid what to render and what to evict, the
  /// memory follows the viewport the way Chrome's tiling does.
  /// Null when the caller renders no raw road ( the previews, the
  /// tests of the row ).
  final void Function(Map<int, Rect> visible)? onStageVisible;

  /// The size of a 1-based page in PDF points [ width, height ],
  /// null when the screen has none ( the A4 box answers there ).
  final List<double> Function(int page)? pageSizeOf;
  /// Lot 450: the active ribbon tool: 'hand' pans the stage with
  /// the mouse, every other tool keeps the plain scroll. The
  /// screen owns the tool, the viewer follows it.
  final String tool;

  /// Lot 501: the temporary wheel mode of the test branch. The default
  /// impulse mode owns one short animation per axis; native, direct and
  /// animated stay available from the status bar selector.
  final WheelScrollMode wheelMode;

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

