/* The weather sources: the label of a city names its provider, and
   the French forecasts travel through the API of Open-Meteo, the
   label says so. SPDX-License-Identifier: MIT. */
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/features/tools/weather.dart';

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

  /* the color ladder of the temperatures: the frost sits in the
     blues, the heat in the reds, the walk between two stops blends
     the neighbours */
  test('the colors of the temperatures follow the weather ladder', () {
    expect(tempColor(-30), const Color(0xFF7C3AED));
    expect(tempColor(40), const Color(0xFFB91C1C));
    expect(tempColor(0), const Color(0xFF38BDF8));
    /* cold stays cold, warm stays warm: the extremes clamp */
    expect(tempColor(5).blue, greaterThan(tempColor(5).red));
    expect(tempColor(28).red, greaterThan(tempColor(28).blue));
  });

  /* the city keeps its source through the trip to the settings: a
     block without a choice stays default, the chosen source reads
     back on its return */
  test('the chosen source of a city survives the settings', () {
    const defaultCity = WeatherCity('Paris', 'FR', 48.85, 2.35);
    expect(sourceOf(defaultCity), 'meteofrance');
    expect(WeatherCity.fromJson(defaultCity.toJson())!.source, null);
    const chosenCity = WeatherCity('Paris', 'FR', 48.85, 2.35, 'wttr');
    expect(sourceOf(chosenCity), 'wttr');
    expect(WeatherCity.fromJson(chosenCity.toJson())!.source, 'wttr');
    /* the private aggregators sit under the public organisms */
    expect(publicSources, contains('meteofrance'));
    expect(privateSources, contains('wttr'));
  });

  /* lot 279: the search of a city answers from the embedded list
     of the world cities before any network: the accents fold, the
     prefix ranks before the name that carries the query inside */
  test('the search of a city answers from the embedded list', () {
    final found = localCitySearch('par');
    expect(found, isNotEmpty);
    expect(found.first.name, 'Paris');
    expect(found.first.country, 'FR');
    /* the accent folds: Córdoba answers the plain keyboard */
    final cordoba = localCitySearch('cordoba');
    expect(cordoba, isNotEmpty);
    expect(cordoba.first.name, 'Córdoba');
    /* the empty query answers nothing */
    expect(localCitySearch('  '), isEmpty);
  });

  /* lot 279: the horizon of Meteo France: the organism stands
     behind four days, the reading never asks the endpoint past it */
  test('the horizon of Meteo France reads four days', () {
    expect(kMeteofranceHorizon, 4);
    expect(openMeteoForecastDays('meteofrance'), 4);
    expect(openMeteoForecastDays('forecast'), 7);
  });

  /* lot 280: the open data of IPMA travels its numbers as strings
     ("38.7660"), the district list and the daily forecast both;
     the tolerant reader takes a number or its text, null when the
     field is absent or says nothing numeric */
  test('the numbers of IPMA read from their text', () {
    expect(numOrText('38.7660'), closeTo(38.766, 0.001));
    expect(numOrText(1), 1);
    expect(numOrText(-9.0), -9.0);
    expect(numOrText('-9.0'), -9.0);
    expect(numOrText(''), isNull);
    expect(numOrText(null), isNull);
    expect(numOrText('nuit'), isNull);
  });

  /* the phase of the moon: the cycle starts on the new moon of
     January 2000, eight icons cut it, the lit face follows the
     cosine; the phase answers the whole Earth at once */
  test('the moon phase reads on the synodic cycle', () {
    final epoch = DateTime.utc(2000, 1, 6, 18, 14);
    expect(moonIndex(epoch), 0);
    expect(moonLit(epoch), closeTo(0, 0.01));
    final full = epoch.add(const Duration(days: 14, hours: 18, minutes: 44));
    expect(moonIndex(full), 4);
    expect(moonLit(full), closeTo(1, 0.01));
    final quarter = epoch.add(const Duration(days: 7, hours: 9, minutes: 11));
    expect(moonIndex(quarter), 2);
    expect(moonLit(quarter), closeTo(0.5, 0.01));
    for (var d = 0; d < 60; d++) {
      final at = epoch.add(Duration(days: d));
      expect(moonIndex(at), inInclusiveRange(0, 7));
      expect(moonLit(at), inInclusiveRange(0.0, 1.0));
    }
  });

  /* the gusts of the day ( lot 237 ): the sources store km/h, the
     display reads in the unit of the temperature row, °C keeps
     km/h and °F walks to mph; the amber starts at the threshold
     and a threshold of zero keeps every reading amber */
  test('the gusts read in the unit of the row, the amber follows', () {
    expect(formatGust(45, 'C'), '45 km/h');
    expect(formatGust(96.5, 'C'), '97 km/h');
    expect(formatGust(45, 'F'), '28 mph');
    expect(gustMph(100), closeTo(62.14, 0.01));
    expect(gustAmber(60, 60), isTrue);
    expect(gustAmber(59.9, 60), isFalse);
    expect(gustAmber(0, 0), isTrue);
    const day = WeatherDay(3, null, 10, 18, 45);
    expect(day.gust, 45);
    const quiet = WeatherDay(3, null, 10, 18);
    expect(quiet.gust, isNull);
  });
}
