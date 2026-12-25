# ADR 0014: macOS PDF rendering uses the pinned precompiled PDFium

## Status

Accepted (25 December 2026).

## Context

ADR 0013 keeps the macOS backend fail-closed until a real PDF is processed
by a production handler. The last open gate needed a render strategy
decision: PDFium compiled from vendored sources, a precompiled PDFium
binary, or Apple PDFKit inside the service.

The product doctrine already isolates PDFium, OCR, deskew and untrusted
image processing in headless workers, and the supported platform set is
Windows, Linux and macOS. A render handler that only exists on macOS (PDFKit)
would leave the render role without a cross-platform core; a vendored PDFium
source build would add one of the largest C++ builds in existence to every
CI platform for no architectural gain at this stage.

## Decision

The macOS documents role renders through the precompiled PDFium binary
distribution:

- The binary comes from the pdfium-binaries distribution, pinned to the
  chromium/8230 release and the pdfium-mac-arm64 asset, and the CI script
  content-pins the archive by sha256 before extracting it. A different
  archive fails the run instead of riding silently.
- libpdfium.dylib is embedded in Contents/Frameworks of the DocumentsXPC
  bundle, signed, and the enclosing bundles are re-signed with preserved
  entitlements before any probe launches them.
- The worker binary carries no pdfium build: it resolves the library at run
  time with dlopen from its own bundle and resolves the FPDF_* symbols it
  uses. No PDFium header is needed to build the worker.
- PDFium executes only inside the supervised helper beneath the App Sandbox
  of the documents service, under the per-job limits of lot 593, never in
  the runner and never in-process.
- The proof format is a plain 24-bit bitmap: the lot 594 probe checks real
  rendered pixels (page count, pixel size, non-white pixel count) and the
  production packaging decides the final image format separately.
- On Linux and Windows the render command line refuses with
  pdfium_backend_unavailable; each platform keeps its own fail-closed
  behavior until its own render core is validated.

The decision was taken by the project owner on 25 December 2026.

## Consequences

- The macOS render handler is a real PDFium render from the first proof,
  with no Apple-only substitution to undo later.
- The pinned release walks explicitly: a PDFium upgrade is a new pinned
  sha256 in the CI script, reviewed like any other dependency change.
- The worker keeps its standalone build on every platform; only the macOS
  documents service carries the library.
- The production backend registration remains a separate decision after
  the physical render evidence, per ADR 0013.
- Lot 596 activates the render role handler behind the registered backend
  (ADR 0013, Lot 596 revision): the handler reuses this pinned artifact and
  the same render core, so the activation adds no new PDFium decision.
- Lot 597 opens the native application channel to this artifact (ADR 0013,
  Lot 597 revision): the channel carries the validated page and dpi params
  through to the same render core, and the bitmap bytes ride the response
  back to the thin Dart client. No new PDFium decision walks with it.
- Lot 598 carries the tiles of the editor onto that channel (ADR 0013, Lot
  598 revision): the render asks add the annotations flag, drawn through
  the standard render flags of the same pinned library. The flag changes
  no PDFium decision and the artifact stays pinned.
- Lot 599 walks the opening secret of a password-open document through
  the same channel (ADR 0013, Lot 599 revision): the secret reaches the
  standard password argument of the FPDF load call of the pinned library
  through the per-job file of the service, and a wrong or missing secret
  answers the pdfium password error as an honest refusal. The transport
  decision lives in ADR 0013, no new PDFium decision walks with it and
  the artifact stays pinned.
- Lot 600 opens the structure reads on that channel (ADR 0013, Lot 600
  revision): the outline and the links answer through the bookmark,
  destination, action, link and quadpoint surfaces of the same pinned
  library, resolved from the same single dlopen. The read changes no
  PDFium decision and the artifact stays pinned.
- Lot 601 opens the page text on that channel (ADR 0013, Lot 601
  revision): the text of one page and the rect of every character
  answer through the text-page surfaces of the same pinned library
  (`FPDFText_LoadPage`, `FPDFText_CountChars`, `FPDFText_GetUnicode`,
  `FPDFText_GetCharBox`), resolved from the same single dlopen. The
  read changes no PDFium decision and the artifact stays pinned.
- Lot 602 opens the search on that channel (ADR 0013, Lot 602
  revision): the hits of a folded query answer through the same
  text-page surfaces of the same pinned library, resolved from the
  same single dlopen; the fold itself is a portable C++ twin of the
  Dart domain, no new PDFium symbol joins the resolver. The read
  changes no PDFium decision and the artifact stays pinned.
- Lot 603 opens the trust scan on that channel (ADR 0013, Lot 603
  revision): the metadata, the dangerous markers and the crypt report
  of the file answer through the load and the page count the read
  route already owns; the scan itself is a portable C++ twin of the
  Dart domain beside the inflate export of the native crypt core, no
  new PDFium symbol joins the resolver. The read changes no PDFium
  decision and the artifact stays pinned.
- Lot 604 asks no new pdfium symbol: the signature core walks no
  PDFium surface at all, the RSA door rides the crypt core and the
  DER/X.509/CMS walk rides the worker's portable region, so the
  resolver keeps the symbols of the render and the read routes and
  the artifact stays pinned.
- Lot 605 asks no new pdfium symbol: the signature route walks the raw
  bytes of the per-job copy, the skeleton walk of lot 603 and the
  verified core of lot 604 answer the /Sig dictionaries without a
  page, so the resolver keeps the symbols of the render and the read
  routes and the artifact stays pinned.

## Measured lesson: App Sandbox implies library validation

The first physical run refused the embedded library with
"mapping process and mapped file (non-platform) have different Team
IDs": the App Sandbox entitlement implies library validation, and with
the ad-hoc "Sign to Run Locally" identity of debug and CI builds the
helper and the pdfium library can never share a Team ID. The debug and CI
helper therefore carries the audited
com.apple.security.cs.disable-library-validation entitlement, the same
debug-only pattern as the network.server entitlement of the debug Runner.
A distribution build signs the pdfium library with the same Team ID as
the app and drops the entitlement; the package validation pins the exact
entitlement count of the helper either way.
