/* The pure parts of the network gate ( lot 195 ): the url policy
   ( schemes, credentials, the local hosts of every disguise ), the
   answer rules, and the gate itself on a fake transport.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/net_gate/net_gate.dart';
import 'package:lestang_outils/core/url_policy.dart';

class _Fake implements NetTransport {
  _Fake(this.answer);
  final NetResponse answer;
  int calls = 0;
  @override
  Future<NetResponse> get(String url, {Map<String, String>? headers}) async {
    calls++;
    return answer;
  }
}

class _Failing implements NetTransport {
  @override
  Future<NetResponse> get(String url, {Map<String, String>? headers}) async {
    throw const NetException('no network in the test');
  }
}

void main() {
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
}
