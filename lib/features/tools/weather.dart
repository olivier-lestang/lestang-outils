/* Weather: nine public sources without a key, unified reading in WMO
   codes. Port of js/meteo/meteo.js: every city reads in its own block,
   as the web page; the settings box adds and removes the persisted
   cities, search by Open-Meteo geocoding, national source per
   country, sunrise and sunset computed on the spot. Lot 237: the
   gusts of the day read under the clock of the city when the source
   answers them, amber over the threshold of the settings.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lestang_outils/views/floating_box.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/net_gate/net_gate.dart' show netGate;
import 'package:lestang_outils/features/maps/world_projection.dart' show sunriseSunset;
import 'package:lestang_outils/features/maps/world_data.dart'
    show WorldCity, worldCities;
import 'package:lestang_outils/core/numerals.dart';
import 'package:lestang_outils/core/style.dart';

/* ---------------- WMO codes: French labels and icons ---------------- */

const _wmo = <int, String>{
  0: 'Ciel dégagé',
  1: 'Peu nuageux',
  2: 'Partiellement nuageux',
  3: 'Couvert',
  45: 'Brouillard',
  48: 'Brouillard givrant',
  51: 'Bruine légère',
  53: 'Bruine',
  55: 'Bruine forte',
  56: 'Bruine verglaçante légère',
  57: 'Bruine verglaçante forte',
  61: 'Pluie légère',
  63: 'Pluie',
  65: 'Pluie forte',
  66: 'Pluie verglaçante légère',
  67: 'Pluie verglaçante forte',
  71: 'Neige légère',
  73: 'Neige',
  75: 'Neige forte',
  77: 'Grésil',
  80: 'Averses légères',
  81: 'Averses',
  82: 'Averses fortes',
  85: 'Averses de neige',
  86: 'Fortes averses de neige',
  95: 'Orage',
  96: 'Orage avec grêle',
  99: 'Orage violent',
};

/* the sky icons: one SVG asset per code, named after the official WMO
   description, a white halo keeps them legible on light and dark
   backgrounds, the gradients draw the relief; the moon takes over
   the clear nights ( codes 0 and 1 ) */
const _wmoIcon = <int, String>{
  0: 'wmo-0-clear-sky',
  1: 'wmo-1-mainly-clear',
  2: 'wmo-2-partly-cloudy',
  3: 'wmo-3-overcast',
  45: 'wmo-45-fog',
  48: 'wmo-48-rime-fog',
  51: 'wmo-51-light-drizzle',
  53: 'wmo-53-drizzle',
  55: 'wmo-55-dense-drizzle',
  56: 'wmo-56-light-freezing-drizzle',
  57: 'wmo-57-dense-freezing-drizzle',
  61: 'wmo-61-slight-rain',
  63: 'wmo-63-moderate-rain',
  65: 'wmo-65-heavy-rain',
  66: 'wmo-66-light-freezing-rain',
  67: 'wmo-67-heavy-freezing-rain',
  71: 'wmo-71-slight-snowfall',
  73: 'wmo-73-moderate-snowfall',
  75: 'wmo-75-heavy-snowfall',
  77: 'wmo-77-snow-grains',
  80: 'wmo-80-slight-rain-showers',
  81: 'wmo-81-rain-showers',
  82: 'wmo-82-violent-rain-showers',
  85: 'wmo-85-slight-snow-showers',
  86: 'wmo-86-heavy-snow-showers',
  95: 'wmo-95-thunderstorm',
  96: 'wmo-96-thunderstorm-with-hail',
  99: 'wmo-99-severe-thunderstorm-with-hail',
};

String wmoLabel(int code) => _wmo[code] ?? '—';

/* an unexpected code falls back on the icon of its family */
String wmoAsset(int code) {
  final exact = _wmoIcon[code];
  if (exact != null) return 'assets/icon/meteo/$exact.svg';
  final family = code < 45
      ? 3
      : code < 51
          ? 45
          : code < 61
              ? 53
              : code < 71
                  ? 63
                  : code < 80
                      ? 73
                      : code < 95
                          ? 81
                          : 95;
  return 'assets/icon/meteo/${_wmoIcon[family]}.svg';
}

/* ---------------- moon phase ---------------- */

/* the phase of the moon answers the whole Earth at once: one cycle
   of 29.53 days from the new moon of January 2000, the icons cut
   the cycle in eight; the north hemisphere draws the growing moon
   lit from its right, the south sees it upside down but the phase
   stays the same everywhere */
const _moonIcons = <String>[
  'moon-new',
  'moon-waxing-crescent',
  'moon-first-quarter',
  'moon-waxing-gibbous',
  'moon-full',
  'moon-waning-gibbous',
  'moon-last-quarter',
  'moon-waning-crescent',
];

const _moonLabels = <String>[
  'lune-nouvelle',
  'lune-premier-croissant',
  'lune-premier-quartier',
  'lune-gibbeuse-croissante',
  'lune-pleine',
  'lune-gibbeuse-decroissante',
  'lune-dernier-quartier',
  'lune-dernier-croissant',
];

/* the age of the cycle: 0 at the new moon, 0.5 at the full moon */
double moonAge(DateTime utc) {
  const synodic = 29.530588853;
  final epoch = DateTime.utc(2000, 1, 6, 18, 14);
  var k = ((utc.difference(epoch).inMinutes / 1440.0) % synodic) / synodic;
  if (k < 0) k += 1;
  return k;
}

/* the icon cuts the cycle in eight, the rounding lands the half
   steps on the nearest phase */
int moonIndex(DateTime utc) => (moonAge(utc) * 8 + 0.5).floor() % 8;

/* the share of the lit face: 0 at the new moon, 1 at the full moon */
double moonLit(DateTime utc) =>
    (1 - math.cos(2 * math.pi * moonAge(utc))) / 2;

/* ---------------- national sources per country ---------------- */

const _national = <String, String>{
  'FR': 'meteofrance',
  'NO': 'metno',
  'PT': 'ipma',
  'JP': 'jma',
  'US': 'nws',
  'PR': 'nws',
  'GU': 'nws',
  'VI': 'nws',
  'AS': 'nws',
  'MP': 'nws',
  'AU': 'bom',
  'HK': 'hko',
};

String nationalSource(String? country) =>
    country == null ? 'open-meteo' : (_national[country] ?? 'open-meteo');

/* the label of the source of a city: the French forecasts travel
   through the API of Open-Meteo, the name says so */
String weatherSourceLabel(Translator t, String? country) =>
    sourceLabel(t, nationalSource(country));

/* ---------------- persisted cities ---------------- */

class WeatherCity {
  final String name;
  final String? country;
  final double lat, lon;
  /* the chosen source, null lets the app pick the national one */
  final String? source;
  const WeatherCity(this.name, this.country, this.lat, this.lon, [this.source]);

  String key() => '$lat,$lon';

  Map<String, dynamic> toJson() =>
      {'n': name, 'p': country, 'a': lat, 'o': lon, 's': source};
  static WeatherCity? fromJson(dynamic j) {
    if (j is! Map) return null;
    final name = j['n'], lat = j['a'], lon = j['o'];
    if (name is! String || lat is! num || lon is! num) return null;
    return WeatherCity(
        name,
        j['p'] is String ? j['p'] as String? : null,
        lat.toDouble(),
        lon.toDouble(),
        j['s'] is String ? j['s'] as String? : null);
  }
}

/* the source a city reads: the one of the block, the national one by
   default */
String sourceOf(WeatherCity v) => v.source ?? nationalSource(v.country);

/* the label of one source: the French forecasts travel through the
   API of Open-Meteo, the name says so */
String sourceLabel(Translator t, String s) =>
    s == 'meteofrance'
        ? '${t('meteo-src-meteofrance')} (via Open-Meteo)'
        : t('meteo-src-$s');

/* lot 260: the sources that never answer a gust, whatever the day:
   their name carries the explanatory bubble; a source that does
   answer gusts keeps its plain line, even when the day reads zero */
const gustlessSources = <String>{
  'meteofrance', 'ipma', 'jma', 'bom', 'hko',
};

/* the two families of the site: the public organisms above, the
   private aggregators under */
const publicSources = <String>[
  'meteofrance', 'metno', 'ipma', 'jma', 'nws', 'bom', 'hko',
];
const privateSources = <String>['open-meteo', 'wttr'];

const defaultCities = <WeatherCity>[
  WeatherCity('Paris', 'FR', 48.8566, 2.3522),
  WeatherCity('Lisbonne', 'PT', 38.7223, -9.1393),
  WeatherCity('Rome', 'IT', 41.9028, 12.4964),
  WeatherCity('Berlin', 'DE', 52.52, 13.405),
  WeatherCity('Madrid', 'ES', 40.4168, -3.7038),
];

Future<List<WeatherCity>> readCities() async {
  final p = await SharedPreferences.getInstance();
  final raw = p.getStringList('meteo-villes');
  if (raw == null || raw.isEmpty) return defaultCities;
  final cities = <WeatherCity>[];
  for (final c in raw) {
    final v = WeatherCity.fromJson(jsonDecode(c));
    if (v != null) cities.add(v);
  }
  return cities.isEmpty ? defaultCities : cities;
}

Future<void> writeCities(List<WeatherCity> cities) async {
  final p = await SharedPreferences.getInstance();
  await p.setStringList(
      'meteo-villes', cities.map((v) => jsonEncode(v.toJson())).toList());
}

/* ---------------- unified reading ---------------- */

/* one forecast day: the WMO code, the probability of rain in percent,
   the extremes of the day; every field stays nullable, the sources
   do not all answer everything */
class WeatherDay {
  final int? code;
  final int? rain;
  final double? min, max;
  /* the strongest gust of the day in km/h, null when the source
     answers none ( lot 237 ): Open-Meteo, MET Norway, NWS and
     wttr.in carry it, the other sources stay silent and the line
     of the block stays away */
  final double? gust;
  const WeatherDay(this.code, this.rain, this.min, this.max, [this.gust]);
}

/* the reading of a city: the sky and its temperature now, then the
   forecast days in a row, today first, seven of them when the source
   answers them; restOfDay carries the worst sky of the hours left
   in the day when the source answers hourly codes */
