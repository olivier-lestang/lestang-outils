/* The waves of one pass of the net worker ( lot 210 ): the requests
   of a pass answer eight by eight, the tail keeps its own shorter
   wave, the nine cities of the weather read in two.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/net_gate/infrastructure/net_worker_main.dart'
    show kNetPassWidth, netPassWaves;

void main() {
  test('an empty pass answers nothing', () {
    expect(netPassWaves(const <File>[]), isEmpty);
  });

  test('a pass of eight answers in one wave', () {
    final files = List.generate(8, (i) => File('req-token-$i.json'));
    final waves = netPassWaves(files);
    expect(waves.length, 1);
    expect(waves.first.length, kNetPassWidth);
  });

  test('the nine cities of the weather read in two waves ( eight then one )',
      () {
    final files = List.generate(9, (i) => File('req-token-$i.json'));
    final waves = netPassWaves(files);
    expect(waves.map((w) => w.length), [8, 1]);
  });

  test('a long pass walks in waves of eight, the tail closes it', () {
    final files = List.generate(20, (i) => File('req-token-$i.json'));
    final waves = netPassWaves(files);
    expect(waves.map((w) => w.length), [8, 8, 4]);
  });
}
