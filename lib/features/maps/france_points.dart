/* The sub-prefectures of France, the points of the web
   ( FR_SUBPREFS_STR ), the prefectures stay in the embedded base: the
   towns travel here as a Dart constant, the binary base cannot ride
   along a commit.
   One town per line: name, a bar, then the position in the plane of
   the map, x = lon * cos(46.245 deg), y = lat, thousandth of degree.
   The string grows again with tools/make_france_points.py.
   SPDX-License-Identifier: MIT. */
import 'package:lestang_outils/core/database.dart' show NamedPoint;

/* the 211 sub-prefectures of the departments */
const String franceSubPrefsStr = r'''
Belley|3.693 45.980
Nantua|3.873 46.390
Gex|4.198 46.400
Saint-Quentin|2.255 49.950
Soissons|2.303 49.380
Vervins|2.704 49.980
Château-Thierry|2.351 49.040
Montluçon|1.798 46.340
Vichy|2.372 46.130
Barcelonnette|4.599 44.390
Castellane|4.523 43.900
Forcalquier|3.997 43.960
Briançon|4.585 45.020
Grasse|4.654 43.660
Largentière|2.967 44.600
Tournon-sur-Rhône|3.306 45.070
Rethel|3.029 49.510
Sedan|3.416 49.700
Vouziers|3.250 49.400
Pamiers|1.113 43.050
Saint-Girons|0.795 42.980
Nogent-sur-Seine|2.421 48.520
Bar-sur-Aube|3.257 48.230
Limoux|1.535 43.050
Narbonne|2.075 43.180
Millau|2.123 44.100
Villefranche-de-Rouergue|1.404 44.350
Aix-en-Provence|3.769 43.530
Arles|3.202 43.680
Istres|3.451 43.510
Bayeux|-0.491 49.280
Lisieux|0.159 49.140
Vire|-0.588 48.850
Mauriac|1.611 45.220
Saint-Flour|2.144 45.030
Cognac|-0.221 45.700
Confolens|0.463 46.020
Ruffec|0.138 46.010
Rochefort|-0.664 45.930
Saintes|-0.436 45.740
Saint-Jean-d'Angély|0.346 45.950
Jonzac|-0.297 45.340
Saint-Amand-Montrond|1.729 46.720
Vierzon|1.432 47.220
Brive-la-Gaillarde|1.058 45.160
Ussel|1.667 45.550
Sartène|6.065 41.620
Calvi|6.058 42.580
Corte|6.328 42.310
Beaune|3.320 47.020
Montbard|2.995 47.620
Dinan|-1.418 48.460
Guingamp|-2.178 48.560
Lannion|-2.393 48.730
Loudéac|-1.902 48.180
Aubusson|1.501 45.960
Bergerac|0.332 44.850
Nontron|0.456 45.530
Riberac|0.235 45.010
Sarlat-la-Canéda|0.837 44.890
Montbéliard|4.703 47.510
Pontarlier|4.392 46.900
Die|3.714 44.750
Nyons|3.548 44.360
Les Andelys|0.968 49.240
Bernay|0.415 49.090
Pont-Audemer|0.360 49.350
Châteaudun|0.920 48.070
Dreux|0.947 48.730
Nogent-le-Rotrou|0.567 48.320
Châteaulin|-2.829 48.200
Morlaix|-2.649 48.580
Alès|2.822 44.120
Le Vigan|2.490 43.990
Muret|0.878 43.460
Saint-Gaudens|0.498 43.110
Condom|0.256 43.960
Arcachon|-0.809 44.660
Blaye|-0.443 45.120
Langon|-0.166 44.550
Lesparre-Médoc|-0.595 45.310
Béziers|2.220 43.350
Lodève|2.296 43.730
Fougères|-0.830 48.360
Redon|-1.438 47.600
Saint-Malo|-1.397 48.640
Vitré|-0.837 48.120
Issoudun|1.321 46.950
Le Blanc|0.692 46.630
La Châtre|1.376 46.590
Chinon|0.166 47.160
Loches|0.685 47.130
La Tour-du-Pin|3.762 45.570
Vienne|3.368 45.530
Vizille|3.990 45.080
Dole|3.797 47.100
Saint-Claude|4.053 46.240
Dax|-0.726 43.710
Romorantin-Lanthenay|1.203 47.350
Vendome|0.740 47.790
Montbrison|2.815 45.600
Roanne|2.815 46.040
Brioude|2.338 45.300
Yssingeaux|2.849 45.140
Chateaubriant|-0.947 47.720
Saint-Nazaire|-1.528 47.220
Montargis|1.888 47.990
Figeac|1.404 44.610
Gourdon|0.961 44.750
Marmande|0.118 44.500
Villeneuve-sur-Lot|0.512 44.410
Florac|2.490 44.420
Cholet|-0.609 47.150
Saumur|-0.180 47.260
Segré|-0.602 47.680
Avranches|-0.941 48.630
Cherbourg-en-Cotentin|-1.127 49.640
Coutances|-0.733 49.040
Granville|-1.107 48.840
Épernay|2.739 49.040
Reims|2.787 49.260
Langres|3.686 47.860
Saint-Dizier|3.423 48.630
Chateau-Gontier|-0.602 47.690
Mayenne|-0.450 48.300
Briey|4.115 49.250
Lunéville|4.488 48.590
Toul|4.073 48.670
Commercy|3.562 48.760
Verdun|3.721 49.160
Lorient|-2.338 47.750
Pontivy|-2.054 48.070
Forbach|4.772 49.190
Sarreguemines|4.889 49.110
Sarrebourg|4.876 48.730
Thionville|4.267 49.360
Chateau-Chinon|2.725 47.060
Clamecy|2.400 47.490
Cosne-Cours-sur-Loire|1.687 47.470
Avesnes-sur-Helpe|2.718 50.120
Cambrai|2.241 50.170
Douai|2.137 50.370
Dunkerque|1.646 51.030
Valenciennes|2.434 50.350
Clermont|1.674 49.380
Compiègne|1.957 49.420
Senlis|1.791 49.210
Argentan|-0.014 48.710
Mortagne-au-Perche|0.380 48.540
Béthune|1.826 50.530
Boulogne-sur-Mer|1.113 50.730
Calais|1.286 50.950
Lens|2.006 50.430
Montreuil-sur-Mer|1.217 50.460
Saint-Omer|1.646 50.750
Ambert|2.586 45.550
Issoire|2.248 45.540
Riom|2.158 45.980
Thiers|2.441 45.860
Bayonne|-1.024 43.490
Oloron-Sainte-Marie|-0.422 43.190
Argelès-Gazost|0.069 43.000
Bagnères-de-Bigorre|0.104 43.060
Ceret|1.902 42.480
Prades|1.681 42.620
Haguenau|5.387 48.820
Molsheim|4.972 48.540
Saverne|5.090 48.740
Sélestat|5.152 48.260
Wissembourg|5.533 49.040
Altkirch|4.938 47.350
Mulhouse|5.076 47.750
Villefranche-sur-Saône|3.271 46.030
Lure|4.488 47.630
Autun|2.974 46.950
Chalon-sur-Saône|3.354 46.780
Charolles|2.953 46.430
Louhans|3.617 46.630
La Fleche|-0.048 47.700
Mamers|0.069 48.110
Albertville|4.412 45.680
Saint-Jean-de-Maurienne|4.392 45.280
Bonneville|4.426 46.080
Saint-Julien-en-Genevois|4.205 46.140
Thonon-les-Bains|4.481 46.370
Dieppe|0.747 49.930
Le Havre|0.076 49.490
Fontainebleau|1.867 48.400
Meaux|1.992 48.960
Provins|2.282 48.560
Mantes-la-Jolie|1.376 48.990
Saint-Germain-en-Laye|1.445 48.900
Bressuire|-0.339 46.830
Abbeville|1.273 50.100
Péronne|2.102 49.930
Castres|1.549 43.600
Castelsarrasin|0.837 44.040
Brignoles|4.191 43.740
Draguignan|4.468 43.540
Apt|3.735 43.880
Carpentras|3.479 44.050
Fontenay-le-Comte|-0.553 46.420
Les Sables-d'Olonne|-1.238 46.500
Châtellerault|0.373 46.820
Neufchâteau|3.935 48.370
Saint-Dié-des-Vosges|4.806 48.460
Avallon|2.829 47.500
Sens|2.282 48.150
Palaiseau|1.556 48.800
Argenteuil|1.556 48.950
Sarcelles|1.646 48.990
''';

/* the parsed points of the string above, built once at the load of
   the map */
List<NamedPoint> plainPoints(String raw) {
  final out = <NamedPoint>[];
  for (final line in raw.trim().split('\n')) {
    if (line.isEmpty) continue;
    final bar = line.indexOf('|');
    final space = line.indexOf(' ', bar);
    out.add(NamedPoint(
        line.substring(0, bar),
        double.parse(line.substring(bar + 1, space)),
        double.parse(line.substring(space + 1)),
        ''));
  }
  return out;
}
