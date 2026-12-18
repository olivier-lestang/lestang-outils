/* Lot 492: one guard for every length that comes from the native side.
   asTypedList( length ) trusts its argument: a count above the real
   allocation reads past the buffer. Every binding calls nativeCount
   or nativeView when the length is not a Dart constant, and the
   source test of the lot 492 enumerates the asTypedList that stay
   bare. nativeView keeps the Uint8List typing of the byte pointers:
   a generic wrapper would erase it and utf8.decode would not compile.
   SPDX-License-Identifier: MIT. */
import 'dart:ffi' as ffi;
import 'dart:typed_data' show Uint8List;

/// Checks a count that comes from the native side against the
/// capacity really allocated. Throws before any read happens.
void nativeCount(int length, int capacity) {
  if (length < 0 || length > capacity) {
    throw StateError('the native count $length does not fit the capacity '
        '$capacity');
  }
}

/// The view of [length] bytes of [ptr], never beyond [capacity].
Uint8List nativeView(ffi.Pointer<ffi.Uint8> ptr, int length, int capacity) {
  nativeCount(length, capacity);
  return ptr.asTypedList(length);
}
