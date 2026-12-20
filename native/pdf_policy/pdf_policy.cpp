/* Lot 524: the native save policy, the truth table of the saves of
   the editor. One pure function, eight integers in, the mode and
   the reason out: the rules with a security incidence live here, in
   C++, like the cryptography of the lot 367, the OCR core of the
   lot 402 and the image core of the lot 512; the Dart side of
   lib/pdf_editor/model/save_policy.dart owns the words and the
   presentation only, its pure twin savePolicyTwin walks the same
   clauses when the symbols are absent ( the runner without
   PDFP_LIB, the web target ) and the contract test of the lot 524
   proves the two answers agree on the whole input space.
   The order of the clauses is the contract: the permissions answer
   first ( a locked document refuses before its encryption is even
   read ), the protected files answer their honest no ( the lot
   355, the complete rewrite cannot recalculate the encryption ),
   a signed or certified file only accepts the incremental save (
   the lot 371, the signature of the original never breaks ), a
   plain file answers the complete rewrite of the lot 348.
   SPDX-License-Identifier: MIT. */
#include "pdf_policy.h"

namespace {

/* The one clause table: the reason first, the mode walks it. The
   order mirrors saveRefusalKeyOf ( lib/pdf_editor/model/
   pdf_permissions.dart, the lot 472 ) and needsIncrementalSave (
   signature_status.dart, the lot 371 ) exactly, so the contract
   test reads this table against the Dart twin on every input. */
int pdfp_reason_of(int sigStatus, int certified, int encrypted,
                   int docMdp, int canModify, int canAnnotate,
                   int contentChanged, int marksChanged) {
  const bool content = contentChanged != 0;
  const bool marks = marksChanged != 0;
  if (content || marks) {
    /* docMdp 1 forbids every change, annotations included */
    if (docMdp == 1) return PDFP_REASON_MDP;
    if (content && canModify == 0) return PDFP_REASON_MODIFY;
    if (marks && canAnnotate == 0) return PDFP_REASON_ANNOT;
  }
  if (encrypted != 0) return PDFP_REASON_ENCRYPTED;
  if (sigStatus != PDFP_SIG_NONE || certified != 0) {
    return PDFP_REASON_SIGNED;
  }
  return PDFP_REASON_NONE;
}

}  // namespace

PDFP_EXPORT int pdfp_save_policy(int sigStatus, int certified,
    int encrypted, int docMdp, int canModify, int canAnnotate,
    int contentChanged, int marksChanged) {
  const int reason = pdfp_reason_of(sigStatus, certified, encrypted,
      docMdp, canModify, canAnnotate, contentChanged, marksChanged);
  if (reason == PDFP_REASON_MDP || reason == PDFP_REASON_MODIFY ||
      reason == PDFP_REASON_ANNOT || reason == PDFP_REASON_ENCRYPTED) {
    return PDFP_REFUSED;
  }
  if (reason == PDFP_REASON_SIGNED) return PDFP_INCREMENTAL;
  return PDFP_REWRITE;
}

PDFP_EXPORT int pdfp_save_reason(int sigStatus, int certified,
    int encrypted, int docMdp, int canModify, int canAnnotate,
    int contentChanged, int marksChanged) {
  return pdfp_reason_of(sigStatus, certified, encrypted, docMdp,
      canModify, canAnnotate, contentChanged, marksChanged);
}