class WeatherReading {
  final int code;
  final double temp;
  final List<WeatherDay> days;
  final int? restOfDay;
  const WeatherReading(this.code, this.temp, this.days, [this.restOfDay]);
}

/* the color ladder of the temperatures, the one of the weather
   services: the violets and the blues of the frost, the greens of
   the mild days, the yellows and the oranges of the warm ones, the
   reds of the heat; the display walks the two ends of a day across
   the scale */
const _tempStops = <List<num>>[
  [-30, 0xFF7C3AED],
  [-20, 0xFF4F46E5],
  [-10, 0xFF2563EB],
  [0, 0xFF38BDF8],
  [10, 0xFF22C55E],
  [15, 0xFF84CC16],
  [20, 0xFFFACC15],
  [25, 0xFFF97316],
  [30, 0xFFEF4444],
  [40, 0xFFB91C1C],
];

Color tempColor(double c) {
  const stops = _tempStops;
  if (c <= stops.first[0]) return Color(stops.first[1].toInt());
  if (c >= stops.last[0]) return Color(stops.last[1].toInt());
  for (var i = 0; i < stops.length - 1; i++) {
    final a = stops[i], b = stops[i + 1];
    if (c >= a[0] && c <= b[0]) {
      final f = ((c - a[0]) / (b[0] - a[0])).clamp(0.0, 1.0);
      return Color.lerp(
          Color(a[1].toInt()), Color(b[1].toInt()), f)!;
    }
  }
  return Color(stops.last[1].toInt());
}

/* the ladder of the skies, the worst on top: the icon of the day
   keeps the worst sky of its hours */
const _severityOrder = <int>[
  0, 1, 2, 3, 45, 48, 51, 53, 55, 61, 71, 80, 85, 63, 73, 81,
  65, 75, 77, 82, 86, 95, 96, 99,
];
int _severity(int c) {
  final i = _severityOrder.indexOf(c);
  return i < 0 ? _severityOrder.indexOf(3) : i;
}

/* the bounds of the week: the bars of every day read against the
   extremes of the whole forecast, the return gives [min, max] */
List<double> weekBounds(List<WeatherDay> days) {
  double? lo, hi;
  for (final d in days) {
    final mn = d.min, mx = d.max;
    if (mn == null || mx == null) continue;
    lo = lo == null ? mn : math.min(lo, mn);
    hi = hi == null ? mx : math.max(hi, mx);
  }
  return [lo ?? 0, hi ?? 1];
}

/* the gusts of the day ( lot 237 ): every source that answers them
   store km/h, the display reads in the unit of the temperature row
   ( °C keeps km/h, °F walks to mph ); the line of the block wears
   the amber over the threshold, and a threshold of zero keeps every
   reading amber, which lets the eye see the colour without a storm */
const double kGustLimitDefault = 60;

double gustMph(double kmh) => kmh / 1.609344;

String formatGust(double kmh, String unit) =>
    unit == 'F' ? '${gustMph(kmh).round()} mph' : '${kmh.round()} km/h';

bool gustAmber(double kmh, double limit) => kmh >= limit;

double? _numAt(Map<String, dynamic> q, String key, int i) {
  final l = q[key] as List?;
  if (l == null || i >= l.length || l[i] is! num) return null;
  return (l[i] as num).toDouble();
}

int? _intAt(Map<String, dynamic> q, String key, int i) {
  final l = q[key] as List?;
  if (l == null || i >= l.length || l[i] is! num) return null;
  return (l[i] as num).toInt();
}

dynamic _get(dynamic d, String path) {
  for (final part in path.split('.')) {
    if (d is Map) {
      d = d[part];
    } else if (d is List && int.tryParse(part) != null) {
      final i = int.parse(part);
      d = (i >= 0 && i < d.length) ? d[i] : null;
    } else {
      return null;
    }
    if (d == null) return null;
  }
  return d;
}

/* the JMA forecast answers with a JSON array, the other sources with
   an object, and some servers ( JMA behind CloudFront ) hand their
   gzip body over without dart noticing: the reader unwraps it when
   the plain decoding fails */
Future<dynamic> _json(Uri u, {Map<String, String>? headers}) async {
  /* lot 195: every HTTP call walks through the network gate ( the
     confined net worker on the desktop ), the gzip bodies that some
     servers hand over plain are unwrapped when the decoding fails */
  final r = await netGate().get(u.toString(), headers: headers);
  try {
    return jsonDecode(utf8.decode(r.body));
  } catch (_) {
    return jsonDecode(utf8.decode(gzip.decode(r.body)));
  }
}

/* lot 279: the public horizon of Meteo France, its forecasts stand
   behind four days; the endpoint of Open-Meteo fills whatever
   number of days the caller asks, the reading of meteofrance never
   asks past the horizon of the organism ( the rows beyond it are
   model output, not the forecast it publishes ) */
const int kMeteofranceHorizon = 4;

/* lot 279: the number of days one Open-Meteo target asks, the
   horizon of the organism for meteofrance, the week for the
   general forecast. Pure and tested */
int openMeteoForecastDays(String target) =>
    target == 'meteofrance' ? kMeteofranceHorizon : 7;

/* reading via the Open-Meteo APIs ( meteofrance source included ):
   the current sky, then seven days with their code, their extremes
   and their probability of rain; the hourly codes keep the worst
   sky of the hours left in the day for the row of today */
Future<WeatherReading> _loadOpenMeteo(WeatherCity v, String target) async {
  final d = await _json(Uri.parse(
      'https://api.open-meteo.com/v1/$target'
      '?latitude=${v.lat}'
      '&longitude=${v.lon}'
      '&current=temperature_2m,weather_code'
      '&hourly=weather_code'
      '&daily=weather_code,temperature_2m_max,temperature_2m_min,'
      'precipitation_probability_max,wind_gusts_10m_max'
      '&forecast_days=${openMeteoForecastDays(target)}&timezone=auto'));
  final c = _get(d, 'current') as Map<String, dynamic>;
  final q = _get(d, 'daily') as Map<String, dynamic>;
  final n = ((q['time'] as List?) ?? const []).length;
  /* lot 237: the daily gusts travel with the rest, the endpoints
     without them answer null and the line of the block stays away */
  final days = <WeatherDay>[
    for (var i = 0; i < n; i++)
      WeatherDay(_intAt(q, 'weather_code', i),
          _intAt(q, 'precipitation_probability_max', i),
          _numAt(q, 'temperature_2m_min', i),
          _numAt(q, 'temperature_2m_max', i),
          _numAt(q, 'wind_gusts_10m_max', i)),
  ];
  /* the worst sky from the current hour of the city to the end of the
     day: the hourly times read on the clock of the place */
  final h = _get(d, 'hourly') as Map<String, dynamic>?;
  int? restOfDay;
  if (h != null) {
    final times = h['time'] as List? ?? const [];
    final codes = h['weather_code'] as List? ?? const [];
    final offset = (_get(d, 'utc_offset_seconds') as num?)?.toInt() ?? 0;
    final cityNow = DateTime.now().toUtc().add(Duration(seconds: offset));
    final cityDate = cityNow.toString().substring(0, 10);
    for (var i = 0; i < times.length && i < codes.length; i++) {
      final t = times[i] as String;
      if (!t.startsWith(cityDate)) continue;
      if (int.tryParse(t.substring(11, 13)) == null) continue;
      final cityHour = int.parse(t.substring(11, 13));
      if (cityHour < cityNow.hour) continue;
      final code = (codes[i] as num?)?.toInt();
      if (code != null &&
          (restOfDay == null || _severity(code) > _severity(restOfDay))) {
        restOfDay = code;
      }
    }
  }
  return WeatherReading((c['weather_code'] as num).toInt(),
      (c['temperature_2m'] as num).toDouble(), days, restOfDay);
}

const _wttrToWmo = <int, int>{
  113: 0,
  116: 2,
  119: 3,
  122: 3,
  143: 45,
  176: 51,
  179: 71,
  182: 77,
  185: 77,
  200: 95,
  227: 71,
  230: 73,
  248: 45,
  260: 45,
  263: 53,
  266: 55,
  281: 61,
  284: 66,
  294: 61,
  299: 80,
  302: 80,
  305: 81,
  308: 81,
  311: 82,
  314: 82,
  317: 71,
  320: 73,
  350: 51,
  353: 80,
  356: 81,
  359: 82,
  362: 85,
  365: 85,
  371: 73,
  377: 75,
  386: 95,
  389: 95,
  392: 95,
  395: 95,
};

Future<WeatherReading> _loadWttr(WeatherCity v) async {
  final q = '${v.lat},${v.lon}';
  final d = await _json(
      Uri.parse('https://wttr.in/${Uri.encodeComponent(q)}?format=j1&lang=fr'));
  final c = (d['current_condition'] as List)[0] as Map<String, dynamic>;
  final days = <WeatherDay>[];
  for (final e in d['weather'] as List) {
    final m = e as Map<String, dynamic>;
    /* the probability of the day reads as the strongest chance of its
       hours, the sky takes the code of the hour nearest noon */
    var rain = 0, code = -1, noon = 99;
    double? gust;
    for (final h in (m['hourly'] as List)) {
      final hm = h as Map<String, dynamic>;
      final ch = int.tryParse(hm['chanceofrain'] as String? ?? '') ?? 0;
      if (ch > rain) rain = ch;
      final hg = double.tryParse(hm['WindGustKmph'] as String? ?? '');
      if (hg != null && (gust == null || hg > gust)) gust = hg;
      final hh =
          (int.tryParse((hm['time'] as String?) ?? '') ?? 0) ~/ 100;
      final dist = (hh - 12).abs();
      if (dist < noon) {
        noon = dist;
        code = int.tryParse(hm['weatherCode'] as String? ?? '') ?? -1;
      }
    }
    days.add(WeatherDay(
        _wttrToWmo[code] ?? 3,
        rain > 0 ? rain : null,
        double.tryParse(m['mintempC'] as String? ?? ''),
        double.tryParse(m['maxtempC'] as String? ?? ''),
        gust));
  }
  return WeatherReading(
      _wttrToWmo[int.tryParse(c['weatherCode'] as String? ?? '') ?? -1] ?? 3,
      double.parse(c['temp_C'] as String),
      days);
}

