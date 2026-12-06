/* The domain of the integrity check of the app itself ( lot 192 ):
   the pure verdict of the native self check against the hash pinned
   at build time. No IO, no channel: the test suite feeds the three
   values.
   SPDX-License-Identifier: MIT. */

/// The dart define that pins the SHA-256 of the release binary at
/// build time: --dart-define=APP_BUILD_SHA256=`<hex>`.
const String kBuildHashDefine = 'APP_BUILD_SHA256';

/// The hash pinned at build time, empty in a dev build.
String expectedBuildHash() => const String.fromEnvironment(kBuildHashDefine);

/// The verdict of one self check.
class IntegrityVerdict {
  const IntegrityVerdict({
    required this.signatureOk,
    required this.hashOk,
    this.detail = '',
  });

  /// The Authenticode signature of the exe verified ( WinVerifyTrust
  /// on Windows, always true where the platform has no signing ).
  final bool signatureOk;

  /// The SHA-256 of the exe matches the hash pinned at build time.
  final bool hashOk;

  /// A free note of the native side ( the signer, the status ).
  final String detail;

  /// The binary is the one the build produced.
  bool get trusted => signatureOk && hashOk;

  Map<String, dynamic> toMap() => {
        'signatureOk': signatureOk,
        'hashOk': hashOk,
        'detail': detail,
      };

  static IntegrityVerdict fromMap(Map<String, dynamic> m) =>
      IntegrityVerdict(
        signatureOk: m['signatureOk'] == true,
        hashOk: m['hashOk'] == true,
        detail: m['detail'] is String ? m['detail'] as String : '',
      );

  /// The pure rule: a release build ( hash pinned ) trusts the
  /// binary only when it is signed AND its hash matches the pinned
  /// one; a dev build ( no pinned hash ) has no signature to expect,
  /// it trusts itself and the detail says why.
  factory IntegrityVerdict.evaluate({
    required bool signed,
    String? actualHash,
    String expected = '',
  }) {
    final exp = expected.trim().toLowerCase();
    if (exp.isNotEmpty) {
      final ok = actualHash != null &&
          actualHash.trim().toLowerCase() == exp;
      return IntegrityVerdict(
          signatureOk: signed, hashOk: ok, detail: 'pinned build');
    }
    /* no pinned hash: an unsigned binary is a normal dev build */
    return IntegrityVerdict(
        signatureOk: true,
        hashOk: true,
        detail: signed ? 'signed dev build' : 'unsigned dev build');
  }
}
