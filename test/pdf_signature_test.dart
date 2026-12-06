/* The tests of the signature verifier ( lot 241 ): the test builds
   its own RSA key, its own certificate and its own CMS, signs a
   fake document, verifies it, then tampers one byte and expects
   the failure.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_signature/pdf_signature.dart';

/* --- a mini DER writer --- */
Uint8List wLen(int l) {
  if (l < 128) return Uint8List.fromList([l]);
  final b = <int>[];
  var v = l;
  while (v > 0) {
    b.insert(0, v & 0xff);
    v >>= 8;
  }
  return Uint8List.fromList([0x80 | b.length, ...b]);
}
Uint8List wTlv(int tag, List<int> content) =>
    Uint8List.fromList([tag, ...wLen(content.length), ...content]);
Uint8List wSeq(List<List<int>> kids) =>
    wTlv(0x30, kids.expand((k) => k).toList());
Uint8List wSet(List<List<int>> kids) =>
    wTlv(0x31, kids.expand((k) => k).toList());
Uint8List wInt(BigInt v) {
  var bytes = <int>[0];
  var x = v;
  if (x > BigInt.zero) {
    bytes = <int>[];
    while (x > BigInt.zero) {
      bytes.insert(0, (x & BigInt.from(0xff)).toInt());
      x >>= 8;
    }
  }
  if (bytes.isNotEmpty && bytes[0] & 0x80 != 0) bytes.insert(0, 0);
  return wTlv(0x02, bytes);
}
Uint8List wOid(String dotted) {
  final parts = dotted.split('.').map(int.parse).toList();
  final out = <int>[parts[0] * 40 + parts[1]];
  for (var i = 2; i < parts.length; i++) {
    var v = parts[i];
    final stack = <int>[v & 0x7f];
    v >>= 7;
    while (v > 0) {
      stack.add(0x80 | (v & 0x7f));
      v >>= 7;
    }
    for (var j = stack.length - 1; j >= 0; j--) {
      out.add(stack[j]);
    }
  }
  return wTlv(0x06, out);
}
Uint8List wNull() => wTlv(0x05, const []);
Uint8List wOctet(List<int> b) => wTlv(0x04, b);
Uint8List wBitRaw(List<int> der) => wTlv(0x03, [0, ...der]);
Uint8List wUtf8(String s) => wTlv(0x0c, utf8.encode(s));
Uint8List wUtc(DateTime d) {
  final u = d.toUtc();
  String two(int v) => v.toString().padLeft(2, '0');
  return wTlv(0x17,
      utf8.encode('${two(u.year % 100)}${two(u.month)}${two(u.day)}'
          '${two(u.hour)}${two(u.minute)}${two(u.second)}Z'));
}
Uint8List wCtx0(List<int> content) => wTlv(0xa0, content);
Uint8List wName(String cn) =>
    wSeq([wSet([wSeq([wOid('2.5.4.3'), wUtf8(cn)])])]);

/* --- a tiny RSA keygen ( test only, 512-bit modulus ) --- */
bool isPrime(BigInt n, Random rng) {
  if (n < BigInt.two) return false;
  for (final p in [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37]) {
    final bp = BigInt.from(p);
    if (n == bp) return true;
    if (n % bp == BigInt.zero) return false;
  }
  var d = n - BigInt.one;
  var r = 0;
  while (d.isEven) {
    d >>= 1;
    r++;
  }
  for (var i = 0; i < 8; i++) {
    final a =
        BigInt.from(2 + rng.nextInt(1000)) % (n - BigInt.from(4)) +
            BigInt.two;
    var x = a.modPow(d, n);
    if (x == BigInt.one || x == n - BigInt.one) continue;
    var ok = false;
    for (var j = 0; j < r - 1; j++) {
      x = x.modPow(BigInt.two, n);
      if (x == n - BigInt.one) {
        ok = true;
        break;
      }
    }
    if (!ok) return false;
  }
  return true;
}
BigInt genPrime(int bits, Random rng) {
  while (true) {
    var c = BigInt.zero;
    for (var i = 0; i < bits; i++) {
      if (rng.nextBool()) c |= BigInt.one << i;
    }
    c |= BigInt.one << (bits - 1);
    c |= BigInt.one;
    if (isPrime(c, rng)) return c;
  }
}