const _metnoToWmo = <String, int>{
  'clearsky': 0,
  'fair': 1,
  'partlycloudy': 2,
  'cloudy': 3,
  'fog': 45,
  'lightrain': 61,
  'rain': 63,
  'heavyrain': 65,
  'lightrainshowers': 80,
  'rainshowers': 81,
  'heavyrainshowers': 82,
  'lightsleet': 77,
  'sleet': 77,
  'heavysleet': 77,
  'lightsnow': 71,
  'snow': 73,
  'heavysnow': 75,
  'lightsnowshowers': 85,
  'snowshowers': 85,
  'heavysnowshowers': 86,
  'thunder': 95,
  'thunderstorm': 95,
};

Future<WeatherReading> _loadMetno(WeatherCity v) async {
  final d = await _json(
      Uri.parse('https://api.met.no/weatherapi/locationforecast/2.0/compact'
          '?lat=${v.lat}&lon=${v.lon}'),
      headers: {'User-Agent': 'Lestang-Outils lestang@example.org'});
  final series = _get(d, 'properties.timeseries') as List;
  final now = DateTime.now().toUtc();
  Map<String, dynamic>? current;
  for (final e in series) {
    final t = DateTime.parse((e as Map)['time'] as String);
    if (!t.isAfter(now)) current = e as Map<String, dynamic>;
  }
  /* one entry per day: the extremes of its hours, the strongest
     probability of its six-hour steps, the sky nearest noon */
  final per = <String, Map<String, dynamic>>{};
  for (final e in series) {
    final m = e as Map<String, dynamic>;
    final day = (m['time'] as String).substring(0, 10);
    final g = per.putIfAbsent(day, () => {});
    final temp = _get(m, 'data.instant.details.air_temperature') as num?;
    if (temp != null) {
      if (g['min'] == null || temp < g['min']) g['min'] = temp.toDouble();
      if (g['max'] == null || temp > g['max']) g['max'] = temp.toDouble();
    }
    final pop = _get(m, 'data.next_6_hours.details.probability_of_precipitation')
        as num?;
    if (pop != null && (g['rain'] == null || pop > g['rain'])) {
      g['rain'] = pop.toInt();
    }
    /* lot 237: the gust of met.no answers in metres per second and
       only when the model dares one, the day keeps the strongest */
    final gust = _get(m, 'data.instant.details.wind_speed_of_gust') as num?;
    if (gust != null) {
      final kmh = gust.toDouble() * 3.6;
      if (g['gust'] == null || kmh > g['gust']) g['gust'] = kmh;
    }
    final hour = DateTime.parse(m['time'] as String).hour;
    final sym = ((_get(m, 'data.next_6_hours.summary.symbol_code') ??
            _get(m, 'data.next_1_hours.summary.symbol_code')) as String?)
        ?.split('_')
        .first;
    if (sym != null && (hour - 12).abs() < (g['noon'] ?? 99)) {
      g['noon'] = (hour - 12).abs();
      g['symbol'] = sym;
    }
  }
  final keys = per.keys.toList()..sort();
  final today = now.toString().substring(0, 10);
  final days = <WeatherDay>[];
  for (final k in keys) {
    if (k.compareTo(today) < 0 || days.length >= 7) continue;
    final g = per[k]!;
    days.add(WeatherDay(
        g['symbol'] == null ? null : _metnoToWmo[g['symbol']],
        g['rain'] as int?,
        g['min'] as double?,
        g['max'] as double?,
        g['gust'] as double?));
  }
  final base = (current ?? series.first) as Map<String, dynamic>;
  final symbol = ((_get(base, 'data.next_1_hours.summary.symbol_code') ??
          _get(base, 'data.next_6_hours.summary.symbol_code')) as String?)
      ?.split('_')
      .first;
  final t = ((_get(base, 'data.instant.details.air_temperature') as num?) ?? 0)
      .toDouble();
  return WeatherReading(_metnoToWmo[symbol] ?? 3, t, days);
}

const _ipmaToWmo = <int, int>{
  1: 0,
  2: 1,
  3: 2,
  4: 3,
  5: 51,
  6: 63,
  7: 65,
  8: 65,
  9: 61,
  10: 80,
  11: 81,
  12: 82,
  13: 82,
  14: 77,
  15: 77,
  16: 71,
  17: 73,
  18: 75,
  19: 75,
  20: 95,
  21: 95,
  22: 95,
  23: 95,
  24: 85,
  25: 96,
  26: 45,
  27: 45,
  28: 3,
  29: 45,
  30: 45,
};

double _sq(double x) => x * x;

/* lot 280: the open data of IPMA travels its numbers as strings
   ("38.7660"), the district list and the daily forecast both; the
   tolerant reader takes a number or its text, null when the field
   is absent or says nothing numeric. Pure and tested */
double? numOrText(dynamic v) =>
    v is num ? v.toDouble() : v is String ? double.tryParse(v) : null;

Future<WeatherReading> _loadIpma(WeatherCity v) async {
  final dj = await _json(
      Uri.parse('https://api.ipma.pt/open-data/distrits-islands.json'));
  final places = dj['data'] as List;
  Map<String, dynamic>? best;
  var bestScore = 1e9;
  for (final e in places) {
    final m = e as Map<String, dynamic>;
    final la = numOrText(m['latitude']);
    final lo = numOrText(m['longitude']);
    if (la == null || lo == null) continue;
    final dd = _sq(la - v.lat) + _sq(lo - v.lon);
    if (dd < bestScore) {
      bestScore = dd;
      best = m;
    }
  }
  final f = await _json(Uri.parse(
      'https://api.ipma.pt/open-data/forecast/meteorology/cities/daily/'
      '${best!['globalIdLocal']}.json'));
  final list = f['data'] as List;
  final days = <WeatherDay>[];
  for (final e in list) {
    if (days.length >= 7) break;
    final m = e as Map<String, dynamic>;
    /* IPMA answers -9.0 when its probability stays silent: the
       negative answer keeps the bar of the day away */
    final prob = numOrText(m['precipitaProb']);
    days.add(WeatherDay(
        _ipmaToWmo[(numOrText(m['idWeatherType']) ?? -1).round()],
        (prob != null && prob >= 0) ? prob.round() : null,
        numOrText(m['tMin']),
        numOrText(m['tMax'])));
  }
  final d0 = list[0] as Map<String, dynamic>;
  return WeatherReading(
      _ipmaToWmo[(numOrText(d0['idWeatherType']) ?? -1).round()] ?? 3,
      ((numOrText(d0['tMin']) ?? 0) + (numOrText(d0['tMax']) ?? 0)) / 2,
      days);
}

/* prefectures of Japan: code, latitude, longitude */
const _jmaPrefectures = <List<double>>[
  [16, 43.06, 141.35],
  [20, 40.82, 140.75],
  [30, 39.70, 141.15],
  [40, 38.27, 140.87],
  [50, 39.72, 140.10],
  [60, 38.24, 140.36],
  [70, 37.75, 140.47],
  [80, 36.34, 140.45],
  [90, 36.57, 139.88],
  [100, 36.37, 139.06],
  [110, 35.86, 139.65],
  [120, 35.60, 140.12],
  [130, 35.69, 139.69],
  [140, 35.45, 139.64],
  [150, 37.02, 138.37],
  [160, 36.70, 137.21],
  [170, 36.59, 136.63],
  [180, 36.06, 136.22],
  [190, 35.66, 138.57],
  [200, 36.21, 138.17],
  [210, 35.39, 137.21],
  [220, 34.98, 138.38],
  [230, 35.18, 136.91],
  [240, 34.23, 136.52],
  [250, 35.00, 135.87],
  [260, 35.01, 135.77],
  [270, 34.69, 135.50],
  [280, 34.69, 135.18],
  [290, 34.01, 135.83],
  [300, 33.84, 135.53],
  [310, 35.29, 134.24],
  [320, 35.07, 132.90],
  [330, 34.66, 133.93],
  [340, 34.40, 132.46],
  [350, 34.19, 131.47],
  [360, 34.07, 134.56],
  [370, 34.34, 134.04],
  [380, 33.84, 132.77],
  [390, 33.56, 133.53],
  [400, 33.61, 130.42],
  [410, 33.25, 130.30],
  [420, 32.84, 129.73],
  [430, 32.79, 130.74],
  [440, 33.24, 131.61],
  [450, 32.32, 131.44],
  [460, 31.60, 130.56],
  [471, 26.21, 127.68],
];

int _jmaCode(int c) {
  if (c == 100 || c == 101 || c == 110) return 0;
  if (c == 102) return 2;
  if (c == 104) return 1;
  if (c >= 200 && c <= 206) return (c == 200 || c == 201) ? 2 : 3;
  if ((c >= 300 && c <= 320)) return 63;
  if (c == 400 ||
      c == 401 ||
      c == 402 ||
      c == 403 ||
      c == 405 ||
      c == 407 ||
      c == 409 ||
      c == 411 ||
      c == 413 ||
      c == 414 ||
      c == 416) {
    return 73;
  }
  if (c >= 500 && c <= 503) return 77;
  if (c == 600 ||
      c == 601 ||
      c == 602 ||
      c == 604 ||
      c == 607 ||
      c == 608 ||
      c == 609) {
    return 95;
  }
  return 3;
}

