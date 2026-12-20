/* Lot 524: the C API of the native save policy, the decision table
   every save of the editor walks before a single byte is built.
   The lot 524 answers the rule of Olivier: every rule with a
   security incidence lives in C++ ( the cryptography of the lot
   367, the OCR core of the lot 402, the image core of the lot
   512 and now the save policy ), the Dart side owns the words
   only. The two exports are pure: no pointer, no buffer, no
   allocation, eight integers in, one integer out, so the audit
   reads the whole contract in one screen and the smoke pins it
   as a truth table.
   The rules mirror the walk the editor owns since the lots 348,
   355, 371 and 472: the permissions of the /P bits and the
   docMdp of the certification refuse first ( the reason names
   the clause ), the protected files answer the honest no of the
   lot 355 ( the complete rewrite cannot recalculate the
   encryption ), a signed or certified file only accepts an
   incremental save ( the lot 371, the signature of the original
   never breaks ), a plain file answers the complete rewrite of
   the lot 348.
   SPDX-License-Identifier: MIT. */
#ifndef PDF_POLICY_H
#define PDF_POLICY_H

/* The exports walk the IMGC_EXPORT of the image core ( see
   native/image_convert/image_convert.h ) for the same reason: MSVC
   keeps an extern "C" symbol of an EXECUTABLE inside the image,
   DynamicLibrary.process() answers null and the whole policy dies
   on the first save. The MSVC job proves the export table with
   dumpbin on every push. */
#if defined(_WIN32)
#define PDFP_EXPORT extern "C" __declspec(dllexport)
#else
#define PDFP_EXPORT extern "C" __attribute__((visibility("default")))
#endif

/* The status of the signatures of the document, the words of
   sigStatusOf on the Dart side. */
enum PdfpSig {
  PDFP_SIG_NONE = 0,
  PDFP_SIG_VALID = 1,
  PDFP_SIG_PARTIAL = 2
};

/* The mode of the save the policy answers. */
enum PdfpMode {
  PDFP_REWRITE = 0,      /* the complete rewrite of the lot 348 */
  PDFP_INCREMENTAL = 1,  /* the append-only save of the lot 371 */
  PDFP_REFUSED = -1      /* no byte is built */
};

/* The clause of the answer, the Dart side maps it to the words of
   the glossary and the presentation of the editor. */
enum PdfpReason {
  PDFP_REASON_NONE = 0,
  PDFP_REASON_MDP = 1,       /* docMdp 1 forbids every change */
  PDFP_REASON_MODIFY = 2,    /* the /P refuses the content */
  PDFP_REASON_ANNOT = 3,     /* the /P refuses the marks */
  PDFP_REASON_ENCRYPTED = 4, /* the honest no of the lot 355 */
  PDFP_REASON_SIGNED = 5     /* the incremental save of the lot 371 */
};

/* The decision of the save: the mode answers rewrite, incremental
   or refused. */
PDFP_EXPORT int pdfp_save_policy(int sigStatus, int certified,
    int encrypted, int docMdp, int canModify, int canAnnotate,
    int contentChanged, int marksChanged);

/* The clause of the decision: the reason names the rule that
   answered, the honest no tells the user why. */
PDFP_EXPORT int pdfp_save_reason(int sigStatus, int certified,
    int encrypted, int docMdp, int canModify, int canAnnotate,
    int contentChanged, int marksChanged);

#endif /* PDF_POLICY_H */
