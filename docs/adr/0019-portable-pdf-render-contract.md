# ADR 0019: Portable PDF render and tile contract

## Status

Accepted for the lot 645 implementation. The portable contract smoke, the
native macOS BGRA crop route and the chromium/8244 package alignment are
wired for CI. Windows and Linux production migration, cross-OS pixel parity
and visual A/B captures remain pending until their own commits and checks
land.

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
2. A tile is packed BGRA8888, top-down, with four bytes per pixel. Its
   stride is exactly `width * 4`, and its payload size is exactly
   `stride * height`. Width, height, stride, orientation and format travel
   as metadata beside the bytes.
3. A raw tile refuses sides above 4096 pixels, more than 5,000,000 pixels,
   or a transport above 32 MiB. Refusal never lowers the requested scale.
4. Crop geometry keeps the exact `double` scale. The virtual page remains
   fractional, the allocation extent uses `floor`, and crop origins and
   sizes round onto that same grid. Right and bottom remainders clamp to
   the page edge.
5. PDFium may render into an external packed BGRA buffer through
   `FPDFBitmap_CreateEx`. A source surface with padding or bottom-up rows
   is copied by the portable helper when direct rendering is not possible.
6. Every desktop backend pins PDFium chromium/8244. The macOS archive SHA-256
   is `507d694c4da611fd9209459644ec85742db0f134baed0fd547f349fa55b334e7`.
   Windows and Linux use the same release through `pdfium_dart` 0.4.6 and
   `pdfium_flutter` 0.4.5 in the lock file. Version equality alone is not a
   pixel-parity claim.
7. XPC/PowerBox/App Sandbox on macOS, Landlock/seccomp on Linux and the
   Windows sandbox remain thin adapters around this portable core.

## Consequences

The contract lot adds the cross-platform smoke. The BGRA lot makes the
macOS crop producer render directly into an external packed buffer, writes
a descriptor sidecar, validates it in the Swift XPC adapter and removes the
Dart BMP conversion. Whole-page BMP output remains only for the established
JPEG, vignette and OCR routes. Windows and Linux still use their existing
renderers until their PDFium libraries, sandbox packaging and version
parity are proven. Pixel equality tests and visual A/B captures remain
required before any claim of visual non-regression.
