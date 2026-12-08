/* The Equal Earth projection of the web ( js/monde/carte-monde.js ):
   the same coefficients, the same Newton inversion; plus the subsolar
   point and the night polygon for the world map day-night shading.
   SPDX-License-Identifier: MIT. */
import 'dart:math' as math;
import 'dart:ui' show Offset;

const _rad = math.pi / 180.0;
const _eeA1 = 1.340264, _eeA2 = -0.081106, _eeA3 = 0.000893, _eeA4 = 0.003796;
const _eeM = 0.8660254037844386; // sqrt(3) / 2

double _eeCoef(double th) =>
    1 /
    (_eeM *
        (_eeA1 +
            3 * _eeA2 * th * th +
            math.pow(th, 6) * (7 * _eeA3 + 9 * _eeA4 * th * th)));

double _eeLat(double th) =>
    th *
        (_eeA1 + _eeA2 * th * th + math.pow(th, 6) * (_eeA3 + _eeA4 * th * th));

final double eeXmax = math.pi * _eeCoef(0);
final double eeYmax = _eeLat(math.pi / 3);

/* latitude and longitude in degrees to the normalized plane [-1..1] */
Offset ee(double lat, double lon) {
  final th = math.asin(_eeM * math.sin(lat * _rad));
  return Offset(
      lon * _rad * math.cos(th) * _eeCoef(th) / eeXmax, _eeLat(th) / eeYmax);
}

/* normalized plane to latitude and longitude in degrees ( Newton, like
   d3-geo ) */
List<double> eeInv(double nx, double ny) {
  var l = ny * eeYmax / _eeA1, l2 = l * l, l6 = l2 * l2 * l2, dl = 0.0;
  for (var i = 0; i < 12; i++) {
    final fy =
        l * (_eeA1 + _eeA2 * l2 + l6 * (_eeA3 + _eeA4 * l2)) - ny * eeYmax;
    final fpy = _eeA1 + 3 * _eeA2 * l2 + l6 * (7 * _eeA3 + 9 * _eeA4 * l2);
    dl = fy / fpy;
    l -= dl;
    l2 = l * l;
    l6 = l2 * l2 * l2;
    if (dl.abs() < 1e-12) break;
  }
  final lon = _eeM *
      nx *
      eeXmax *
      (_eeA1 + 3 * _eeA2 * l2 + l6 * (7 * _eeA3 + 9 * _eeA4 * l2)) /
      math.cos(l) /
      _rad;
  final lat = math.asin(math.sin(l) / _eeM) / _rad;
  return [lon, lat];
}

/* aspect ratio of the Equal Earth plane: 2.0546 to 1 */
const double eeAspect = 2.0546;

/* ---------------- subsolar point ( NOAA declination + equation of time ) ---------------- */

class SubsolarPoint {
  final double lat, lon;
  const SubsolarPoint(this.lat, this.lon);
}

SubsolarPoint subsolarPoint(DateTime utc) {
  final ms = utc.millisecondsSinceEpoch.toDouble();
  final jc = (ms / 86400000 + 2440587.5 - 2451545) / 36525;
  final meanLon = (280.46646 + jc * (36000.76983 + 0.0003032 * jc)) % 360;
  final anomaly = 357.52911 + jc * (35999.05029 - 0.0001537 * jc);
  final ecc = 0.016708634 - jc * (0.000042037 + 0.0000001267 * jc);
  final centerEq =
      math.sin(anomaly * _rad) * (1.914602 - jc * (0.004817 + 0.000014 * jc)) +
          math.sin(2 * anomaly * _rad) * (0.019993 - 0.000101 * jc) +
          math.sin(3 * anomaly * _rad) * 0.000289;
  final appLon = meanLon +
      centerEq -
      0.00569 -
      0.00478 * math.sin((125.04 - 1934.136 * jc) * _rad);
  final meanObl = 23 +
      (26 + ((21.448 - jc * (46.815 + jc * (0.00059 - jc * 0.001813))) / 60)) /
          60;
  final trueObl =
      meanObl + 0.00256 * math.cos((125.04 - 1934.136 * jc) * _rad);
  final decl =
      math.asin(math.sin(trueObl * _rad) * math.sin(appLon * _rad)) / _rad;
  final tanSq = math.tan(trueObl / 2 * _rad) * math.tan(trueObl / 2 * _rad);
  final eqTime = 4 *
      (tanSq * math.sin(2 * meanLon * _rad) -
          2 * ecc * math.sin(anomaly * _rad) +
          4 *
              ecc *
              tanSq *
              math.sin(anomaly * _rad) *
              math.cos(2 * meanLon * _rad) -
          0.5 * tanSq * tanSq * math.sin(4 * meanLon * _rad) -
          1.25 * ecc * ecc * math.sin(2 * anomaly * _rad)) /
      _rad;
  var lon = -(((ms / 3600000) % 24) + eqTime / 60 - 12) * 15;
  lon = ((lon + 540) % 360) - 180;
  return SubsolarPoint(decl, lon);
}

/* ---------------- sublunar point ( lot 160 ) ---------------- */

