/* The common styles of the geographical maps: one style per stroke layer,
   one style per point layer, and the settings bundle of a map ( layers,
   points, label thresholds, frame ). The stroke table itself ( one row
   per layer of the three maps ) is generated from tools/maps/
   map-traits.csv into map_traits.g.dart, see map_traits.dart.
   SPDX-License-Identifier: MIT. */
import 'dart:math' as math;

import 'package:flutter/material.dart';

class StrokeStyle {
  final Color color;
  final double width;
  final Color? fill;
  final List<double>? dashes;
  final bool closes; // polygon layer: the closing edge is drawn
  const StrokeStyle(this.color, this.width,
      {this.fill, this.dashes, this.closes = false});
}

class PointStyle {
  final Color color;
  final double radius;
  final double? minZoom; // visible beyond this zoom ( scale )
  const PointStyle(this.color, this.radius, {this.minZoom});
}

class MapSettings {
  final Map<String, StrokeStyle> layers;
  final Map<String, PointStyle> points;
  final Map<String, double> labelsMinZoom; // labels visible beyond this zoom
  final Rect bounds; // initial frame, in plane units
  const MapSettings(
      this.layers, this.points, this.labelsMinZoom, this.bounds);
}

/* One row of the stroke table ( tools/maps/map-traits.csv, generated
   into map_traits.g.dart ): every stroke setting of every layer of the
   three maps lives here, one place to edit them all. gateKm is the
   reading of the scale bar under which the layer draws ( null = every
   scale ), z the stacking level ( the highest z draws first, the lowest
   z ends on top ), the colours are AARRGGBB ints, colorStyle / fillStyle
   name a field of WorldStyle when the row follows the chosen style of
   the world map. */
class TraitRule {
  final String map;
  final String layer;
  final String subject;
  final String objectType;
  final String strokeKind;
  final double? gateKm;
  final double? width; // screen pixels
  final double? widthAlt; // second width ( the rim of the station squares )
  final List<double>? dashes;
  final List<double>? dashes2; // second dash pattern ( polar circles )
  final double? pointRadius;
  final double? pointSpacing;
  final int? colorLight; // AARRGGBB
  final int? colorDark;
  final String? colorStyle; // field of WorldStyle, world map
  final int? fillLight;
  final int? fillDark;
  final String? fillStyle; // 'land' | 'euPalette'
  final bool lod; // one scale of a LOD family
  final bool closes; // polygon layer: the closing edge is drawn
  final int z; // stacking level, 1 = on top of everything
  final String? group; // legend button of the settings dialog
  final String notes;
  const TraitRule({
    required this.map,
    required this.layer,
    required this.subject,
    required this.objectType,
    required this.strokeKind,
    this.gateKm,
    this.width,
    this.widthAlt,
    this.dashes,
    this.dashes2,
    this.pointRadius,
    this.pointSpacing,
    this.colorLight,
    this.colorDark,
    this.colorStyle,
    this.fillLight,
    this.fillDark,
    this.fillStyle,
    this.lod = false,
    this.closes = false,
    required this.z,
    this.group,
    this.notes = '',
  });
}

/* The relative luminance of a colour ( WCAG ), 0 for black, 1 for white;
   the country fills keep a floor on it so they stay very light and the
   strokes and labels read on them in every map and both themes. */
double relativeLuminance(Color c) {
  double chan(int v) {
    final s = v / 255.0;
    return s <= 0.03928
        ? s / 12.92
        : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
  }
  final v = c.value;
  return 0.2126 * chan((v >> 16) & 0xff) +
      0.7152 * chan((v >> 8) & 0xff) +
      0.0722 * chan(v & 0xff);
}

/* Lerp every channel of a colour towards white until its luminance
   reaches minLum; the alpha is preserved ( a translucent tint stays
   translucent ). */
Color veryLight(Color c, {double minLum = 0.55}) {
  if (relativeLuminance(c) >= minLum) return c;
  final a = (c.value >> 24) & 0xff;
  int towardWhite(int v, double t) => (v + (255 - v) * t).round().clamp(0, 255);
  int mix(double t) {
    final v = c.value;
    return (towardWhite((v >> 16) & 0xff, t) << 16) |
        (towardWhite((v >> 8) & 0xff, t) << 8) |
        towardWhite(v & 0xff, t);
  }
  var lo = 0.0, hi = 1.0;
  for (var i = 0; i < 24; i++) {
    final t = (lo + hi) / 2;
    if (relativeLuminance(Color((a << 24) | mix(t))) < minLum) {
      lo = t;
    } else {
      hi = t;
    }
  }
  return Color((a << 24) | mix(hi));
}

/* The layers whose fill is a country: it is forced very light in every
   map and both themes ( the grey neighbours, the Channel Islands ); the
   land of the world map reads its own rule through fillStyle 'land'
   and the member states through fillStyle 'euPalette'. */
const countryFillLayers = <String>{
  'neighbours',
  'others-110m',
  'others-50m',
  'others-10m',
  '(off-base) guernsey-jersey',
};
