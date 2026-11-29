/* The card registry: one entry per card of the application, the order
   persists in the preferences. SPDX-License-Identifier: MIT. */
import 'package:shared_preferences/shared_preferences.dart';

/* the keys also serve as labels in the glossary */
const cardKeys = <String>[
  'conj-fr',
  'conj-en',
  'conj-es',
  'conj-de',
  'conj-it',
  'conj-pt',
  'conj-pl',
  'conj-cs',
  'conj-ro',
  'hsk',
  'france',
  'union',
  'monde',
  'météo',
  'pdf',
  'recherche',
  'raccourcis',
  'motdepasse',
  'réglages',
  'infos',
];

Future<List<String>> readOrder() async {
  final p = await SharedPreferences.getInstance();
  final raw = p.getStringList('ordre-cartes') ?? const [];
  /* unknown keys drop out, a new card lines up at its registry place:
     right after the last known card that precedes it, instead of the
     end of the row */
  final filtered = raw.where(cardKeys.contains).toList();
  for (var i = 0; i < cardKeys.length; i++) {
    final c = cardKeys[i];
    if (filtered.contains(c)) continue;
    var at = filtered.length;
    for (var j = i - 1; j >= 0; j--) {
      final k = filtered.indexOf(cardKeys[j]);
      if (k >= 0) {
        at = k + 1;
        break;
      }
    }
    filtered.insert(at, c);
  }
  return filtered;
}

Future<void> writeOrder(List<String> order) async {
  final p = await SharedPreferences.getInstance();
  await p.setStringList('ordre-cartes', order);
}
