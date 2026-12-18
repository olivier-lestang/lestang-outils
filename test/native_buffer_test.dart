/* Lot 492: the shared guard of the native counts.
   Lot 495: dynamic allocation-failure proofs for the retry scope. */
import 'dart:ffi' as ffi;

import 'package:ffi/ffi.dart' show malloc;
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/native_buffer.dart';

void main() {
  test('nativeCount refuses a negative or an excessive count', () {
    expect(() => nativeCount(-1, 4), throwsStateError);
    expect(() => nativeCount(5, 4), throwsStateError);
    expect(() => nativeCount(0, -1), throwsStateError);
    expect(() => nativeCount(4, 4), returnsNormally);
    expect(() => nativeCount(0, 4), returnsNormally);
  });

  test('nativeView refuses a count above the capacity', () {
    final p = malloc<ffi.Uint8>(4);
    try {
      expect(() => nativeView(p, -1, 4), throwsStateError);
      expect(() => nativeView(p, 5, 4), throwsStateError);
      expect(() => nativeView(ffi.nullptr, 1, 4), throwsStateError);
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

  test('nativeProduct checks before multiplying', () {
    expect(nativeProduct([3, 4, 5], 60), 60);
    expect(nativeProduct([3, 0, 1 << 60], 60), 0);
    expect(() => nativeProduct([3, -1], 60), throwsStateError);
    expect(() => nativeProduct([3, 4, 5], 59), throwsStateError);
    expect(
        () => nativeProduct([1 << 32, 1 << 32, 4], 1 << 20),
        throwsStateError);
  });

  test('nativeCapacity bounds the retry and avoids zero', () {
    expect(nativeCapacity(0, 100), 1);
    expect(nativeCapacity(100, 100), 100);
    expect(() => nativeCapacity(-1, 100), throwsStateError);
    expect(() => nativeCapacity(101, 100), throwsStateError);
  });

  test('a later allocation failure releases every earlier buffer', () {
    var calls = 0;
    final freed = <int>[];
    ffi.Pointer<ffi.Void> allocate(int byteCount) {
      calls++;
      if (calls == 3) throw const OutOfMemoryError();
      return malloc<ffi.Uint8>(byteCount).cast<ffi.Void>();
    }

    void free(ffi.Pointer<ffi.NativeType> p) {
      freed.add(p.address);
      malloc.free(p);
    }

    final scope = NativeBufferScope(allocator: allocate, freer: free);
    expect(() {
      try {
        scope.allocate<ffi.Uint8>(4);
        scope.allocate<ffi.Uint16>(nativeAllocationBytes(
          2, ffi.sizeOf<ffi.Uint16>()));
        scope.allocate<ffi.Uint32>(nativeAllocationBytes(
          1, ffi.sizeOf<ffi.Uint32>()));
      } finally {
        scope.close();
      }
    }, throwsA(isA<OutOfMemoryError>()));
    expect(freed, hasLength(2));
    scope.close();
    expect(freed, hasLength(2));
  });

  test('a failed retry replacement never frees the old pointer twice', () {
    var calls = 0;
    final freed = <int>[];
    late ffi.Pointer<ffi.Uint8> oldPointer;
    ffi.Pointer<ffi.Void> allocate(int byteCount) {
      calls++;
      if (calls == 3) throw const OutOfMemoryError();
      return malloc<ffi.Uint8>(byteCount).cast<ffi.Void>();
    }

    void free(ffi.Pointer<ffi.NativeType> p) {
      freed.add(p.address);
      malloc.free(p);
    }

    final scope = NativeBufferScope(allocator: allocate, freer: free);
    expect(() {
      try {
        oldPointer = scope.allocate<ffi.Uint8>(4);
        scope.allocate<ffi.Uint8>(4);
        scope.replace(oldPointer, 8);
      } finally {
        scope.close();
      }
    }, throwsA(isA<OutOfMemoryError>()));
    expect(freed.where((a) => a == oldPointer.address), hasLength(1));
    expect(freed, hasLength(2));
    scope.close();
    expect(freed, hasLength(2));
  });

  test('adopting a pointer on a closed scope releases it once', () {
    final freed = <int>[];
    void free(ffi.Pointer<ffi.NativeType> p) {
      freed.add(p.address);
      malloc.free(p);
    }

    final scope = NativeBufferScope(freer: free);
    scope.close();
    final pointer = malloc<ffi.Uint8>(4);
    expect(() => scope.own(pointer), throwsStateError);
    expect(freed, <int>[pointer.address]);
    scope.close();
    expect(freed, hasLength(1));
  });

  test('a successful replacement and a double close are safe', () {
    final freed = <int>[];
    void free(ffi.Pointer<ffi.NativeType> p) {
      freed.add(p.address);
      malloc.free(p);
    }

    final scope = NativeBufferScope(freer: free);
    final oldPointer = scope.allocate<ffi.Uint8>(4);
    scope.replace(oldPointer, 8);
    scope.close();
    scope.close();
    /* the allocator may reuse the old address: two live allocations
       were freed once each, and the second close added no third free */
    expect(freed, hasLength(2));
  });
}
