/* The geometry of the windows ( lot 199 ): the rule shared by the
   main window and the standalone PDF editor windows. Pure code, the
   test suite walks it. SPDX-License-Identifier: MIT. */
import 'dart:ui' show Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/window_setup/window_setup.dart';

void main() {
  test('a silent screen keeps the template size', () {
    expect(windowSizeFor(null), kWindowDefaultSize);
    expect(kWindowDefaultSize, const Size(1280, 720));
  });

  test('a small screen takes the template, capped at its own height', () {
    /* a full hd screen keeps the template width, its full height */
    expect(windowSizeFor(const Size(1920, 1080)), const Size(1280, 1080));
    /* a screen narrower than the template shrinks to itself */
    expect(windowSizeFor(const Size(1000, 800)), const Size(1000, 800));
  });

  test('a generous screen gives three quarters of its space', () {
    expect(windowSizeFor(const Size(3840, 2160)), const Size(2880, 1620));
    expect(windowSizeFor(const Size(2560, 1440)), const Size(1920, 1080));
  });

  test('the smallest window the app accepts', () {
    expect(kWindowMinSize, const Size(720, 560));
  });

  /* lot 323: the reach guard, pure vectors on a 1920 x 1040 desk */

  const desk = <Rect>[Rect.fromLTWH(0, 0, 1920, 1040)];
  const twins = <Rect>[
    Rect.fromLTWH(0, 0, 1920, 1040),
    Rect.fromLTWH(1920, 0, 1920, 1040),
  ];

  test('a reachable window never moves', () {
    const w1 = Rect.fromLTWH(100, 100, 800, 600);
    expect(clampWindowToDisplays(w1, desk), w1);
    /* the body walks out but the title band keeps a whole square:
       the drag owns its place, the guard stays away */
    const w2 = Rect.fromLTWH(-700, 100, 800, 600);
    expect(clampWindowToDisplays(w2, desk), w2);
  });

  test('the reach reads the title band only', () {
    const w = Rect.fromLTWH(-760, 100, 800, 600);
    expect(windowReachable(w, desk), isTrue);
    expect(windowReachable(w, desk, minVisible: 41), isFalse);
    const sliver = Rect.fromLTWH(-770, 100, 800, 600);
    expect(windowReachable(sliver, desk), isFalse);
  });

  test('a lost window walks back to the nearest edge', () {
    /* left: the left edge of the desk answers */
    expect(clampWindowToDisplays(const Rect.fromLTWH(-1500, 100, 800, 600), desk),
        const Rect.fromLTWH(0, 100, 800, 600));
    /* right: the right edge answers, the size never changes */
    expect(clampWindowToDisplays(const Rect.fromLTWH(2500, 100, 800, 600), desk),
        const Rect.fromLTWH(1120, 100, 800, 600));
    /* above: the title band comes back to the top */
    expect(clampWindowToDisplays(const Rect.fromLTWH(100, -700, 800, 600), desk),
        const Rect.fromLTWH(100, 0, 800, 600));
    /* below: the bottom edge answers */
    expect(clampWindowToDisplays(const Rect.fromLTWH(100, 1200, 800, 600), desk),
        const Rect.fromLTWH(100, 440, 800, 600));
  });

  test('two desks keep their window, a lost one picks the closest', () {
    /* a window that spans the two desks is reachable, it stays */
    const span = Rect.fromLTWH(1500, 100, 800, 600);
    expect(clampWindowToDisplays(span, twins), span);
    /* beyond both: the second desk is the closest, the window hugs
       its right edge */
    expect(clampWindowToDisplays(const Rect.fromLTWH(4000, 100, 800, 600), twins),
        const Rect.fromLTWH(3040, 100, 800, 600));
    /* a monitor unplugged: the second desk walks out, the window
       of the void comes back to the edge of the first */
    const orphan = Rect.fromLTWH(2000, 100, 800, 600);
    expect(clampWindowToDisplays(orphan, desk),
        const Rect.fromLTWH(1120, 100, 800, 600));
  });

  test('an empty desk answers the window itself', () {
    const w = Rect.fromLTWH(-1500, 100, 800, 600);
    expect(clampWindowToDisplays(w, const <Rect>[]), w);
    expect(windowReachable(w, const <Rect>[]), isFalse);
  });

  test('the place of a session walks through its string', () {
    const r = Rect.fromLTWH(-100.5, 50.25, 1280, 720);
    final text = encodeWindowGeometry(r, maximized: true);
    expect(text, '-100.5,50.25,1280.0,720.0,1');
    final back = decodeWindowGeometry(text);
    expect(back, isNotNull);
    expect(back!.rect, r);
    expect(back.maximized, isTrue);
    expect(decodeWindowGeometry(encodeWindowGeometry(r, maximized: false))!
        .maximized, isFalse);
  });

  test('a wild place answers nothing', () {
    expect(decodeWindowGeometry(null), isNull);
    expect(decodeWindowGeometry(''), isNull);
    expect(decodeWindowGeometry('abc'), isNull);
    expect(decodeWindowGeometry('1,2,3'), isNull);
    expect(decodeWindowGeometry('a,b,c,d,1'), isNull);
    /* an empty shape never boots a window */
    expect(decodeWindowGeometry('1,2,0,4,0'), isNull);
    expect(decodeWindowGeometry('1,2,300,-4,0'), isNull);
    expect(decodeWindowGeometry('1,2,300,4,9'), isNotNull);
  });

  test('the base of a maximized session is the plain shape it left', () {
    const plain = Rect.fromLTWH(10, 20, 1280, 720);
    const full = Rect.fromLTWH(0, 0, 1920, 1080);
    expect(windowPlainBase(null), isNull);
    expect(windowPlainBase(const SavedWindowGeometry(full, true)), isNull);
    expect(windowPlainBase(const SavedWindowGeometry(plain, false)), plain);
  });

  test('a stored shape under the minimum never boots', () {
    expect(windowShapeUsable(const Rect.fromLTWH(0, 0, 160, 28)), isFalse);
    expect(windowShapeUsable(const Rect.fromLTWH(0, 0, 699, 1113)), isFalse);
    expect(windowShapeUsable(const Rect.fromLTWH(0, 0, 720, 560)), isTrue);
    expect(windowShapeUsable(const Rect.fromLTWH(0, 0, 1680, 1113)), isTrue);
  });
}
