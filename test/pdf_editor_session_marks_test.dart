/* Lot 354: the session map of the marks carries the angle of
   the rotation handle and the styled runs of the typewriter:
   the compact JSON of a session keeps them, the old sessions
   without them read their defaults. Pure walks.
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_format/pdf_pages_model.dart';

void main() {
  test('markToMap rides the rotation and the runs, the roundtrip keeps them', () {
    final map = markToMap(
      type: 0,
      page: 2,
      x: 10,
      y: 20,
      w: 100,
      h: 40,
      points: const [],
      text: 'hi',
      color: 0xffdc2626,
      fontSize: 14,
      rotation: 30,
      runs: const [
        {'t': 'hi', 'b': 1},
      ],
    );
    expect(map['rot'], 30);
    expect((map['runs'] as List).length, 1);
    final back = markFromMap(map)!;
    expect(back['rot'], 30);
    expect((back['runs'] as List).length, 1);
    expect(((back['runs'] as List).first as Map)['b'], 1);
  });

  test('the old session maps without rot and runs read the defaults', () {
    final old = markFromMap({
      't': 0,
      'p': 1,
      'x': 1.0,
      'y': 2.0,
      'w': 3.0,
      'h': 4.0,
    });
    expect(old!['rot'], 0);
    expect((old['runs'] as List).isEmpty, isTrue);
  });
}