/* the point of the earth where the moon stands at the zenith, the
   companion of the subsolar point: the leading periodic terms of
   the lunar theory of Meeus ( Astronomical Algorithms, chapter 47,
   truncated at one hundredth of a degree ), the same code as the
   sun above; the solar eclipse of April 2024 and the lunar eclipse
   of March 2025 aligned the moon with the sun and its antipode at
   a third of a degree, the disc of the moon spans half a degree
   already */
SubsolarPoint sublunarPoint(DateTime utc) {
  final ms = utc.millisecondsSinceEpoch.toDouble();
  final t = (ms / 86400000 + 2440587.5 - 2451545) / 36525;
  /* the mean elements of the moon: its mean longitude, the mean
     elongation from the sun, the anomaly of the sun, the anomaly of
     the moon and the argument of the latitude */
  final lp = (218.3164477 + 481267.88123421 * t) % 360;
  final d = (297.8501921 + 445267.1114034 * t) % 360;
  final m = (357.5291092 + 35999.0502909 * t) % 360;
  final mp = (134.9633964 + 477198.8675055 * t) % 360;
  final f = (93.2720950 + 483202.0175233 * t) % 360;
  /* the ecliptic longitude of the moon, the leading terms of the
     table 47.A of Meeus */
  final lon = lp +
      6.288774 * math.sin(mp * _rad) +
      1.274027 * math.sin((2 * d - mp) * _rad) +
      0.658314 * math.sin(2 * d * _rad) +
      0.213618 * math.sin(2 * mp * _rad) -
      0.185116 * math.sin(m * _rad) -
      0.114332 * math.sin(2 * f * _rad) +
      0.058793 * math.sin((2 * d - 2 * mp) * _rad) +
      0.057066 * math.sin((2 * d - m - mp) * _rad) +
      0.053322 * math.sin((2 * d + mp) * _rad) +
      0.045758 * math.sin((2 * d - m) * _rad) -
      0.040923 * math.sin((m - mp) * _rad) -
      0.034720 * math.sin(d * _rad) -
      0.030383 * math.sin((m + mp) * _rad) +
      0.015327 * math.sin((2 * d - 2 * f) * _rad) -
      0.012521 * math.sin((mp + 2 * f) * _rad) +
      0.010980 * math.sin((mp - 2 * f) * _rad);
  /* the ecliptic latitude, the leading terms of the table 47.B */
  final lat = 5.128122 * math.sin(f * _rad) +
      0.280602 * math.sin((mp + f) * _rad) +
      0.277693 * math.sin((mp - f) * _rad) +
      0.173237 * math.sin((2 * d - f) * _rad) +
      0.055413 * math.sin((2 * d - mp + f) * _rad) +
      0.046271 * math.sin((2 * d - mp - f) * _rad);
  /* the obliquity of the ecliptic turns the ecliptic sphere into
     the equatorial one: the declination answers the latitude, the
     right ascension leaves with the sidereal time of Greenwich */
  final obl = 23.439291 - 0.0130042 * t;
  final sl = math.sin(lon * _rad), cl = math.cos(lon * _rad);
  final sb = math.sin(lat * _rad), cb = math.cos(lat * _rad);
  final dec = math.asin(sb * math.cos(obl * _rad) +
          cb * math.sin(obl * _rad) * sl) /
      _rad;
  final ra = math.atan2(
          sl * math.cos(obl * _rad) - sb * math.sin(obl * _rad) / cb,
          cl) /
      _rad;
  final gmst = (280.46061837 +
          360.98564736629 * (ms / 86400000 + 2440587.5 - 2451545)) %
      360;
  var l = ra - gmst;
  l = ((l + 180) % 360 + 360) % 360 - 180;
  return SubsolarPoint(dec, l);
}

/* ---------------- night polygon ---------------- */

/* The vertices of the night polygon, in the normalized plane: the
   terminator curve then the closing through the night pole. The whole
   outline lives in the recentered frame: the centered longitude equals
   the real longitude minus the center meridian, the closing then follows
   the edges of the map whatever the chosen center. Around the equinoxes
   the near-zero declination makes the terminator almost vertical and
   elusive: the polygon draws it for a declination clamped to one degree,
   the deviation stays under two degrees of solar elevation a few hours
   per year. The painter only has to frame it and fill it. */
