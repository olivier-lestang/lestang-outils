/* Lot 582: the net family walks one file. Every original
   file keeps its header, its tests and its assertions
   verbatim below; its top-level declarations walk the
   top level of this file ( the lesson of the lot 581: a
   const demoted to a local of a closure reddens the
   analyze ), a colliding name walks the prefix of the
   original lot of its file. The ceiling pin of the
   living comment walks here too (3 sources, 311-582).
   SPDX-License-Identifier: MIT. */

import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/net_gate/net_gate.dart';
import 'package:lestang_outils/core/url_policy.dart';
import 'dart:io';
import 'package:lestang_outils/core/net_gate/infrastructure/net_worker_main.dart' show kNetPassWidth, netPassWaves;

// original file: net_gate_any_status_test.dart ( declarations hoisted, lot 582 )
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

// original file: net_policy_test.dart ( declarations hoisted, lot 582 )
class _Fake implements NetTransport {
  _Fake(this.answer);
  final NetResponse answer;
  int calls = 0;
  @override
  Future<NetResponse> get(
    String url, {
    Map<String, String>? headers,
    int? maxBytes,
    bool truncated = false,
    bool anyStatus = false,
  }) async {
    calls++;
    return answer;
  }
}

class _Failing implements NetTransport {
  @override
  Future<NetResponse> get(
    String url, {
    Map<String, String>? headers,
    int? maxBytes,
    bool truncated = false,
    bool anyStatus = false,
  }) async {
    throw const NetException('no network in the test');
  }
}

/* lot 257: a fake that answers a windowed body: it records what the
   gate passed ( the cap, the window ) and answers a fixed body */
class _Window implements NetTransport {
  _Window(this.bodyBytes, {this.answerTruncated = true});
  final int bodyBytes;
  final bool answerTruncated;
  int? seenMaxBytes;
  bool sawWindow = false;
  @override
  Future<NetResponse> get(
    String url, {
    Map<String, String>? headers,
    int? maxBytes,
    bool truncated = false,
    bool anyStatus = false,
  }) async {
    seenMaxBytes = maxBytes;
    sawWindow = truncated;
    return NetResponse(
      status: 200,
      body: Uint8List(bodyBytes),
      finalUrl: url,
      truncated: answerTruncated,
    );
  }
}

