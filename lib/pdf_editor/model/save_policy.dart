/* The save policy of the editor ( lot 524 ): one question, does
   this document accept this save, and the answer rides the rules
   with a security incidence the lot 524 moved into C++ (
   native/pdf_policy/pdf_policy.cpp, the rule of Olivier: every
   rule with a security incidence lives in the native core, like
   the cryptography of the lot 367, the OCR core of the lot 402
   and the image core of the lot 512 ). savePolicyOf resolves
   pdfp_save_policy on DynamicLibrary.process() ( the PDFP_LIB of
   the CI hands the shared library to the tests on the runner ),
   maps the answer to the words of the glossary and falls back on
   the pure Dart twin when the symbols are absent ( the runner
   without the library, the web target ): the twin reuses
   saveRefusalKeyOf ( the lot 472 ) and needsIncrementalSave ( the
   lot 371 ), the two functions the editor walked before this
   lot, so the rules exist once on each side of the boundary and
   the contract test proves the two agree on the whole input
   space.
   No allocation crosses the boundary: eight integers in, one
   integer out, nothing to free, nothing to wipe.
   SPDX-License-Identifier: MIT. */
import 'dart:ffi' as ffi;
import 'dart:io' as io;

import 'pdf_permissions.dart' show EditorPermissions, saveRefusalKeyOf;
import 'signature_status.dart' show needsIncrementalSave;

/* Lot 374: in a Dart typedef ( the ...D side ) every native
   integer is declared int, NEVER a fixed C width: the C widths
   only exist in the C signature ( the ...C side ), and
   lookupFunction requires D to be a subtype of C. */

/* int f(int, int, int, int, int, int, int, int) */
typedef _PolicyC = ffi.Int32 Function(ffi.Int32, ffi.Int32, ffi.Int32,
    ffi.Int32, ffi.Int32, ffi.Int32, ffi.Int32, ffi.Int32);
typedef _PolicyD = int Function(int, int, int, int, int, int, int, int);

/* The mode codes of the core, the mirrors of the enum PdfpMode of
   pdf_policy.h. */
const int _kRefused = -1;
const int _kIncremental = 1;

/* The reason codes of the core, the mirrors of the enum
   PdfpReason. The reason SIGNED never reaches a refused mode,
   the mode answers it alone ( the incremental save below ). */
const int _kReasonMdp = 1;
const int _kReasonModify = 2;
const int _kReasonAnnot = 3;
const int _kReasonEncrypted = 4;

/* The answer of the policy: the save asks one question and the
   presentation owns the rest ( the snackbar of the permissions,
   the dialog of the protected files, the snackbar of the
   incremental save ). */
class SavePolicyAnswer {
  const SavePolicyAnswer({
    required this.allowed,
    required this.incremental,
    this.refusalKey,
    this.protectedRefusal = false,
  });

  /* False answers both refusals, the reason names the clause. */
  final bool allowed;

  /* The append-only save of the lot 371 when the save is
     allowed. */
  final bool incremental;

  /* The key of the glossary of the permissions refusal ( the /P
     bits or the docMdp of the certification ), null otherwise. */
  final String? refusalKey;

  /* The honest no of the lot 355: the complete rewrite cannot
     recalculate the encryption of a file the engine opened
     through a password. */
  final bool protectedRefusal;
}

/* The pure Dart twin of the native table: the fallback of the
   targets without the symbols and the oracle of the contract
   test. The rules stay the ones of the lots 348, 355, 371 and
   472, through the two functions that owned them before this
   lot, so nothing is duplicated and the pins of their tests keep
   their meaning. */
SavePolicyAnswer savePolicyTwin({
  required EditorPermissions perm,
  required String sigStatus,
  required bool certified,
  required bool protected,
  required bool contentChanged,
  required bool marksChanged,
}) {
  final why = saveRefusalKeyOf(perm,
      content: contentChanged, marks: marksChanged);
  if (why != null) {
    return SavePolicyAnswer(
        allowed: false, incremental: false, refusalKey: why);
  }
  if (protected) {
    return const SavePolicyAnswer(
        allowed: false, incremental: false, protectedRefusal: true);
  }
  if (needsIncrementalSave(sigStatus, certified)) {
    return const SavePolicyAnswer(allowed: true, incremental: true);
  }
  return const SavePolicyAnswer(allowed: true, incremental: false);
}

