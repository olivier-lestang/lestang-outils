// Native i18n bridge for Flutter (Lot 637).
//
// Provides Dart bindings to the C++ i18n module (ICU-based formatting
// and font selection). Dart acts as a thin UI layer; all formatting
// logic is in C++.
//
// Usage:
//   final formatted = NativeI18n.formatNumber(1234.56, 'fr_FR');
//   final font = NativeI18n.selectFont('fr_FR');

import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';

/// Native library handle.
final DynamicLibrary _nativeLib = () {
  if (Platform.isWindows) {
    return DynamicLibrary.open('lestang_i18n.dll');
  } else if (Platform.isMacOS) {
    return DynamicLibrary.open('liblestang_i18n.dylib');
  } else if (Platform.isLinux) {
    return DynamicLibrary.open('liblestang_i18n.so');
  }
  throw UnsupportedError('Platform not supported');
}();

// === C FFI type definitions ===

typedef _FormatNumberNative = Pointer<Utf8> Function(
  Double, Pointer<Utf8>, Int32,
);
typedef _FormatNumberDart = Pointer<Utf8> Function(
  double, Pointer<Utf8>, int,
);

typedef _FormatDateNative = Pointer<Utf8> Function(
  Int32, Int32, Int32, Pointer<Utf8>,
);
typedef _FormatDateDart = Pointer<Utf8> Function(
  int, int, int, Pointer<Utf8>,
);

typedef _FormatTimeNative = Pointer<Utf8> Function(
  Int32, Int32, Pointer<Utf8>,
);
typedef _FormatTimeDart = Pointer<Utf8> Function(
  int, int, Pointer<Utf8>,
);

typedef _FormatCurrencyNative = Pointer<Utf8> Function(
  Double, Pointer<Utf8>, Pointer<Utf8>,
);
typedef _FormatCurrencyDart = Pointer<Utf8> Function(
  double, Pointer<Utf8>, Pointer<Utf8>,
);

typedef _SelectFontNative = Pointer<Utf8> Function(Pointer<Utf8>, Uint8);
typedef _SelectFontDart = Pointer<Utf8> Function(Pointer<Utf8>, int);

typedef _ResolveLocaleNative = Pointer<Utf8> Function(Pointer<Utf8>);
typedef _ResolveLocaleDart = Pointer<Utf8> Function(Pointer<Utf8>);

// === Native function lookups ===

final _formatNumber = _nativeLib
    .lookup<NativeFunction<_FormatNumberNative>>('formatNumberFFI')
    .asFunction<_FormatNumberDart>();

final _formatDate = _nativeLib
    .lookup<NativeFunction<_FormatDateNative>>('formatDateFFI')
    .asFunction<_FormatDateDart>();

final _formatTime = _nativeLib
    .lookup<NativeFunction<_FormatTimeNative>>('formatTimeFFI')
    .asFunction<_FormatTimeDart>();

final _formatCurrency = _nativeLib
    .lookup<NativeFunction<_FormatCurrencyNative>>('formatCurrencyFFI')
    .asFunction<_FormatCurrencyDart>();

final _selectFont = _nativeLib
    .lookup<NativeFunction<_SelectFontNative>>('selectFontFFI')
    .asFunction<_SelectFontDart>();

final _resolveLocale = _nativeLib
    .lookup<NativeFunction<_ResolveLocaleNative>>('resolveLocaleFFI')
    .asFunction<_ResolveLocaleDart>();

// === Public Dart API ===

/// Formats a number according to the locale.
///
/// Examples:
///   formatNumber(1234.56, 'fr_FR')  -> "1 234,56"
///   formatNumber(1234.56, 'en_US')  -> "1,234.56"
///   formatNumber(1234.56, 'fr_FR', maxDecimals: 0) -> "1 235"
String formatNumber(double value, String locale, {int maxDecimals = -1}) {
  final localePtr = locale.toNativeUtf8();
  try {
    final result = _formatNumber(value, localePtr, maxDecimals);
    return result.toDartString();
  } finally {
    calloc.free(localePtr);
  }
}

/// Formats a date according to the locale.
///
/// Examples:
///   formatDate(2026, 12, 31, 'en_US') -> "12/31/2026"
///   formatDate(2026, 12, 31, 'en_GB') -> "31/12/2026"
String formatDate(int year, int month, int day, String locale) {
  final localePtr = locale.toNativeUtf8();
  try {
    final result = _formatDate(year, month, day, localePtr);
    return result.toDartString();
  } finally {
    calloc.free(localePtr);
  }
}

/// Formats a time according to the locale (12h vs 24h).
///
/// Examples:
///   formatTime(14, 30, 'fr_FR') -> "14:30"
///   formatTime(14, 30, 'en_US') -> "02:30 PM"
String formatTime(int hour, int minute, String locale) {
  final localePtr = locale.toNativeUtf8();
  try {
    final result = _formatTime(hour, minute, localePtr);
    return result.toDartString();
  } finally {
    calloc.free(localePtr);
  }
}

/// Formats a currency amount according to the locale.
///
/// Examples:
///   formatCurrency(100.0, 'fr_FR', 'EUR') -> "100,00 €"
///   formatCurrency(100.0, 'en_US', 'USD') -> "$100.00"
String formatCurrency(double amount, String locale, String currencyCode) {
  final localePtr = locale.toNativeUtf8();
  final currencyPtr = currencyCode.toNativeUtf8();
  try {
    final result = _formatCurrency(amount, localePtr, currencyPtr);
    return result.toDartString();
  } finally {
    calloc.free(localePtr);
    calloc.free(currencyPtr);
  }
}

/// Selects the font for a given locale and platform.
///
/// Returns the font family name, or empty string for system default.
/// Windows: "Segoe UI Variable Display" or "Segoe UI" (fallback).
/// Other platforms: "" (system default).
String selectFont(String locale) {
  final localePtr = locale.toNativeUtf8();
  try {
    final isWindows = Platform.isWindows ? 1 : 0;
    final result = _selectFont(localePtr, isWindows);
    return result.toDartString();
  } finally {
    calloc.free(localePtr);
  }
}

/// Resolves a locale with fallback chain.
/// Tries: exact locale -> language only -> "en_US".
String resolveLocale(String locale) {
  final localePtr = locale.toNativeUtf8();
  try {
    final result = _resolveLocale(localePtr);
    return result.toDartString();
  } finally {
    calloc.free(localePtr);
  }
}
