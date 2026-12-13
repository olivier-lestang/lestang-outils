/* The scale bar of the three maps: the distance of the bar keeps a
   round step that fits the width of the panel, whatever the zoom,
   and the gates of the layers ( the transports at fifteen kilometres,
   the labels of the cities at one ) read the same helper; the strips
   of the rulers of the world read their ticks on the true meridian.
   SPDX-License-Identifier: MIT. */
import 'dart:ui' show Rect, Size;

import 'package:flutter/widgets.dart' show Matrix4;
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/maps/geo_maps.dart';
import 'package:lestang_outils/features/maps/map_settings.dart';
import 'package:lestang_outils/features/maps/world_projection.dart';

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
    expect(kmPerPixel('european-union', b, 60, 2), closeTo(111.32 / 120, 1e-9));
    expect(kmPerPixel('world', const Rect.fromLTRB(-1.7, 1, 1.7, -1), 500, 1),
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
      'regions', 'departments', 'cities', 'rivers', 'eez',
      'motorways', 'national-roads', 'departmental-roads',
      'lgv', 'transilien', 'metro', 'tramway', 'others',
    ]);
    expect(cardGroups['france']!['regions']!.layers, ['regions']);
    /* the contour of the country left the group of the departments
       ( lot 153 ): the green tint of France and its outlines follow
       the contour alone, a key outside every group stays lit and the
       map keeps its country even when every switch sleeps */
    expect(cardGroups['france']!['departments']!.layers, ['departments']);
    expect(groupVisible('france', 'outline',
        {'regions': false, 'departments': false, 'cities': false}), isTrue);
    expect(groupVisible('france', 'departments', {'departments': false}),
        isFalse);
    expect(cardGroupBreaks['france'], {'eez', 'departmental-roads'});
    /* the Union card borrowed the groups of metropolitan France
       ( lot 169 ): the regions, the departments and the towns of
       the France card joined the legend, their outlines wait for
       the zoom like on the France card */
    /* lot 295: the two Cities buttons melt into one, the lakes
       answer one button as well, the road signs left the card */
    expect(cardGroups['european-union']!.keys.toList(), [
      'members', 'others', 'regions', 'departments', 'cities',
      'capitals', 'eez', 'rivers', 'fine-lakes', 'motorways',
      'national-roads', 'departmental-roads', 'lgv', 'metro',
    ]);
    /* the Metro button of the Union card borrows the layers of the
       France card ( lot 152 ), the rivers and the high-speed lines
       of the world live in the base itself ( lot 153 ) and the world
       breaks its legend before its cities */
    expect(cardGroups['european-union']!['metro']!.layers,
        ['paris', 'city-transports']);
    expect(cardGroups['european-union']!['metro']!.points,
        ['stations', 'paris-stations']);
    expect(cardGroups['world']!.keys.toList(), [
      'nuit', 'soleil', 'lune', 'grille', 'fuseaux', 'equal-earth',
      'borders', 'cities', 'horloges', 'rivers', 'lgv', 'regles',
    ]);
    /* the moon travels behind the button of its group, like the
       sun before it ( lot 160 ) */
    expect(cardGroups['world']!['lune']!.layers, isEmpty);
    expect(cardGroups['world']!['lune']!.points, isEmpty);
    expect(cardGroups['world']!['rivers']!.layers, ['rivers']);
    /* the lines and the station buildings travel under one
       button ( lot 159 ), no station point anymore */
    expect(cardGroups['world']!['lgv']!.layers,
        ['lgv', 'lgv-stations']);
    expect(cardGroups['world']!['lgv']!.points, isEmpty);
    expect(cardGroupBreaks['world'], {'borders'});
    expect(cardGroups['european-union']!['others']!.title, 'grp-states');
    /* the borrowed departmental roads joined the neighbouring ones
       under the same button ( lot 169 ) */
    expect(cardGroups['european-union']!['departmental-roads']!.layers,
        ['raw-neighbour-roads', 'fr-departmental-roads']);
    expect(cardGroups['european-union']!['cities']!.layers,
        ['municipalities']);
    expect(cardGroups['european-union']!['cities']!.points, ['cities']);
    expect(cardGroups['european-union']!['fine-lakes']!.layers,
        ['lakes', 'fine-lakes']);
    expect(cardGroups['european-union']!.containsKey('panonceaux'), isFalse);
    expect(cardGroups['european-union']!.containsKey('eroutes'), isFalse);
    expect(cardGroups['european-union']!.containsKey('neighbours'), isFalse);
    /* the borrowed groups of France break their own lines around
       the waters and the roads ( lot 169 ) */
    expect(cardGroupBreaks['european-union'],
        {'regions', 'motorways', 'lgv'});
  });

  /* the lit buttons of the world answer their layers: the lot 152
     passed every layer to the painter and the clicks of the chips
     changed nothing; the continents stay because the painter alone
     keeps its frontieres layer ( see _painterLayers ) */
  test('the rivers and the lines of the world answer their buttons', () {
    expect(groupVisible('world', 'rivers', {'rivers': false}), isFalse);
    expect(groupVisible('world', 'lgv', {'lgv': false}), isFalse);
    expect(groupVisible('world', 'rivers', {'rivers': true}), isTrue);
    expect(groupVisible('world', 'lgv', const <String, bool>{}), isTrue);
    /* the station buildings sleep with the button of their
       lines ( lot 159 ) */
    expect(
        groupVisible('world', 'lgv-stations', {'lgv': false}), isFalse);
    expect(groupVisible('world', 'lgv-stations', const <String, bool>{}),
        isTrue);
    expect(groupVisible('world', 'borders', {'borders': false}),
        isFalse);
  });

  /* the ticks of the strips sit on the true meridian ( lot 153 ): the
     Equal Earth projection bends the meridians and the tick of the
     strip used to read the equator, one longitude for another at the
     high latitudes; the bisection puts the tick back on the crossing
     of the strip and the inverse projection reads the meridian
     again */
  test('the tick of a meridian reads its own longitude', () {
    const b = Rect.fromLTRB(-eeAspect, 1, eeAspect, -1);
    final fit = mapFit(b, const Size(821.84, 400));
    final x = rulerLonTickX(-160, 12, fit, Matrix4.identity(),
        equalEarth: true, aspect: eeAspect);
    expect(x.isNaN, isFalse);
    final px = (x - fit.dx) / fit.scale;
    final inv = eeInv(px / eeAspect, (fit.dy - 12) / fit.scale);
    expect(inv[0], closeTo(-160, 0.001));
    /* the flat map of the web keeps its vertical meridians */
    const flat = Rect.fromLTRB(-2, 1, 2, -1);
    final fitFlat = mapFit(flat, const Size(800, 400));
    expect(
        rulerLonTickX(-160, 12, fitFlat, Matrix4.identity(),
            equalEarth: false, aspect: 2),
        closeTo(fitFlat.dx + -160 / 180 * 2 * fitFlat.scale, 1e-9));
    /* the parallels stay horizontal on both projections */
    expect(rulerLatPlaneY(60, true), ee(60, 0).dy);
    expect(rulerLatPlaneY(60, false), closeTo(60 / 90, 1e-12));
  });
}