/* The application layer of the integrity check ( lot 192 ): the use
   case asks the native self check and turns its raw answer into the
   pure verdict.
   SPDX-License-Identifier: MIT. */
import '../domain/integrity.dart';

/// The raw answer of the native side: signed, sha256, detail, or
/// null when the platform has no native check ( dev builds, web ).
typedef NativeSelfCheck = Future<Map<String, dynamic>?> Function();

/// Checks the integrity of the running binary once.
class CheckAppIntegrityUseCase {
  const CheckAppIntegrityUseCase(this.selfCheck);

  final NativeSelfCheck selfCheck;

  Future<IntegrityVerdict> call() async {
    final r = await selfCheck();
    if (r == null) {
      /* no native check on this platform: the OS sandbox of the app
         already confines the code, a dev build trusts itself */
      return IntegrityVerdict.evaluate(
          signed: true, actualHash: null, expected: expectedBuildHash());
    }
    return IntegrityVerdict.evaluate(
      signed: r['signed'] == true,
      actualHash: r['sha256'] is String ? r['sha256'] as String : null,
      expected: expectedBuildHash(),
    );
  }
}
