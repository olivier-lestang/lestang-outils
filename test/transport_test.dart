/* Tests of the Lot 121: the families of the transport lines of the
   France card and the repair of the typed addresses of the
   shortcuts, shared with the search screen.
   SPDX-License-Identifier: MIT. */
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/features/cartes/geo_maps.dart';
import 'package:lestang_outils/features/cartes/map_settings.dart';
import 'package:lestang_outils/features/outils/shortcuts.dart';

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

  /* the Lot 138: the colour of a line label stops at its second pipe,
     the badge of a pill without an explicit one derives from the code */
  test('transportColorOf : the colour stops at the second pipe', () {
    expect(transportColorOf('m1|#FFBE00', const Color(0xff000001)),
        const Color(0xFFFFBE00));
    expect(transportColorOf('widfT3a|#FF5A00|T3a', const Color(0xff000001)),
        const Color(0xFFFF5A00));
    expect(transportColorOf('wrouM|#0b3e8b|Métro', const Color(0xff000001)),
        const Color(0xFF0b3e8b));
    expect(transportColorOf('m3b', const Color(0xff000001)), const Color(0xff000001));
  });

  test('transportBadgeOf : the parisian codes derive their badge', () {
    expect(transportBadgeOf('m1'), '1');
    expect(transportBadgeOf('m3b'), '3b');
    expect(transportBadgeOf('m7b'), '7b');
    expect(transportBadgeOf('m14'), '14');
    expect(transportBadgeOf('ra'), 'A');
    expect(transportBadgeOf('re'), 'E');
    expect(transportBadgeOf('tj'), 'J');
    expect(transportBadgeOf('tu'), 'U');
    expect(transportBadgeOf('t'), 'T');
  });
}