void main() {
  test('a signed document verifies, a tampered one does not', () {
    final rng = Random(20261206);
    final p = genPrime(256, rng);
    final q = genPrime(256, rng);
    final n = p * q;
    final phi = (p - BigInt.one) * (q - BigInt.one);
    final e = BigInt.from(65537);
    final d = e.modInverse(phi);
    final k = (n.bitLength + 7) ~/ 8;
    Uint8List rsaSign(List<int> message) {
      final digest = sha256.convert(message).bytes;
      final pfx = hex.decode('3031300d060960864801650304020105000420');
      final ps = k - pfx.length - digest.length - 3;
      final em = <int>[
        0, 1, ...List.filled(ps, 0xff), 0, ...pfx, ...digest,
      ];
      var m = BigInt.zero;
      for (final b in em) {
        m = (m << 8) | BigInt.from(b);
      }
      var s = m.modPow(d, n);
      final out = <int>[];
      for (var i = 0; i < k; i++) {
        out.insert(0, (s & BigInt.from(0xff)).toInt());
        s >>= 8;
      }
      return Uint8List.fromList(out);
    }
    final name = wName('Olivier Test');
    final spki = wSeq([
      wSeq([wOid(oidRsaEncryption), wNull()]),
      wBitRaw(wSeq([wInt(n), wInt(e)])),
    ]);
    final tbs = wSeq([
      wCtx0(wInt(BigInt.from(2))),
      wInt(BigInt.from(1)),
      wSeq([wOid(oidSha256Rsa), wNull()]),
      name,
      wSeq(
          [wUtc(DateTime.utc(2026, 1, 1)), wUtc(DateTime.utc(2036, 1, 1))]),
      name,
      spki,
    ]);
    final certDer = wSeq([
      tbs,
      wSeq([wOid(oidSha256Rsa), wNull()]),
      wBitRaw(rsaSign(tbs)),
    ]);
    final prefix = utf8.encode('%PDF-1.7 fake signed');
    final suffix = utf8.encode('trailer end %%EOF');
    const gap = 16384;
    final pdf = Uint8List.fromList(
        [...prefix, ...List<int>.filled(gap, 0), ...suffix]);
    final br = [0, prefix.length, prefix.length + gap, suffix.length];
    final content = Uint8List.fromList([...prefix, ...suffix]);
    final contentDigest = sha256.convert(content).bytes;
    final attrsContent = <int>[
      ...wSeq([
        wOid(oidAttrContentType),
        wSet([wOid(oidPkcs7Data)]),
      ]),
      ...wSeq([
        wOid(oidAttrMessageDigest),
        wSet([wOctet(contentDigest)]),
      ]),
      ...wSeq([
        wOid(oidAttrSigningTime),
        wSet([wUtc(DateTime.utc(2026, 12, 6))]),
      ]),
    ];
    final attrsSet = wTlv(0x31, attrsContent);
    final signerInfo = wSeq([
      wInt(BigInt.one),
      wSeq([name, wInt(BigInt.from(1))]),
      wSeq([wOid('2.16.840.1.101.3.4.2.1'), wNull()]),
      wTlv(0xa0, attrsContent),
      wSeq([wOid(oidSha256Rsa), wNull()]),
      wOctet(rsaSign(attrsSet)),
    ]);
    final signedData = wSeq([
      wInt(BigInt.one),
      wSet([wSeq([wOid('2.16.840.1.101.3.4.2.1'), wNull()])]),
      wSeq([wOid(oidPkcs7Data)]),
      wTlv(0xa0, certDer),
      wSet([signerInfo]),
    ]);
    final cms = wSeq([wOid(oidPkcs7SignedData), wCtx0(signedData)]);
    final raw = <String, dynamic>{
      'byteRange': br,
      'contents': hex.encode(cms),
    };
    final ok = verifyOne(pdf, raw, now: DateTime.utc(2026, 12, 6));
    expect(ok.valid, true, reason: ok.reason);
    expect(ok.reason, 'ok');
    expect(ok.signer, 'CN=Olivier Test');
    expect(ok.trusted, false);
    expect(ok.certFingerprint.length, 64);
    expect(ok.signedAt, startsWith('2026-12-06'));
    final trusted = verifyOne(pdf, raw,
        trusted: {ok.certFingerprint}, now: DateTime.utc(2026, 12, 6));
    expect(trusted.trusted, true);
    expect(trusted.valid, true);
    final bad = Uint8List.fromList(pdf);
    bad[bad.length - 3] ^= 0x01;
    final ko = verifyOne(bad, raw, now: DateTime.utc(2026, 12, 6));
    expect(ko.valid, false);
    final late = verifyOne(pdf, raw, now: DateTime.utc(2040, 1, 1));
    expect(late.valid, false);
    expect(late.reason, 'expired');
    final infos = verifyPdfSignatures(pdf, [raw],
        now: DateTime.utc(2026, 12, 6));
    expect(infos.length, 1);
    expect(infos.first.valid, true);
  });
}
