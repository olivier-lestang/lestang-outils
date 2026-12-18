/* Lot 492: the shared guard of the native counts. */
import 'dart:ffi' as ffi;

import 'package:ffi/ffi.dart' show malloc;
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/native_buffer.dart';

void main() {
  test('nativeCount refuses a negative or an excessive count', () {
    expect(() => nativeCount(-1, 4), throwsStateError);
    expect(() => nativeCount(5, 4), throwsStateError);
    expect(() => nativeCount(4, 4), returnsNormally);
    expect(() => nativeCount(0, 4), returnsNormally);
  });

  test('nativeView refuses a count above the capacity', () {
    final p = malloc<ffi.Uint8>(4);
    try {
      expect(() => nativeView(p, -1, 4), throwsStateError);
      expect(() => nativeView(p, 5, 4), throwsStateError);
    } finally {
      malloc.free(p);
    }
  });

  test('nativeView accepts the capacity and a shorter count', () {
    final p = malloc<ffi.Uint8>(4);
    try {
      for (var i = 0; i < 4; i++) {
        p[i] = i + 1;
      }
      expect(nativeView(p, 4, 4), <int>[1, 2, 3, 4]);
      expect(nativeView(p, 2, 4), <int>[1, 2]);
      expect(nativeView(p, 0, 4), isEmpty);
    } finally {
      malloc.free(p);
    }
  });
}
