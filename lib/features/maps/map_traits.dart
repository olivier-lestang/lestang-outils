/* The stroke table of the three maps, generated from one spreadsheet:
   tools/maps/map-traits.csv is the single source of truth ( edited
   in Excel, an .xlsx is accepted as input ), tools/maps/gen_traits.py
   validates it and rewrites the canonical CSV plus the const table
   map_traits.g.dart; this file holds the lookups and the builders the
   painters read. After every edit of the spreadsheet, regenerate:

     python tools\maps\gen_traits.py            ( or path\to\file.xlsx )
     python tools\maps\gen_traits.py --check    ( CI: fails when stale )

   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

import 'map_styles.dart';
import 'map_traits.g.dart';

/* the index of the table: one map per card, one rule per layer */
final Map<String, Map<String, TraitRule>> _traitIndex = () {
  final m = <String, Map<String, TraitRule>>{};
  for (final r in kTraitRules) {
    m.putIfAbsent(r.map, () => <String, TraitRule>{})[r.layer] = r;
  }
  return m;
}();

/* the position of every rule in the CSV, for the stable order of the
   equal stacking levels */
final Map<TraitRule, int> _traitOrder = {
  for (var i = 0; i < kTraitRules.length; i++) kTraitRules[i]: i
};

/* the rule of one layer of one card, null when the table has none */
TraitRule? traitRuleOf(String map, String layer) => _traitIndex[map]?[layer];

/* the rules of one card, stacking level first: the highest z draws
   first ( the bottom of the pile ), the lowest z ends on top; at equal
   z the lowest row of the spreadsheet draws first ( the background
   'neighbours' before the 'outline' ) */
List<TraitRule> traitRulesOf(String map) {
  final list =
      (_traitIndex[map]?.values ?? const Iterable<TraitRule>.empty())
          .toList();
  list.sort((a, b) {
    if (a.z != b.z) return b.z.compareTo(a.z);
    return (_traitOrder[b] ?? 0).compareTo(_traitOrder[a] ?? 0);
  });
  return list;
}

/* the stroke style of one rule in one theme; styleColor resolves the
   colour fields of the world styles ( 'border', 'land', 'grid'... ) */
StrokeStyle strokeStyleOf(TraitRule r, bool light,
    {Color Function(String field)? styleColor}) {
  Color color;
  if (r.colorStyle != null && styleColor != null) {
    color = styleColor(r.colorStyle!);
  } else if (r.width != null && r.width == 0) {
    /* an invisible stroke ( the eez ) keeps the painter's skip test */
    color = const Color(0x00000000);
  } else {
    final c = light ? r.colorLight : r.colorDark;
    color = Color(c ?? (light ? r.colorDark : r.colorLight) ?? 0xff000000);
  }
  Color? fill;
  if (r.fillStyle == 'land' && styleColor != null) {
    /* the land of the world map is forced very light too, so the
       borders and the labels read on it in every style */
    fill = veryLight(styleColor('land'));
  } else if (r.fillStyle == 'euPalette') {
    /* one tint per member state, resolved at draw time */
    fill = null;
  } else {
    final f = light ? r.fillLight : r.fillDark;
    final v = f ?? (light ? r.fillDark : r.fillLight);
    if (v != null) {
      var c = Color(v);
      if (countryFillLayers.contains(r.layer)) c = veryLight(c);
      fill = c;
    }
  }
  return StrokeStyle(color, r.width ?? 0,
      fill: fill, dashes: r.dashes, closes: r.closes);
}

/* the layers of one card built from the table, in stacking order ( the
   map keeps the insertion order, the painter iterates it ); the rows
   whose layer starts with '(' are decor or off-base blocks, they never
   reach the settings */
Map<String, StrokeStyle> layersFromRules(String map, bool light,
    {Color Function(String field)? styleColor}) {
  final out = <String, StrokeStyle>{};
  for (final r in traitRulesOf(map)) {
    if (r.layer.startsWith('(')) continue;
    out[r.layer] = strokeStyleOf(r, light, styleColor: styleColor);
  }
  return out;
}
