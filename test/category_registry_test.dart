/* The pure parts of the installable categories ( lot 194 ): the specs
   of the panel, the visible order with the hidden and the installed
   ones, the category of a card. No preference is read here.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/card_registry.dart';

void main() {
  test('the installable categories are the heavy or network ones', () {
    expect(categorySpecs['conjugaison']!.installable, isTrue);
    expect(categorySpecs['cat-hsk']!.installable, isTrue);
    expect(categorySpecs['cat-internet']!.installable, isTrue);
    expect(categorySpecs['accueil']!.installable, isFalse);
    expect(categorySpecs['cartes']!.installable, isFalse);
    expect(categorySpecs['cat-outils']!.installable, isFalse);
    expect(categorySpecs['réglages']!.installable, isFalse);
    /* every category of the panel has a spec */
    for (final c in categoryKeys) {
      expect(categorySpecs.containsKey(c), isTrue, reason: c);
    }
  });

  test('the visible order keeps the installed ones and drops the rest', () {
    const order = categoryKeys;
    final all = visibleCategoryOrder(order, {}, {
      'conjugaison',
      'cat-hsk',
      'cat-internet',
    });
    expect(all, order);
    final none = visibleCategoryOrder(order, {}, {});
    expect(none, ['accueil', 'cartes', 'cat-outils', 'réglages']);
    /* a hidden installable category leaves the panel but stays
       installed */
    final hidden = visibleCategoryOrder(
        order, {'cat-internet'}, {'conjugaison', 'cat-hsk', 'cat-internet'});
    expect(hidden.contains('cat-internet'), isFalse);
    expect(hidden.contains('conjugaison'), isTrue);
    /* the hidden always-on categories leave too */
    final h2 = visibleCategoryOrder(order, {'cartes'}, {
      'conjugaison',
      'cat-hsk',
      'cat-internet',
    });
    expect(h2.contains('cartes'), isFalse);
    expect(h2.contains('réglages'), isTrue);
  });

  test('the category of a card', () {
    expect(categoryOfCard('conj-fr'), 'conjugaison');
    expect(categoryOfCard('hsk'), 'cat-hsk');
    expect(categoryOfCard('météo'), 'cat-internet');
    expect(categoryOfCard('recherche'), 'cat-internet');
    expect(categoryOfCard('raccourcis'), 'cat-internet');
    expect(categoryOfCard('pdf-pages'), 'cat-outils');
    expect(categoryOfCard('france'), 'cartes');
    expect(categoryOfCard('réglages'), 'réglages');
    expect(categoryOfCard('inconnu'), isNull);
  });
}
