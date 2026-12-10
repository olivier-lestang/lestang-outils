/* Lot 341: the tests of the rules of the machine. The formula
   of the ceiling walks INJECTED cores and ram, the parser of
   /proc/meminfo walks a fixture, the probe itself answers or
   stays null ( the Linux CI runner walks /proc/meminfo for real,
   the Windows and macOS probes answer the machines of Olivier ).
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/ocr/ocr_machine.dart';

void main() {
  test('the meminfo parser reads the total of the machine', () {
    const fixture = 'MemTotal:       16326452 kB\n'
        'MemFree:         2412836 kB\n'
        'MemAvailable:    8102212 kB\n';
    expect(parseMeminfoKb(fixture), 16326452);
    /* a text without the line answers null, never a crash */
    expect(parseMeminfoKb('MemFree: 2412836 kB\n'), isNull);
    expect(parseMeminfoKb(''), isNull);
  });

  test('the ceiling answers the cores', () {
    /* two logical cores stay for the editor and its render
       worker: the tiny machine carries one */
    expect(ocrPoolCeiling(cores: 2, memoryMb: 16384), 1);
    expect(ocrPoolCeiling(cores: 4, memoryMb: 16384), 2);
    /* the logical cores halve themselves: eight logical cores
       answer four inference threads */
    expect(ocrPoolCeiling(cores: 8, memoryMb: 16384), 4);
    expect(ocrPoolCeiling(cores: 12, memoryMb: 32768), 6);
    /* the hard cap answers the fat machine */
    expect(ocrPoolCeiling(cores: 16, memoryMb: 32768), 8);
    expect(ocrPoolCeiling(cores: 32, memoryMb: 65536), 8);
  });

  test('the ceiling answers the ram', () {
    /* a starved machine carries fewer workers than its cores
       say: the pool never touches the reserved gigabyte */
    expect(ocrPoolCeiling(cores: 8, memoryMb: 2048), 2);
    expect(ocrPoolCeiling(cores: 4, memoryMb: 1536), 1);
  });

  test('a machine without a probe walks the cores alone', () {
    expect(ocrPoolCeiling(cores: 8, memoryMb: null), 4);
    expect(ocrPoolCeiling(cores: 12, memoryMb: null), 6);
  });

  test('the probe of the machine answers or stays honest', () {
    final m = systemMemoryMb();
    expect(m == null || m > 0, isTrue);
  });
}
