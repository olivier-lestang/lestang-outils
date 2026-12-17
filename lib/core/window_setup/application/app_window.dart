/* The window the app shows ( lot 199 ): the shape shared by the main
   window and the standalone PDF editor windows, extracted from the
   root so every window of the app reads the same rule. The close
   guard stays in the app ( it walks to the navigator ), this file
   only grows and shows the window.
   Lot 323: the window remembers its place and its size between the
   sessions, and a low net keeps it reachable: a window whose title
   band loses every visible square walks back to the nearest edge
   of a work area, so a monitor unplugged without warning never
   buries the app in the void.
   Lot 466: the boot never wakes a window maximized ( the flag of
   the last session keeps walking into the store, the plain shape
   the user left answers alone, nobody ever asked the app to open
   full screen ), and the reveal waits for the first painted frame:
   the runner keeps the window hidden ( lot 346 ), the old show()
   of the ready callback revealed the native window before the
   engine painted anything, the user read the black of the empty
   surface then the white of the first light frame ( the flash of
   the boot, the rectangle Olivier reported ), the reveal now walks
   behind the post-frame callback and a guard timer keeps a silent
   engine from hiding the app forever.
   SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:ui' show Offset, PlatformDispatcher, Rect, Size;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:screen_retriever/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/legacy.dart';

import '../../design_log.dart';
import '../domain/window_geometry.dart';

/// The key of the saved geometry in the preferences of the app.
const String kWindowGeometryPrefKey = 'app-window-geometry';

/// The work area of one display: the usable place ( the task bar of
/// the platform stays out ), the full shape answers when the
/// platform keeps the usable one silent. A silent display answers
/// null, the caller walks on without it.
Rect? workAreaOf({Offset? origin, Size? usable, Size? full}) {
  final s = usable ?? full;
  if (s == null || s.width <= 0 || s.height <= 0) return null;
  final o = origin ?? Offset.zero;
  return Rect.fromLTWH(o.dx, o.dy, s.width, s.height);
}

/// The work areas of every display of the machine, empty when the
/// screens stay silent.
Future<List<Rect>> _workAreas() async {
  try {
    final displays = await ScreenRetriever.instance.getAllDisplays();
    final areas = <Rect>[];
    for (final d in displays) {
      final area = workAreaOf(
          origin: d.visiblePosition,
          usable: d.visibleSize,
          full: d.size);
      if (area != null) areas.add(area);
    }
    return areas;
  } catch (_) {
    try {
      final display = await ScreenRetriever.instance.getPrimaryDisplay();
      final area = workAreaOf(
          origin: display.visiblePosition,
          usable: display.visibleSize,
          full: display.size);
      if (area == null) return const <Rect>[];
      return <Rect>[area];
    } catch (_) {
      return const <Rect>[];
    }
  }
}

/// Prepares and shows the window of the app with its [title]: the
/// place and the shape of the last session answer when they still
/// fit the screens of today, the template stays the fallback. The
/// net of the guard starts behind the shown window.
Future<void> prepareAppWindow({required String title}) async {
  /* the place of the last session: a wild or silent text answers
     nothing, the template window centers as before */
  SavedWindowGeometry? saved;
  try {
    final prefs = await SharedPreferences.getInstance();
    saved = decodeWindowGeometry(prefs.getString(kWindowGeometryPrefKey));
  } catch (_) {
    /* the preferences stay silent: the template answers */
  }
  final areas = await _workAreas();
  var size = kWindowDefaultSize;
  if (areas.isNotEmpty) {
    size = windowSizeFor(Size(areas.first.width, areas.first.height));
  }
  /* the saved place only answers when TODAY can reach it: a machine
     that lost a monitor never wakes a window in the void, a shape
     bigger than the screen never shows */
  var useSaved = false;
  if (saved != null && areas.isNotEmpty) {
    final wa = areas.first;
    final fits =
        saved.rect.width <= wa.width && saved.rect.height <= wa.height;
    /* lot 395: Windows reports a minimized window as 160 x 28, the
       net of the lot 323 stored that shape, the boot kept it and the
       window appeared at its minimum instead of the shape the user
       had left: a stored shape under the minimum never boots */
    useSaved = fits &&
        windowShapeUsable(saved.rect) &&
        windowReachable(saved.rect, areas);
  }
  final restored = useSaved ? saved : null;
  /* lot 394: the boot tells what the stored text answered, the
     report of a window smaller than the one the user left reads
     here: the saved rect, the one kept, the template, the areas */
  final savedWord = saved != null && saved.maximized ? ' max' : ' plain';
  final savedText = saved == null ? 'none' : '${saved.rect}$savedWord';
  final keptText = restored == null ? 'none' : '${restored.rect}';
  final areaText = areas.isEmpty ? 'none' : areas.first.toString();
  designDebugLog('window boot: saved $savedText, kept $keptText, '
      'template ${size.width}x${size.height}, areas ${areas.length}, '
      'first $areaText');
  /* lot 396: the shape the boot asks for, the probe below answers
     what the window manager and the engine truly got */
  final asked = restored == null ? size : restored.rect.size;
  final options = WindowOptions(
      /* the native title of the window: without it the runner shows
         the name of the generated project, the MaterialApp title
         alone only answers the task bar of the platform; the
         standalone editor window ( lot 193 ) wears its own title */
      title: title,
      size: restored == null ? size : restored.rect.size,
      minimumSize: kWindowMinSize,
      center: restored == null);
  await windowManager.waitUntilReadyToShow(options, () async {
    final r = restored;
    if (r != null) {
      try {
        await windowManager.setPosition(Offset(r.rect.left, r.rect.top));
      } catch (_) {
        /* the move stays silent: the centered place answers */
      }
    }
    /* lot 466: the reveal walks behind the first painted frame. The
       window stays hidden ( lot 346 ) while the engine paints, the
       post-frame callback answers the first frame with a short breath
       ( the rasterizer walks one more frame behind a still hidden
       window ), then the native surface shows a window that already
       reads the app: no black rectangle, no white flash. The guard
       timer answers an engine that never paints ( a silent machine
       still opens the window, two seconds late at worst ). */
    var revealed = false;
    Future<void> reveal() async {
      if (revealed) return;
      revealed = true;
      await windowManager.show();
      _WindowGuard.start();
      /* lot 396: the truth of the show, one second later. The window
         manager answers its own size and place, the engine answers
         the surface it truly paints: the two numbers name the frame
         of the platform, and a window that comes back smaller than
         the one the user left reads here. Debug runs alone. */
      unawaited(Future<void>.delayed(const Duration(seconds: 1), () async {
        try {
          final got = await windowManager.getSize();
          final where = await windowManager.getPosition();
          final views = PlatformDispatcher.instance.views;
          final surface = views.isEmpty ? null : views.first.physicalSize;
          final ratio = views.isEmpty ? 0.0 : views.first.devicePixelRatio;
          designDebugLog('window frame: asked ${asked.width}x${asked.height}, '
              'manager ${got.width}x${got.height} at ${where.dx},${where.dy}, '
              'surface ${surface?.width}x${surface?.height} at $ratio');
        } catch (_) {
          /* the probe never breaks the boot */
        }
      }));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) =>
        unawaited(Future<void>.delayed(
            const Duration(milliseconds: 50), reveal)));
    Timer(const Duration(seconds: 2), () => unawaited(reveal()));
  });
}

