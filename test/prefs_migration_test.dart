/* The pure half of the lot 264: the keys the old identity
   carries and the running store misses. SPDX-License-Identifier:
   MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/prefs_migration.dart';

void main() {
  test('a key the store owns keeps its own value', () {
    final moved = legacyKeysToMove({
      'flutter.langue',
      'flutter.raccourcis',
    }, {
      'flutter.langue': 'fr',
      'flutter.raccourcis': ['Mistral\thttps://chat.mistral.ai'],
      'flutter.theme': 'systeme',
    });
    expect(moved.keys, ['flutter.theme']);
    expect(moved['flutter.theme'], 'systeme');
  });

  test('an old file without new keys moves nothing', () {
    expect(legacyKeysToMove({'flutter.langue'}, {}), isEmpty);
    expect(legacyKeysToMove(const <String>{}, {}), isEmpty);
  });
}
