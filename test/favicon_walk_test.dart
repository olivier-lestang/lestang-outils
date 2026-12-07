/* The tests of the wave of the favicon walks ( lot 272 ): the
   walks queue behind a small gate ( the tile wave of a big
   board buried the worker under twenty five pages ), the
   failure of a transport never memoizes its host ( a dead
   worker is not the verdict of a chain ). Pure, no network.
   SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/favicon.dart';
import 'package:lestang_outils/core/net_gate/net_gate.dart';

void main() {
  test('the walk limit stays small, the worker breathes', () {
    expect(kFaviconWalkLimit, greaterThan(0));
    expect(kFaviconWalkLimit, lessThan(9));
  });

  test('a dead worker or a timeout is infra, a verdict is not',
      () {
    expect(
        faviconInfraFailure(const NetException('net worker: worker died',
            infra: true)),
        isTrue);
    expect(faviconInfraFailure(TimeoutException('x')), isTrue);
    expect(faviconInfraFailure(const SocketException('x')), isTrue);
    expect(
        faviconInfraFailure(
            const NetException('answer refused (403)')),
        isFalse);
    expect(faviconInfraFailure(const HttpException('x')), isFalse);
    expect(faviconInfraFailure(const FileSystemException('x')),
        isFalse);
  });

  test('the net exception keeps its message and its silence', () {
    const e = NetException('answer refused (403)');
    expect(e.infra, isFalse);
    expect(e.toString(), 'NetException: answer refused (403)');
  });
}