Future<WeatherReading> _loadJma(WeatherCity v) async {
  var best = _jmaPrefectures[0];
  var bestScore = 1e9;
  for (final p in _jmaPrefectures) {
    final dd = _sq(p[1] - v.lat) + _sq(p[2] - v.lon);
    if (dd < bestScore) {
      bestScore = dd;
      best = p;
    }
  }
  /* the area code of JMA counts six digits: two or three digits of
     the prefecture, the zeros fill the rest ( 16 > 160000, 471 >
     471000 ); the old padding wrote seven digits for the prefectures
     above 99 and their forecast failed silently */
  final code = best[0].round().toString().padRight(6, '0');
  final d = await _json(Uri.parse(
      'https://www.jma.go.jp/bosai/forecast/data/forecast/$code.json'));
  final ts = (_get(d, '0.timeSeries') as List?) ?? const [];
  final weatherCode = int.tryParse(
      '${_get(ts.isEmpty ? null : ts[0], 'areas.areas.0.weatherCodes.0') ?? _get(ts.isEmpty ? null : ts[0], 'areas.0.weatherCodes.0') ?? ''}');
  final timeSeries = ts.length > 2 ? ts[2] as Map<String, dynamic> : null;
  final defs = (timeSeries?['timeDefines'] as List?) ?? const [];
  /* the temperature series of a region sits flat in its areas, some
     forecast files nest them once more: the two paths answer */
  final zoneTemperatures =
      (_get(timeSeries, 'areas.areas.0.temps') as List?) ??
      (_get(timeSeries, 'areas.0.temps') as List?) ??
      const [];
  /* readings: 0 h gives the minimum of the day, 9 h the maximum
     ( Japan hours ) */
  final perDay = <String, Map<String, double>>{};
  for (var j = 0; j < defs.length && j < zoneTemperatures.length; j++) {
    final value = double.tryParse('${zoneTemperatures[j]}');
    if (value == null) continue;
    final def = defs[j] as String;
    final day = def.substring(0, 10);
    final hh = def.length > 12 ? int.tryParse(def.substring(11, 13)) : null;
    final e = perDay.putIfAbsent(day, () => <String, double>{});
    if (hh == 9) {
      e['max'] = value;
    } else if (hh == 0) {
      e['min'] = value;
    }
  }
  final japanNow = DateTime.now().toUtc().add(const Duration(hours: 9));
  final day1 = japanNow.toString().substring(0, 10);
  var tmin = perDay[day1]?['min'] ??
      (zoneTemperatures.length > 1
          ? double.tryParse('${zoneTemperatures[1]}') ?? 0
          : 0.0);
  var tmax = perDay[day1]?['max'] ??
      (zoneTemperatures.isNotEmpty
          ? double.tryParse('${zoneTemperatures[0]}') ?? 0
          : 0.0);
  /* the sky of the first days sits in the first series: the date of
     each code gives the day it belongs to */
  final codeByDay = <String, int>{};
  final codeDefs = (_get(ts.isEmpty ? null : ts[0], 'timeDefines') as List?) ??
      const [];
  final codeVals =
      (_get(ts.isEmpty ? null : ts[0], 'areas.areas.0.weatherCodes') as List?) ??
      (_get(ts.isEmpty ? null : ts[0], 'areas.0.weatherCodes') as List?) ??
          const [];
  for (var j = 0; j < codeDefs.length && j < codeVals.length; j++) {
    codeByDay[(codeDefs[j] as String).substring(0, 10)] =
        _jmaCode(int.tryParse('${codeVals[j]}') ?? -1);
  }
  /* every day of the temperature series, today first, seven at most */
  final dayKeys = perDay.keys.toList()..sort();
  final days = <WeatherDay>[];
  for (final k in dayKeys) {
    if (k.compareTo(day1) < 0 || days.length >= 7) continue;
    days.add(WeatherDay(
        codeByDay[k], null, perDay[k]?['min'], perDay[k]?['max']));  }
  /* day and night interpolation: estimate of the current temperature */
  final h = (DateTime.now().millisecondsSinceEpoch / 3600000 + 9) % 24;
  final f = h < 5
      ? 0.05
      : h < 9
          ? 0.30
          : h < 13
              ? 0.55
              : h < 17
                  ? 0.85
                  : h < 21
                      ? 0.65
                      : 0.35;
  final temp = tmin + (tmax - tmin) * f;
  return WeatherReading(_jmaCode(weatherCode ?? -1), temp, days);
}

const _nwsRules = <List<Object>>[
  ['thunderstorm', 95],
  ['hail', 96],
  ['freezing rain', 66],
  ['sleet', 77],
  ['snow', 73],
  ['rain showers', 80],
  ['showers', 81],
  ['drizzle', 51],
  ['rain', 63],
  ['fog', 45],
  ['haze', 45],
  ['smoke', 45],
  ['blowing snow', 71],
  ['sunny', 0],
  ['clear', 0],
  ['mostly sunny', 1],
  ['mostly clear', 1],
  ['partly sunny', 2],
  ['partly cloudy', 2],
  ['cloudy', 3],
];

int _nwsCode(String description) {
  final d = description.toLowerCase();
  for (final rule in _nwsRules) {
    if (d.contains(rule[0] as String)) return rule[1] as int;
  }
  return 3;
}

Future<WeatherReading> _loadNws(WeatherCity v) async {
  final p = await _json(Uri.parse(
      'https://api.weather.gov/points/${v.lat.toStringAsFixed(4)},${v.lon.toStringAsFixed(4)}'));
  var url = _get(p, 'properties.forecastHourly') as String?;
  if (url == null) throw const HttpException('nws');
  /* the hourly forecast of NWS reads in Fahrenheit by default, which
     used to skew the reading: the metric unit asks the API itself for
     the Celsius values, every source stays unified in °C */
  url += url.contains('?') ? '&units=si' : '?units=si';
  final f = await _json(Uri.parse(url));
  final periods = _get(f, 'properties.periods') as List;
  if (periods.isEmpty) throw const HttpException('nws');
  final first = periods.first as Map<String, dynamic>;
  /* min, max and sky per local date of the periods: the day keeps the
     description of its daytime half, seven days at most */
  final days = <String, Map<String, dynamic>>{};
  for (final e in periods) {
    final m = e as Map<String, dynamic>;
    final day = (m['startTime'] as String).substring(0, 10);
    final value = double.tryParse('${m['temperature']}') ?? 0;
    final g = days.putIfAbsent(day, () => {});
    if (g['min'] == null || value < g['min']) g['min'] = value;
    if (g['max'] == null || value > g['max']) g['max'] = value;
    if (g['sky'] == null || m['isDaytime'] == true) {
      g['sky'] = m['shortForecast'];
    }
    /* lot 237: the metric periods of the NWS answer the gust in
       km/h, the day keeps the strongest of its twelve-hour halves */
    final gust = double.tryParse('${m['windGust']}');
    if (gust != null && (g['gust'] == null || gust > g['gust'])) {
      g['gust'] = gust;
    }
  }
  final keys = days.keys.toList()..sort();
  if (keys.isEmpty) throw const HttpException('nws');
  final list = <WeatherDay>[];
  for (final k in keys) {
    if (list.length >= 7) break;
    final g = days[k]!;
    list.add(WeatherDay(_nwsCode('${g['sky'] ?? ''}'), null,
        g['min'] as double?, g['max'] as double?, g['gust'] as double?));
  }
  return WeatherReading(
      _nwsCode((first['shortForecast'] as String?) ?? ''),
      double.tryParse('${first['temperature']}') ?? 0,
      list);
}

const _bomToWmo = <String, int>{
  'clear': 0,
  'sunny': 0,
  'mostly_sunny': 1,
  'partly_cloudy': 2,
  'cloudy': 3,
  'fog': 45,
  'showers': 80,
  'shower': 80,
  'rain': 63,
  'snow': 73,
  'storm': 95,
  'thunderstorms': 95,
  'dust': 45,
  'hail': 96,
  'wind': 3,
  'frost': 71,
  'hot': 3,
  'cold': 3,
};

Future<WeatherReading> _loadBom(WeatherCity v) async {
  final s = await _json(Uri.parse(
      'https://api.weather.bom.gov.au/v1/locations?search=${Uri.encodeComponent(v.name)}'));
  final g = _get(s, 'data.0') as Map<String, dynamic>?;
  if (g == null) throw const HttpException('bom');
  final f = await _json(Uri.parse(
      'https://api.weather.bom.gov.au/v1/locations/${g['geohash']}/forecasts/daily'));
  final data = f['data'] as List;
  final days = <WeatherDay>[];
  for (final e in data) {
    if (days.length >= 7) break;
    final m = e as Map<String, dynamic>;
    days.add(WeatherDay(
        _bomToWmo[m['icon_descriptor'] as String? ?? ''],
        (_get(m, 'rain_chance.value') as num?)?.toInt(),
        (m['temp_min'] as num?)?.toDouble(),
        (m['temp_max'] as num?)?.toDouble()));
  }
  final d0 = _get(f, 'data.0') as Map<String, dynamic>;
  final temp = (_get(d0, 'now.temp_now') as num?)?.toDouble() ??
      (((d0['temp_min'] as num) + (d0['temp_max'] as num)) / 2);
  return WeatherReading(
      _bomToWmo[d0['icon_descriptor'] as String? ?? ''] ?? 3, temp, days);
}

const _hkoToWmo = <int, int>{
  50: 0,
  51: 1,
  52: 2,
  53: 80,
  54: 80,
  60: 3,
  61: 3,
  62: 61,
  63: 63,
  64: 65,
  65: 95,
  70: 0,
  71: 0,
  72: 0,
  73: 0,
  74: 0,
  75: 2,
  76: 1,
  77: 1,
  80: 3,
  81: 0,
  82: 2,
  83: 45,
  84: 45,
  85: 45,
  90: 0,
  91: 1,
  92: 2,
  93: 3,
};

