/* The geometry of the windows of the app ( lot 199 ): the main window
   and the standalone PDF editor windows share the same shape, the
   rule lives here, pure and tested. Lot 323 adds the reach guard: a
   window whose title band keeps no visible square is brought back
   to the nearest edge of a work area, and the place and size of the
   last session walk through a small string.
   SPDX-License-Identifier: MIT. */
import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

/// The template size of a window, the one a silent screen keeps.
const Size kWindowDefaultSize = Size(1280, 720);

/// The smallest window the app accepts.
const Size kWindowMinSize = Size(720, 560);

/// The height of the title band the drag owns: the double click of
/// lot 322 answers inside it, the reach guard of lot 323 reads it.
const double kWindowTitleBand = 40;

/// The smallest square of the title band that must stay inside a
/// work area for the window to stay reachable: the user always
/// finds the band back, the drag never loses the window.
const double kWindowMinVisible = 40;

/// The size of a window for the [usable] size of the primary display:
/// a small screen takes the template, capped at its own height, a
/// generous one gives three quarters of its space, so the center of
/// the screen keeps a margin all around. A screen that stays silent
/// ( null ) keeps the template size.
Size windowSizeFor(Size? usable) {
  if (usable == null) return kWindowDefaultSize;
  if (usable.height <= 1080) {
    return Size(math.min(1280.0, usable.width), usable.height);
  }
  return Size(usable.width * 0.75, usable.height * 0.75);
}

/* ------------------------------------------------ reach ( lot 323 ) */

/// True when the title band of the [window] keeps at least a
/// [minVisible] square inside ONE of the [workAreas]: a window that
/// only overlaps two areas on a sliver answers false, the square
/// must live whole inside a single area.
bool windowReachable(Rect window, List<Rect> workAreas,
    {double minVisible = kWindowMinVisible}) {
  for (final wa in workAreas) {
    final l = math.max(window.left, wa.left);
    final r = math.min(window.left + window.width, wa.right);
    final t = math.max(window.top, wa.top);
    final b = math.min(window.top + kWindowTitleBand, wa.bottom);
    if (r - l >= minVisible && b - t >= minVisible) return true;
  }
  return false;
}

/// Brings the [window] back when its title band lost every visible
/// square: the closest work area picks ( the center of the band
/// walks ), then the window hugs the NEAREST edge of that area, its
/// size never changes, the context of the user stays. A window that
/// is still reachable leaves untouched, empty areas answer the
/// window itself.
Rect clampWindowToDisplays(Rect window, List<Rect> workAreas,
    {double minVisible = kWindowMinVisible}) {
  if (workAreas.isEmpty) return window;
  if (windowReachable(window, workAreas, minVisible: minVisible)) {
    return window;
  }
  final band = Offset(window.left + window.width / 2,
      window.top + kWindowTitleBand / 2);
  var best = workAreas.first;
  var bestD = -1.0;
  for (final wa in workAreas) {
    final center =
        Offset(wa.left + wa.width / 2, wa.top + wa.height / 2);
    final d = (center - band).distance;
    if (bestD < 0 || d < bestD) {
      bestD = d;
      best = wa;
    }
  }
  var left = window.left;
  var top = window.top;
  if (window.left < best.left) left = best.left;
  if (window.left + window.width > best.right) {
    left = best.right - window.width;
  }
  if (window.top < best.top) top = best.top;
  if (window.top + window.height > best.bottom) {
    top = best.bottom - window.height;
  }
  /* a window taller than the area still shows its title band: the
     top wins over the bottom */
  if (top < best.top) top = best.top;
  return Rect.fromLTWH(left, top, window.width, window.height);
}

/* ------------------------------------------- the place of last session */

/// The place and the shape of a window between two sessions, read
/// from the string the preferences keep.
class SavedWindowGeometry {
  const SavedWindowGeometry(this.rect, this.maximized);
  final Rect rect;
  final bool maximized;
}

/// Writes the [rect] and the [maximized] flag of a window into the
/// small string the preferences keep: "left,top,width,height,flag".
String encodeWindowGeometry(Rect rect, {required bool maximized}) {
  final flag = maximized ? '1' : '0';
  return '${rect.left},${rect.top},${rect.width},${rect.height},$flag';
}

/// Reads back the string of [encodeWindowGeometry]: a silent,
/// truncated or wild text answers null, the boot then centers the
/// template window. A negative or empty shape answers null too.
SavedWindowGeometry? decodeWindowGeometry(String? text) {
  if (text == null) return null;
  final parts = text.split(',');
  if (parts.length != 5) return null;
  final v = <double>[];
  for (var i = 0; i < 4; i++) {
    final n = double.tryParse(parts[i]);
    if (n == null || !n.isFinite) return null;
    v.add(n);
  }
  if (v[2] <= 0 || v[3] <= 0) return null;
  final flag = parts[4] == '1';
  return SavedWindowGeometry(
      Rect.fromLTWH(v[0], v[1], v[2], v[3]), flag);
}

/// The plain shape a maximized session keeps as its base: the shape
/// the user left before the maximize. A missing text, or a text that
/// already walks maximized, answers null ( lot 394 ): the maximized
/// rect used to become the base itself, a shape the restore of the
/// next boot gave back instead of the plain window of the user.
Rect? windowPlainBase(SavedWindowGeometry? prev) =>
    prev == null || prev.maximized ? null : prev.rect;

/// True when the shape of a saved window can boot and be stored: the
/// app never shows a window under [kWindowMinSize], so a smaller
/// shape is the residue of an iconic window ( lot 395: Windows
/// reports a minimized window as 160 x 28 ) or of a transient read,
/// never the window the user left.
bool windowShapeUsable(Rect rect, {Size min = kWindowMinSize}) =>
    rect.width >= min.width && rect.height >= min.height;
