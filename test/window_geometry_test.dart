/* The geometry of the windows ( lot 199 ): the rule shared by the
   main window and the standalone PDF editor windows. Pure code, the
   test suite walks it. SPDX-License-Identifier: MIT. */
import 'dart:ui' show Size;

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
}