Future<WeatherReading> _loadHko(WeatherCity v) async {
  const base = 'https://data.weather.gov.hk/weatherAPI/opendata/weather.php';
  final f = await _json(Uri.parse('$base?dataType=fnd&lang=en'));
  final wf = f['weatherForecast'] as List;
  final days = <WeatherDay>[];
  for (final e in wf) {
    if (days.length >= 7) break;
    final m = e as Map<String, dynamic>;
    days.add(WeatherDay(
        _hkoToWmo[int.tryParse('${m['ForecastIcon']}') ?? -1],
        null,
        (_get(m, 'forecastMintemp.value') as num?)?.toDouble(),
        (_get(m, 'forecastMaxtemp.value') as num?)?.toDouble()));
  }
  final d0 = _get(f, 'weatherForecast.0') as Map<String, dynamic>;
  var code = _hkoToWmo[int.tryParse('${d0['ForecastIcon']}') ?? -1] ?? 3;
  final r = await _json(Uri.parse('$base?dataType=rhrread&lang=en'));
  var temp = 0.0;
  final series = _get(r, 'temperature.data') as List?;
  for (final e in series ?? const []) {
    if ((e as Map<String, dynamic>)['place'] == 'Hong Kong Observatory') {
      temp = (e['value'] as num).toDouble();
    }
  }
  final min0 = (_get(d0, 'forecastMintemp.value') as num).toDouble();
  final max0 = (_get(d0, 'forecastMaxtemp.value') as num).toDouble();
  /* the temperature of the Observatory seat is missing: average of the
     extremes of the day */
  if (temp == 0.0) temp = (min0 + max0) / 2;
  /* icon of the current reading if available, otherwise the forecast one */
  final readingIcon = _hkoToWmo[((_get(r, 'icon.0') as num?) ?? -1).toInt()];
  if (readingIcon != null) code = readingIcon;
  return WeatherReading(code, temp, days);
}

/* what the loading returns: the reading and the name of the source
   that answered ( lot 278: always the requested one, the app never
   substitutes the organism of a city ) */
class WeatherAnswer {
  final WeatherReading reading;
  final String source;
  const WeatherAnswer(this.reading, this.source);
}

/* orchestrator ( lot 278 ): the organism of the city answers or
   the block says its silence, the app never substitutes one
   organism for another ( the ladder used to fall back on
   Open-Meteo then wttr.in when the requested source stayed
   silent ); the requested source keeps the second chance of the
   old days, the silence of a network is often transient */
Future<WeatherAnswer> loadWeather(WeatherCity v, String source) async {
  final loaders = <String, Future<WeatherReading> Function(WeatherCity)>{
    'meteofrance': (v2) => _loadOpenMeteo(v2, 'meteofrance'),
    'metno': _loadMetno,
    'ipma': _loadIpma,
    'jma': _loadJma,
    'nws': _loadNws,
    'bom': _loadBom,
    'hko': _loadHko,
    'wttr': _loadWttr,
  };
  /* meteofrance reads the model of Meteo France through the API of
     Open-Meteo, its channel and not a substitution; open-meteo
     answers its own general model */
  Future<WeatherReading> read() {
    if (source == 'open-meteo') return _loadOpenMeteo(v, 'forecast');
    final f = loaders[source];
    if (f == null) throw HttpException('meteo: $source');
    return f(v);
  }
  try {
    return WeatherAnswer(await read(), source);
  } catch (_) {
    /* one second chance, the same organism reads again */
    await Future<void>.delayed(const Duration(milliseconds: 800));
    return WeatherAnswer(await read(), source);
  }
}

/* lot 279: the accents of the city names fold to their plain
   letters, "Córdoba" answers a search typed without its accent */
const _cityFold = <String, String>{
  'À': 'a', 'Á': 'a', 'Â': 'a', 'Ã': 'a', 'Ä': 'a', 'Å': 'a',
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a',
  'Ă': 'a', 'ă': 'a',
  'Ç': 'c', 'ç': 'c',
  'È': 'e', 'É': 'e', 'Ê': 'e', 'Ë': 'e',
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e',
  'Ì': 'i', 'Í': 'i', 'Î': 'i', 'Ï': 'i', 'İ': 'i',
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i',
  'Ñ': 'n', 'ñ': 'n',
  'Ò': 'o', 'Ó': 'o', 'Ô': 'o', 'Õ': 'o', 'Ö': 'o', 'Ø': 'o',
  'Ō': 'o',
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ø': 'o',
  'ō': 'o',
  'Ù': 'u', 'Ú': 'u', 'Û': 'u', 'Ü': 'u',
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u',
  'Ý': 'y', 'ý': 'y', 'ÿ': 'y',
  'Ș': 's', 'ș': 's',
};

/* lot 279: the accents fold and the case flattens, the plain
   keyboard of a search answers the names of the list. Pure and
   tested */
String foldCityName(String s) {
  var out = '';
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    out += _cityFold[c] ?? c;
  }
  return out.toLowerCase();
}

/* lot 279: the search of a city answers from the embedded list of
   the world cities first ( the list of the world map, 496 cities
   with their country code, no network ), the prefix ranks before
   the name that carries the query inside. Pure and tested */
List<WeatherCity> localCitySearch(String q, {int limit = 8}) {
  final needle = foldCityName(q.trim());
  if (needle.isEmpty) return const [];
  final prefix = <WorldCity>[];
  final inside = <WorldCity>[];
  for (final c in worldCities) {
    final name = foldCityName(c.name);
    if (name.startsWith(needle)) {
      prefix.add(c);
    } else if (name.contains(needle)) {
      inside.add(c);
    }
  }
  return [
    for (final c in [...prefix, ...inside].take(limit))
      WeatherCity(c.name, c.cc, c.lat, c.lon)
  ];
}

/* the search of a city: the embedded list answers first ( no
   network, lot 279 ), the geocoding of Open-Meteo completes the
   small towns the list never held, the empty list when both stay
   silent */
Future<List<WeatherCity>> searchCity(String q) async {
  final local = localCitySearch(q);
  if (local.isNotEmpty) return local;
  try {
    final r = await netGate().get(
        'https://geocoding-api.open-meteo.com/v1/search?name=${Uri.encodeComponent(q)}&count=8&language=fr&format=json');
    final d = jsonDecode(utf8.decode(r.body)) as Map<String, dynamic>;
    final res = (d['results'] as List?) ?? const [];
    final found = <WeatherCity>[];
    for (final e in res) {
      final j = e as Map<String, dynamic>;
      found.add(WeatherCity(
          (j['name'] as String?) ?? '',
          j['country_code'] as String?,
          (j['latitude'] as num).toDouble(),
          (j['longitude'] as num).toDouble()));
    }
    return found;
  } catch (_) {
    return const [];
  }
}

/* ---------------- the screen ---------------- */

