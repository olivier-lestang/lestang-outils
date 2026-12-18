/* Lot 492: one guard for every length that comes from the native side.
   asTypedList( length ) trusts its argument: a count above the real
   allocation reads past the buffer. Every binding calls this helper
   when the length is not a Dart constant, and the source test of the
   lot 492 enumerates the asTypedList that stay bare.
   SPDX-License-Identifier: MIT. */
import 'dart:ffi' as ffi;

/// The view of [length] elements of [ptr], never beyond [capacity].
/// Throws a [StateError] when the count is negative or above the
/// capacity, before any read happens.
List<T> nativeView<T extends ffi.NativeType>(
    ffi.Pointer<T> ptr, int length, int capacity) {
  if (length < 0 || length > capacity) {
    throw StateError('the native count $length does not fit the capacity '
        '$capacity');
  }
  return ptr.asTypedList(length);
}
