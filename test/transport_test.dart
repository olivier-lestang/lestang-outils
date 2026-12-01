/* Tests of the Lot 121: the families of the transport lines of the
   France card and the repair of the typed addresses of the
   shortcuts, shared with the search screen.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/maps/map_settings.dart';
import 'package:lestang_outils/screens/shortcuts.dart';

void main() {
  test('transportGroupOf : metro, transilien, tramway, autres', () {
    expect(transportGroupOf('m1'), 'metro');
    expect(transportGroupOf('m14'), 'metro');
    expect(transportGroupOf('m3b|#82C8E6'), 'metro');
    expect(transportGroupOf('m7b'), 'metro');
    /* the city metros keep their family, Rouen walks with them */
    expect(transportGroupOf('xrouM'), 'metro');
    expect(transportGroupOf('xlil'), 'metro');
    /* the trams of Paris and of the cities, Reims among them */
    expect(transportGroupOf('t3a'), 'transilien');
    expect(transportGroupOf('wT2'), 'tramway');
    expect(transportGroupOf('xren'), 'tramway');
    /* the RER and the Transilien lines */
    expect(transportGroupOf('ra|#EB2132'), 'transilien');
    expect(transportGroupOf('th'), 'transilien');
    /* the cables and the uncles */
    expect(transportGroupOf('idfC1'), 'autres');
  });

  test('normalizeUrl : the scheme walks in, www. joins the two labels',
      () {
    expect(normalizeUrl('example.com'), 'https://www.example.com');
    expect(normalizeUrl(' example.fr/a '), 'https://www.example.fr/a');
    expect(normalizeUrl('http://example.com'), 'http://www.example.com');
    expect(normalizeUrl('https://a.b.example.com'), 'https://a.b.example.com');
    expect(normalizeUrl(''), '');
  });
}
