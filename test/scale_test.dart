/* The scale bar of the three maps: the distance of the bar keeps a
   round step that fits the width of the panel, whatever the zoom.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/cartes/geo_maps.dart';

void main() {
  /* the world at rest ( around forty kilometres per pixel ) takes the
     two thousand kilometre step, the deep zoom on a town keeps its
     metres and the label never shows a decimal */
  test('the scale bar keeps a round distance', () {
    expect(scaleDistance(42), 2000);
    expect(scaleDistance(3.5), 200);
    expect(scaleDistance(0.5), 20);
    expect(scaleDistance(0.011), 0.5);
    expect(scaleDistance(0.0005), 0.1);
    expect(scaleLabel(0.5), '500 m');
    expect(scaleLabel(2), '2 km');
    expect(scaleLabel(2000), '2000 km');
  });
}