class WeatherScreen extends StatefulWidget {
  final Translator translator;
  const WeatherScreen(this.translator, {super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

/* every city reads in its own block, as the web page: the name, the
   sky and its temperature, the local clock, the sunrise and the
   sunset on the clock of the city, then the forecast of the day and
   the six days after it, every row with its probability of rain and
   its bar of extremes bounded on the week, and the source under it
   all. A long press of 1.5 s takes a block and drags it over another
   one to reorder the cities, the wheel of a block edits its city and
   its source. The settings button of the bar opens the floating box
   that adds and removes the cities. */
class _WeatherScreenState extends State<WeatherScreen> {
  List<WeatherCity>? _cities;
  final Map<String, WeatherReading> _readings = {};
  final Map<String, String> _errors = {};
  /* the source that actually answered for each city: the label of the
     block tells it, which is not always the requested one */
  final Map<String, String> _actual = {};
  /* utc offset of every city, in seconds: the sunrise and the sunset
     read on the clock of the city, not on the clock of the user */
  final Map<String, int> _offsets = {};
  String _unit = 'C'; /* the display reads in °C or in °F */
  bool _moon = false; /* the lunar block shows on demand */
  /* the amber threshold of the gust line, in km/h whatever the row
     says ( lot 237 ): zero keeps every reading amber */
  double _gustLimit = kGustLimitDefault;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) {
        setState(() {
          _unit = p.getString('meteo-unite') == 'F' ? 'F' : 'C';
          _moon = p.getBool('meteo-lune') ?? false;
          _gustLimit = double.tryParse(
                  p.getString('meteo-rafales-seuil') ?? '') ??
              kGustLimitDefault;
        });
      }
    });
    readCities().then((v) {
      if (mounted) {
        setState(() => _cities = v);
        _loadAll();
      }
    });
  }

  /* the choice of the unit persists, the readings stay stored in °C
     and convert at the display only */
  Future<void> _setUnit(String u) async {
    setState(() => _unit = u);
    final p = await SharedPreferences.getInstance();
    await p.setString('meteo-unite', u);
  }

  /* the lunar block stays optional, the wish persists */
  Future<void> _toggleMoon() async {
    setState(() => _moon = !_moon);
    final p = await SharedPreferences.getInstance();
    await p.setBool('meteo-lune', _moon);
  }

  /* the amber threshold of the gust line persists in km/h, whatever
     the unit of the row says ( lot 237 ) */
  Future<void> _setGustLimit(double limit) async {
    setState(() => _gustLimit = limit);
    final p = await SharedPreferences.getInstance();
    await p.setString('meteo-rafales-seuil', limit.toString());
  }

  double _disp(double c) => _unit == 'F' ? c * 9 / 5 + 32 : c;

  /* every city reads at once: the blocks sit side by side, each one
     keeps its spinner while its reading travels */
  void _loadAll() {
    for (final v in _cities ?? const <WeatherCity>[]) {
      _loadOffset(v);
      _loadOne(v);
    }
  }

  Future<void> _loadOne(WeatherCity v) async {
    if (_readings.containsKey(v.key()) || _errors.containsKey(v.key())) {
      return;
    }
    try {
      final r = await loadWeather(v, sourceOf(v));
      if (mounted) {
        setState(() {
          _readings[v.key()] = r.reading;
          _actual[v.key()] = r.source;
        });
      }
    } catch (e) {
      if (mounted) {
        /* the reason travels with the translated message: the text
           is selectable, the user can copy and paste it as it is */
        setState(() =>
            _errors[v.key()] = '${widget.translator('meteo-erreur')} ($e)');
      }
    }
  }

  /* the settings box hands its list back: the stale readings of the
     cities that left disappear, the new ones read at once */
  void _applyCities(List<WeatherCity> cities) {
    setState(() {
      _cities = cities;
      final keys = {for (final c in cities) c.key()};
      _readings.removeWhere((k, _) => !keys.contains(k));
      _errors.removeWhere((k, _) => !keys.contains(k));
      _actual.removeWhere((k, _) => !keys.contains(k));
    });
    _loadAll();
  }

  /* the edit box hands the block back: it keeps its rank, its stale
     reading leaves and the new one reads at once */
  void _applyCity(WeatherCity oldV, WeatherCity newV) {
    setState(() {
      final i = _cities!.indexWhere((c) => c.key() == oldV.key());
      if (i >= 0) _cities![i] = newV;
      if (oldV.key() != newV.key() || oldV.source != newV.source) {
        _readings.remove(oldV.key());
        _errors.remove(oldV.key());
        _actual.remove(oldV.key());
      }
    });
    writeCities(_cities!);
    _loadAll();
  }

  /* the long press lands a block before another one: the dragged city
     slides to the rank of the target, the list persists */
  void _moveCity(WeatherCity src, WeatherCity target) {
    if (src.key() == target.key()) return;
    setState(() {
      _cities!.removeWhere((c) => c.key() == src.key());
      var i = _cities!.indexWhere((c) => c.key() == target.key());
      if (i < 0) i = _cities!.length;
      _cities!.insert(i, src);
    });
    writeCities(_cities!);
  }

  Future<void> _manageCities() async {
    await showFloatingBox<void>(
        context: context,
        builder: (context) => _CitiesBox(
            _cities ?? const [], _applyCities, widget.translator,
            gustLimit: _gustLimit, unit: _unit, onGustLimit: _setGustLimit));
  }

  Future<void> _editBlock(WeatherCity v) async {
    await showFloatingBox<void>(
        context: context,
        builder: (context) => _EditBox(v, _applyCity, widget.translator));
  }

  /* the utc offset of the city, from Open-Meteo with timezone=auto:
     the national sources keep their own clock, this small request
     knows every zone of the world and caches itself per city */
  Future<void> _loadOffset(WeatherCity v) async {
    if (_offsets.containsKey(v.key())) return;
    try {
      final d = await _json(Uri.parse(
          'https://api.open-meteo.com/v1/'
          'forecast?latitude=${v.lat}'
          '&longitude=${v.lon}'
          '&current=temperature_2m&timezone=auto'));
      final o = _get(d, 'utc_offset_seconds');
      if (o is num && mounted) {
        setState(() => _offsets[v.key()] = o.toInt());
      }
    } catch (_) {
      /* without the offset the times read on the clock of the user,
         like before */
    }
  }

  /* the wall clock of the city: a utc instant shifted by its offset */
  DateTime _cityNow(WeatherCity v) =>
      DateTime.now().toUtc().add(Duration(seconds: _offsets[v.key()] ?? 0));

  /* the local clock, the sunrise and the sunset of the city, on one
     line: the times read on the clock of the place */
  String _clockSun(WeatherCity v) {
    final off = Duration(seconds: _offsets[v.key()] ?? 0);
    /* the day of the city, not the day of the user: at the antipodes
       the sun rises on the other date */
    final sr = sunriseSunset(v.lat, v.lon, _cityNow(v));
    String time(DateTime? d) => d == null
        ? '—'
        : d.toUtc().add(off).toString().substring(11, 16);
    final clock = _cityNow(v).toString().substring(11, 16);
    return '$clock  ↑ ${time(sr[0])}  ↓ ${time(sr[1])}';
  }

  /* the short names of the week in the language of the app */
  List<String> _dayNames() {
    const names = <String, List<String>>{
      'fr': ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'],
      'en': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
      'es': ['lun.', 'mar.', 'mié.', 'jue.', 'vie.', 'sáb.', 'dom.'],
      'pt': ['seg.', 'ter.', 'qua.', 'qui.', 'sex.', 'sáb.', 'dom.'],
      'it': ['lun.', 'mar.', 'mer.', 'gio.', 'ven.', 'sab.', 'dom.'],
      'de': ['Mo.', 'Di.', 'Mi.', 'Do.', 'Fr.', 'Sa.', 'So.'],
    };
    return names[widget.translator.language] ?? names['fr']!;
  }

  /* the probability of rain reads in steps of ten percent, the weak
     chances stay silent */
  String _rain(WeatherDay d) {
    if (d.rain == null) return '';
    final r = (d.rain! / 10).round() * 10;
    return r <= 0 ? '' : '$r%';
  }

  /* the bar of the extremes of a day: bounded on the week, the left
     end sits at the minimum, the right end at the maximum, the rest
     of the track stays empty; the gradient climbs one degree at a
     time ( 5 to 10 walks 5-6, 6-7, 7-8, 8-9, 9-10 ), each stop
     wears the colour of its own degree of the ladder, the eye reads
     the warmth of every segment like the services do */
  Widget _bar(WeatherDay d, double lo, double hi) {
    if (d.min == null || d.max == null || hi <= lo) {
      return const SizedBox(height: 6);
    }
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      double at(double x) => ((x - lo) / (hi - lo)).clamp(0.0, 1.0) * w;
      final left = at(d.min!);
      final right = at(d.max!);
      /* the stops of the one-degree ladder: a stop at every whole
         degree between the two extremes, the colour of that degree */
      final colors = <Color>[tempColor(d.min!)];
      final stops = <double>[0.0];
      final from = d.min!.ceilToDouble();
      for (var k = from; k < d.max!; k++) {
        final f = (k - d.min!) / (d.max! - d.min!);
        if (f > 0 && f < 1) {
          colors.add(tempColor(k));
          stops.add(f);
        }
      }
      colors.add(tempColor(d.max!));
      stops.add(1.0);
      return Container(
        height: 6,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onSurface.withOpacity(.10),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Stack(children: [
          Positioned(
            top: 0,
            bottom: 0,
            left: left,
            width: math.max(3.0, right - left),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: colors, stops: stops),
                borderRadius: const BorderRadius.all(Radius.circular(3)),
              ),
            ),
          ),
        ]),
      );
    });
  }

  /* the name of a weather code in the language of the interface,
     the French text of the table as the fallback: the hover of a sky
     icon reads it ( brouillard, ciel dégagé, bruine... ) */
  String _skyLabel(int? code) {
    if (code == null) return '';
    final t = widget.translator;
    return _wmo.containsKey(code) ? t('wmo-$code') : wmoLabel(code);
  }

  /* one day of the forecast: the date, the sky, the probability of
     rain, the extremes and their bar; the rows keep the same columns
     from one block to the next, the numbers stay right aligned; the
     day without a forecast grows a tip that follows the mouse */
  Widget _dayRow(WeatherCity v, int i, List<double> bounds) {
    final t = widget.translator;
    final reading = _readings[v.key()]!;
    final d = reading.days[i];
    final now = _cityNow(v);
    final date = DateTime(now.year, now.month, now.day)
        .add(Duration(days: i));
    final label = i == 0
        ? t('meteo-auj')
        : '${_dayNames()[date.weekday - 1]} ${date.day}';
    /* the sky of the today row keeps the worst of the hours left in
       the day, the days that follow keep their own */
    final sky = i == 0
        ? (reading.restOfDay ?? d.code)
        : d.code;
    Widget row = SizedBox(
      height: 22,
      child: Row(children: [
        SizedBox(
            width: 48,
            child: Text(label,
                style: TextStyle(
                    fontSize: i == 0 ? 12.5 : 12,
                    fontWeight: i == 0 ? FontWeight.w600 : null))),
        SizedBox(
            width: 24,
            child: sky == null
                ? null
                : /* the SVG icon of the sky, the hover tells the
                   name of the weather ( brouillard, ciel dégagé,
                   bruine... ), the badge of the circle only crowded
                   the row */
                    Tooltip(
                  message: _skyLabel(sky),
                  child: SvgPicture.asset(wmoAsset(sky),
                      width: 18, height: 18),
                )),
        SizedBox(
            width: 34,
            child: Text(_rain(d),
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontSize: kFsCaption,
                    color: Theme.of(context).hintColor))),
        /* the temperatures align on the 000° layout: a fixed column
           each, the digits flush right without the useless zeros,
           the degree sign welded to the number */
        SizedBox(
            width: 32,
            child: Text(
                d.min == null ? '—' : formatTemp(_disp(d.min!)),
                textAlign: TextAlign.right,
                style: numeralStyle(fontSize: kFsLabel))),
        const SizedBox(width: 6),
        Expanded(child: _bar(d, bounds[0], bounds[1])),
        const SizedBox(width: 6),
        SizedBox(
            width: 32,
            child: Text(
                d.max == null ? '—' : formatTemp(_disp(d.max!)),
                textAlign: TextAlign.right,
                style: numeralStyle(fontSize: kFsLabel))),
      ]),
    );
    if (d.code == null) {
      /* the forecast of the day misses: the row keeps its place,
         the standard Tooltip of the framework tells the reason
         next to the mouse. lot 206vingtsixier: the hand placed
         overlay of the lot 188 is gone, it read the pointer in
         the coordinates of the screen and drew its card in the
         coordinates of the page, the tip floated far from the
         row it explained */
      row = Tooltip(message: t('meteo-indispo'), child: row);
    }
    return row;
  }

  /* one block of one city: its reading, or the reason it lacks one */
  Widget _block(WeatherCity v) {
    final t = widget.translator;
    final reading = _readings[v.key()];
    final err = _errors[v.key()];
    /* the sun icons of the codes read wrong at night: the sunrise and
       the sunset of the city say if it is dark there, the clear and
       the mainly clear skies show the moon then; the rise and the
       set answer in utc, the clock that compares stays the real one */
    final srss = sunriseSunset(v.lat, v.lon, _cityNow(v));
    final nowUtc = DateTime.now().toUtc();
    final night = srss[0] == null ||
        srss[1] == null ||
        nowUtc.isBefore(srss[0]!) ||
        nowUtc.isAfter(srss[1]!);
    final icon = reading == null
        ? null
        : (night && reading.code <= 1
            ? 'assets/icon/meteo/moon.svg'
            : wmoAsset(reading.code));
    /* the label of the code lives in the glossary, the French text of
       the table stays the fallback */
    final label = reading == null
        ? ''
        : (_wmo.containsKey(reading.code)
            ? t('wmo-${reading.code}')
            : wmoLabel(reading.code));
    final bounds = weekBounds(reading?.days ?? const []);
    /* the strongest gust of today, when the source answers one */
    final gust = (reading?.days.isNotEmpty ?? false)
        ? reading!.days.first.gust
        : null;
    final amber = gust != null && gustAmber(gust, _gustLimit);
    /* lot 260: the name of a source that never answers gusts (
       whatever the day ) explains itself at its name, the note of
       the map bubble follows the mouse; a source that does answer
       gusts keeps its plain line, even when the day reads zero */
    final code = _actual[v.key()] ?? sourceOf(v);
    final source = Text(
        '${t('source')} : ${sourceLabel(t, code)}',
        style: const TextStyle(fontSize: kFsCaption, color: Colors.grey));
    final sansGust = reading != null &&
        reading.days.isNotEmpty &&
        gustlessSources.contains(code);
    /* lot 260: Météo France answers over a short horizon, the
       bubble adds the number of its days under the first line */
    final String? horizon = code == 'meteofrance' && reading != null
        ? t('meteo-rafales-jours')
            .replaceAll('{x}', '${reading.days.length}')
        : null;
    return SizedBox(
      width: 312,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onSurface.withOpacity(.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Text(v.name,
                  style: const TextStyle(
                      fontSize: kFsSubhead, fontWeight: FontWeight.w600)),
              const Spacer(),
              IconButton(
                tooltip: t('meteo-parametres'),
                icon: const Icon(Icons.settings, size: 16),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                    minWidth: 28, minHeight: 28),
                onPressed: () => _editBlock(v),
              ),
            ]),
            const SizedBox(height: 6),
            if (reading == null && err == null)
              const Padding(
                  padding: EdgeInsets.all(10),
                  child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2)))
            else if (err != null)
              SelectableText(err,
                  style: const TextStyle(color: Colors.red, fontSize: kFsLabel))
            else ...[
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                /* the SVG icon of the sky, the hover tells the
                   name of the weather; the circle of the badge went
                   away, the icon speaks alone */
                SizedBox(
                  width: 40,
                  height: 40,
                  child: Align(
                    alignment: Alignment.center,
                    child: Tooltip(
                      message: label,
                      child: SvgPicture.asset(icon!,
                          width: 30, height: 30),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                    formatTemp(_disp(reading!.temp), unit: _unit),
                    style: numeralStyle(
                        fontSize: kFsScreenTitle, fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 2),
              Text(label, style: const TextStyle(fontSize: kFsBody)),
              Text(_clockSun(v),
                  style: TextStyle(
                      fontSize: kFsLabel, color: Theme.of(context).hintColor)),
              /* the gusts of the day read under the clock of the city
                 ( lot 237 ); lot 260: below the chosen threshold the
                 line hides but its room stays ( Visibility keeps the
                 size ), every city block keeps the same height, even
                 when a source answers no gust at all ( the empty line
                 of the same style reserves the same room ) */
              Visibility(
                visible: amber,
                maintainSize: true,
                maintainState: true,
                /* lot 265: a kept size asks its kept animation ( the
                   assert of the sdk fires without it, the weather
                   screen died at its first render since the lot
                   260, the debug build painted the broken
                   IndexedStack instead of the cities ), the plain
                   text of the line never animates, the flag only
                   honors the contract */
                maintainAnimation: true,
                child: gust != null
                    ? Text(
                        '${t('meteo-rafales')} : ${formatGust(gust, _unit)}',
                        style: TextStyle(
                            fontSize: kFsLabel,
                            fontWeight: amber ? FontWeight.w600 : null,
                            color: amber
                                ? const Color(0xFFF59E0B)
                                : Theme.of(context).hintColor))
                    : const Text('',
                        style: TextStyle(fontSize: kFsLabel)),
              ),
              const Divider(height: 16, thickness: .5),
              for (var i = 0; i < reading.days.length; i++)
                _dayRow(v, i, bounds),
              const SizedBox(height: 8),
              /* lot 260: only the names of the sources that never
                 answer gusts carry the bubble, a source that
                 answers them keeps its plain line even at zero */
              sansGust
                  ? _HoverBubble(
                      message: t('meteo-rafales-source'),
                      second: horizon,
                      child: source)
                  : source,
            ],
          ],
        ),
      ),
    );
  }

  /* the lunar block: the phase answers the whole Earth at once,
     one card travels with the cities; the icon reads in the north
     convention, the share of the lit face follows the cosine */
  Widget _moonBlock() {
    final t = widget.translator;
    final now = DateTime.now().toUtc();
    final i = moonIndex(now);
    final pct = (moonLit(now) * 100).round();
    return SizedBox(
      width: 312,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onSurface.withOpacity(.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t('phase-lunaire'),
                style: const TextStyle(
                    fontSize: kFsSubhead, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              SizedBox(
                width: 40,
                height: 40,
                child: Align(
                  alignment: Alignment.center,
                  child: Tooltip(
                    message: t(_moonLabels[i]),
                    child: SvgPicture.asset(
                        'assets/icon/meteo/${_moonIcons[i]}.svg',
                        width: 30,
                        height: 30),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(t(_moonLabels[i]),
                  style: const TextStyle(
                      fontSize: kFsBody, fontWeight: FontWeight.w600)),
            ]),
            const SizedBox(height: 2),
            Text('${t('lune-eclairee')} : $pct %',
                style: TextStyle(
                    fontSize: kFsLabel,
                    color: Theme.of(context).hintColor)),
          ],
        ),
      ),
    );
  }

  /* the block and its travels: a press of 1.5 s takes it, the drag
     carries a copy lifted by a shadow and a fifth of a turn scale,
     the place it leaves stays faded, the block under the pointer
     shows the dashed outline of the target, the drop lands the city
     before it */
  Widget _draggable(WeatherCity v) {
    return LongPressDraggable<WeatherCity>(
      delay: const Duration(milliseconds: 1500),
      data: v,
      feedback: Transform.scale(
        scale: 1.05,
        child: Transform.rotate(
          angle: -0.02,
          child: Container(
            decoration: const BoxDecoration(
              boxShadow: [
                BoxShadow(
                    color: Color(0x66000000),
                    offset: Offset(0, 12),
                    blurRadius: 24),
              ],
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
            child: _block(v),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: .35, child: _block(v)),
      child: DragTarget<WeatherCity>(
        onWillAccept: (c) => c != null && c.key() != v.key(),
        onAccept: (c) => _moveCity(c, v),
        builder: (context, candidate, _) {
          final over = candidate.isNotEmpty;
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: over
                  ? Border.all(color: const Color(0xccffd25e), width: 1.5)
                  : Border.all(color: Colors.transparent, width: 1.5),
            ),
            child: _block(v),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    if (_cities == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final screen = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(t('meteo'),
            style:
                const TextStyle(fontSize: kFsHeading, fontWeight: FontWeight.w600)),
        const Spacer(),
        Text(t('unite'), style: const TextStyle(fontSize: kFsBody)),
        const SizedBox(width: 8),
        ChoiceChip(
          label: const Text('°C'),
          selected: _unit == 'C',
          onSelected: (_) => _setUnit('C'),
        ),
        const SizedBox(width: 8),
        ChoiceChip(
          label: const Text('°F'),
          selected: _unit == 'F',
          onSelected: (_) => _setUnit('F'),
        ),
        const SizedBox(width: 10),
        /* the moon button adds or removes the lunar block: full when
           the block sits, new without it */
        IconButton(
            tooltip: t('phase-lunaire'),
            icon: SvgPicture.asset(
                'assets/icon/meteo/${_moon ? 'moon-full' : 'moon-new'}.svg',
                width: 18,
                height: 18),
            onPressed: _toggleMoon),
        /* the settings button opens the box of the cities: the list
           with its delete buttons, the search of the geocoding */
        IconButton(
            tooltip: t('meteo-reglages'),
            icon: const Icon(Icons.settings),
            onPressed: _manageCities),
      ]),
      const SizedBox(height: 12),
      Expanded(
        child: SingleChildScrollView(
          /* the right padding keeps the scrollbar of the desktop
             clear of the blocks: the thumb rides over the margin */
          padding: const EdgeInsets.only(right: 12),
          child: _cities!.isEmpty
              ? Padding(
                  padding: const EdgeInsets.only(top: 30),
                  child: Center(
                      child: Text(t('meteo-chercher'),
                          style: const TextStyle(
                              fontStyle: FontStyle.italic,
                              fontSize: kFsBody,
                              color: Colors.grey))),
                )
              : Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                  if (_moon) _moonBlock(),
                  for (final v in _cities!) _draggable(v),
                ],
                ),
        ),
      ),
    ]);
    return screen;
  }
}