/* --------------------------------------------------- the net ( 323 ) */

/// The low net of the main window: a look every five seconds, the
/// frequency of a guard that must never tax the machine. The events
/// of the platform would answer a drag, but a monitor unplugged
/// never warns anyone, and a move during a drag fights the drag
/// itself: the net answers both, five seconds after the fact.
class _WindowGuard {
  static Timer? _timer;
  static String _lastSaved = '';

  /// Starts the net of the running app, the web keeps none.
  static void start() {
    if (kIsWeb) return;
    _timer?.cancel();
    _timer = Timer.periodic(
        const Duration(seconds: 5), (_) => unawaited(_tick()));
  }

  static Future<void> _tick() async {
    try {
      final maximized = await windowManager.isMaximized();
      /* lot 366: a full screen window never walks the net: its
         shape covers the whole display, the reach test reads it
         lost ( the title band climbs over the top of the work
         area, the frameless maximize walks its edges over the
         borders ), the move of the guard would restore it to its
         plain shape at once, and the place of the next session
         keeps the shape the user left before the full screen */
      if (await windowManager.isFullScreen()) return;
      /* lot 394: a minimized window reports the wild place of the
         task bar ( the -32000 of Windows ), the net used to clamp
         that place and store it: the next boot read a text no title
         band could reach, fell back to the template, and the window
         appeared smaller than the one the user had left */
      if (await windowManager.isMinimized()) return;
      final areas = await _workAreas();
      final pos = await windowManager.getPosition();
      final size = await windowManager.getSize();
      var rect = Rect.fromLTWH(pos.dx, pos.dy, size.width, size.height);
      /* lot 395: an iconic window of Windows measures 160 x 28, a
         shape under the minimum of the app never describes the
         window the user left: the net keeps its hands off it */
      if (!windowShapeUsable(rect)) {
        designDebugLog('window net: ${rect.width.round()}x'
            '${rect.height.round()} under the minimum, nothing stored');
        return;
      }
      /* lot 366: the net never moves a maximized window either:
         the frameless maximize reports a rect that climbs over
         the work area, the clamp of the guard answered a restore
         ( the window walked back to its plain shape, the 1678 x
         1112 of the report ), the reach test reads the plain
         window alone */
      if (!maximized && areas.isNotEmpty && !windowReachable(rect, areas)) {
        final fixed = clampWindowToDisplays(rect, areas);
        try {
          await windowManager.setPosition(
              Offset(fixed.left, fixed.top));
          rect = fixed;
        } catch (_) {
          /* the move stays silent: the next tick walks again */
        }
      }
      /* the place of the next session: a maximized window keeps its
         last plain shape, only the flag walks, so the restore of the
         maximize gives back the shape the user left */
      String text;
      if (maximized) {
        final prefs = await SharedPreferences.getInstance();
        final base = windowPlainBase(
            decodeWindowGeometry(prefs.getString(kWindowGeometryPrefKey)));
        /* lot 394: a session that never left a plain shape keeps
           the stored text as it is, the maximized rect of the
           moment never becomes the shape of the next boot */
        if (base == null) return;
        text = encodeWindowGeometry(base, maximized: true);
      } else {
        text = encodeWindowGeometry(rect, maximized: false);
      }
      if (text != _lastSaved) {
        _lastSaved = text;
        designDebugLog('window store: $text');
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(kWindowGeometryPrefKey, text);
      }
    } catch (_) {
      /* the guard never breaks the app: a silent tick walks on */
    }
  }
}