void main() {
  group('net gate any status', () {
    // original file: net_gate_any_status_test.dart
    /* The tests of the walls of the gate ( lot 271 ): the favicon
       harvest reads the body of an error page ( the 403 of darty
       carries its logo, the 404 of boulanger its static package ),
       the caller asks for it with anyStatus. Pure, no network: a
       fake transport answers the calls, the policy and the cap stay
       armed.
       SPDX-License-Identifier: MIT. */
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
  });

  group('net policy', () {
    // original file: net_policy_test.dart
    /* The pure parts of the network gate ( lot 195 ): the url policy
       ( schemes, credentials, the local hosts of every disguise ), the
       answer rules, and the gate itself on a fake transport.
       SPDX-License-Identifier: MIT. */
    const policy = NetPolicy();

    test('only http and https leave the app', () {
      expect(policy.checkUrl('https://example.com/a'), NetVerdict.allowed);
      expect(policy.checkUrl('http://example.com'), NetVerdict.allowed);
      expect(policy.checkUrl('file:///etc/passwd'), NetVerdict.badScheme);
      expect(policy.checkUrl('ftp://example.com'), NetVerdict.badScheme);
      expect(policy.checkUrl('javascript:alert(1)'), NetVerdict.badScheme);
      expect(policy.checkUrl('data:text/html,x'), NetVerdict.badScheme);
      expect(policy.checkUrl('pas une url :::'), NetVerdict.badUrl);
      expect(policy.checkUrl('https:///no-host'), NetVerdict.noHost);
      expect(policy.checkUrl('https://user:pass@example.com'),
          NetVerdict.userinfo);
    });

    test('the local hosts are refused in every disguise', () {
      for (final h in [
        'localhost',
        'foo.localhost',
        'x.local',
        'nas.lan',
        'printer.home',
        'wiki.corp',
        'db.internal',
        '127.0.0.1',
        '127.1.2.3',
        '10.0.0.5',
        '172.16.0.1',
        '172.31.255.255',
        '192.168.1.1',
        '169.254.169.254',
        '0.0.0.0',
        '100.64.0.1',
        '2130706433', /* 127.0.0.1 en decimal */
        '0x7f000001', /* 127.0.0.1 en hexa */
        '017700000001', /* 127.0.0.1 en octal */
        '::1',
        'fe80::1',
        'fd00::1',
      ]) {
        /* the IPv6 literals travel inside brackets, the RFC 3986 way:
           an unbracketed double colon is not an authority at all and
           the verdict would read badUrl instead of blockedHost */
        final u = h.contains(':') ? 'http://[$h]/' : 'http://$h/';
        expect(policy.checkUrl(u), NetVerdict.blockedHost, reason: h);
      }
      /* 172.15 and 172.32 are public, they leave */
      expect(policy.checkUrl('http://172.15.0.1/'), NetVerdict.allowed);
      expect(policy.checkUrl('http://172.32.0.1/'), NetVerdict.allowed);
      expect(policy.checkUrl('https://8.8.8.8/dns'), NetVerdict.allowed);
      expect(policy.checkUrl('https://example.com./x'), NetVerdict.allowed);
    });

    test('the answers must be 2xx and under the cap', () {
      expect(policy.responseAllowed(200, 10), isTrue);
      expect(policy.responseAllowed(299, 10), isTrue);
      expect(policy.responseAllowed(301, 10), isFalse);
      expect(policy.responseAllowed(404, 10), isFalse);
      expect(policy.responseAllowed(200, policy.maxBytes), isTrue);
      expect(policy.responseAllowed(200, policy.maxBytes + 1), isFalse);
    });

    test('the gate refuses a bad url before any call', () async {
      final t = _Fake(NetResponse(
          status: 200, body: Uint8List(0), finalUrl: 'https://x/'));
      final g = NetGate(t);
      await expectLater(
          g.get('http://127.0.0.1/'), throwsA(isA<NetException>()));
      await expectLater(
          g.get('file:///etc/passwd'), throwsA(isA<NetException>()));
      expect(t.calls, 0);
    });

    test('the gate accepts a good answer and refuses a bad one', () async {
      final ok = _Fake(NetResponse(
          status: 200,
          body: Uint8List.fromList([123, 125]), /* {} */
          finalUrl: 'https://example.com/'));
      final g = NetGate(ok);
      final r = await g.get('https://example.com/');
      expect(r.status, 200);
      expect(await g.getJson('https://example.com/'), isA<Map>());
      expect(ok.calls, 2);
      final ko = _Fake(NetResponse(
          status: 500, body: Uint8List(0), finalUrl: 'https://example.com/'));
      final g2 = NetGate(ko);
      await expectLater(
          g2.get('https://example.com/'), throwsA(isA<NetException>()));
      final big = _Fake(NetResponse(
          status: 200,
          body: Uint8List(policy.maxBytes + 1),
          finalUrl: 'https://example.com/'));
      final g3 = NetGate(big);
      await expectLater(
          g3.get('https://example.com/'), throwsA(isA<NetException>()));
    });

    test('a transport failure surfaces as a NetException path', () async {
      final g = NetGate(_Failing());
      await expectLater(
          g.get('https://example.com/'), throwsA(isA<NetException>()));
    });

    test('the shared url policy allows only the web schemes', () {
      expect(schemeAllowed('https://example.com'), isTrue);
      expect(schemeAllowed('http://example.com'), isTrue);
      expect(schemeAllowed('file:///x'), isFalse);
      expect(schemeAllowed('mailto:a@b.c'), isFalse);
      expect(domainOf('https://www.Example.COM/a'), 'example.com');
      expect(urlAllows(urlAllowAdd([], 'Example.com'), 'example.COM'), isTrue);
    });

    /* lot 261: the entry door of the shortcuts asks the scheme of the
       raw address before its repair, the message of the dialog names
       the scheme it refuses */
    test('the entry door refuses the schemes the web refuses', () {
      expect(nonWebSchemeOf('ftp://example.fr'), 'ftp');
      expect(nonWebSchemeOf('FILE:///C:/x.pdf'), 'file');
      expect(nonWebSchemeOf('mailto:toto@example.fr'), 'mailto');
      expect(nonWebSchemeOf('javascript:alert(1)'), 'javascript');
      expect(nonWebSchemeOf('smb://serveur/part'), 'smb');
      expect(nonWebSchemeOf('  ftp://example.fr  '), 'ftp');
      expect(nonWebSchemeOf('C:\\Users\\olivl\\x.pdf'), 'c');
    });

    test('the entry door lets the repair keep its addresses', () {
      expect(nonWebSchemeOf(''), isNull);
      expect(nonWebSchemeOf('example.fr'), isNull);
      expect(nonWebSchemeOf('www.example.fr'), isNull);
      expect(nonWebSchemeOf('https://example.fr'), isNull);
      expect(nonWebSchemeOf('HTTP://example.fr'), isNull);
      expect(nonWebSchemeOf('localhost:8080'), isNull);
      expect(nonWebSchemeOf('example.fr:8080/page'), isNull);
    });

    test('a windowed call accepts a truncated answer', () async {
      final w = _Window(256 * 1024);
      final g = NetGate(w);
      final r = await g.get('https://example.com/big',
          maxBytes: 256 * 1024, truncated: true);
      expect(r.truncated, isTrue);
      expect(w.sawWindow, isTrue);
      expect(w.seenMaxBytes, 256 * 1024);
    });

    test('a plain call never accepts a truncated answer', () async {
      final g = NetGate(_Window(1024));
      await expectLater(g.get('https://example.com/big'),
          throwsA(isA<NetException>()));
    });

    test('a per-call cap tightens the policy, never raises it', () async {
      final tight = _Window(64);
      await NetGate(tight).get('https://example.com/x',
          maxBytes: 64, truncated: true);
      expect(tight.seenMaxBytes, 64);
      final raised = _Window(64);
      await NetGate(raised).get('https://example.com/y',
          maxBytes: 64 * 1024 * 1024, truncated: true);
      /* a cap above the policy arrives as the policy itself: null */
      expect(raised.seenMaxBytes, isNull);
    });

    test('a tightened cap refuses the body that walks over it', () async {
      final g = NetGate(_Window(4096, answerTruncated: false));
      await expectLater(
          g.get('https://example.com/x', maxBytes: 1024),
          throwsA(isA<NetException>()));
    });
  });

  group('net worker waves', () {
    // original file: net_worker_waves_test.dart
    /* The waves of one pass of the net worker ( lot 210 ): the requests
       of a pass answer eight by eight, the tail keeps its own shorter
       wave, the nine cities of the weather read in two.
       SPDX-License-Identifier: MIT. */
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
  });
}
