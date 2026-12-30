# ADR 0017: the stage renders the visible area in raw crops

## Status

Accepted (25 December 2026). Amends ADR 0016.

## Context

ADR 0016 made the tile ask physical: zoom x dpr, one pixel of ink per
pixel of screen. The measurement of the lot 608 session then exposed
the two ceilings the JPEG road carried since the lot 232: a giant page
( the 3600 x 2778 pt transit map ) clamped at 16 megapixels, so the
zooms 125 %, 150 % and 175 % answered the EXACT same bytes - the
screen stretched one clamped bitmap up to x 1.62, the blur the lot
came to kill. The transport JPEG ( quality 80, ~1.6 bit per pixel
measured ) bled the thin metro lines and the small station text on
top of the stretch. The architecture question answers itself: Chrome
never builds the whole-page bitmap, it paints the visible area alone,
in slices, and it keeps no megapixel ceiling because nothing ever
renders bigger than the window.

## Decision

- The stage renders the visible area in raw crops: `VisiblePage` (
  rendered_page.dart ) covers the window with a grid of cells of
  1280 x 720 logical pixels plus one cell of margin, every cell asks
  its crop through `renderRaw` at the physical scale of ADR 0016 (
  zoom x dpr ), and the raw BGRA pixels paint one to one on the
  physical grid. No JPEG, no encode, no decode of a transport format
  rides the road of the stage: the bytes of the answer are the pixels
  of the screen.
- The viewer publishes the window ( `onStageVisible` of
  pdf_viewer.dart ): the page-local rect of every page the viewport
  touches, on every tick of every travel. The grid asks the cells
  that enter the margin and evicts the ones that leave, the memory
  follows the window the way the tiling of Chrome does.
- The two ceilings of the lot 232 leave the protocol (
  `kGiantTilePixels`, `kMaxAnswerPixels` ): the whole-page road they
  guarded disappears from the stage. The callers own their fit: the
  rail thumbnails, the print dialog and the OCR probes pick their own
  pixel budget through `overviewScaleOf` ( machine_profile.dart ), an
  adjustment CHOSEN by the caller, never a ceiling IMPOSED by the
  protocol. The wall of 16384 pixels per side stays: it is the
  allocation guard of pdfium in the confined worker, not a policy
  ( the lot 616 doubles the 8192 of the lot 205 for the 8K
  screens ).
- The zoom ceiling walks to 1000 %: the crop of the window costs the
  same whatever the zoom says, the bitmap never grows with the zoom
  anymore.
- The budget stays the eviction trigger: the byte budget of the tile
  cache keeps trimming the MARGIN of the grid under pressure, the
  cells the window shows stay whatever the budget says, and the rules
  of ADR 0016 and the memory pressure of the lot 244 keep their word.
- The image worker reduces instead of refusing ( the road of the
  ImageDecoder of Chrome ): an image over its budgets downsamples
  into them through `imageWorkerFitDims`, keeps its ratio, never
  upscales, and the answer reports the reduction. The bomb guard of
  the native core keeps refusing the headers its own decoder would
  refuse.
- The macOS channel carries the crop to the sandboxed worker: the
  ask rides the macos_worker door with four display-point numbers,
  the XPC service validates the shape, the strict parser of the
  native worker accepts the decimals for the crop alone, and the
  supervised job clips the raster to the rect ( the caps of the
  channel keep the answer under its byte bound: 4096 pixels a side,
  five million pixels a raster ). The rotation and the inversion stay
  the two shapes the door refuses.

## The bytes, answered honestly

A window of 2560 x 1392 at dpr 1 answers a grid of about nine cells of
1280 x 720, ~13 mo of BGRA in flight, INDEPENDENT of the zoom and of
the size of the page: the giant map renders its window, not its 10
megapoints. The old whole-page JPEG road stays for the roads that
want it ( the rail thumbnails, the print dialog, the OCR probes, the
exports ) with their OWN fit scale: the thumbnail of a giant page
asks 4 megapixels, not the 0.5 x 3600 x 2778 of its box. The design
log carries the lines `visible ask`, `visible done` and
`visible refused` with the seat, the zoom, the physical ask, the dpr
and the crop of every cell, the wild answers its own bytes.

## Honest limits

- The wall of 16384 pixels per side stays the allocation guard of
  the confined worker: a hostile or stale ask still refuses there.
- The zoom of 1000 % keeps the convention of ADR 0015: the box of the
  page stays unsnapped, the content never snaps.
- The grayscale anti-aliasing of the engine stays
  ( flutter/flutter#63043 ) and the glyph limits of ADR 0015 stand:
  this lot kills the stretch and the JPEG artefacts, not the
  anti-aliasing of the engine.
- A window that scrolls faster than the worker renders shows the
  margin, then the fresh cells: the old bitmap of a cell stays on
  screen until its replacement lands, the flash of an empty stage
  never rides the road.
- A crop smaller than one pixel answers an honest refusal, and a
  crop over the caps of the channel answers an honest refusal too:
  the worker never silently shrinks a raster the stage would
  stretch - that would rebuild the blur this lot kills.

## The durable principle

The stage renders the visible area in raw crops: the memory follows
the window, the callers own their fit, the budget stays the eviction
trigger, and the wall of 16384 pixels per side stays the only guard
between a hostile ask and the allocator.

## Lot 616: the wall doubles for the 8K screens

The bound walks from 8192 to 16384 pixels a side. The honest
rasters of the 8K era walked close to the old bound: the
whole-page road of the handle ( the print dialog, the OCR probes,
the exports ) reads a big page at the dpi the screens ask ( the
REGION map of 3600 pt crosses 8192 at the scale of 2.28, the A0
poster of 3370 pt at the dpi of 200 ), and a screen of a strong
dpr walks its cells the same road. The wall stays what it always
was: the allocation guard of a hostile or stale ask, never a
policy that shrinks an honest raster. The price answers honestly
too: the worst allocation of the guard quadruples ( 16384 x 16384
x 4 = 1 GiB of BGRA for a square crop at the bound ) and the
doctrine keeps refusing the silent shrink. The whole-page road of
the handle walks its clamp with the wall, and the caps of the
macOS channel ( 4096 pixels a side, five million pixels a
raster ) keep their own road.

## Lot 644 amendment: physical page and tile origins

**CI validated; captures pending.** The raw-crop road keeps its visible-window memory
model, but the older convention that the page box and its content never
snap is superseded for the rigid placement of the decorated page.

- `PhysicalPixelSnap` aligns the outer page origin at paint time and applies
  the same correction to pointer hit testing. Margins stay outside the
  wrapper. Scroll controllers are heard directly so nested repaint boundaries
  cannot hide a fractional travel.
- `PhysicalTileGrid` replaces the logical cell seats with integer physical
  crops and variable edge remainders. Exact bitmap validation and `BoxFit.none`
  replace every silent fit. The PDF points and zoom scale never round.
- The native crop matrix composes after the PDFium display matrix: PDFium
  keeps rotation and Y inversion, while the caller matrix applies the exact
  scale and the integer physical crop origin. The existing native route
  refusal for explicit rotation and inversion is unchanged.
- The right and bottom fractional page edges may be clipped. A fractional OS
  window origin cannot be corrected from Flutter. CI run 52850761435 validated
  the builds, native self-tests and Flutter suites. Captures at DPR 1, 1.25,
  1.5, 2 and 3, including scroll, hand pan, middle-button pan, resize and
  window moves, are still pending.
