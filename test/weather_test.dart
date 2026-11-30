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
}
