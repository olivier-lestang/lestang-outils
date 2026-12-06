/* The tests of the walls of the gate ( lot 271 ): the favicon
   harvest reads the body of an error page ( the 403 of darty
   carries its logo, the 404 of boulanger its static package ),
   the caller asks for it with anyStatus. Pure, no network: a
   fake transport answers the calls, the policy and the cap stay
   armed.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/net_gate/net_gate.dart';

/* one fake transport: the answers wait in line, each call pops
   the next one, the cap of the call cuts the body like a window */
class _FakeTransport implements NetTransport {
  _FakeTransport(this.answers);
  final List<(int, Uint8List)> answers;
  int calls = 0;

  @override
  Future<NetResponse> get(String url,
      {Map<String, String>? headers,
      int? maxBytes,
      bool truncated = false,
      bool anyStatus = false}) async {
    final (status, body) = answers[calls++];
    var take = body.length;
    final mb = maxBytes;
    if (mb != null && mb < take) take = mb;
    return NetResponse(
        status: status,
        body: Uint8List.sublistView(body, 0, take),
        finalUrl: url,
        truncated: truncated);
  }
}

void main() {
  test('the gate throws the 403 of a wall by default', () async {
    final gate = NetGate(_FakeTransport([
      (403, Uint8List.fromList('the wall'.codeUnits)),
    ]));
    await expectLater(
        gate.get('https://www.darty.com'),
        throwsA(isA<NetException>().having(
            (e) => e.message, 'message', contains('403'))));
  });

  test('the caller that asks reads the body of the wall', () async {
    final wall =
        Uint8List.fromList('<link rel="icon">'.codeUnits);
    final gate = NetGate(_FakeTransport([(403, wall)]));
    final r = await gate.get('https://www.darty.com', anyStatus: true);
    expect(r.status, 403);
    expect(r.body, wall);
  });

  test('the cap stays armed on the body of a wall', () async {
    final big = Uint8List(5 * 1024 * 1024);
    final gate = NetGate(_FakeTransport([(403, big)]));
    await expectLater(
        gate.get('https://www.darty.com', anyStatus: true),
        throwsA(isA<NetException>()));
  });

  test('the per-call cap tightens even for a wall', () async {
    final wall = Uint8List(1024);
    final gate = NetGate(_FakeTransport([(404, wall)]));
    final r = await gate.get('https://www.boulanger.com',
        maxBytes: 512, anyStatus: true);
    expect(r.status, 404);
    expect(r.body.length, 512);
  });

  test('the url verdict never bends, even for a wall', () async {
    final gate = NetGate(_FakeTransport([(200, Uint8List(0))]));
    await expectLater(
        gate.get('http://localhost/x', anyStatus: true),
        throwsA(isA<NetException>()));
  });

  test('a windowed wall answers its head', () async {
    final wall =
        Uint8List.fromList('<link rel="icon">'.codeUnits);
    final gate = NetGate(_FakeTransport([(403, wall)]));
    final r = await gate.get('https://www.darty.com',
        maxBytes: 8, truncated: true, anyStatus: true);
    expect(r.status, 403);
    expect(r.truncated, isTrue);
    expect(r.body.length, 8);
  });
}
