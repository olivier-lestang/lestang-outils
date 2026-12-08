/* The pure parts of the installable categories ( lot 194 ): the specs
   of the panel, the visible order with the hidden and the installed
   ones, the category of a card. No preference is read here.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/card_registry.dart';

void main() {
  test('the installable categories are the heavy or network ones', () {
    expect(categorySpecs['conjugation']!.installable, isTrue);
    expect(categorySpecs['cat-hsk']!.installable, isTrue);
    expect(categorySpecs['cat-internet']!.installable, isTrue);
    expect(categorySpecs['home']!.installable, isFalse);
    expect(categorySpecs['cards']!.installable, isFalse);
    expect(categorySpecs['cat-tools']!.installable, isFalse);
    expect(categorySpecs['settings']!.installable, isFalse);
    /* every category of the panel has a spec */
    for (final c in categoryKeys) {
      expect(categorySpecs.containsKey(c), isTrue, reason: c);
    }
  });

  test('the visible order keeps the installed ones and drops the rest', () {
    const order = categoryKeys;
    final all = visibleCategoryOrder(order, {}, {
      'conjugation',
      'cat-hsk',
      'cat-internet',
    });
    expect(all, order);
    final none = visibleCategoryOrder(order, {}, {});
    expect(none, ['home', 'cards', 'cat-tools', 'settings']);
    /* a hidden installable category leaves the panel but stays
       installed */
    final hidden = visibleCategoryOrder(
        order, {'cat-internet'}, {'conjugation', 'cat-hsk', 'cat-internet'});
    expect(hidden.contains('cat-internet'), isFalse);
    expect(hidden.contains('conjugation'), isTrue);
    /* the hidden always-on categories leave too */
    final h2 = visibleCategoryOrder(order, {'cards'}, {
      'conjugation',
      'cat-hsk',
      'cat-internet',
    });
    expect(h2.contains('cards'), isFalse);
    expect(h2.contains('settings'), isTrue);
  });

  test('the category of a card', () {
    expect(categoryOfCard('conj-fr'), 'conjugation');
    expect(categoryOfCard('hsk'), 'cat-hsk');
    expect(categoryOfCard('weather'), 'cat-internet');
    expect(categoryOfCard('search'), 'cat-internet');
    expect(categoryOfCard('shortcuts'), 'cat-internet');
    expect(categoryOfCard('pdf-pages'), 'cat-tools');
    expect(categoryOfCard('france'), 'cards');
    expect(categoryOfCard('settings'), 'settings');
    expect(categoryOfCard('inconnu'), isNull);
  });
}
