# ADR 0019: Portable PDF render and tile contract

## Status

Accepted for the lot 645 implementation. The portable contract smoke, the
chromium/8244 package alignment, the shared C++ renderer, its thin library
adapters, an explicit-document C ABI and the same real PDFium quadrant smoke on Linux,
Windows and macOS are present. The macOS production raw crop now dispatches
to `PdfiumCore`; its former duplicate crop geometry and matrix code are
removed. The whole-page BMP route remains unchanged for JPEG, vignette and
OCR callers. Windows and Linux now wire their raw crops through the same C
ABI and export it from their runners. The Linux and Windows build jobs are
wired to compare the bundled PDFium bytes with the pinned archive and to run
the quadrant smoke from the bundle with a null library path. Their published
logs are wired to carry the evidence for default bundle discovery. A Windows
boot-time probe wires the real confined Dart client to the six native goldens
and the whole-page raw refusal. Its first report did not prove confinement, so
the probe now allows a bounded 15 second startup walk and publishes every
complete native response plus `render-debug.log`. It remains wired rather than
validated until a passing report is read. The equivalent Linux Dart probe and
visual A/B captures remain pending.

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
   lazy path/password cache and no silent renderer fallback. The C ABI writes
   the pixel sidecar synchronously in C++ and returns only the validated
   descriptor to Dart. Disposing the context closes every remaining document
   before destroying the library. The production worker keeps that context
   process-lived while pdfrx coexists in the same confined process; document
   handles still close explicitly, but no nested library destruction runs
   during the session. Memory opens above 4 GiB - 1 byte are
   refused identically on every OS because PDFium's public size is an
   `unsigned long`, still 32 bit in the Windows x64 ABI.
7. Every desktop backend pins PDFium chromium/8244. The archive SHA-256 pins
   are:
   - macOS arm64: `507d694c4da611fd9209459644ec85742db0f134baed0fd547f349fa55b334e7`;
   - Linux x64: `ad5d71bf468039425f6022ddcb1e4e30059dba4f5b72c65a22cd1f9b4d9aff44`;
   - Windows x64: `10b05c6add7e0cdc5d675321b794215356c3ec48bff410c673d62a83538b798b`.
   Version equality alone is not a pixel-parity claim.
8. XPC/PowerBox/App Sandbox on macOS, Landlock/seccomp on Linux and the
   Windows sandbox remain thin adapters around this portable core.
9. The confined Dart worker is only an FFI transport adapter. On Windows and
   Linux every raw request requires a crop and an integer rotation; night
   inversion and whole-page raw requests are refused explicitly. C++ writes
   the sidecar before Dart validates its descriptor and exact size. No raw
   failure falls back to pdfrx. Close disposes pdfrx first, then closes the
   portable document and erases its bytes, then removes sandbox files.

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
the established JPEG, vignette and OCR routes. Windows and Linux raw crops
now use the C ABI too; their other JPEG, text and reading routes remain on
pdfrx until separate lots migrate them. The runner builds alone prove
compilation and symbol export, not visual equality. The CI jobs publish their
real PDFium hash logs on their `ci-log` branches, and the
common golden is enforced by the smoke. The app build jobs also compile the
smoke at the bundle root, require the bundled library hash to equal the pinned
archive library hash, and pass `--default` so the C ABI resolves PDFium from
that executable location. A green published run will prove packaging and
native default discovery, not the Dart FFI route or visual equality. Until
that log is read, this control is wired rather than validated. The Windows
build job also starts the real `PdfRenderClient` through the headless runner.
It polls for at most 15 seconds until the front worker proves itself alive
inside its Job Object and either in an AppContainer or at low integrity; each
native call is bounded to 2 seconds and every complete response is recorded.
Only then does it compare all six full-buffer hashes through `renderRaw`. It
requires the whole-page raw request to be refused and publishes the JSON report
with stdout, stderr and `render-debug.log`. This probe crosses the real
parent/channel/confined-worker/FFI/C++ route; it does not substitute a direct
native call for the Dart transport. Its passing report is required before
calling the route validated. No equivalent Linux headless probe is claimed.
Production pixel comparisons and visual A/B captures remain required before
any claim of visual non-regression.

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

This adapter is wired rather than validated. Run
[52932999740](https://github.com/olivier-lestang/lestang-outils/actions/runs/52932999740)
stopped before compiling it because that self-hosted runner had no `nuget.exe`.
A passing confined Dart report, including all six hashes, the whole-page raw
refusal, confinement and ordered disposal, is still required before calling the
Windows route validated.
