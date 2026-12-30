# ADR 0019: Portable PDF render and tile contract

## Status

Accepted for the lot 645 implementation. The first native contract smoke is
wired on Linux, Windows and macOS. Production migration and visual A/B
captures remain pending until their own commits and checks land.

## Context

macOS renders through the confined C++ worker but writes a 24-bit BMP and
converts it to BGRA in Dart. Windows and Linux render through pdfrx inside
Dart shards. The two routes already agree on the broad crop grid, but their
transport metadata, allocation ceilings and PDFium packaging are not one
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
6. PDFium versions are compared explicitly. A parity claim requires actual
   version evidence from every backend, not similar package names.
7. XPC/PowerBox/App Sandbox on macOS, Landlock/seccomp on Linux and the
   Windows sandbox remain thin adapters around this portable core.

## Consequences

The first lot adds the contract and its cross-platform smoke without
changing production rendering. Later lots wire native macOS BGRA output,
remove the Dart BMP conversion, and migrate Windows and Linux only after
their PDFium libraries, sandbox packaging and version parity are proven.
Pixel equality tests and visual A/B captures remain required before any
claim of visual non-regression.
