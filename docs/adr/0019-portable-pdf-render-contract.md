# ADR 0019: Portable PDF render and tile contract

## Status

Accepted for the lot 645 implementation and extended for lot 646. The
portable contract smoke, the chromium/8244 package alignment, the shared C++
renderer, its thin library adapters, an explicit-document C ABI and the same
real PDFium quadrant smoke on
Linux, Windows and macOS are present. The macOS production raw crop dispatches
to `PdfiumCore`; its former duplicate crop geometry and matrix code are
removed. The whole-page BMP route remains unchanged for JPEG, vignette and OCR
callers.

Windows raw crops now have a dedicated persistent C++ worker and a versioned
shared-section lease. The confined native probe has published passing evidence
for seven goldens, including the 18 MB tile, the generation, state, capacity
and metadata refusals, and the required AppContainer, private desktop,
integrity and Job Object limits. Run
[53015086473](https://github.com/olivier-lestang/lestang-outils/actions/runs/53015086473)
on `f1e29cf` passed 16/16 jobs. Its
[published evidence](https://github.com/olivier-lestang/lestang-outils/commit/62b164b2870d2ac0eb23d3601c5d1fa0407f8152)
contains seven native C++ hashes, including `1b62eec7fd2f07c5` for the 18,000,000-byte
tile. The production report is `ok` with seven exact descriptors, strict
confinement, sidecar absence, lease release, raw refusals, close, dispose and
cleanup. PE headers identify an x64 Windows CUI worker whose imports are
limited to KERNEL32 and the CRT, with no Dart, Flutter or ICU dependency. This
is probe-scope validation, not a visual non-regression claim. Lot 645 migrated
ping, open, raw render and close. Lot 646 moves the Windows production open,
JPEG, raw render, text, search, outline, links, docinfo, signatures and close
commands to the same persistent C++ worker. Windows starts zero Flutter/pdfrx
shards and fails closed when the confined worker cannot start. Linux and macOS
keep their existing routes. The production probe is wired for every command,
with deterministic plain, repaired-page, RC4-40 encrypted and signed-encrypted
fixtures. Its compilation and confined-run evidence must pass before this lot is
called complete. No visual non-regression claim is made. The native open ports
the same-length loose repair and the object-stream incremental update. Dart and
C++ tests pin the latin1 RegExp and `trimRight` whitespace cases and the
unrecognized `/ProcSet` result shape. Probe cleanup remains best effort after a
native disposal error so the facade disposal is still attempted. The portable
C ABI receives the crypt-session closer from the persistent worker, so the
macOS and Linux core smokes keep no crypt-library link dependency. Page repair
uses bounded latin1 scanners instead of `std::regex`, preserving the Dart
whitespace behavior without the GCC 15 standard-library warning. Fixture tests
trim text whitespace around Base64 sidecars before strict decoding. The
encrypted fixture generator requires the trailer's `/Encrypt 12 0 R` reference
to resolve to object 12. The manifest publishes distinct root and leaf
fingerprints; the production probe trusts the leaf certificate fingerprint,
matching the existing signature verification semantics, and reports the crypt
maps and verdict fields needed to diagnose a refusal without logging secrets.

Final lot 646 validation is run
[53058283920](https://github.com/olivier-lestang/lestang-outils/actions/runs/53058283920)
on `ae61de1`, which passed all 16 jobs. Its
[published Windows evidence](https://github.com/olivier-lestang/lestang-outils/commit/ea0985aef5cc4fed43358653297d7d2ac2db4f0d)
reports `ok: true` for all 15 production commands and seven exact raw cases,
with strict confinement, sidecar absence, lease release, close and dispose.
The wrong-password refusal is `password`, and the signed-encrypted signature
is valid and trusted with leaf
`1db92f840b03dfe9c609a8cdbe61faa0c85731f8a27efd0670db83b383bfcbad`.
`keyLocked` is a boolean best-effort OS result. The native probe also passes
its generation, state, capacity and metadata refusals and the 18 MB hash
`1b62eec7fd2f07c5`. No visual non-regression claim is made.

Run [53046884155](https://github.com/olivier-lestang/lestang-outils/actions/runs/53046884155)
isolated the encrypted-open failure without logging a password, key or crypt
entry: the parsed `/U`, `/O` and `/ID` lengths were 32, 32 and 16 bytes, the
password length was 7 and the core returned 0, but both password verdicts were
false. The persistent Windows adapter had kept `pad[i]` after copying a short
password instead of starting the padding at `pad[i - length]`. It now hands the
shared check a complete revision-encoded buffer, wipes that buffer on every
exit and leaves the one-shot Apple fragment unchanged. The native open
self-test pins a short R2 password, a full 32-byte password and the R6
127-byte bound. The production probe also requires `keyLocked` to be a boolean
on the open, docinfo and signed-encrypted crypt maps, so a valid password report
cannot hide a missing memory-lock answer. The value is the best-effort result of
VirtualLock or mlock: true means the OS locked the key pages, false means it
refused, and neither answer invalidates an otherwise valid crypt session.

Persistent encrypted signature reads refuse an encrypted file that contains an
object stream, even when the raw walk discovers no signature. The current C++
route cannot decrypt the stream container and resolve the identity of every
contained object before it claims an empty list. This broader fail-closed
limitation also avoids a signature verified with a guessed object key. It is
not full legacy parity for that shape.

The shared transport removes the raw sidecar, its file read and the intermediate
Dart byte buffer. It is not zero-copy end to end:
`ImmutableBuffer.fromUint8List` still copies the pixels into the Flutter engine.
Pixel hashing stays in the native C++ probe. The production Dart probe checks
the real route, exact descriptors, sidecar absence and lease release; it does
not duplicate pixel hashes in Dart. The shared-tile contract requires 64-bit
pointers and sizes. Fixed-width fields imposed by Windows, PDFium or the
versioned byte header are API widths, not 32-bit compatibility targets.
The equivalent Linux Dart probe and visual A/B captures remain pending.

## Context

Before lot 645, macOS rendered through the confined C++ worker but wrote a
24-bit BMP and converted it to BGRA in Dart. Windows and Linux render through
pdfrx inside Dart shards. The routes agreed on the broad crop grid, but their
transport metadata, allocation ceilings and PDFium packaging were not one
explicit contract.

The project owner requires portable C++ for the render core, identical tile
buffers on every OS, and only thin OS adapters for sandbox and transport
work. Uniforming the routes by adding more Dart is explicitly rejected.

## Decision

1. `native/common/pdf_render_contract.h` owns the portable geometry and
   pixel contract. It has no OS API dependency.
2. `native/common/pdf_render_core.h` owns PDFium document handling, exact
   scale geometry, additional clockwise quarter-turn matrices, rendering and
   refusals. `pdf_render_platform.h` contains only dynamic loading, symbol
   lookup and the default library location for each OS.
3. A tile is packed BGRA8888, top-down, with four bytes per pixel. Its
   stride is exactly `width * 4`, and its payload size is exactly
   `stride * height`. Width, height, stride, orientation and format travel
   as metadata beside the bytes. PDFium writes the external packed buffer
   directly; a layout mismatch is refused, never repaired by resampling.
4. A raw tile refuses sides above 4096 pixels, more than 5,000,000 pixels,
   or a transport above 32 MiB. Refusal never lowers the requested scale.
5. Crop geometry keeps the exact `double` scale. The virtual page remains
   fractional, the allocation extent uses `floor`, and crop origins and
   sizes round onto that same grid. Right and bottom remainders clamp to
   the page edge. PDFium's public `FS_MATRIX` stores floats, so the final
   API boundary keeps the same float matrix representation as the existing
   native route.
6. The C ABI owns one library initialization and explicit document handles per
   worker context. File and memory opens are separate; a memory document owns
   its bytes until after `FPDF_CloseDocument`, then erases them. There is no
   lazy path/password cache and no silent renderer fallback. The C ABI supports
   the established synchronous sidecar route and a caller-provided packed buffer
   with exact capacity validation. On the Windows raw production route, the
   dedicated C++ worker keeps its context process-lived and PDFium writes
   directly into the shared section. That child contains no Dart, isolate,
   Flutter or ICU. Disposing the context closes every remaining document before
   destroying the library. Memory opens above 4 GiB - 1 byte are refused
   identically on every OS because PDFium's public size is an `unsigned long`,
   whose API width is 32 bit even in the Windows x64 ABI. That field width is
   not a supported 32-bit application target.
7. Every desktop backend pins PDFium chromium/8244. The archive SHA-256 pins
   are:
   - macOS arm64: `507d694c4da611fd9209459644ec85742db0f134baed0fd547f349fa55b334e7`;
   - Linux x64: `ad5d71bf468039425f6022ddcb1e4e30059dba4f5b72c65a22cd1f9b4d9aff44`;
   - Windows x64: `10b05c6add7e0cdc5d675321b794215356c3ec48bff410c673d62a83538b798b`.
   Version equality alone is not a pixel-parity claim.
8. XPC/PowerBox/App Sandbox on macOS, Landlock/seccomp on Linux and the
   Windows sandbox remain thin adapters around this portable core.
9. The OS adapters remain thin transport and sandbox boundaries. Every raw
   request requires a crop and an integer rotation; night inversion and
   whole-page raw requests are refused explicitly. Windows production opens,
   JPEG renders, raw renders and structure reads use the dedicated native
   worker. Raw tiles use a shared section, not a Dart-worker sidecar. JPEG is
   the only sidecar payload on that route and its exact byte count is checked.
   Existing routes on other platforms that still use a sidecar validate its
   descriptor and exact size before consuming it. No raw failure falls back to
   pdfrx, Lanczos, resampling or a silent scale reduction. An invalid or
   uncertain open or close answer kills the dedicated worker so no document or
   duplicated handle
   can remain in a persistent child.

## Consequences

The core lot adds a 200 x 100 point ASCII quadrant fixture. The same native
smoke checks all four rotations, BGRA byte order, top-down rows, fractional
scale and crops, absent pages, invalid scales, budget refusals and output
failures. It prints full-buffer FNV-1a hashes for comparison across the three
OS jobs. The same smoke opens the fixture from an owned memory buffer, checks
that every rendered BGRA byte equals the file route, exercises explicit close,
and refuses invalid or oversized memory inputs. The independently published
Linux, Windows and macOS logs agreed on every rotation, the fractional crop
and the owned-memory render, so those six full-buffer FNV-1a values are now
golden assertions in the smoke itself.

The macOS raw-crop production route uses the portable core and writes the
same packed BGRA sidecar as before. Whole-page BMP output remains only for
the established JPEG, vignette and OCR routes on that platform. Windows JPEG,
raw crops and structure reads use the dedicated C++ worker, with shared tiles
for raw pixels. Linux raw crops retain their explicit C ABI sidecar route until
a separate migration, and the other Linux routes remain unchanged. Runner
builds alone prove compilation and symbol export, not visual equality. The CI
jobs publish their real PDFium hash logs on their `ci-log` branches, and the
common golden is enforced by the smoke.

The confined native Windows probe requires alive, inJob, AppContainer, a
private desktop, known integrity 4096 and a 2048 MiB Job limit. It owns every
full-buffer FNV-1a comparison, including the 18 MB large-tile golden, refuses
a whole-page raw request and exercises shared generation, state, capacity and
metadata corruption. The production Dart probe crosses the real parent,
channel, confined worker, FFI and C++ route without hashing pixels. Every raw
call owns one lease and bypasses `_rawFlights`; the parent owns the section,
the child receives a single-use duplicated handle and `PdfRawTile.dispose`
releases the parent lease. The native worker takes that handle before any
early refusal, while Dart refuses an invalid page before allocating a section.
The production probe requires `ok`, `confined`, `sidecarFree`,
`leasesReleased`, `wholePageRawRefused`, `invalidPageRefused`, `close`,
`dispose` and seven cases with exact dimensions, strides and byte counts. Lot
646 additionally requires open, JPEG, text, search, outline, links, docinfo and
signatures on a plain signed fixture; a wrong-password refusal and successful
text/docinfo reads on an encrypted fixture; a verified signed-encrypted
fixture; and a repaired-page raw render. CI restores the binary fixtures from
reviewable Base64 sidecars and checks every SHA-256 before starting the probe.
Run `53007485572` satisfied the earlier six-case requirements. Run `53015086473`
then satisfied the seven-case requirements with native-only pixel hashing and
the additional large-tile case. Those older runs do not prove the lot 646
commands. No equivalent Linux headless probe is claimed. Production pixel
comparisons and visual A/B captures remain required before any claim of visual
non-regression.

## Windows dedicated-worker evidence

Run [52995878758](https://github.com/olivier-lestang/lestang-outils/actions/runs/52995878758)
on `c5124d2` exposed an invalid shared handle, `0xC0000008`, at rotation 1.
`da07bbe` separated the probe's inherited handle from the production child's
single-use duplicated handle. Run
[52998175556](https://github.com/olivier-lestang/lestang-outils/actions/runs/52998175556)
then passed 16/16 jobs and published six matching native shared-tile goldens,
the four corruption refusals, strict confinement, close, dispose and cleanup.
Its PE evidence identifies an x64 Windows CUI worker whose imports are limited
to KERNEL32 and the CRT, with no Dart, Flutter or ICU dependency.

The first production routing change, `064c51f`, failed Dart compilation in run
[52999897494](https://github.com/olivier-lestang/lestang-outils/actions/runs/52999897494).
`c4e6ba2` corrected the single `part of` directive, the `DateTime.isBefore`
comparisons and the recording-client contract; run
[53000799718](https://github.com/olivier-lestang/lestang-outils/actions/runs/53000799718)
passed 16/16 jobs. These results do not substitute for the production probe.
The follow-up `a990945` keeps the worker alive after a definitive open refusal
but kills it after an invalid or uncertain post-request open answer, extending
the existing uncertain-close rule. `b834522` then moved shared-handle ownership
ahead of every early native refusal and added the Dart invalid-page guard; run
[53004304691](https://github.com/olivier-lestang/lestang-outils/actions/runs/53004304691)
passed 16/16 jobs with the same six native goldens. `8283810` added the headless
production entry and passed run
[53005781946](https://github.com/olivier-lestang/lestang-outils/actions/runs/53005781946).
Finally, `1fc19e4` enabled the production workflow step. Run `53007485572` and
its [published evidence](https://github.com/olivier-lestang/lestang-outils/commit/081456c6222cd888095872c7cb527505e338a4d7)
contain the passing production JSON, stdout, stderr and debug log.

The large-tile revision failed run
[53013298314](https://github.com/olivier-lestang/lestang-outils/actions/runs/53013298314)
when MSVC refused a local `pixels` variable that shadowed the `ReadReady`
parameter. `0c4dda3` renamed the local pixel count, moved all pixel hashing
back to the native probe and added compile-time 64-bit pointer and size guards.
`f1e29cf` removed the redundant Dart hash file. Run `53015086473` and its
[published evidence](https://github.com/olivier-lestang/lestang-outils/commit/62b164b2870d2ac0eb23d3601c5d1fa0407f8152)
then contained seven matching native hashes, seven production descriptors,
strict confinement, sidecar absence, lease release, ordered disposal and the
x64 PE/import reports.

## Windows AppContainer boot evidence

Run [52907476832](https://github.com/olivier-lestang/lestang-outils/actions/runs/52907476832)
isolated the headless boot failure before the first Dart line. The assets
directory opened and `GetFileInformationByHandle` succeeded, but the normal
`GetFinalPathNameByHandleW` DOS query failed with `ERROR_ACCESS_DENIED`. The
same handle returned its NT path with `VOLUME_NAME_NT`. Prefixing that path
with `\\?\GLOBALROOT` allowed the kernel attributes, open, 16-byte read, size,
file mapping and full read-only view to succeed for all 138,343,288 bytes.
This ruled out a missing kernel and a refusal of the measured file mapping.

The headless worker now installs a narrow import-table fallback in
`flutter_windows.dll`. It calls the Windows API normally first. Only a DOS
query that fails with `ERROR_ACCESS_DENIED` is retried with `VOLUME_NAME_NT`;
the retry must return a `\Device\...` path before `\\?\GLOBALROOT` is prefixed.
The runner logs the installed hook count and fallback count. The adapter does
not change the Job Object, ACLs, capabilities, AppContainer or integrity level,
and the window path does not install it.

Run
[52932999740](https://github.com/olivier-lestang/lestang-outils/actions/runs/52932999740)
stopped before compiling this adapter because that self-hosted runner had no
`nuget.exe`. The later native evidence above proves the dedicated worker route,
not by itself this import-table fallback. At that revision, the production
report of run `53007485572` proved all six hashes, both raw refusals,
confinement, sidecar absence, lease release and ordered disposal at probe
scope. It did not separately prove this import-table fallback or visual
equality.

## Lot 647 reusable native tile pool

Lot 647 keeps the confined C++ worker and its Windows sandbox unchanged. A
small Dart factory starts the machine-profile number of workers, keeps opens
and reads on the front worker, and routes JPEG and raw tiles to the least
pending worker. A dead worker disposes the native pool as one generation so
the existing supervised respawn policy cannot mix old and new processes.

The Windows runner owns a bounded set of lazily allocated shared-tile slots.
A free slot is reused by best fit, its allocation can grow inside the tile
cache byte budget, and every reservation increments its generation. A busy
pool yields asynchronously in Dart instead of blocking the UI or lowering the
requested scale. Releasing a tile returns its slot only after a definitive
worker response or after the worker has exited. Pool disposal prevents new
leases while outstanding views remain owned by their existing leases.

The production probe keeps its 15 command entries and adds separate evidence
for slot reuse with a higher generation, two concurrent workers using distinct
slots, confinement and disposal of every worker, sidecar absence and lease
release. CI requires that evidence in addition to the lot 646 production
report. Linux and macOS routes are unchanged. No zero-copy end-to-end or visual
non-regression claim is made without production pixel comparisons and A/B
captures.

Final lot 647 validation is run
[53064911058](https://github.com/olivier-lestang/lestang-outils/actions/runs/53064911058)
on `459dc501`, which passed all 16 jobs. Its
[published Windows evidence](https://github.com/olivier-lestang/lestang-outils/commit/fc0a860193d37e20d85a8116b07db80d86ba7036)
reports `ok: true` and `poolOk: true` for all 15 production commands and seven exact raw cases,
with three confined workers, slot reuse at higher generations, concurrent workers on distinct slots,
all leases released, and every worker disposed. The wrong-password refusal is `password`, and the
signed-encrypted signature is valid and trusted with leaf
`1db92f840b03dfe9c609a8cdbe61faa0c85731f8a27efd0670db83b383bfcbad`.
`keyLocked` remains a boolean best-effort OS result. No visual non-regression claim is made.
