/* The weather sources: the label of a city names its provider, and
   the French forecasts travel through the API of Open-Meteo, the
   label says so. SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/l10n.dart';
import 'package:lestang_outils/screens/weather.dart';

void main() {
  test('the source of a city names its provider', () {
    final fr = Translator('fr');
    expect(weatherSourceLabel(fr, 'FR'), 'Météo France (via Open-Meteo)');
    expect(weatherSourceLabel(fr, 'PT'), 'IPMA Portugal');
    expect(weatherSourceLabel(fr, 'US'), 'NWS États-Unis');
    expect(weatherSourceLabel(fr, 'DE'), 'Open-Meteo');
    expect(weatherSourceLabel(fr, null), 'Open-Meteo');
    final en = Translator('en');
    expect(weatherSourceLabel(en, 'FR'), 'Météo France (via Open-Meteo)');
    expect(weatherSourceLabel(en, 'NO'), 'MET Norway');
    expect(nationalSource('JP'), 'jma');
    expect(nationalSource('AU'), 'bom');
    expect(nationalSource(null), 'open-meteo');
    expect(nationalSource('IT'), 'open-meteo');
  });

  /* the bars of every day read against the extremes of the whole
     forecast: the week gives the bounds, the days without extremes
     stay out of the count, the empty forecast keeps a safe range */
  test('the bars of the week read against the extremes of the forecast',
      () {
    final days = <WeatherDay>[
      const WeatherDay(3, 90, 10, 18),
      const WeatherDay(null, null, 8, 20),
      const WeatherDay(61, 40, 12, 15),
    ];
    expect(weekBounds(days), [8, 20]);
    expect(weekBounds(const [WeatherDay(3, null, 5, 9)]), [5, 9]);
    expect(weekBounds(const []), [0, 1]);
  });
}
