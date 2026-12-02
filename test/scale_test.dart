/* The scale bar of the three maps: the distance of the bar keeps a
   round step that fits the width of the panel, whatever the zoom,
   and the gates of the layers ( the transports at ten kilometres,
   the labels of the cities at one ) read the same helper.
   SPDX-License-Identifier: MIT. */
import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/maps/geo_maps.dart';
import 'package:lestang_outils/features/maps/map_settings.dart';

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

  /* one plane unit reads a degree of latitude on the cards of the
     countries, the whole equator over the width of the world */
  test('the kilometres of a pixel follow the map', () {
    const b = Rect.fromLTRB(0, 51.85, 8.3, 41.35);
    expect(kmPerPixel('france', b, 120, 1), closeTo(111.32 / 120, 1e-9));
    expect(kmPerPixel('union', b, 60, 2), closeTo(111.32 / 120, 1e-9));
    expect(kmPerPixel('monde', const Rect.fromLTRB(-1.7, 1, 1.7, -1), 500, 1),
        closeTo(111.32 * 360 / 3.4 / 500, 1e-9));
  });

  /* the lit buttons of the public transports keep their word only
     under fifteen kilometres of bar: at zoom four the bar reads
     twenty, at five it reads ten; the stations follow their lines */
  test('the transports wait for the bar of fifteen kilometres', () {
    const b = Rect.fromLTRB(0, 51.85, 8.3, 41.35);
    expect(scaleDistance(kmPerPixel('france', b, 120, 4)),
        greaterThan(kTransportScaleKm));
    expect(scaleDistance(kmPerPixel('france', b, 120, 5)),
        lessThanOrEqualTo(kTransportScaleKm));
    /* the high-speed lines stay out of the gate */
    expect(publicTransportKeys.contains('lgv'), isFalse);
    expect(publicTransportKeys.contains('lgv-stations'), isFalse);
    expect(publicTransportKeys.contains('stations'), isTrue);
  });

  /* the persistent name of a city shows under one kilometre of bar:
     at zoom sixty of the same fit the bar reads one, at forty it
     reads two and the label waits */
  test('the labels of the cities wait for the bar of one kilometre', () {
    const b = Rect.fromLTRB(0, 51.85, 8.3, 41.35);
    expect(scaleDistance(kmPerPixel('france', b, 120, 60)),
        lessThanOrEqualTo(kCityLabelScaleKm));
    expect(scaleDistance(kmPerPixel('france', b, 120, 40)),
        greaterThan(kCityLabelScaleKm));
  });

  /* the cards expose their groups in the order of the legend, one
     block per line: the states and the waters, the roads, the
     transports; the Union card dropped its European roads and
     gathered the neighbouring ones under the departmental button */
  test('the groups of the cards line the legend up', () {
    expect(cardGroups['france']!.keys.toList(), [
      'regions', 'departements', 'villes', 'fleuves', 'zee',
      'autoroutes', 'nationales', 'departementales',
      'lgv', 'transilien', 'metro', 'tramway', 'autres',
    ]);
    expect(cardGroups['france']!['regions']!.layers, ['regions']);
    expect(cardGroups['france']!['departements']!.layers,
        ['departements', 'contour']);
    expect(cardGroupBreaks['france'], {'zee', 'departementales'});
    expect(cardGroups['union']!.keys.toList(), [
      'membres', 'autres', 'zee', 'lacs', 'lacs-fins',
      'fleuves', 'departementales', 'lgv', 'metro',
      'capitales', 'villes', 'panonceaux',
    ]);
    /* the Metro button of the Union card borrows the layers of the
       France card ( lot 152 ), the world borrows the rivers and the
       high-speed lines of the Union and breaks its legend before
       its cities */
    expect(cardGroups['union']!['metro']!.layers,
        ['paris', 'villes-transports']);
    expect(cardGroups['union']!['metro']!.points,
        ['stations', 'paris-stations']);
    expect(cardGroups['monde']!.keys.toList(), [
      'nuit', 'soleil', 'grille', 'fuseaux', 'equal-earth',
      'frontieres', 'villes', 'horloges', 'fleuves', 'lgv', 'regles',
    ]);
    expect(cardGroups['monde']!['fleuves']!.layers, ['fleuves']);
    expect(cardGroups['monde']!['lgv']!.layers, ['lgv']);
    expect(cardGroupBreaks['monde'], {'frontieres'});
    expect(cardGroups['union']!['autres']!.title, 'grp-etats');
    expect(cardGroups['union']!['departementales']!.layers,
        ['routes-voisins-brutes']);
    expect(cardGroups['union']!['panonceaux']!.points,
        ['refs-aut', 'refs-rn', 'refs-rd']);
    expect(cardGroups['union']!.containsKey('eroutes'), isFalse);
    expect(cardGroups['union']!.containsKey('voisins'), isFalse);
    expect(cardGroupBreaks['union'],
        {'autres', 'departementales', 'lgv'});
  });
}
