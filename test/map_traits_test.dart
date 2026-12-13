/* The stroke table of the three maps ( lot 293 ): the generated table
   map_traits.g.dart keeps one row per layer, the invariants of the
   spreadsheet are tested here, the CI runs gen_traits.py --check on
   top of them.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart' show Color, Offset;

import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/features/maps/map_settings.dart' show cardGroups;

import 'package:lestang_outils/features/maps/map_styles.dart';

import 'package:lestang_outils/features/maps/map_traits.dart';

import 'package:lestang_outils/features/maps/map_traits.g.dart' show kTraitRules;

import 'package:lestang_outils/features/maps/transport_lanes.dart'
    show LaneRun, lanePath, laneRunsOf;

import 'package:lestang_outils/features/maps/union_palette.dart'
    show euPalette, defaultEuTint;

import 'package:lestang_outils/features/maps/world_map.dart'
    show worldStyles, worldStyleColor;

void main() {
  test('unique map/layer pairs in the table', () {
    final seen = <String>{};
    for (final r in kTraitRules) {
      expect(seen.add('${r.map}/${r.layer}'), isTrue,
          reason: '${r.map}/${r.layer}');
    }
    expect(kTraitRules.length, 45);
  });

  test('every layer of the legend groups has a rule', () {
    for (final e in cardGroups.entries) {
      for (final g in e.value.values) {
        for (final lay in g.layers) {
          expect(traitRuleOf(e.key, lay), isNotNull,
              reason: '${e.key}/$lay');
        }
      }
    }
  });

  test('the three maps cover the layers of the base', () {
    expect(layersFromRules('france', true).keys.toSet(), containsAll(<String>[
      'neighbours', 'departments', 'outline', 'regions', 'motorways',
      'national-roads', 'departmental-roads', 'municipalities', 'rivers', 'eez', 'lgv',
      'paris', 'city-transports',
    ]));
    expect(layersFromRules('world', true,
        styleColor: (f) => worldStyleColor(worldStyles['ocean']!, f)).keys,
        containsAll(<String>['borders', 'rivers', 'lgv', 'lgv-stations']));
  });

  test('stacking order, z decreasing', () {
    for (final map in <String>['france', 'european-union', 'world']) {
      final rules = traitRulesOf(map);
      for (var i = 1; i < rules.length; i++) {
        expect(rules[i - 1].z, greaterThanOrEqualTo(rules[i].z),
            reason: '$map: ${rules[i - 1].layer} then ${rules[i].layer}');
      }
    }
  });

  test('sane gates and widths', () {
    for (final r in kTraitRules) {
      expect(r.z, inInclusiveRange(1, 99), reason: r.layer);
      if (r.gateKm != null) expect(r.gateKm, greaterThan(0), reason: r.layer);
      if (r.width != null) {
        expect(r.width, greaterThanOrEqualTo(0), reason: r.layer);
      }
      expect(r.objectType,
          anyOf('cartography', 'border', 'route', 'transport'),
          reason: r.layer);
    }
    /* the gates of the lot 169 and of the transports are locked */
    expect(traitRuleOf('france', 'municipalities')!.gateKm, 45);
    expect(traitRuleOf('france', 'paris')!.gateKm, 15);
    expect(traitRuleOf('european-union', 'fr-motorways')!.gateKm, 245);
    expect(traitRuleOf('european-union', 'fr-national-roads')!.gateKm, 134);
    expect(traitRuleOf('european-union', 'fr-departmental-roads')!.gateKm, 65);
    /* the exact gate column (code) wins; the zoom text and the note are aligned on it */
    expect(traitRuleOf('world', 'lgv-stations')!.gateKm, 165);
    expect(traitRuleOf('world', 'lgv-stations')!.widthAlt, 3.3);
  });

  test('the country tints stay very light', () {
    for (final c in euPalette.values) {
      expect(relativeLuminance(veryLight(c)), greaterThanOrEqualTo(0.55));
    }
    expect(relativeLuminance(veryLight(defaultEuTint)),
        greaterThanOrEqualTo(0.55));
    /* the land of every world style is forced very light too */
    for (final st in worldStyles.values) {
      expect(relativeLuminance(veryLight(st.land)), greaterThanOrEqualTo(0.55));
    }
  });

  test('veryLight lifts a dark colour and keeps its alpha', () {
    final c = veryLight(const Color(0x803D4668));
    expect(relativeLuminance(c), greaterThanOrEqualTo(0.55));
    expect(c.alpha, 0x80);
    /* an already light colour is returned as is */
    const light = Color(0xFFC3CCD9);
    expect(veryLight(light), light);
  });

  test('strokeStyleOf follows the theme and resolves the world style', () {
    final lgv = traitRuleOf('france', 'lgv')!;
    expect(strokeStyleOf(lgv, true).color, const Color(0xFF6741D9));
    expect(strokeStyleOf(lgv, false).color, const Color(0xFF9775FA));
    expect(strokeStyleOf(lgv, true).dashes, [4.0, 2.5]);
    expect(strokeStyleOf(lgv, true).width, 2.8);

    final fr = traitRuleOf('world', 'borders')!;
    final ocean = worldStyles['ocean']!;
    final st = strokeStyleOf(fr, true,
        styleColor: (f) => worldStyleColor(ocean, f));
    expect(st.color, ocean.border);
    expect(st.fill, isNotNull);
    expect(relativeLuminance(st.fill!), greaterThanOrEqualTo(0.55));
    expect(st.width, 4.5);

    /* the eez keeps an invisible stroke so the painter skips it */
    final zee = traitRuleOf('france', 'eez')!;
    final zst = strokeStyleOf(zee, true);
    expect(zst.color.alpha, 0);
    expect(zst.width, 0);
    expect(zst.fill, const Color(0x221C7ED6));
  });

  test('shared transport segments are split into parallel lanes', () {
    /* the branch of Cergy of the lot 296: two lines that share only a
       stretch of their whole polyline still split there; the runs
       partition the points of each line, the factor 0 keeps the
       centre before and after the shared stretch */
    final a = [
      [0.0, 0.0],
      [0.0, 1.0],
      [0.0, 2.0],
    ];
    final b = [
      [1.0, 1.0],
      [0.0, 1.0],
      [0.0, 2.0],
      [2.0, 2.0],
    ];
    final runs = laneRunsOf([a, b], ['m8|', 'm9|']);
    expect(runs.length, 2);
    /* the first line: the lone stretch keeps the centre, the shared
       one takes the -0.5 lane ( m8 sorts before m9 ) */
    expect(runs[0].length, 2);
    expect(runs[0][0], const LaneRun(0, 2, 0));
    expect(runs[0][1], const LaneRun(1, 3, -0.5));
    /* the second line shares its middle stretch, drawn reversed it
       still signs the same: the lone ends keep the centre */
    expect(runs[1].length, 3);
    expect(runs[1][0], const LaneRun(0, 2, 0));
    expect(runs[1][1], const LaneRun(1, 3, 0.5));
    expect(runs[1][2], const LaneRun(2, 4, 0));
    /* a single line keeps the centre lane */
    final solo = laneRunsOf([a], ['m1|']);
    expect(solo[0].length, 1);
    expect(solo[0][0], const LaneRun(0, 3, 0));
    /* two lines of the same label never offset one another */
    final c = [
      [5.0, 5.0],
      [6.0, 6.0],
    ];
    final mixed = laneRunsOf([a, c], ['m1|', 'm1|']);
    expect(mixed[0][0].factor, closeTo(0, 1e-9));
    expect(mixed[1][0].factor, closeTo(0, 1e-9));
    /* three lines sharing the same segment: ranks -1, 0, +1 by label
       order, the middle label keeps the centre of the three lanes */
    final c2 = [
      [9.0, 9.0],
      [0.0, 1.0],
      [0.0, 2.0],
      [8.0, 8.0],
    ];
    final trio = laneRunsOf([a, b, c2], ['m2|', 'm1|', 'm3|']);
    expect(trio[0].length, 1);
    expect(trio[0][0], const LaneRun(0, 3, 0));
    expect(trio[1][1].factor, closeTo(-1, 1e-9));
    expect(trio[2][1].factor, closeTo(1, 1e-9));
  });

  test('lanePath shifts a shared segment perpendicularly', () {
    /* a vertical segment, lane factor 0.5, step 4: the normal points
       to -x, the shifted segment sits at x = -2 */
    final p = lanePath(
        [const Offset(0, 0), const Offset(0, 1)], 0.5, 4.0);
    expect(p.getBounds().center.dx, closeTo(-2, 1e-9));
    expect(p.getBounds().center.dy, closeTo(0.5, 1e-9));
    /* the canonical point order keeps the lanes consistent whatever
       the direction the line was drawn in: same factor, same side;
       opposite factor, opposite side */
    final q = lanePath(
        [const Offset(0, 1), const Offset(0, 0)], 0.5, 4.0);
    expect(q.getBounds().center.dx, closeTo(-2, 1e-9));
    final q2 = lanePath(
        [const Offset(0, 1), const Offset(0, 0)], -0.5, 4.0);
    expect(q2.getBounds().center.dx, closeTo(2, 1e-9));
    /* factor 0 draws the plain polyline */
    final r = lanePath([const Offset(1, 1), const Offset(2, 2)], 0, 4.0);
    expect(r.getBounds().center.dx, closeTo(1.5, 1e-9));
  });
}