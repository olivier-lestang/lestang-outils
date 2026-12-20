/* The card registry: one entry per card of the application, the order
   of the categories and the hidden ones persist in the preferences.
   SPDX-License-Identifier: MIT. */
import 'package:shared_preferences/shared_preferences.dart';

/* the keys also serve as labels in the glossary, save the world card
   whose label key goes through the indirection of main */
/// The keys of every card of the application, in the fixed order of the registry.
const cardKeys = <String>[
  'home',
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
  'european-union',
  'world',
  'weather',
  'pdf',
  'pdf-pages',
  'qr',
  'search',
  'shortcuts',
  'password',
  'image-convert',
  'settings',
  'info',
  'licenses',
];

/* the six categories of the side panel, in their registry order: the
   settings reorder them, every category but the settings one hides at
   will ( the settings always stay reachable ) */
/// The keys of the categories of the side panel.
const categoryKeys = <String>[
  'home',
  'conjugation',
  'cat-hsk',
  'cards',
  'cat-internet',
  'cat-tools',
  'settings',
];

/* the cards of one category, the membership of the side panel: the
   rows of the panel read it. The home group carries the logo alone
   ( lot 171 ), the settings stay the last group of the panel with
   the settings, the information and the licences on one line */
/// The cards of each category, the groups the panel walks through.
const categoryCards = <String, List<String>>{
  'home': ['home'],
  'conjugation': [
    'conj-fr', 'conj-en', 'conj-es', 'conj-de', 'conj-it', 'conj-pt',
    'conj-pl', 'conj-cs', 'conj-ro',
  ],
  'cat-hsk': ['hsk'],
  'cards': ['france', 'european-union', 'world'],
  'cat-internet': ['weather', 'search', 'shortcuts'],
  'cat-tools': ['pdf', 'pdf-pages', 'qr', 'password', 'image-convert'],
  'settings': ['settings', 'info', 'licenses'],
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
  final raw = p.getStringList('order-categories') ?? const [];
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
  await p.setStringList('order-categories', order);
}

/* the categories the user hides: the home group and the settings
   one always stay, the panel skips the others */
/// The categories hidden from the side panel in the settings.
Future<Set<String>> readHiddenCategories() async {
  final p = await SharedPreferences.getInstance();
  final raw = p.getStringList('categories-cachees') ?? const [];
  return raw
      .where((c) => c != 'settings' && c != 'home')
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
  final raw = p.getStringList('cards-order') ?? const [];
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
  await p.setStringList('cards-order', order);
}

/* the installable categories ( lot 194 ): the heavy or network ones
   ( conjugation, HSK, internet ) can be left out of the installation,
   the user chooses in the settings; the always-on ones ( home, maps,
   tools, settings ) are not installable. A category that is not
   installed hides from the side panel and its cards are not loaded */
/// One category of the panel and whether the user may install it.
class CategorySpec {
  const CategorySpec(this.key,
      {this.installable = false, this.installedByDefault = true});

  /// The registry key of the category.
  final String key;

  /// True when the user chooses to install the category or not.
  final bool installable;

  /// True when the category is installed until the user removes it.
  final bool installedByDefault;
}

/// The specs of every category of the panel.
const categorySpecs = <String, CategorySpec>{
  'home': CategorySpec('home'),
  'conjugation': CategorySpec('conjugation', installable: true),
  'cat-hsk': CategorySpec('cat-hsk', installable: true),
  'cards': CategorySpec('cards'),
  'cat-internet': CategorySpec('cat-internet', installable: true),
  'cat-tools': CategorySpec('cat-tools'),
  'settings': CategorySpec('settings'),
};

/// The preferences key of the installed categories.
const String kInstalledCategoriesPrefKey = 'categories-installees';

/// The categories the user installed ( lot 194 ): every installable
/// one by default, unknown keys drop out.
Future<Set<String>> readInstalledCategories() async {
  final p = await SharedPreferences.getInstance();
  final raw = p.getStringList(kInstalledCategoriesPrefKey);
  if (raw == null) {
    return {
      for (final s in categorySpecs.values)
        if (s.installable && s.installedByDefault) s.key
    };
  }
  return raw
      .where((c) => categorySpecs[c]?.installable == true)
      .toSet();
}

/// Persists the installed categories.
Future<void> writeInstalledCategories(Set<String> installed) async {
  final p = await SharedPreferences.getInstance();
  await p.setStringList(
      kInstalledCategoriesPrefKey, installed.toList()..sort());
}

/// The categories the panel shows: the installed ones, minus the
/// hidden ones ( a hidden installable category stays installed, it
/// just leaves the panel ).
List<String> visibleCategoryOrder(
    List<String> order, Set<String> hidden, Set<String> installed) => [
      for (final c in order)
        if (!hidden.contains(c) &&
            (categorySpecs[c]?.installable != true || installed.contains(c)))
          c,
    ];

/// The category that holds the card [card], null when the card sits
/// in no category.
String? categoryOfCard(String card) {
  for (final e in categoryCards.entries) {
    if (e.value.contains(card)) return e.key;
  }
  return null;
}
