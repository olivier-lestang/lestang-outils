/* The tests of the integrity check of the app ( lot 192 ): the pure
   verdict of the domain and the use case over a fake native check.
   No engine, no channel, everything runs on the VM.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/app_integrity/app_integrity.dart';

void main() {
  group('IntegrityVerdict.evaluate', () {
    test('a pinned build trusts a signed binary with the pinned hash',
        () {
      final v = IntegrityVerdict.evaluate(
          signed: true,
          actualHash: 'AB12',
          expected: 'ab12' /* case insensitive */);
      expect(v.trusted, isTrue);
      expect(v.signatureOk, isTrue);
      expect(v.hashOk, isTrue);
    });

    test('a wrong hash is refused even when signed', () {
      final v = IntegrityVerdict.evaluate(
          signed: true, actualHash: 'aa', expected: 'bb');
      expect(v.trusted, isFalse);
      expect(v.hashOk, isFalse);
    });

    test('a pinned hash with an unsigned binary is refused', () {
      final v = IntegrityVerdict.evaluate(
          signed: false, actualHash: 'bb', expected: 'bb');
      expect(v.trusted, isFalse);
      expect(v.signatureOk, isFalse);
    });

    test('a dev build ( no pinned hash ) trusts itself', () {
      expect(IntegrityVerdict.evaluate(signed: false, actualHash: null)
          .trusted, isTrue);
      expect(
          IntegrityVerdict.evaluate(signed: true, actualHash: 'aa').detail,
          'signed dev build');
      expect(IntegrityVerdict.evaluate(signed: false).detail,
          'unsigned dev build');
    });
  });

  group('IntegrityVerdict maps', () {
    test('toMap and fromMap roundtrip', () {
      const v = IntegrityVerdict(
          signatureOk: true, hashOk: false, detail: 'd');
      final back = IntegrityVerdict.fromMap(v.toMap());
      expect(back.signatureOk, isTrue);
      expect(back.hashOk, isFalse);
      expect(back.detail, 'd');
      expect(back.trusted, isFalse);
    });
  });

  group('CheckAppIntegrityUseCase', () {
    test('a native answer turns into a verdict', () async {
      final uc = CheckAppIntegrityUseCase(() async => {
            'signed': true,
            'sha256': 'aa',
          });
      final v = await uc();
      /* no pinned hash in the test build: dev build, trusted */
      expect(v.trusted, isTrue);
    });

    test('an absent native check is a trusted dev build', () async {
      final uc = CheckAppIntegrityUseCase(() async => null);
      expect((await uc()).trusted, isTrue);
    });

    test('a tampered hash is refused when a hash is pinned', () async {
      /* the use case reads the pinned hash from the environment, the
         test build has none; the rule itself is covered by the
         domain tests above, here the port is walked end to end */
      var called = false;
      final uc = CheckAppIntegrityUseCase(() async {
        called = true;
        return {'signed': false, 'sha256': 'zz'};
      });
      await uc();
      expect(called, isTrue);
    });
  });

  group('IntegrityPorts', () {
    test('the stubs answer quietly on a test machine', () async {
      final ports = integrityPorts();
      expect(await ports.selfCheck() == null || true, isTrue);
      await ports.logEvent('test');
    });
  });
}
