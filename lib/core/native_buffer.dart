/* Lot 492: one guard for every length that comes from the native side.
   asTypedList( length ) trusts its argument: a count above the real
   allocation reads past the buffer. Every binding calls nativeCount
   or nativeView when the length is not a Dart constant, and the
   source test of the lot 492 enumerates the asTypedList that stay
   bare. nativeView keeps the Uint8List typing of the byte pointers:
   a generic wrapper would erase it and utf8.decode would not compile.
   Lot 495: nativeProduct checks a dimension product before it can
   wrap, nativeCapacity bounds a retry asked by the native side, and
   NativeBufferScope owns every allocation from one try/finally. Its
   replace operation forgets the old pointer BEFORE the new allocation,
   so an allocation failure can never free the old buffer twice.
   SPDX-License-Identifier: MIT. */
import 'dart:ffi' as ffi;
import 'dart:typed_data' show Uint8List;

import 'package:ffi/ffi.dart' show malloc;

/// Checks a count that comes from the native side against the
/// capacity really allocated. Throws before any read happens.
void nativeCount(int length, int capacity) {
  if (capacity < 0 || length < 0 || length > capacity) {
    throw StateError('the native count $length does not fit the capacity '
        '$capacity');
  }
}

/// The view of [length] bytes of [ptr], never beyond [capacity].
Uint8List nativeView(ffi.Pointer<ffi.Uint8> ptr, int length, int capacity) {
  nativeCount(length, capacity);
  if (length > 0 && ptr == ffi.nullptr) {
    throw StateError('the native buffer answers a null pointer');
  }
  return ptr.asTypedList(length);
}

/// Multiplies non-negative [factors] without wrapping and refuses a
/// result above [capacity]. The division guard runs before each
/// multiplication, so even a product beyond int64 never occurs.
int nativeProduct(Iterable<int> factors, int capacity) {
  if (capacity < 0) {
    throw RangeError('the native capacity $capacity is negative');
  }
  var result = 1;
  for (final factor in factors) {
    if (factor < 0) {
      throw StateError('the native dimension $factor is negative');
    }
    if (factor == 0 || result == 0) {
      result = 0;
      continue;
    }
    if (result > capacity ~/ factor) {
      throw StateError('the native dimension product exceeds $capacity');
    }
    result *= factor;
  }
  return result;
}

/// A retry capacity asked by native code: positive, bounded, and at
/// least one element so a zero count never becomes a zero allocation.
int nativeCapacity(int needed, int maximum) {
  if (maximum <= 0 || needed < 0 || needed > maximum) {
    throw StateError('the native retry asks $needed elements, '
        'the maximum is $maximum');
  }
  return needed > 0 ? needed : 1;
}

/// Checked conversion from an element count to an allocation byte count.
/// Both arguments are concrete at the call site, so sizeOf never receives
/// a generic type parameter that Dart refuses at compile time.
int nativeAllocationBytes(int count, int elementSize) {
  if (count < 0) throw RangeError('the allocation count is negative');
  if (elementSize < 0) throw RangeError('the element size is negative');
  if (count == 0 || elementSize == 0) return 0;
  if (count > 0x7fffffffffffffff ~/ elementSize) {
    throw const OutOfMemoryError();
  }
  return count * elementSize;
}

/// Byte-count allocation signature used by [NativeBufferScope]. Dart
/// does not allow a generic type parameter to flow into malloc's
/// compile-time allocator call or into `sizeOf`. This callback stays
/// non-generic. Tests can fail one precise call without asking the
/// operating system to exhaust real memory.
typedef NativeAllocate = ffi.Pointer<ffi.Void> Function(int byteCount);

/// Release signature used by [NativeBufferScope].
typedef NativeFree = void Function(ffi.Pointer<ffi.NativeType> pointer);

ffi.Pointer<ffi.Void> _defaultAllocate(int byteCount) =>
    malloc<ffi.Uint8>(byteCount > 0 ? byteCount : 1).cast<ffi.Void>();

void _defaultFree(ffi.Pointer<ffi.NativeType> pointer) => malloc.free(pointer);

/// Owns a group of native allocations and releases them once, in
/// reverse order. Every allocation happens inside the caller's try,
/// and the caller's finally closes the scope, so a failure of a later
/// allocation releases all the earlier ones.
class NativeBufferScope {
  NativeBufferScope({NativeAllocate? allocator, NativeFree? freer})
      : _allocate = allocator ?? _defaultAllocate,
        _free = freer ?? _defaultFree;

  final NativeAllocate _allocate;
  final NativeFree _free;
  final List<ffi.Pointer<ffi.NativeType>> _owned =
      <ffi.Pointer<ffi.NativeType>>[];
  bool _closed = false;

  /// Allocates [byteCount] bytes for [T] and adds the pointer to the
  /// scope. Use [nativeAllocationBytes] for an element count. If tracking
  /// the pointer itself fails, it is released at once instead of leaking.
  ffi.Pointer<T> allocate<T extends ffi.NativeType>(int byteCount) {
    if (_closed) throw StateError('the native buffer scope is closed');
    if (byteCount < 0) throw RangeError('the allocation size is negative');
    return own<T>(_allocate(byteCount).cast<T>());
  }

  /// Adopts a pointer allocated elsewhere. If the scope is closed or
  /// tracking fails, it releases the pointer at once instead of leaking it.
  ffi.Pointer<T> own<T extends ffi.NativeType>(ffi.Pointer<T> pointer) {
    if (_closed) {
      _free(pointer);
      throw StateError('the native buffer scope is closed');
    }
    try {
      _owned.add(pointer);
    } catch (_) {
      _free(pointer);
      rethrow;
    }
    return pointer;
  }

  /// Replaces an owned pointer. The old pointer leaves the scope and
  /// is freed BEFORE the new allocation: if that allocation throws,
  /// close() cannot free the old address a second time.
  ffi.Pointer<T> replace<T extends ffi.NativeType>(
      ffi.Pointer<T> oldPointer, int byteCount) {
    _owned.removeWhere((p) => p.address == oldPointer.address);
    _free(oldPointer);
    return allocate<T>(byteCount);
  }

  /// Releases every owned pointer once. A second close is a no-op.
  void close() {
    if (_closed) return;
    _closed = true;
    final pointers = List<ffi.Pointer<ffi.NativeType>>.from(_owned);
    _owned.clear();
    for (final pointer in pointers.reversed) {
      _free(pointer);
    }
  }
}