/* The status of the signatures walks the codes of the core: an
   unknown word answers partial, the conservative save ( the twin
   answers incremental for every word but none ). */
int _sigCode(String sigStatus) =>
    sigStatus == 'none' ? 0 : (sigStatus == 'valid' ? 1 : 2);

_PolicyD? _policyNative;
_PolicyD? _reasonNative;
bool _nativeTried = false;

/* The resolver walks the process image first ( the app links the
   core into its executable ), then the PDFP_LIB of the CI ( the
   shared library of the runner, the tests reach the symbols
   there ). Memoized: the symbol table was walked on every call.
   A symbol that does not resolve answers null, the caller keeps
   the twin. */
void _resolveNative() {
  if (_nativeTried) return;
  _nativeTried = true;
  final libs = <ffi.DynamicLibrary>[];
  try {
    libs.add(ffi.DynamicLibrary.process());
  } catch (_) {
    /* the web target and the odd embedder answer no process */
  }
  final envPath = io.Platform.environment['PDFP_LIB'];
  if (envPath != null && envPath.isNotEmpty) {
    try {
      libs.add(ffi.DynamicLibrary.open(envPath));
    } catch (_) {
      /* a stale path answers the twin, never a crash */
    }
  }
  for (final lib in libs) {
    try {
      _policyNative =
          lib.lookupFunction<_PolicyC, _PolicyD>('pdfp_save_policy');
      _reasonNative =
          lib.lookupFunction<_PolicyC, _PolicyD>('pdfp_save_reason');
      return;
    } on ArgumentError {
      /* the next image may carry the pair */
    }
  }
}

/* The one question of every save: the policy answers before a
   single byte is built, the words of the refusal answer the
   user, the mode names the write. */
SavePolicyAnswer savePolicyOf({
  required EditorPermissions perm,
  required String sigStatus,
  required bool certified,
  required bool protected,
  required bool contentChanged,
  required bool marksChanged,
}) {
  _resolveNative();
  final policy = _policyNative;
  final reason = _reasonNative;
  if (policy == null || reason == null) {
    return savePolicyTwin(
        perm: perm,
        sigStatus: sigStatus,
        certified: certified,
        protected: protected,
        contentChanged: contentChanged,
        marksChanged: marksChanged);
  }
  final sig = _sigCode(sigStatus);
  final mode = policy(sig, certified ? 1 : 0, protected ? 1 : 0,
      perm.docMdp, perm.canModify ? 1 : 0, perm.canAnnotate ? 1 : 0,
      contentChanged ? 1 : 0, marksChanged ? 1 : 0);
  if (mode == _kRefused) {
    final why = reason(sig, certified ? 1 : 0, protected ? 1 : 0,
        perm.docMdp, perm.canModify ? 1 : 0, perm.canAnnotate ? 1 : 0,
        contentChanged ? 1 : 0, marksChanged ? 1 : 0);
    if (why == _kReasonMdp || why == _kReasonModify) {
      return const SavePolicyAnswer(
          allowed: false,
          incremental: false,
          refusalKey: 'pdf-crypt-p-modify');
    }
    if (why == _kReasonAnnot) {
      return const SavePolicyAnswer(
          allowed: false, incremental: false, refusalKey: 'pdf-crypt-p-annot');
    }
    if (why == _kReasonEncrypted) {
      /* the honest no of the lot 355: the complete rewrite cannot
         recalculate the encryption */
      return const SavePolicyAnswer(
          allowed: false, incremental: false, protectedRefusal: true);
    }
    /* a clause the table never writes answers the conservative
       no of the protected dialog, never a wrong write */
    return const SavePolicyAnswer(
        allowed: false, incremental: false, protectedRefusal: true);
  }
  return SavePolicyAnswer(allowed: true, incremental: mode == _kIncremental);
}
