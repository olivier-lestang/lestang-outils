/* The history of the generated passwords ( lot 152 ): the pruning
   keeps twenty records of the last seven days, the JSON round trip
   answers the same records, a corrupted value starts again empty.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/core/password_history.dart';

void main() {
  test('the pruning keeps twenty records of seven days', () {
    const day = 24 * 60 * 60 * 1000;
    const hour = 60 * 60 * 1000;
    const now = 100 * day;
    /* twenty-six records of the last hours, all inside the horizon */
    final records = <PasswordRecord>[
      for (var i = 0; i < 26; i++) PasswordRecord('pw$i', now - i * hour),
    ];
    final kept = prunePasswordHistory(records, now);
    expect(kept.length, kPasswordHistoryMax);
    /* the oldest leave, the newest stay last */
    expect(kept.first.password, 'pw${26 - kPasswordHistoryMax}');
    expect(kept.first.at, now - (26 - kPasswordHistoryMax) * hour);
    expect(kept.last.password, 'pw25');
  });

  test('the records older than seven days leave', () {
    const day = 24 * 60 * 60 * 1000;
    const now = 100 * day;
    final records = <PasswordRecord>[
      const PasswordRecord('old', now - kPasswordHistoryDays * day - 1),
      const PasswordRecord('fresh', now - day),
    ];
    final kept = prunePasswordHistory(records, now);
    expect(kept.length, 1);
    expect(kept.single.password, 'fresh');
  });

  test('the JSON round trip keeps the records', () {
    final records = <PasswordRecord>[
      const PasswordRecord('secret', 1234),
      const PasswordRecord('autre', 5678),
    ];
    final decoded = decodePasswordHistory(encodePasswordHistory(records));
    expect(decoded.length, 2);
    expect(decoded[0].password, 'secret');
    expect(decoded[0].at, 1234);
    expect(decoded[1].at, 5678);
  });

  test('a corrupted value starts again empty', () {
    expect(decodePasswordHistory(null), isEmpty);
    expect(decodePasswordHistory(''), isEmpty);
    expect(decodePasswordHistory('not json'), isEmpty);
    expect(decodePasswordHistory('[["pw"],[1]]'), isEmpty);
  });
}
