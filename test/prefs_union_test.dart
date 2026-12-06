/* The pure half of the union store ( lot 267 ).
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/core/prefs_union.dart';

void main() {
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
}
