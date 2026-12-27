/* The pure parts of the installable categories ( lot 194 ): the specs
   of the panel, the visible order with the hidden and the installed
   ones, the category of a card. No preference is read here.
    */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/card_registry.dart';

void main() {
  test('the installable categories are the heavy or network ones', () {
    expect(categorySpecs['cat-internet']!.installable, isTrue);
    expect(categorySpecs['home']!.installable, isFalse);
    expect(categorySpecs['cat-tools']!.installable, isFalse);
    expect(categorySpecs['settings']!.installable, isFalse);
    /* every category of the panel has a spec */
    for (final c in categoryKeys) {
      expect(categorySpecs.containsKey(c), isTrue, reason: c);
    }
  });

  test('the visible order keeps the installed ones and drops the rest', () {
    const order = categoryKeys;
    final all = visibleCategoryOrder(order, {}, {'cat-internet'});
    expect(all, order);
    final none = visibleCategoryOrder(order, {}, {});
    expect(none, ['home', 'cat-tools', 'settings']);
    /* a hidden installable category leaves the panel but stays
       installed */
    final hidden = visibleCategoryOrder(
        order, {'cat-internet'}, {'cat-internet'});
    expect(hidden.contains('cat-internet'), isFalse);
    /* the hidden always-on categories leave too */
    final h2 = visibleCategoryOrder(order, {'cat-tools'}, {'cat-internet'});
    expect(h2.contains('cat-tools'), isFalse);
    expect(h2.contains('settings'), isTrue);
  });

  test('the category of a card', () {
    expect(categoryOfCard('search'), 'cat-internet');
    expect(categoryOfCard('pdf-pages'), 'cat-tools');
    expect(categoryOfCard('pdf'), 'cat-tools');
    expect(categoryOfCard('qr'), 'cat-tools');
    expect(categoryOfCard('image-convert'), 'cat-tools');
    expect(categoryOfCard('settings'), 'settings');
    expect(categoryOfCard('inconnu'), isNull);
  });
}
