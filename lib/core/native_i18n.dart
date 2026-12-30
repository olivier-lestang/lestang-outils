// Native i18n bridge (Lot 637).
//
// Dart stays the thin door of the C++ i18n core: ICU formats the
// numbers, the dates, the times and the currencies of a locale, C++
// selects the font of the script. The Windows runner links the core
// into its own executable ( windows/runner/CMakeLists.txt ), so the
// exports walk the process, like the policy and the XMP cores of the
// lots 524 and 525.
//
// The core reads the ICU data of native/i18n/vendor/icu, installed
// beside the exe by windows/CMakeLists.txt. A build without that
// folder exports the symbols but formats nothing: isSupported reads
// isDataAvailableFFI and answers false there, so a caller falls back
// to its own rules instead of receiving the empty defaults of the
// root bundle.
//
// The macOS and Linux runners carry no i18n core yet: isSupported
// answers false there and every call refuses before it crashes.
//
// Usage:
//   if (NativeI18n.isSupported) {
//     final text = NativeI18n.formatNumber(1234.56, 'fr_FR');
//   }

import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

// === the C ABI of native/i18n/ffi_bridge.cpp at the boundary: every
// answer is a malloc'ed UTF-8 string, freeStringFFI owns the release ===

typedef _FormatNumberNative = Pointer<Utf8> Function(
  Double,
  Pointer<Utf8>,
  Int32,
);
typedef _FormatNumberDart = Pointer<Utf8> Function(
  double,
  Pointer<Utf8>,
  int,
);

typedef _FormatDateNative = Pointer<Utf8> Function(
  Int32,
  Int32,
  Int32,
  Pointer<Utf8>,
);
typedef _FormatDateDart = Pointer<Utf8> Function(
  int,
  int,
  int,
  Pointer<Utf8>,
);

typedef _FormatTimeNative = Pointer<Utf8> Function(
  Int32,
  Int32,
  Pointer<Utf8>,
);
typedef _FormatTimeDart = Pointer<Utf8> Function(
  int,
  int,
  Pointer<Utf8>,
);

typedef _FormatCurrencyNative = Pointer<Utf8> Function(
  Double,
  Pointer<Utf8>,
  Pointer<Utf8>,
);
typedef _FormatCurrencyDart = Pointer<Utf8> Function(
  double,
  Pointer<Utf8>,
  Pointer<Utf8>,
);

// the second seat of the C export is an int: a Uint8 would leave the
// three high bytes of the register to the callee of the lot 637
typedef _SelectFontNative = Pointer<Utf8> Function(
  Pointer<Utf8>,
  Int32,
);
typedef _SelectFontDart = Pointer<Utf8> Function(
  Pointer<Utf8>,
  int,
);

typedef _ResolveLocaleNative = Pointer<Utf8> Function(Pointer<Utf8>);
typedef _ResolveLocaleDart = Pointer<Utf8> Function(Pointer<Utf8>);

// the two probes of the data answer an int of the C ABI, 1 or 0
typedef _IsDataAvailableNative = Int32 Function();
typedef _IsDataAvailableDart = int Function();

typedef _IsLocaleCompleteNative = Int32 Function(Pointer<Utf8>);
typedef _IsLocaleCompleteDart = int Function(Pointer<Utf8>);

typedef _FreeStringNative = Void Function(Pointer<Utf8>);
typedef _FreeStringDart = void Function(Pointer<Utf8>);

/// The export table of the i18n core, resolved once.
final class _I18nCore {
  _I18nCore(DynamicLibrary lib)
      : formatNumber =
            lib.lookupFunction<_FormatNumberNative, _FormatNumberDart>(
          'formatNumberFFI',
        ),
        formatDate = lib.lookupFunction<_FormatDateNative, _FormatDateDart>(
          'formatDateFFI',
        ),
        formatTime = lib.lookupFunction<_FormatTimeNative, _FormatTimeDart>(
          'formatTimeFFI',
        ),
        formatCurrency =
            lib.lookupFunction<_FormatCurrencyNative, _FormatCurrencyDart>(
          'formatCurrencyFFI',
        ),
        selectFont = lib.lookupFunction<_SelectFontNative, _SelectFontDart>(
          'selectFontFFI',
        ),
        resolveLocale =
            lib.lookupFunction<_ResolveLocaleNative, _ResolveLocaleDart>(
          'resolveLocaleFFI',
        ),
        isDataAvailable =
            lib.lookupFunction<_IsDataAvailableNative, _IsDataAvailableDart>(
          'isDataAvailableFFI',
        ),
        isLocaleComplete =
            lib.lookupFunction<_IsLocaleCompleteNative, _IsLocaleCompleteDart>(
          'isLocaleCompleteFFI',
        ),
        freeString = lib.lookupFunction<_FreeStringNative, _FreeStringDart>(
          'freeStringFFI',
        );

  final _FormatNumberDart formatNumber;
  final _FormatDateDart formatDate;
  final _FormatTimeDart formatTime;
  final _FormatCurrencyDart formatCurrency;
  final _SelectFontDart selectFont;
  final _ResolveLocaleDart resolveLocale;
  final _IsDataAvailableDart isDataAvailable;
  final _IsLocaleCompleteDart isLocaleComplete;
  final _FreeStringDart freeString;
}

/// Reads the export table once. A process without the core ( the suite
/// of a macOS or of a Linux runner, a Windows binary built before the
/// lot 637 ) answers null here, never a throw inside a format later.
_I18nCore? _probeCore() {
  if (!Platform.isWindows) return null;
  try {
    return _I18nCore(DynamicLibrary.process());
  } catch (_) {
    /* the process of a plain test run exports no core of the lot 637 */
  }
  try {
    return _I18nCore(DynamicLibrary.executable());
  } catch (_) {
    return null;
  }
}

