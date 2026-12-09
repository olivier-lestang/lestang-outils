/* Lot 325: the label of the window dimensions chip. Pure Dart,
   no widgets: the chip reads the MediaQuery of the window, the
   label says the logical pixels, the physical pixels when the
   device scale differs and the scale rate.
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/ui/statusbar/window_size.dart';

void main() {
  test('scale one: the logical pixels and the rate alone', () {
    expect(
        windowSizeLabel('Fenêtre', 'Échelle', 1280, 720, 1),
        'Fenêtre : 1280 × 720 · Échelle : 100 %');
  });

  test('fractional scale: the physical pixels walk between', () {
    expect(windowSizeLabel('Fenêtre', 'Échelle', 1024, 768, 1.25),
        'Fenêtre : 1024 × 768 · 1280 × 960 · Échelle : 125 %');
  });

  test('the dimensions round, the percent rounds too', () {
    expect(windowSizeLabel('Window', 'Scale', 1000.4, 500.6, 2),
        'Window : 1000 × 501 · 2001 × 1001 · Scale : 200 %');
  });

  test('a dead scale keeps the label alive', () {
    expect(
        windowSizeLabel('Window', 'Scale', 800, 600, 0),
        'Window : 800 × 600');
  });
}
