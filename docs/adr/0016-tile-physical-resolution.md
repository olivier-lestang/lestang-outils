# ADR 0016: the tile ask walks the physical resolution of the window

## Status

Accepted (25 December 2026).

## Context

ADR 0015 left the render ask of a page tile zoom-true and DPR-independent:
the bitmap of a 150 % window still resamples to the physical size, and the
deferral promised this lot its own measurements. The ground is measured
since 607: every render ask line of the design log carries the DPR of the
window. The mechanism: the box of a page owns page x zoom LOGICAL points,
the screen paints page x zoom x dpr PHYSICAL pixels, and a zoom-true
bitmap carries page x zoom pixels - the engine stretches every tile by
the device pixel ratio, and the stretch is a resample.

## Decision

- `RenderedPage` asks the pool at the physical scale, zoom x dpr: the
  bitmap lands one pixel of ink per pixel of screen. The box of the page
  keeps its zoom-true geometry ( the content never snaps, ADR 0015 ),
  only the DENSITY of the raster changes.
- The key of the tile walks the zoom AND the dpr ( `tileCacheKey` of
  rendered_page.dart ): two windows of two densities own two tiles
  ( two windows, two dprs, two keys ), and a window that changes monitor
  ( per-monitor v2 ) asks a fresh key at once, the bitmap of the old
  density never serves the new screen. The old tiles age out of the
  byte-budget LRU: the budget stays the invalidation.
- The machine profile keeps its word: the pool still multiplies the ask
  by its `dpiScale` ( 0.75 energy saver, 0.85 low tier, 1.0 standard ),
  the weak machines trade density for air.
- The giant-page clamp keeps its word: the worker clamps a physical ask
  of dozens of megapixels to its pixel budget ( the lot 232 road ), the
  extreme zooms answer a slightly less dense tile instead of a dead
  worker.
- The debug pixel grid ships behind the compile flag
  `--dart-define=PIXEL_GRID_DEBUG=true` ( pixel_grid_debug.dart ): the
  painter shades one physical row of two above the stage, a border on
  the grid and a border between two rows read at once on a capture (
  the paint rects of Chromium walk the same idea ). The flag stays
  false in the shipped builds, the tree shakes the painter out.

## The bytes, answered honestly

The physical ask multiplies the raster by dpr^2 and the budget of the
tile LRU ( the ram of the machine, 64 mo to 256 mo ) does NOT change:
the budget buys FEWER tiles at a DENSER grade, the eviction trims by
age exactly as before. The rail thumbnails walk the same road ( their
0.5 ask rides the dpr too ): their box already oversamples the bitmap,
the extra bytes sit inside the same budget rule. The ask and done lines
of the design log carry the zoom, the physical ask and the dpr
together, the wild answers its own bytes on the next bug report.

## Honest limits

- The box of the page stays unsnapped ( the fidelity of the content,
  ADR 0015 ): a fractional box edge still resamples its last fraction
  of a pixel. The physical ask removes the x dpr resampling of the
  WHOLE bitmap, not the subpixel of the box edge.
- The grayscale anti-aliasing of the engine stays
  ( flutter/flutter#63043 ), and the glyph limits of ADR 0015 stand.
- The print dialog, the exports and the OCR probes keep their own
  asks: the export of a page asks an INTEGER factor ( 2x, 4x ), never
  the scale of the screen of the moment.

## The durable principle

The ask walks the physical resolution of the window that paints it: two
windows, two dprs, two keys; the density of a tile is a property of its
screen, the zoom of a tile a property of its document, and the budget of
the bytes stays the only invalidation.

## Lot 644 amendment: the raw tile grid owns integer physical pixels

**CI validated; captures pending.** For the raw crops of the stage, this amendment
supersedes the unsnapped-box limit above. Whole-page thumbnails, exports
and OCR probes keep their existing roads and budgets.

- `PhysicalTileGrid` rounds the nominal 1280 x 720 logical cell once at the
  current DPR, caps it at 2560 x 1440 physical pixels and floors the page
  extent. Right and bottom cells own their variable integer remainder.
- Every crop origin and dimension derives from that same integer grid. The
  worker keeps the virtual full-page dimensions fractional so the zoom scale
  stays exact; any wall that would reduce the requested scale is refused.
- `RawImage` uses `scale: dpr`, `BoxFit.none`, `Alignment.topLeft` and
  `FilterQuality.none`. Any width, height or BGRA buffer-size mismatch is
  refused instead of fitted or stretched. A generation invalidates late
  answers after a zoom, DPR or page-size change.
- Cache keys keep the exact round-trip double representations. The macOS
  raw crop carries its exact bounded double scale and uses
  `FPDF_RenderPageBitmapWithMatrix`; whole-page thumbnails keep integer DPI.
- CI run 52850761435 validated the builds, native self-tests and Flutter
  suites. The DPR / zoom capture matrix remains to be executed and recorded
  before visual validation can be claimed.
