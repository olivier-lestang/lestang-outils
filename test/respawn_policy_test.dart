/* The tests of the respawn policy of the sandbox worker ( lot
   218 ): the schedule of the backoff, the sliding window, the
   give up and the clock that never clears on a success. Pure
   Dart, no engine, the VM walks it.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/render_worker/respawn_policy.dart';

void main() {
  final t0 = DateTime(2026, 12, 5, 10, 0, 0);

  group('RespawnPolicy', () {
    test('a fresh policy spawns at once', () {
      final p = RespawnPolicy();
      expect(p.gaveUp, isFalse);
      expect(p.waitBeforeNextSpawn(t0), Duration.zero);
      expect(p.incidentCount(t0), 0);
    });

    test('the backoff walks its schedule from the last incident',
        () {
      final p = RespawnPolicy();
      p.recordIncident(t0);
      expect(p.waitBeforeNextSpawn(t0.add(const Duration(milliseconds: 200))),
          const Duration(milliseconds: 800));
      expect(
          p.waitBeforeNextSpawn(t0.add(const Duration(seconds: 1))),
          Duration.zero);
      p.recordIncident(t0.add(const Duration(seconds: 10)));
      expect(p.waitBeforeNextSpawn(t0.add(const Duration(seconds: 11))),
          const Duration(seconds: 1));
      p.recordIncident(t0.add(const Duration(seconds: 20)));
      p.recordIncident(t0.add(const Duration(seconds: 30)));
      p.recordIncident(t0.add(const Duration(seconds: 40)));
      expect(p.waitBeforeNextSpawn(t0.add(const Duration(seconds: 41))),
          const Duration(seconds: 29));
    });

    test('the last step covers every count above', () {
      final p = RespawnPolicy(maxIncidents: 9);
      for (var i = 0; i < 8; i++) {
        p.recordIncident(t0.add(Duration(seconds: i)));
      }
      expect(p.waitBeforeNextSpawn(t0.add(const Duration(seconds: 8))),
          const Duration(seconds: 29));
    });

    test('the window forgets an old incident, the clock decays',
        () {
      final p = RespawnPolicy();
      p.recordIncident(t0);
      /* eleven minutes later: the incident left the window */
      final t1 = t0.add(const Duration(minutes: 11));
      expect(p.incidentCount(t1), 0);
      expect(p.waitBeforeNextSpawn(t1), Duration.zero);
    });

    test('a success never clears the clock, a flapping worker waits',
        () {
      final p = RespawnPolicy();
      p.recordIncident(t0);
      /* the spawn that lands between two incidents walks nothing:
         the clock keeps its incident and the next death waits its
         second step */
      expect(p.waitBeforeNextSpawn(t0.add(const Duration(seconds: 5))),
          Duration.zero);
      p.recordIncident(t0.add(const Duration(minutes: 2)));
      expect(p.waitBeforeNextSpawn(t0.add(const Duration(minutes: 2))),
          const Duration(seconds: 2));
    });

    test('the cap gives up and the wait turns into a year', () {
      final p = RespawnPolicy();
      for (var i = 0; i <= 5; i++) {
        p.recordIncident(t0.add(Duration(seconds: i)));
      }
      expect(p.gaveUp, isTrue);
      expect(p.waitBeforeNextSpawn(t0.add(const Duration(minutes: 1))),
          const Duration(days: 365));
    });

    test('the window prunes before the cap counts, an old flood dies',
        () {
      final p = RespawnPolicy();
      /* five incidents spread over forty minutes: the window of
         ten minutes keeps at most a few of them alive */
      for (var i = 0; i < 5; i++) {
        p.recordIncident(t0.add(Duration(minutes: 10 * i)));
      }
      expect(p.gaveUp, isFalse);
      expect(p.incidentCount(t0.add(const Duration(minutes: 40))), 2);
    });
  });
}
