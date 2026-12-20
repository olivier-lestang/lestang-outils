/* Lot 524: deterministic native smoke for the save policy, the
   truth table of the saves. Every row pins one clause: the docMdp
   refusal, the /P refusals, the honest no of the protected files,
   the incremental save of the signed and certified files and the
   plain rewrite. The loop walks the whole input space and proves
   the mode and the reason never disagree. The pins answer on
   stderr, no failure of the smoke stays mute.
   Lot 525: the realign decision answers its own pins, the clauses
   of the direct DCT road: the shape of the image dictionary, the
   /Decode array of the inverted scans, the soft masks, the aspect
   drift and the worst-case expanded cache.
   SPDX-License-Identifier: MIT. */
#include "pdf_policy.h"

#include <cstdio>

namespace {

int g_fail = 0;

void pin(const char* name, int got, int want) {
  if (got == want) {
    std::fprintf(stderr, "OK %s\n", name);
  } else {
    std::fprintf(stderr, "NOT OK %s: got %d, want %d\n", name, got, want);
    g_fail = 1;
  }
}

}  // namespace

int main() {
  /* the plain rewrite: a free document, nothing changed */
  pin("plain rewrite",
      pdfp_save_policy(PDFP_SIG_NONE, 0, 0, 0, 1, 1, 0, 0), PDFP_REWRITE);
  pin("plain rewrite reason",
      pdfp_save_reason(PDFP_SIG_NONE, 0, 0, 0, 1, 1, 0, 0),
      PDFP_REASON_NONE);
  /* the marks of a free document save */
  pin("marks on a free document",
      pdfp_save_policy(PDFP_SIG_NONE, 0, 0, 0, 1, 1, 0, 1), PDFP_REWRITE);
  /* docMdp 1 forbids every change, annotations included */
  pin("docMdp 1 refuses the marks",
      pdfp_save_policy(PDFP_SIG_NONE, 0, 0, 1, 1, 1, 0, 1), PDFP_REFUSED);
  pin("docMdp 1 refuses the marks for the reason MDP",
      pdfp_save_reason(PDFP_SIG_NONE, 0, 0, 1, 1, 1, 0, 1),
      PDFP_REASON_MDP);
  /* the /P bits refuse the content */
  pin("the /P refuses the content",
      pdfp_save_policy(PDFP_SIG_NONE, 0, 0, 0, 0, 1, 1, 0), PDFP_REFUSED);
  pin("the /P refuses the content for the reason MODIFY",
      pdfp_save_reason(PDFP_SIG_NONE, 0, 0, 0, 0, 1, 1, 0),
      PDFP_REASON_MODIFY);
  /* the /P bits refuse the marks */
  pin("the /P refuses the marks",
      pdfp_save_policy(PDFP_SIG_NONE, 0, 0, 0, 1, 0, 0, 1), PDFP_REFUSED);
  pin("the /P refuses the marks for the reason ANNOT",
      pdfp_save_reason(PDFP_SIG_NONE, 0, 0, 0, 1, 0, 0, 1),
      PDFP_REASON_ANNOT);
  /* docMdp 2 accepts the marks, the content stays locked */
  pin("docMdp 2 accepts the marks",
      pdfp_save_policy(PDFP_SIG_NONE, 0, 0, 2, 0, 1, 0, 1), PDFP_REWRITE);
  pin("docMdp 2 refuses the content",
      pdfp_save_policy(PDFP_SIG_NONE, 0, 0, 2, 0, 1, 1, 0), PDFP_REFUSED);
  /* the honest no of the lot 355: the rewrite cannot recalculate
     the encryption, changed or not */
  pin("the protected file answers the honest no",
      pdfp_save_policy(PDFP_SIG_NONE, 0, 1, 0, 1, 1, 0, 0), PDFP_REFUSED);
  pin("the protected file answers the honest no for the reason ENCRYPTED",
      pdfp_save_reason(PDFP_SIG_NONE, 0, 1, 0, 1, 1, 0, 0),
      PDFP_REASON_ENCRYPTED);
  /* the permissions answer before the encryption: a locked and
     protected document names the clause of its /P */
  pin("the permissions answer before the encryption",
      pdfp_save_policy(PDFP_SIG_NONE, 0, 1, 0, 0, 1, 1, 0), PDFP_REFUSED);
  pin("the permissions answer before the encryption for the reason MODIFY",
      pdfp_save_reason(PDFP_SIG_NONE, 0, 1, 0, 0, 1, 1, 0),
      PDFP_REASON_MODIFY);
  /* the signed and certified files answer the incremental save */
  pin("a valid signature answers the incremental save",
      pdfp_save_policy(PDFP_SIG_VALID, 0, 0, 0, 1, 1, 1, 0),
      PDFP_INCREMENTAL);
  pin("a partial signature answers the incremental save",
      pdfp_save_policy(PDFP_SIG_PARTIAL, 0, 0, 0, 1, 1, 1, 0),
      PDFP_INCREMENTAL);
  pin("a certification answers the incremental save",
      pdfp_save_policy(PDFP_SIG_NONE, 1, 0, 0, 1, 1, 1, 0),
      PDFP_INCREMENTAL);
  pin("a signed file names the reason SIGNED",
      pdfp_save_reason(PDFP_SIG_VALID, 0, 0, 0, 1, 1, 1, 0),
      PDFP_REASON_SIGNED);
  /* the loop: the mode and the reason never disagree, on the whole
     input space */
  int inconsistent = 0;
  for (int sig = 0; sig <= 2; ++sig) {
    for (int certified = 0; certified <= 1; ++certified) {
      for (int encrypted = 0; encrypted <= 1; ++encrypted) {
        for (int docMdp = 0; docMdp <= 2; ++docMdp) {
          for (int canModify = 0; canModify <= 1; ++canModify) {
            for (int canAnnotate = 0; canAnnotate <= 1; ++canAnnotate) {
              for (int content = 0; content <= 1; ++content) {
                for (int marks = 0; marks <= 1; ++marks) {
                  const int mode = pdfp_save_policy(sig, certified,
                      encrypted, docMdp, canModify, canAnnotate, content,
                      marks);
                  const int reason = pdfp_save_reason(sig, certified,
                      encrypted, docMdp, canModify, canAnnotate, content,
                      marks);
                  const bool refusedOk = (mode == PDFP_REFUSED) ==
                      (reason >= PDFP_REASON_MDP &&
                       reason <= PDFP_REASON_ENCRYPTED);
                  const bool incrementalOk = (mode == PDFP_INCREMENTAL) ==
                      (reason == PDFP_REASON_SIGNED);
                  const bool rewriteOk = (mode == PDFP_REWRITE) ==
                      (reason == PDFP_REASON_NONE);
                  if (!refusedOk || !incrementalOk || !rewriteOk) {
                    ++inconsistent;
                  }
                }
              }
            }
          }
        }
      }
    }
  }
  pin("the mode and the reason agree on the whole input space",
      inconsistent, 0);
  /* lot 525: the realign decision. The facts of a clean scan: the
     bare /DCTDecode full-page image of the NAPS2 shape ( 2480 x
     3507 on an A4 ) answers the direct road */
  pin("a clean scan answers the direct road",
      pdfp_realign_direct_eligible(1, 0, 0, 0, 0, 0, 1, 2480, 3507,
          595.0, 842.0, 4000, 64LL * 1024 * 1024, 5.0), 1);
  /* the /Decode array of the inverted scans never takes the road */
  pin("the /Decode array answers the ordinary render",
      pdfp_realign_direct_eligible(1, 0, 1, 0, 0, 0, 1, 2480, 3507,
          595.0, 842.0, 4000, 64LL * 1024 * 1024, 5.0), 0);
  /* the shape clauses: the array filter, the decode parms, the
     masks and the missing span */
  pin("the array filter answers the ordinary render",
      pdfp_realign_direct_eligible(0, 0, 0, 0, 0, 0, 1, 2480, 3507,
          595.0, 842.0, 4000, 64LL * 1024 * 1024, 5.0), 0);
  pin("the decode parms answer the ordinary render",
      pdfp_realign_direct_eligible(1, 1, 0, 0, 0, 0, 1, 2480, 3507,
          595.0, 842.0, 4000, 64LL * 1024 * 1024, 5.0), 0);
  pin("the soft mask answers the ordinary render",
      pdfp_realign_direct_eligible(1, 0, 0, 1, 0, 0, 1, 2480, 3507,
          595.0, 842.0, 4000, 64LL * 1024 * 1024, 5.0), 0);
  pin("the stencil mask answers the ordinary render",
      pdfp_realign_direct_eligible(1, 0, 0, 0, 0, 1, 1, 2480, 3507,
          595.0, 842.0, 4000, 64LL * 1024 * 1024, 5.0), 0);
  pin("the missing span answers the ordinary render",
      pdfp_realign_direct_eligible(1, 0, 0, 0, 0, 0, 0, 2480, 3507,
          595.0, 842.0, 4000, 64LL * 1024 * 1024, 5.0), 0);
  /* the aspect drift: an image that does not read like the page
     answers the ordinary render */
  pin("the aspect drift answers the ordinary render",
      pdfp_realign_direct_eligible(1, 0, 0, 0, 0, 0, 1, 2480, 3507,
          595.0, 1000.0, 4000, 64LL * 1024 * 1024, 5.0), 0);
  /* the budgets: a giant scan answers the ordinary render */
  pin("the giant scan answers the ordinary render",
      pdfp_realign_direct_eligible(1, 0, 0, 0, 0, 0, 1, 4000, 4000,
          400.0, 400.0, 4000, 1024 * 1024, 5.0), 0);
  if (g_fail != 0) {
    std::fprintf(stderr, "NOT OK the save policy smoke failed\n");
    return 1;
  }
  std::fprintf(stderr, "the save policy smoke answered all its pins\n");
  return 0;
}