/* the picker of the source of a city: the checkbox of the default
   organism on top, the list of the sources under it grouped by
   family, public organisms first, private aggregators after; the
   checked box freezes the list on the national organism and greys
   it out, unchecking gives the choice back */
class _SourcePicker extends StatefulWidget {
  final Translator translator;
  final String? country; /* the country of the city to serve */
  final String? source; /* the current choice, null by default */
  final void Function(String?) onChanged;
  const _SourcePicker(
      {required this.translator,
      required this.country,
      required this.source,
      required this.onChanged});

  @override
  State<_SourcePicker> createState() => _SourcePickerState();
}

class _SourcePickerState extends State<_SourcePicker> {
  late bool _default = widget.source == null;
  late String _choice = widget.source ?? nationalSource(widget.country);

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    DropdownMenuItem<String> item(String s) => DropdownMenuItem(
        value: s, child: Text(sourceLabel(t, s), overflow: TextOverflow.ellipsis));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(t('meteo-defaut'), style: const TextStyle(fontSize: kFsBody)),
        value: _default,
        onChanged: (b) {
          setState(() => _default = b ?? true);
          if (_default) {
            _choice = nationalSource(widget.country);
            widget.onChanged(null);
          } else {
            widget.onChanged(_choice);
          }
        },
      ),
      IgnorePointer(
        ignoring: _default,
        child: Opacity(
          opacity: _default ? .45 : 1,
          child: DropdownButtonFormField<String>(
            value: _choice,
            isExpanded: true,
            decoration: InputDecoration(
                labelText: t('source'), isDense: true, border: const OutlineInputBorder()),
            items: [
              DropdownMenuItem(
                  enabled: false,
                  child: Text(t('meteo-public'),
                      style: const TextStyle(
                          fontSize: kFsLabel,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey))),
              for (final s in publicSources) item(s),
              DropdownMenuItem(
                  enabled: false,
                  child: Text(t('meteo-prive'),
                      style: const TextStyle(
                          fontSize: kFsLabel,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey))),
              for (final s in privateSources) item(s),
            ],
            onChanged: _default
                ? null
                : (s) {
                    if (s == null) return;
                    setState(() => _choice = s);
                    widget.onChanged(s);
                  },
          ),
        ),
      ),
    ]);
  }
}

