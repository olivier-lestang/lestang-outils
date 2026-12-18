/* The single flight of the pool start ( lot 490 ), the test suite
   walks the races with a scriptable starter: two callers at the same
   time share one start, the answer is memorized, a failure never pays
   a second start.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/render_worker/pdf_client_flight.dart';

void main() {
  test('two simultaneous callers share one start', () async {
    var starts = 0;
    final gate = ClientStartFlight<String>(() async {
      starts++;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return 'pool';
    });
    final a = gate.call();
    final b = gate.call();
    expect(starts, 1);
    expect(await a, 'pool');
    expect(await b, 'pool');
    expect(gate.done, isTrue);
    expect(gate.value, 'pool');
  });

  test('a caller after the landing never pays a second start', () async {
    var starts = 0;
    final gate = ClientStartFlight<String>(() async {
      starts++;
      return 'pool';
    });
    expect(await gate.call(), 'pool');
    expect(await gate.call(), 'pool');
    expect(starts, 1);
  });

  test('a failure is memorized, the callers after it answer null', () async {
    var starts = 0;
    final gate = ClientStartFlight<String>(() async {
      starts++;
      throw StateError('refused');
    });
    expect(await gate.call(), isNull);
    expect(await gate.call(), isNull);
    expect(starts, 1);
    expect(gate.done, isTrue);
    expect(gate.value, isNull);
  });

  test('a null answer is memorized too', () async {
    var starts = 0;
    final gate = ClientStartFlight<String>(() async {
      starts++;
      return null;
    });
    expect(await gate.call(), isNull);
    expect(await gate.call(), isNull);
    expect(starts, 1);
  });

  test('pending stays null while nobody asked', () {
    final gate = ClientStartFlight<String>(() async => 'pool');
    expect(gate.pending, isNull);
    expect(gate.done, isFalse);
  });
}