List<Offset> nightPolygon(SubsolarPoint sun,
    {double meridian = 0, bool equalEarth = true}) {
  final realSin = math.sin(sun.lat * _rad);
  final decl =
      realSin.abs() < 0.01745 ? (realSin < 0 ? -1.0 : 1.0) : sun.lat;
  final sinLat = math.sin(decl * _rad);
  final cosLat = math.cos(decl * _rad);
  Offset toPlane(double c, double lat) {
    var l = c % 360.0;
    if (l > 180) {
      l -= 360;
    } else if (l < -180) {
      l += 360;
    }
    /* the antimeridian: the centered longitude -180 stays on the west
       edge of the map; without this guard the first vertex jumped to the
       east edge, the outline crossed the map from end to end and the
       shaded area ended up inverted, day where night should be */
    if (l == 180 && c < 0) {
      l = -180;
    }
    /* the equirectangular fallback of the web ( wmER ): the same
       normalised plane, straight meridians */
    if (!equalEarth) return Offset(l / 180.0, lat / 90.0);
    return ee(lat, l);
  }

  final night = <Offset>[];
  final nightPole = sinLat < 0 ? 90.0 : -90.0;
  /* the terminator curve: near the equinoxes it becomes almost
     vertical, the latitude jumps by tens of degrees over two degrees of
     longitude; each steep segment is therefore subdivided by
     bisection, otherwise whole shreds of the wrong side of the limit
     were shaded near the equator */
  final h0 = meridian - sun.lon;
  double terminatorLat(double c) =>
      math.atan(-cosLat * math.cos((c + h0) * _rad) / sinLat) / _rad;

  void subdivide(double c1, double la1, double c2, double la2, int depth) {
    if (depth <= 0 || (la2 - la1).abs() <= 20.0) return;
    final cm = (c1 + c2) / 2;
    final lam = terminatorLat(cm);
    subdivide(c1, la1, cm, lam, depth - 1);
    night.add(toPlane(cm, lam));
    subdivide(cm, lam, c2, la2, depth - 1);
  }

  var prevC = -180.0;
  var prevLa = terminatorLat(-180.0);
  night.add(toPlane(-180.0, prevLa));
  while (prevC < 180) {
    var c2 = prevC + 2;
    if (c2 > 180) {
      c2 = 180.0;
    }
    final la2 = terminatorLat(c2);
    subdivide(prevC, prevLa, c2, la2, 7);
    night.add(toPlane(c2, la2));
    prevLa = la2;
    prevC = c2;
  }
  /* the closing follows the edges of the map ( centered longitudes 180
     and -180, the line of the pole in night ), sampled along the
     arcs: the Equal Earth projection curves the meridians, a straight
     chord between the curve and the pole left whole regions on the
     wrong side of the day / night limit */
  final edgeLat = prevLa;
  final step = nightPole > 0 ? 5.0 : -5.0;
  for (var la = edgeLat + step;
      step > 0 ? la <= nightPole : la >= nightPole;
      la += step) {
    night.add(toPlane(180, la));
  }
  night.add(toPlane(180, nightPole));
  for (var lo = 180.0; lo >= -180; lo -= 15) {
    night.add(toPlane(lo, nightPole));
  }
  for (var la = nightPole - step;
      step > 0 ? la >= edgeLat : la <= edgeLat;
      la -= step) {
    night.add(toPlane(-180, la));
  }
  night.add(toPlane(-180, edgeLat));
  return night;
}

/* the epoch of the low precision solar position: the julian day
   2451545.0 falls on 2000-01-01 at noon */
final DateTime _jd0 = DateTime.utc(2000, 1, 1, 12);

/* the declination of the sun, in degrees, and the equation of time,
   in minutes, at an instant ( low precision solar position ): the
   old formula fed the mean anomaly with the day of the year instead
   of the days since 2000, the sun stood where it stands in the first
   days of January and every rise and set read hours away */
List<double> _declEot(DateTime t) {
  final n = t.difference(_jd0).inMilliseconds / 86400000.0;
  final g = (357.529 + 0.98560028 * n) % 360.0;
  final q = (280.459 + 0.98564736 * n) % 360.0;
  final l =
      (q + 1.915 * math.sin(g * _rad) + 0.020 * math.sin(2 * g * _rad)) %
          360.0;
  final e = 23.439 - 0.00000036 * n;
  final decl = math.asin(math.sin(e * _rad) * math.sin(l * _rad)) / _rad;
  final ra =
      math.atan2(math.cos(e * _rad) * math.sin(l * _rad), math.cos(l * _rad)) /
              _rad %
          360.0;
  final eot = (((q - ra + 180) % 360.0) - 180.0) * 4.0;
  return [decl, eot];
}

/* sunrise and sunset time in UTC: the local noon starts at the mean
   solar noon of the longitude, the equation of time refines it twice,
   the half day of the declination places the rise and the set;
   null when the sun never rises ( polar night or polar day ) */
List<DateTime?> sunriseSunset(double lat, double lon, DateTime dayUtc) {
  final d = dayUtc.toUtc();
  final midnight = DateTime.utc(d.year, d.month, d.day);
  final meanNoon = (((12.0 - lon / 15.0) % 24.0) * 3600000).round();
  var noon = midnight.add(Duration(milliseconds: meanNoon));
  for (var i = 0; i < 2; i++) {
    final eot = _declEot(noon)[1];
    noon = midnight.add(
        Duration(milliseconds: meanNoon - (eot * 60000).round()));
  }
  final decl = _declEot(noon)[0];
  final cosH =
      (math.sin(-0.833 * _rad) - math.sin(lat * _rad) * math.sin(decl * _rad)) /
          (math.cos(lat * _rad) * math.cos(decl * _rad));
  if (cosH < -1 || cosH > 1) return [null, null];
  final ha = (math.acos(cosH) / _rad / 15.0 * 3600000).round();
  return [
    noon.subtract(Duration(milliseconds: ha)),
    noon.add(Duration(milliseconds: ha)),
  ];
}