/* the edit box of a block: the search replaces the city, the picker
   of the source sits under it, the save hands the new city back with
   its rank kept */
class _EditBox extends StatefulWidget {
  final WeatherCity city;
  final void Function(WeatherCity, WeatherCity) onSaved;
  final Translator translator;
  const _EditBox(this.city, this.onSaved, this.translator);

  @override
  State<_EditBox> createState() => _EditBoxState();
}

class _EditBoxState extends State<_EditBox> {
  final _search = TextEditingController();
  WeatherCity _city = const WeatherCity('', null, 0, 0);
  List<WeatherCity>? _suggestions;
  String? _source;

  @override
  void initState() {
    super.initState();
    _city = widget.city;
    _source = widget.city.source;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _searchCity(String q) async {
    if (q.trim().length < 2) return;
    final found = await searchCity(q.trim());
    if (mounted) setState(() => _suggestions = found);
  }

  void _pick(WeatherCity s) {
    setState(() {
      /* the new city keeps the source of the block, the country
         changes with it */
      _city = WeatherCity(s.name, s.country, s.lat, s.lon, _source);
      _suggestions = null;
      _search.clear();
    });
  }

  void _save() {
    Navigator.pop(context);
    widget.onSaved(
        widget.city,
        WeatherCity(
            _city.name, _city.country, _city.lat, _city.lon, _source));
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    return SafeArea(
        child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t('meteo-parametres'),
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('${t('meteo-ville')} : ${_city.name}',
                style: const TextStyle(fontSize: kFsBody)),
            const SizedBox(height: 8),
            TextField(
              controller: _search,
              decoration: InputDecoration(
                labelText: t('meteo-chercher'),
                isDense: true,
                suffixIcon: IconButton(
                    tooltip: t('meteo-chercher'),
                    icon: const Icon(Icons.search),
                    onPressed: () => _searchCity(_search.text)),
              ),
              onSubmitted: _searchCity,
            ),
            if (_suggestions != null && _suggestions!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final s in _suggestions!)
                    ActionChip(
                        label: Text('${s.name} (${s.country ?? '?'})'),
                        onPressed: () => _pick(s)),
                ],
              ),
            ],
            const SizedBox(height: 8),
            _SourcePicker(
                translator: widget.translator,
                country: _city.country,
                source: _source,
                onChanged: (s) => _source = s),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(t('annuler'))),
              FilledButton(onPressed: _save, child: Text(t('enregistrer'))),
            ]),
          ]),
    ));
  }
}

/* the settings box of the cities: the list with a delete button per
   line, the geocoding search under it, the picker of the source for
   the cities that join; every change lands in the settings of the
   app and in the screen at once */
class _CitiesBox extends StatefulWidget {
  final List<WeatherCity> cities;
  final void Function(List<WeatherCity>) onChanged;
  final Translator translator;
  /* lot 237: the amber threshold of the gust line travels both
     ways, the box edits it in the unit of the row, the screen keeps
     the canonical value in km/h */
  final double gustLimit;
  final String unit;
  final void Function(double) onGustLimit;
  const _CitiesBox(this.cities, this.onChanged, this.translator,
      {required this.gustLimit,
       required this.unit,
       required this.onGustLimit});

  @override
  State<_CitiesBox> createState() => _CitiesBoxState();
}

class _CitiesBoxState extends State<_CitiesBox> {
  final _search = TextEditingController();
  final List<WeatherCity> _cities = [];
  List<WeatherCity>? _suggestions;
  String? _source; /* the source of the cities that join, null by default */
  /* the threshold of the gust line reads in the unit of the row
     ( lot 237 ) */
  late final TextEditingController _gust = TextEditingController(
      text: widget.unit == 'F'
          ? '${gustMph(widget.gustLimit).round()}'
          : '${widget.gustLimit.round()}');

  @override
  void initState() {
    super.initState();
    _cities.addAll(widget.cities);
  }

  /* the search controller leaves with its box, without this the
     overlay kept a listener alive after the navigation */
  @override
  void dispose() {
    _search.dispose();
    _gust.dispose();
    super.dispose();
  }

  /* every change writes the whole list: the settings of the app and
     the screen read the same cities */
  void _commit() {
    writeCities(_cities);
    widget.onChanged(List.of(_cities));
  }

  Future<void> _searchCity(String q) async {
    if (q.trim().length < 2) return;
    final found = await searchCity(q.trim());
    if (mounted) setState(() => _suggestions = found);
  }

  void _add(WeatherCity v) {
    setState(() {
      _cities.add(WeatherCity(v.name, v.country, v.lat, v.lon, _source));
      _suggestions = null;
      _search.clear();
    });
    _commit();
  }

  void _remove(int i) {
    setState(() => _cities.removeAt(i));
    _commit();
  }

  /* the threshold stores in km/h whatever the unit of the row
     says: the field converts before it hands the value over */
  void _saveGustLimit(String q) {
    final value = double.tryParse(q.trim().replaceAll(',', '.'));
    if (value == null || value < 0) return;
    widget.onGustLimit(widget.unit == 'F' ? value * 1.609344 : value);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    return SafeArea(
        child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t('meteo-villes'),
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Flexible(
                child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.only(right: 6),
                    children: [
                  for (var i = 0; i < _cities.length; i++)
                    ListTile(
                      dense: true,
                      title: Text(_cities[i].name),
                      subtitle: Text(
                          '${_cities[i].country ?? '—'} · '
                          '${sourceLabel(t, sourceOf(_cities[i]))}',
                          style: const TextStyle(fontSize: kFsCaption)),
                      trailing: IconButton(
                          tooltip: t('supprimer'),
                          icon: const Icon(Icons.delete_outline, size: 20),
                          onPressed: () => _remove(i)),
                    ),
                ])),
            const SizedBox(height: 8),
            TextField(
              controller: _search,
              decoration: InputDecoration(
                labelText: t('meteo-chercher'),
                isDense: true,
                suffixIcon: IconButton(
                    tooltip: t('meteo-chercher'),
                    icon: const Icon(Icons.search),
                    onPressed: () => _searchCity(_search.text)),
              ),
              onSubmitted: _searchCity,
            ),
            if (_suggestions != null && _suggestions!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final s in _suggestions!)
                    ActionChip(
                        label: Text('${s.name} (${s.country ?? '?'})'),
                        onPressed: () => _add(s)),
                ],
              ),
            ],
            const SizedBox(height: 8),
            _SourcePicker(
                translator: widget.translator,
                country: null,
                source: _source,
                onChanged: (s) => setState(() => _source = s)),
            const SizedBox(height: 12),
            /* the amber threshold of the gust line ( lot 237 ): the
               field reads in the unit of the temperature row, zero
               keeps the line amber at every reading */
            TextField(
              controller: _gust,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                  labelText: t('meteo-rafales-seuil'),
                  suffixText: widget.unit == 'F' ? 'mph' : 'km/h',
                  helperText: t('meteo-rafales-aide'),
                  isDense: true),
              onSubmitted: _saveGustLimit,
            ),
          ]),
    ));
  }
}

/* lot 260: the infobulle of the app, the pattern of the map bubble
   ( geo_maps ) walks here for the sources without gusts: the note
   follows the mouse above the pointer, rebuilds at every move
   instead of blinking and closes when the pointer leaves the child.
   The colours, the radius and the shadow stay those of the maps,
   one infobulle for the whole application; the Material wraps the
   text, without it the overlay falls back on its default style and
   underlines the note twice in yellow. */
/* lot 260: the text of the bubble, both lines answer the same style */
TextStyle _bubbleStyle(BuildContext ctx) => TextStyle(
    fontSize: 13,
    color: Theme.of(ctx).brightness == Brightness.dark
        ? const Color(0xff212529)
        : const Color(0xfff1f3f5));

class _HoverBubble extends StatefulWidget {
  final String message;
  /* lot 260: the sources with a short horizon add their number of
     days under the first line */
  final String? second;
  final Widget child;
  const _HoverBubble(
      {required this.message, required this.child, this.second});

  @override
  State<_HoverBubble> createState() => _HoverBubbleState();
}

class _HoverBubbleState extends State<_HoverBubble> {
  OverlayEntry? _note;
  Offset _at = Offset.zero;

  @override
  void dispose() {
    _hide();
    super.dispose();
  }

  void _hide() {
    /* the field empties before the removal: the exit of the mouse
       and the dispose can both pass here, an entry removed twice
       crashed the overlay ( the lesson of the maps ) */
    final n = _note;
    _note = null;
    n?.remove();
  }

  /* the entry rebuilds at every move of the mouse, the bubble slides
     instead of blinking */
  void _show(Offset global) {
    if (!mounted) return;
    final overlay = Overlay.of(context);
    final box = overlay.context.findRenderObject() as RenderBox;
    _at = box.globalToLocal(global);
    if (_note == null) {
      _note = OverlayEntry(
          builder: (ctx) => Positioned(
                left: _at.dx,
                top: _at.dy,
                child: FractionalTranslation(
                  translation: const Offset(-0.5, -1.2),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Theme.of(ctx).brightness == Brightness.dark
                            ? const Color(0xfff1f3f5)
                            : const Color(0xff212529),
                        borderRadius: BorderRadius.circular(6),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 6,
                              offset: Offset(0, 2)),
                        ],
                      ),
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.message,
                                style: _bubbleStyle(ctx)),
                            if (widget.second != null)
                              Text(widget.second!,
                                  style: _bubbleStyle(ctx)),
                          ]),
                    ),
                  ),
                ),
              ));
      overlay.insert(_note!);
    } else {
      _note!.markNeedsBuild();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onHover: (e) => _show(e.position),
      onExit: (_) => _hide(),
      child: widget.child,
    );
  }
}
