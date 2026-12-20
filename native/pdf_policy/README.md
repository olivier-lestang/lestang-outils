# native/pdf_policy ( lots 524 and 525 )

The native save policy: the decision table every save of the
editor walks before a single byte is built. The rule of the lot
524: every rule with a security incidence lives in C++ ( like
the cryptography of `native/pdf_crypt`, the OCR core of
`native/pdf_ocr` and the image core of `native/image_convert` ),
the Dart side owns the words and the presentation only.

## Layout

    native/pdf_policy/
      pdf_policy.h           the public C ABI ( PDFP_EXPORT ), the codes
      pdf_policy.cpp         the clause table, pure, no allocation
      pdf_policy_smoke.cpp   the deterministic smoke, the truth table

## The contract

Two pure exports, eight integers in, one integer out: no pointer,
no buffer, nothing to free, nothing to wipe.

`pdfp_save_policy` answers the mode: `PDFP_REWRITE` ( the
complete rewrite of the lot 348 ), `PDFP_INCREMENTAL` ( the
append-only save of the lot 371 ) or `PDFP_REFUSED`. The reason
of the answer rides `pdfp_save_reason`: `MDP` ( docMdp 1 forbids
every change ), `MODIFY` and `ANNOT` ( the /P bits of the lot
472 ), `ENCRYPTED` ( the honest no of the lot 355, the rewrite
cannot recalculate the encryption ) or `SIGNED` ( the incremental
save of a signed or certified file ).

The order of the clauses is the contract, and the Dart twin of
`lib/pdf_editor/model/save_policy.dart` ( `savePolicyTwin` )
walks the same clauses through `saveRefusalKeyOf` and
`needsIncrementalSave` when the symbols do not resolve: the
contract test of the lot 524 walks the whole input space
( 576 rows ) and proves the two tables agree.

## The decision

```mermaid
flowchart TD
    A["save or annotated export"] --> B{"content or marks changed ?"}
    B -- "no" --> C
    B -- "yes" --> P{"docMdp = 1 ?"}
    P -- "yes" --> R1["REFUSED, reason MDP"]
    P -- "no" --> Q{"content and not canModify ?"}
    Q -- "yes" --> R2["REFUSED, reason MODIFY"]
    Q -- "no" --> S{"marks and not canAnnotate ?"}
    S -- "yes" --> R3["REFUSED, reason ANNOT"]
    S -- "no" --> C
    C{"encrypted ?"} -- "yes" --> R4["REFUSED, reason ENCRYPTED"]
    C -- "no" --> D{"signed or certified ?"}
    D -- "yes" --> I["INCREMENTAL, reason SIGNED"]
    D -- "no" --> W["REWRITE, reason NONE"]
```

## Lot 525: the realign decision

The direct DCT road of the realign ( lot 523 ) walks here too:
`pdfp_realign_direct_eligible` answers whether one page the
inspection proved to be a single full-page image feeds the
deskew worker with its ORIGINAL bytes. The facts of the image
dictionary ( the bare /DCTDecode filter, the absent decode
parms, the /Decode array the inverted scans carry, the soft
masks, the stencil masks, the raw span ) and the budgets of the
render road ( the aspect drift, the worst-case expanded cache
inside the side and byte budgets ) live in C++: the treatment
of the PDF files never walks in Dart, the rule of Olivier. The
Dart twin of `lib/pdf_editor/ocr/ocr_realign_plan.dart` (
`realignDirectRoadEligible` ) falls back on the pure gate of
the lot 523 when the symbol does not resolve, the contract test
proves the two agree.

```mermaid
flowchart TD
    A["one inspected page"] --> B{"bare DCT, no parms, no decode, no masks, span ?"}
    B -- "no" --> R["ordinary render"]
    B -- "yes" --> C{"the aspect reads like the page ?"}
    C -- "no" --> R
    C -- "yes" --> D{"the expanded cache fits the budgets ?"}
    D -- "no" --> R
    D -- "yes" --> W["direct DCT road"]
```

## The wiring

The app links `pdf_policy.cpp` into its runner (
`windows/runner/CMakeLists.txt` and
`linux/runner/CMakeLists.txt` ), the Dart resolver of
`save_policy.dart` reads `pdfp_save_policy` and
`pdfp_save_reason` on `DynamicLibrary.process()`. The CI builds
the core as a shared library and hands it in `PDFP_LIB` to the
test suite, compiles and runs the smoke with g++ and with MSVC
`cl /W4 /WX`, and proves the export table with dumpbin. The
gate of the realign reads `pdfp_realign_direct_eligible` the
same way ( `lib/pdf_editor/ocr/ocr_realign_plan.dart` ).

SPDX-License-Identifier: MIT
