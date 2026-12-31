# ADR 0019: Portable PDF render and tile contract

## Status

Accepted for the lot 645 implementation. The portable contract smoke, the
chromium/8244 package alignment, the shared C++ renderer, its thin library
adapters, a caching C ABI and the same real PDFium quadrant smoke on Linux,
Windows and macOS are present. The macOS production raw crop now dispatches
to `PdfiumCore`; its former duplicate crop geometry and matrix code are
removed. The whole-page BMP route remains unchanged for JPEG, vignette and
OCR callers. CI must execute the smoke before any parity claim. Windows and
Linux production migration and visual A/B captures remain pending until
their own commits and checks land.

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
6. The C ABI owns one library initialization and a document cache per worker
   context. It writes the pixel sidecar synchronously in C++ and returns only
   the validated descriptor to Dart. Disposing the context closes every
   document before destroying the library.
7. Every desktop backend pins PDFium chromium/8244. The archive SHA-256 pins
   are:
   - macOS arm64: `507d694c4da611fd9209459644ec85742db0f134baed0fd547f349fa55b334e7`;
   - Linux x64: `ad5d71bf468039425f6022ddcb1e4e30059dba4f5b72c65a22cd1f9b4d9aff44`;
   - Windows x64: `10b05c6add7e0cdc5d675321b794215356c3ec48bff410c673d62a83538b798b`.
   Version equality alone is not a pixel-parity claim.
8. XPC/PowerBox/App Sandbox on macOS, Landlock/seccomp on Linux and the
   Windows sandbox remain thin adapters around this portable core.

## Consequences

The core lot adds a 200 x 100 point ASCII quadrant fixture. The same native
smoke checks all four rotations, BGRA byte order, top-down rows, fractional
scale and crops, absent pages, invalid scales, budget refusals and output
failures. It prints full-buffer FNV-1a hashes for comparison across the three
OS jobs. A common golden hash will be pinned only after the actual logs agree.

The macOS raw-crop production route now uses the portable core and writes
the same packed BGRA sidecar as before. Whole-page BMP output remains only
for the established JPEG, vignette and OCR routes. Windows and Linux still
use their existing renderers until their runner exports, sandbox packaging
and production parity are proven. The CI jobs publish their real PDFium
hash logs on their `ci-log` branches so a later lot can pin a common golden
only after the logs agree. Pixel equality tests and visual A/B captures
remain required before any claim of visual non-regression.

