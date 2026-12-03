/* The card registry: one entry per card of the application, the order
   of the categories and the hidden ones persist in the preferences.
   SPDX-License-Identifier: MIT. */
import 'package:shared_preferences/shared_preferences.dart';

/* the keys also serve as labels in the glossary */
/// The keys of every card of the application, in the fixed order of the registry.
const cardKeys = <String>[
  'accueil',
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
  'pdf-pages',
  'qr',
  'recherche',
  'raccourcis',
  'motdepasse',
  'réglages',
  'infos',
  'licences',
];

/* the six categories of the side panel, in their registry order: the
   settings reorder them, every category but the settings one hides at
   will ( the settings always stay reachable ) */
/// The keys of the categories of the side panel.
const categoryKeys = <String>[
  'accueil',
  'conjugaison',
  'cat-hsk',
  'cartes',
  'cat-internet',
  'cat-outils',
  'réglages',
];

/* the cards of one category, the membership of the side panel: the
   rows of the panel read it. The home group carries the logo, the
   settings, the information and the licences on one line under it
   ( lot 166 ); the settings category keeps its place in the order
   of the settings, first and last locked, its buttons live in the
   home group now and the panel skips the empty group */
/// The cards of each category, the groups the panel walks through.
const categoryCards = <String, List<String>>{
  'accueil': ['accueil', 'réglages', 'infos', 'licences'],
  'conjugaison': [
    'conj-fr', 'conj-en', 'conj-es', 'conj-de', 'conj-it', 'conj-pt',
    'conj-pl', 'conj-cs', 'conj-ro',
  ],
  'cat-hsk': ['hsk'],
  'cartes': ['france', 'union', 'monde'],
  'cat-internet': ['météo', 'recherche', 'raccourcis'],
  'cat-outils': ['pdf', 'pdf-pages', 'qr', 'motdepasse'],
  'réglages': [],
};

/* the nine languages of the conjugation: the settings switch every
   one of them, a disabled language leaves the side panel */
/// The languages of the conjugation cards, in their registry order.
const conjLanguages = <String>[
  'fr', 'en', 'es', 'de', 'it', 'pt', 'pl', 'cs', 'ro',
];

/* the persisted order of the categories: the unknown ones drop out, a
   new category lines up at its registry place */
/// The category order chosen in the settings, the registry order by default.
Future<List<String>> readCategoryOrder() async {
  final p = await SharedPreferences.getInstance();
  final raw = p.getStringList('ordre-categories') ?? const [];
  final filtered = raw.where(categoryKeys.contains).toList();
  for (final c in categoryKeys) {
    if (filtered.contains(c)) continue;
    var at = filtered.length;
    for (var j = categoryKeys.indexOf(c) - 1; j >= 0; j--) {
      final k = filtered.indexOf(categoryKeys[j]);
      if (k >= 0) {
        at = k + 1;
        break;
      }
    }
    filtered.insert(at, c);
  }
  return filtered;
}

/// Persists the category order of the settings.
Future<void> writeCategoryOrder(List<String> order) async {
  final p = await SharedPreferences.getInstance();
  await p.setStringList('ordre-categories', order);
}

/* the categories the user hides: the home group and the settings
   one always stay, the panel skips the others */
/// The categories hidden from the side panel in the settings.
Future<Set<String>> readHiddenCategories() async {
  final p = await SharedPreferences.getInstance();
  final raw = p.getStringList('categories-cachees') ?? const [];
  return raw
      .where((c) => c != 'réglages' && c != 'accueil')
      .toSet();
}

Future<void> writeHiddenCategories(Set<String> hidden) async {
  final p = await SharedPreferences.getInstance();
  await p.setStringList('categories-cachees', hidden.toList());
}

/* the languages the user switches off: a disabled language of the
   conjugation leaves the side panel the way a hidden category does */
/// The languages of the conjugation switched off in the settings.
Future<Set<String>> readHiddenLanguages() async {
  final p = await SharedPreferences.getInstance();
  final raw = p.getStringList('langues-conj-cachees') ?? const [];
  return raw.where(conjLanguages.contains).toSet();
}

Future<void> writeHiddenLanguages(Set<String> hidden) async {
  final p = await SharedPreferences.getInstance();
  await p.setStringList('langues-conj-cachees', hidden.toList());
}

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