final _I18nCore? _core = _probeCore();

/// True when the ICU data of the vendor answered at the first probe.
bool _probeData() {
  final core = _core;
  return core != null && core.isDataAvailable() != 0;
}

final bool _dataAvailable = _probeData();

/// The door of the C++ i18n core of the lot 637.
abstract final class NativeI18n {
  /// True when the process carries the i18n core of the lot 637 and
  /// the ICU data of the vendor: a build without
  /// native/i18n/vendor/icu answers false here.
  static bool get isSupported => _dataAvailable;

  /// The core of a call, or the honest refusal of a runner without it.
  static _I18nCore _require() {
    final core = _core;
    if (core == null) {
      throw UnsupportedError(
        'the native i18n core of the lot 637 links into the Windows '
        'runner only, this process carries none',
      );
    }
    if (!_dataAvailable) {
      throw UnsupportedError(
        'the native i18n core found no ICU data beside the exe: build '
        'native/i18n/vendor/icu with tools/build_icu_vendor.ps1',
      );
    }
    return core;
  }

  /// Copies a native answer into Dart and releases the C buffer behind
  /// it: every export of the lot 637 returns a malloc'ed string.
  static String _take(_I18nCore core, Pointer<Utf8> answer) {
    if (answer == nullptr) return '';
    try {
      return answer.toDartString();
    } finally {
      core.freeString(answer);
    }
  }

  /// True when the shipped data carries [locale] of its own.
  ///
  ///   isLocaleComplete('fr_CA') -> true  ( fr_CA reads the patterns of fr )
  ///   isLocaleComplete('xx_YY') -> false ( ICU reaches its default locale )
  ///
  /// The formatters never refuse a locale this probe calls incomplete:
  /// they format it as ICU resolves it. A caller that wants to warn the
  /// user, or to offer another region, reads this first.
  static bool isLocaleComplete(String locale) {
    final core = _core;
    if (core == null) return false;
    final localePtr = locale.toNativeUtf8();
    try {
      return core.isLocaleComplete(localePtr) != 0;
    } finally {
      calloc.free(localePtr);
    }
  }

  /// Formats [value] with the rules of [locale].
  ///
  ///   formatNumber(1234.56, 'fr_FR') -> "1 234,56"
  ///   formatNumber(1234.56, 'en_US') -> "1,234.56"
  ///   formatNumber(1234.56, 'fr_FR', maxDecimals: 0) -> "1 235"
  static String formatNumber(
    double value,
    String locale, {
    int maxDecimals = -1,
  }) {
    final core = _require();
    final localePtr = locale.toNativeUtf8();
    try {
      return _take(core, core.formatNumber(value, localePtr, maxDecimals));
    } finally {
      calloc.free(localePtr);
    }
  }

  /// Formats a date with the rules of [locale].
  ///
  ///   formatDate(2026, 12, 31, 'en_US') -> "12/31/2026"
  ///   formatDate(2026, 12, 31, 'en_GB') -> "31/12/2026"
  static String formatDate(int year, int month, int day, String locale) {
    final core = _require();
    final localePtr = locale.toNativeUtf8();
    try {
      return _take(core, core.formatDate(year, month, day, localePtr));
    } finally {
      calloc.free(localePtr);
    }
  }

  /// Formats a time with the rules of [locale] ( 12h against 24h ).
  ///
  ///   formatTime(14, 30, 'fr_FR') -> "14:30"
  ///   formatTime(14, 30, 'en_US') -> "02:30 PM"
  static String formatTime(int hour, int minute, String locale) {
    final core = _require();
    final localePtr = locale.toNativeUtf8();
    try {
      return _take(core, core.formatTime(hour, minute, localePtr));
    } finally {
      calloc.free(localePtr);
    }
  }

  /// Formats an amount with the rules of [locale] and [currencyCode].
  ///
  ///   formatCurrency(100.0, 'fr_FR', 'EUR') -> "100,00 €"
  ///   formatCurrency(100.0, 'en_US', 'USD') -> "$100.00"
  static String formatCurrency(
    double amount,
    String locale,
    String currencyCode,
  ) {
    final core = _require();
    final localePtr = locale.toNativeUtf8();
    final currencyPtr = currencyCode.toNativeUtf8();
    try {
      return _take(
        core,
        core.formatCurrency(amount, localePtr, currencyPtr),
      );
    } finally {
      calloc.free(localePtr);
      calloc.free(currencyPtr);
    }
  }

  /// The font family of [locale], or '' for the system default.
  ///
  /// Windows answers "Segoe UI Variable Display" for the scripts Segoe
  /// UI covers ( the semibold weight lives in the widget ) and
  /// "Segoe UI" when the variable cut is not installed; the CJK
  /// scripts answer '' and keep the font of the OS.
  static String selectFont(String locale) {
    final core = _require();
    final localePtr = locale.toNativeUtf8();
    try {
      return _take(core, core.selectFont(localePtr, 1));
    } finally {
      calloc.free(localePtr);
    }
  }

  /// Resolves [locale] through its fallback chain: the exact locale,
  /// then the language alone, then "en_US".
  static String resolveLocale(String locale) {
    final core = _require();
    final localePtr = locale.toNativeUtf8();
    try {
      return _take(core, core.resolveLocale(localePtr));
    } finally {
      calloc.free(localePtr);
    }
  }
}
