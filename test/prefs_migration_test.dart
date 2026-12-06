/* The pure half of the lot 264 and its repair of the lot 266: the
   keys the old identity carries, the walk of the prefixed names,
   the merge of the lists. SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/core/prefs_migration.dart';

void main() {
  test('a key the store owns keeps its own value', () {
    final moved = legacyKeysToMove({
      'langue',
      'raccourcis',
    }, {
      'flutter.langue': 'fr',
      'flutter.raccourcis': <String>['a'],
    });
    expect(moved, isEmpty);
  });

  test('a legacy file without keys moves nothing', () {
    final moved = legacyKeysToMove(<String>{}, <String, Object?>{});
    expect(moved, isEmpty);
  });

  test('the walk strips the prefix of the plugin', () {
    final moved = legacyKeysToMove(<String>{}, {
      'flutter.raccourcis': <String>['a'],
    });
    expect(moved.keys, ['raccourcis']);
  });

  test('a merged list walks the legacy twins in once', () {
    final merged = mergedStringList(
        <String>['a', 'b'], <String>['b', 'c']);
    expect(merged, ['a', 'b', 'c']);
  });

  test('the sweep names the keys that still wear the prefix', () {
    expect(
        phantomPrefixedKeys(
            <String>['raccourcis', 'flutter.raccourcis']),
        ['flutter.raccourcis']);
  });
}
