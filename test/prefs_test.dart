/* Lot 582: the prefs family walks one file. Every original
   file keeps its header, its tests and its assertions
   verbatim below; its top-level declarations walk the
   top level of this file ( the lesson of the lot 581: a
   const demoted to a local of a closure reddens the
   analyze ), a colliding name walks the prefix of the
   original lot of its file. The ceiling pin of the
   living comment walks here too (2 sources, 311-582).
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/prefs_migration.dart';
import 'package:lestang_outils/core/prefs_union.dart';

void main() {
  group('prefs migration', () {
    // original file: prefs_migration_test.dart
    /* The pure half of the lot 264 and its repair of the lot 266: the
       keys the old identity carries, the walk of the prefixed names,
       the merge of the lists. SPDX-License-Identifier: MIT. */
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
  });

  group('prefs union', () {
    // original file: prefs_union_test.dart
    /* The pure half of the union store ( lot 267 ).
       SPDX-License-Identifier: MIT. */
    test('a change keeps every key of the disk', () {
      final out = applyUnionChange(
          {'flutter.a': 'x', 'flutter.b': true}, 'flutter.c', 3);
      expect(out.keys.toSet(), {'flutter.a', 'flutter.b', 'flutter.c'});
      expect(out['flutter.c'], 3);
    });

    test('a null change removes its key alone', () {
      final out = applyUnionChange(
          {'flutter.a': 'x', 'flutter.b': true}, 'flutter.b', null);
      expect(out.containsKey('flutter.b'), isFalse);
      expect(out['flutter.a'], 'x');
    });

    test('the disk map never hears the change', () {
      final disk = {'flutter.a': 'x'};
      applyUnionChange(disk, 'flutter.b', 1);
      expect(disk, {'flutter.a': 'x'});
    });

    test('the clear keeps the keys outside the prefix', () {
      final out = applyUnionClear({'flutter.a': 'x', 'other': 1});
      expect(out, {'other': 1});
    });
  });
}
