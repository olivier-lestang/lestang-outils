/* The tests of the signature verifier ( lot 241 ): the test builds
   its own RSA key, its own certificate and its own CMS, signs a
   fake document, verifies it, then tampers one byte and expects
   the failure.
    */
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_signature/pdf_signature.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart'
    show readSignaturesRaw;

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
  /* Lot 604: the twin of the native signature core. The worker
     self-test walks these very vectors in C++ ( the fixed generator
     of tools/ci/sig_vector_gen.py, its primes are constants ); this
     test proves the Dart verifier answers the same verdicts on the
     same bytes, so the route of the lot 605 can swap the engine
     without moving the truth. */
  test('the lot 604 parity vectors answer the same verdicts', () {
    final doc = Uint8List.fromList(hex.decode(
      '4c657374616e67207369676e61747572652070617269747920766563746f7220'
      '3630343a200000000000746865206e61746976652077616c6b20747275737473'
      '206e6f206f6e652e747261696c696e67206279746573206f7574736964652074'
      '68652072616e6765'));
    final cms = hex.decode(
      '3082036d06092a864886f70d010702a082035e3082035a3021020101310f300d'
      '06096086480165030402010500300b06092a864886f70d010701a082023f3082'
      '011c3081c7a003020102020102300d06092a864886f70d01010b050030173115'
      '301306035504030c0c4c657374616e6720526f6f74301e170d32363031303130'
      '30303030305a170d3237303130313030303030305a3017311530130603550403'
      '0c0c4c657374616e67204c656166305c300d06092a864886f70d010101050003'
      '4b0030480241009286155f940e07528f19144800238f81eed0a1bffc2d3695d6'
      '753b1a320cdc5ce880093a7d7547c7d644fb73db25d117e7cc6fa9f4b795c0bd'
      '00e4c3cdc764290203010001300d06092a864886f70d01010b050003410010e3'
      '90f5859487efc090909bff4cd872c4d9cb867a3854d7fd031e33c0eea3f58245'
      '0257de02a0ba78512536ad7da8966677a527736830453beed6e1be40bcda3082'
      '011b3081c6a003020102020101300d06092a864886f70d01010b050030173115'
      '301306035504030c0c4c657374616e6720526f6f74301e170d32363031303130'
      '30303030305a170d3237303130313030303030305a3017311530130603550403'
      '0c0c4c657374616e6720526f6f74305b300d06092a864886f70d010101050003'
      '4a003047024075e2c9ef633279b5daa3039f66488e97aa66ffe23a90187305b8'
      '283f59a0633c9c7a813dab3ab431ca6b9e277cabb2e0c2831e973671fe9bea3b'
      'd87e075bd8db0203010001300d06092a864886f70d01010b05000341001b7b7c'
      '61a6e6c2f9df9b303ab58c327f4ddb749a5c7c4b6216b61c37436d04cffe093d'
      '05d79c1793507645d12c384749351b57e3890540ec717f7457adf0c6a73181f1'
      '3081ee020101301c30173115301306035504030c0c4c657374616e6720526f6f'
      '74020102300d06096086480165030402010500a06b301a06092a864886f70d01'
      '0903310d300b06092a864886f70d010701301c06092a864886f70d010905310f'
      '170d3236303631353132303030305a302f06092a864886f70d01090431220420'
      '843a4123a3bfd2c00d9a79839adbdc7a2c425d817f83086540deac75db5a3f71'
      '300d06092a864886f70d01010b050004401758d678f80168d39e7aea54ef4f9d'
      '29c3d41d7fd611d3238c7f86ebd3260fcba927400f40ce7e88077c76068ebd21'
      'e07abef8b10d1120798dacdc1f6f80fa7a');
    final cmsNoCerts = hex.decode(
      '3082012a06092a864886f70d010702a082011b308201173021020101310f300d'
      '06096086480165030402010500300b06092a864886f70d0107013181f13081ee'
      '020101301c30173115301306035504030c0c4c657374616e6720526f6f740201'
      '02300d06096086480165030402010500a06b301a06092a864886f70d01090331'
      '0d300b06092a864886f70d010701301c06092a864886f70d010905310f170d32'
      '36303631353132303030305a302f06092a864886f70d01090431220420843a41'
      '23a3bfd2c00d9a79839adbdc7a2c425d817f83086540deac75db5a3f71300d06'
      '092a864886f70d01010b050004401758d678f80168d39e7aea54ef4f9d29c3d4'
      '1d7fd611d3238c7f86ebd3260fcba927400f40ce7e88077c76068ebd21e07abe'
      'f8b10d1120798dacdc1f6f80fa7a');
    const byteRange = [0, 37, 42, 30];
    final at = DateTime.utc(2026, 7, 1);
    const leafFingerprint = '198a4fa1ff5d80c36862291f4be0fbc527c1fa02a449e9d032213553eb93ebde';
    final raw = <String, dynamic>{
      'byteRange': byteRange,
      'contents': hex.encode(cms),
    };
    final ok = verifyOne(doc, raw, trusted: {leafFingerprint}, now: at);
    expect(ok.valid, true, reason: ok.reason);
    expect(ok.reason, 'ok');
    expect(ok.trusted, true);
    expect(ok.signer, 'CN=Lestang Leaf');
    expect(ok.issuer, 'CN=Lestang Root');
    expect(ok.notBefore, '2026-01-01T00:00:00.000Z');
    expect(ok.notAfter, '2027-01-01T00:00:00.000Z');
    expect(ok.signedAt, '2026-06-15T12:00:00.000Z');
    expect(ok.certFingerprint, leafFingerprint);
    final bare = verifyOne(doc, raw, now: at);
    expect(bare.valid, true);
    expect(bare.trusted, false);
    final tampered = Uint8List.fromList(doc);
    tampered[0] ^= 1;
    final digestCase = verifyOne(tampered, raw, now: at);
    expect(digestCase.valid, false);
    expect(digestCase.reason, 'digest');
    final brokenCms = Uint8List.fromList(cms);
    brokenCms[brokenCms.length - 1] ^= 0xff;
    final signatureCase = verifyOne(doc, {
      'byteRange': byteRange,
      'contents': hex.encode(brokenCms),
    }, now: at);
    expect(signatureCase.valid, false);
    expect(signatureCase.reason, 'signature');
    /* the chain: the root certificate rides second in the bundle, at
       the fixed offset 350 of the vector, 287 bytes long; the last
       byte of its DER walks the signature it left */
    final chainCms = Uint8List.fromList(cms);
    chainCms[350 + 287 - 1] ^= 0xff;
    final chainCase = verifyOne(doc, {
      'byteRange': byteRange,
      'contents': hex.encode(chainCms),
    }, now: at);
    expect(chainCase.valid, false);
    expect(chainCase.reason, 'chain');
    final noCerts = verifyOne(doc, {
      'byteRange': byteRange,
      'contents': hex.encode(cmsNoCerts),
    }, now: at);
    expect(noCerts.valid, false);
    expect(noCerts.reason, 'no-cert');
    final late = verifyOne(doc, raw, now: DateTime.utc(2028, 1, 1));
    expect(late.valid, false);
    expect(late.reason, 'expired');
    final badDict = verifyOne(doc, {
      'byteRange': [0, 37, 42],
      'contents': hex.encode(cms),
    }, now: at);
    expect(badDict.valid, false);
    expect(badDict.reason, 'bad-sig-dict');
    final badCms = verifyOne(doc, {
      'byteRange': byteRange,
      'contents': '3082000100',
    }, now: at);
    expect(badCms.valid, false);
    expect(badCms.reason, 'bad-cms');
    final lying = verifyOne(doc, {
      'byteRange': [0, 37, 42, 900],
      'contents': hex.encode(cms),
    }, now: at);
    expect(lying.valid, false);
    expect(lying.reason, 'error');
    final infos = verifyPdfSignatures(doc, [raw],
        trusted: {leafFingerprint}, now: at);
    expect(infos.length, 1);
    expect(infos.first.valid, true);
    expect(infos.first.trusted, true);
  });

  test('the lot 605 route reads the raw signatures of the fixture', () {
    /* Lot 605: the CI fixture of the native probe walks the same raw
       read the confined pool answers off macOS: the xref-based walk
       finds the /Sig dictionary of the file, its ByteRange and its
       CMS verify against the bytes of the file, the trusted
       fingerprint of the ask walks the verdict. */
    final bytes = File('test/corpus/pdf-render-probe.pdf').readAsBytesSync();
    final raws = readSignaturesRaw(bytes);
    expect(raws.length, 1);
    final raw = raws.first;
    expect(raw['byteRange'], [0, 1134, 2910, 387]);
    final contents = hex.decode(raw['contents'] as String);
    expect(contents.length, 887);
    final at = DateTime.utc(2026, 12, 25);
    final info = verifyOne(bytes, raw, trusted: {'1db92f840b03dfe9c609a8cdbe61faa0c85731f8a27efd0670db83b383bfcbad'}, now: at);
    expect(info.valid, true);
    expect(info.reason, 'ok');
    expect(info.trusted, true);
    expect(info.signer, 'CN=Lestang Probe Leaf');
    expect(info.notAfter, '2049-01-01T00:00:00.000Z');
  });
}
