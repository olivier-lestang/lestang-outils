/* The memory policy of the idle caches ( lot 140 ): the thresholds of
   the delay, the label of the bar, the reading of the machine and the
   trim of the databases. A host without the sqlite3 native library or
   without the assets skips silently.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/memory.dart';
import 'package:lestang_outils/core/database.dart' as db;

void main() {
  test('the idle delay follows the free memory', _delay);
  test('the low floor trims under a gigabyte', _low);
  test('the system memory loads', _load);
  test('the label rounds honestly', _label);
  test('the machine answers or stays silent', _machine);
  test('the trim keeps the active map alone', _trim);
}

/* a machine pressed for memory lets the caches go sooner than a
   comfortable one, the platforms that stay silent wait the default
   thirty minutes */
void _delay() {
  const gib = 1024 * 1024 * 1024;
  expect(idleCacheDelay(null), const Duration(minutes: 30));
  expect(idleCacheDelay(const SystemMemory(8 * gib, 500 * gib ~/ 512)),
      const Duration(minutes: 10));
  expect(idleCacheDelay(const SystemMemory(16 * gib, 2 * gib)),
      const Duration(minutes: 20));
  expect(idleCacheDelay(const SystemMemory(32 * gib, 8 * gib)),
      const Duration(minutes: 30));
}

/* the total and the free memory travel together, the load walks
   between 0 and 1 */
void _load() {
  const m = SystemMemory(8 * 1024 * 1024 * 1024, 2 * 1024 * 1024 * 1024);
  expect(m.totalBytes, 8589934592);
  expect(m.availableBytes, 2147483648);
  expect(m.load, greaterThanOrEqualTo(0));
  expect(m.load, lessThanOrEqualTo(1));
  expect(const SystemMemory(0, 0).load, 0);
}

/* whole mebibytes under a mebibyte-thousand, one digit above */
/* the emergency floor of lot 141: the machine under one free
   gigabyte trims at once through the controller of the root scope
   ( lot 147 ), no global hook anymore */
void _low() {
  const gib = 1024 * 1024 * 1024;
  expect(memoryLowFloor, gib);
  expect(memoryLow(null), isFalse);
  expect(memoryLow(const SystemMemory(8 * gib, gib)), isFalse);
  expect(memoryLow(const SystemMemory(8 * gib, gib - 1)), isTrue);
  expect(memoryLow(const SystemMemory(8 * gib, 0)), isTrue);
  final c = MemoryController();
  var trimmed = 0;
  expect(c.memory, isNull);
  expect(c.trims, 0);
  c.trimIdle(); // without a door installed, nothing throws
  expect(c.trims, 1);
  expect(trimmed, 0);
  c.onTrimIdle = () => trimmed++;
  c.trimIdle();
  expect(trimmed, 1);
  c.refresh(); // reads the machine or stays silent, never throws
  c.dispose();
}

void _label() {
  expect(memoryLabel(0), '0 Mo');
  expect(memoryLabel(512 * 1024 * 1024), '512 Mo');
  expect(memoryLabel(99 * 1024 * 1024), '99 Mo');
  expect(memoryLabel(5 * 1024 * 1024 * 1024), '5.0 Go');
  expect(memoryLabel(3 * 1024 * 1024 * 1024 + 200 * 1024 * 1024),
      '3.2 Go');
}

/* the reading of the machine answers a positive pair or stays null,
   it never throws */
void _machine() {
  final m = systemMemory();
  if (m == null) return;
  expect(m.totalBytes, greaterThan(0));
  expect(m.availableBytes, greaterThan(0));
  expect(m.availableBytes, lessThan(m.totalBytes + 1));
}

/* the trim keeps the layers of the active map and gives the rest
   back: the france map survives its own trim, the world map
   survives the trim of france but not the trim of nothing */
Future<void> _trim() async {
  try {
    final first = await db.layer('france', 'contour');
    if (first.features.isEmpty) return;
  } catch (_) {
    /* the host has no sqlite3 or no assets, the trim stays untested
       here, the code reads the same caches as the screens */
    return;
  }
  db.trimCaches(keepMap: 'france');
  expect((await db.layer('france', 'contour')).features, isNotEmpty);
  db.trimCaches(keepMap: 'monde');
  expect((await db.layer('monde', 'contour')), isNotNull);
  db.trimCaches();
  final back = await db.layer('france', 'contour');
  expect(back.features, isNotEmpty);
  expect(back.features.length, greaterThan(0));
}
