/* Lot 496: dynamic proofs for native buffer metadata and release.
   Only synthetic bytes are used. No password, key, personal document,
   network or secret log takes part in these tests. */
import 'dart:ffi' as ffi;
import 'dart:typed_data';

import 'package:ffi/ffi.dart' show malloc;
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives_native.dart'
    show
        copyCryptDocumentBuffer,
        copyCryptStreamBuffer,
        cryptFixedLengthValid;

class _Releases {
  int secureCalls = 0;
  int plainCalls = 0;
  int lastSecureCount = -1;

  void secure(ffi.Pointer<ffi.Void> pointer, int count) {
    secureCalls++;
    lastSecureCount = count;
    if (count > 0) {
      pointer.cast<ffi.Uint8>().asTypedList(count).fillRange(0, count, 0);
    }
    malloc.free(pointer);
  }

  void plain(ffi.Pointer<ffi.Void> pointer) {
    plainCalls++;
    malloc.free(pointer);
  }
}

ffi.Pointer<ffi.Uint8> _bytes(List<int> values) {
  final pointer = malloc<ffi.Uint8>(values.length);
  pointer.asTypedList(values.length).setAll(0, values);
  return pointer;
}

void main() {
  test('fixed native lengths never exceed their Dart allocation', () {
    expect(cryptFixedLengthValid(0, 32), isTrue);
    expect(cryptFixedLengthValid(32, 32), isTrue);
    expect(cryptFixedLengthValid(-1, 32), isFalse);
    expect(cryptFixedLengthValid(33, 32), isFalse);
    expect(cryptFixedLengthValid(1 << 40, 32), isFalse);
    expect(cryptFixedLengthValid(1, -1), isFalse);
  });

  test('a document copy is bounded and wipes the real capacity', () {
    final releases = _Releases();
    final result = copyCryptDocumentBuffer(
        _bytes([1, 2, 3, 4]), 4, 4, releases.secure, releases.plain);
    expect(result, Uint8List.fromList([1, 2, 3, 4]));
    expect(releases.secureCalls, 1);
    expect(releases.lastSecureCount, 4);
    expect(releases.plainCalls, 0);
  });

  test('a bad document length is not read and not used for the wipe', () {
    final releases = _Releases();
    final result = copyCryptDocumentBuffer(
        _bytes([1, 2, 3, 4]), 5, 4, releases.secure, releases.plain);
    expect(result, isNull);
    expect(releases.secureCalls, 1);
    expect(releases.lastSecureCount, 4);
    expect(releases.plainCalls, 0);
  });

  test('an invalid document capacity falls back to the core plain free', () {
    final releases = _Releases();
    final result = copyCryptDocumentBuffer(
        _bytes([1, 2, 3, 4]), 4, -1, releases.secure, releases.plain);
    expect(result, isNull);
    expect(releases.secureCalls, 0);
    expect(releases.plainCalls, 1);
  });

  test('a giant or zero document capacity is never a wipe size', () {
    for (final capacity in <int>[1 << 40, 0]) {
      final releases = _Releases();
      final result = copyCryptDocumentBuffer(
          _bytes([1, 2, 3, 4]), 4, capacity, releases.secure, releases.plain);
      expect(result, isNull);
      expect(releases.secureCalls, 0);
      expect(releases.plainCalls, 1);
    }
  });

  test('a document copy failure still wipes and frees in finally', () {
    final releases = _Releases();
    Uint8List failCopy(ffi.Pointer<ffi.Uint8> pointer, int length) {
      throw StateError('injected copy failure');
    }

    expect(
        () => copyCryptDocumentBuffer(_bytes([1, 2, 3, 4]), 4, 4,
            releases.secure, releases.plain,
            copier: failCopy),
        throwsStateError);
    expect(releases.secureCalls, 1);
    expect(releases.lastSecureCount, 4);
  });

  test('a stream copy never exceeds its ciphertext input', () {
    final releases = _Releases();
    final result = copyCryptStreamBuffer(
        _bytes([7, 8, 9]), 3, 3, releases.secure, releases.plain);
    expect(result, Uint8List.fromList([7, 8, 9]));
    expect(releases.secureCalls, 1);
    expect(releases.lastSecureCount, 3);

    final badReleases = _Releases();
    final bad = copyCryptStreamBuffer(_bytes([7, 8, 9]), 5, 3,
        badReleases.secure, badReleases.plain);
    expect(bad, isNull);
    expect(badReleases.secureCalls, 0);
    expect(badReleases.plainCalls, 1);
  });

  test('a stream copy failure still releases the clear buffer', () {
    final releases = _Releases();
    Uint8List failCopy(ffi.Pointer<ffi.Uint8> pointer, int length) {
      throw StateError('injected copy failure');
    }

    expect(
        () => copyCryptStreamBuffer(_bytes([7, 8, 9]), 3, 3,
            releases.secure, releases.plain,
            copier: failCopy),
        throwsStateError);
    expect(releases.secureCalls, 1);
    expect(releases.lastSecureCount, 3);
  });

  test('a null native answer releases nothing', () {
    final releases = _Releases();
    expect(
        copyCryptDocumentBuffer(
            ffi.nullptr, 0, 0, releases.secure, releases.plain),
        isNull);
    expect(
        copyCryptStreamBuffer(
            ffi.nullptr, 0, 0, releases.secure, releases.plain),
        isNull);
    expect(releases.secureCalls, 0);
    expect(releases.plainCalls, 0);
  });
}
