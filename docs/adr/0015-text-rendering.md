# ADR 0015: the chrome walks the physical pixel grid, the content never does

## Status

Accepted (25 December 2026).

## Context

Two rendering defects were measured on the Windows PC ( 25 December 2026,
2560 x 1440 at 100 % scaling ), then verified pixel by pixel on captures:

1. The small chrome text ( 10-12 px ) reads slightly soft. The comparative
   screenshots at 100 / 150 / 200 % on the same monitor measured transition
   widths of 1.96 / 1.80 / 2.60 px: no 150 %-specific anomaly. The dominant
   softness is the grayscale anti-aliasing of the engine ( no ClearType,
   flutter/flutter#63043, open on 3.47 stable ), and a smaller positional
   part exists: `kInkCenteredHeight = 1.125` builds fractional line boxes
   ( an 11 px field reads a 12.375 px line ) and `tsScaled` produced zoomed
   sizes like 12.1 px, both straddling two physical pixel rows.
2. The thumbnail frames of the rail paint a thicker bottom edge: the tile
   box and the frame height are fractional ( tile width minus padding over
   the page aspect ), the bottom border falls between two physical rows and
   prints on both. The same mechanism touches the 1 px filets ( separators,
   badges, the 1.5 px borders of the shortcut tiles ) and the centred seat
   of the stage pages.

A font walk found a second defect outside Windows: `kLatinFont` was the
constant 'Segoe UI' applied to the whole theme with a CJK-first fallback
list. On macOS and Linux the missing family does NOT fall back to SF Pro
or the system font: the fallback list answers the LATIN glyphs of PingFang
SC ( macOS ) and Noto Sans CJK SC ( Linux ) before the system default ever
has its turn. The old comment of numerals.dart believed otherwise.
`lib/core/font_settings.dart` declares 'Inter' and is imported nowhere.

## Decision

The chrome walks the physical pixel grid through ONE shared module, the
content of the pages never does, and the Latin family walks the platform:

- `lib/core/pixel_snap.dart` owns the arithmetic: `snapPx` rounds a logical
  value to the nearest physical pixel of the running window, `dprOf` reads
  the ratio, `snappedInkHeight` lands the ink-centred line box on the
  grid, `hairlineOf` names the one-row filet. Pure functions, no widget.
- The snap happens at BUILD time and is never cached in a member or a
  geometry cache: a window that changes monitor rebuilds and snaps to the
  new grid without detection code.
- Callers follow the laws of the two-tier thickness rule: the INTENT stays
  in logical pixels per role ( a 1 px filet, a 2 px accent focus ), the
  PHYSICAL rendering snaps ( whole rows at integer ratios, the nearest
  edge at fractional ones, the Chromium choice; a hairline may read one
  or two rows at 1.5, never a blurred half row ). The ladder of the icons
  is 16 / 20 / 24 / 32 ( the Fluent grid, valid on macOS and Android ),
  no 14, 15, 17, 18, 22 or 28 survives in the editor chrome, and the
  touch target never rides the icon size.
- The stage snaps the ORIGIN of a page, never its scale: the seat the
  centre left is rounded to the nearest physical pixel ( `_hSeat` of
  pdf_viewer.dart ), the page box keeps its exact zoomed size, and the
  Flutter Border paints inside its rectangle by construction, so the
  worst misalignment falls on the coloured content, never on the white
  of the stage. The vertical axis belongs to the scroll: what moves is
  left to the anti-aliasing of the engine, what rests is snapped.
- The thumbnails snap the tile box and the frame height, the sheet keeps
  its ratio inside and the surplus of the snap is clipped by the frame,
  never shown as a second blurred edge. The drag ghost stays unsnapped
  ( motion ).
- The Latin font becomes a platform getter: Segoe UI on Windows, the null
  family everywhere else so the ENGINE reaches SF Pro ( macOS ) or the
  font of the distribution ( Linux ). `kFontFallback` keeps the hanzi
  companions. `font_settings.dart` is dead code and leaves the tree.

## Honest limits, written here so nobody oversells the lot

- The grayscale anti-aliasing of the engine stays ( flutter/flutter#63043
  ): the positional part of the softness walks out, the dominant part
  stays. The measured gain on the small glyphs is real but modest.
- The caret of the text fields is painted by the engine ( EditableText ),
  no public API snaps its rectangle; the snapped line boxes help it only
  indirectly. No home-made caret.
- At a fractional devicePixelRatio a 1 px logical filet cannot paint a
  whole number of rows: the edge snapping answers one or two rows per
  position ( the Chromium compromise ), the thickness may read slightly
  different between two neighbours.
- The render ASK of a page tile stays zoom-true and DPR-independent: the
  bitmap of a 150 % window is still resampled to the physical size. Asking
  at the physical resolution multiplies the bytes by the square of the
  ratio and walks its own lot with its own measurements; the design log
  now carries the DPR of the window on every render ask, the ground is
  measured. The goldens of the CI run at a fixed DPR and must be
  regenerated with the font walk ( the system fallback replaces the Noto
  Latin glyphs on Linux ).
- The golden tests of the CI may flip with the font change on Linux ( the
  default font of the distribution replaces Noto Latin ); the regeneration
  is assumed by the lot.

## The durable principle

The pixel grid is a property of the CHROME only. The PDF content and the
marks live in points, zoom-true, never snapped; every height that carries
text or a frame snaps at build through the shared module; what moves is
anti-aliased by the engine, what rests is snapped; no geometry snap ever
lives in a cache or a member. New chrome reads `pixel_snap.dart` on its
first day, and the contract of the CI pins it.

## Lot 644 amendment: the raster page origin snaps at paint time

**CI validated; captures pending.** This amendment supersedes the statements above
that say page content never snaps, for the ORIGIN of the decorated raster
page only. PDF coordinates, the zoom scale and the marks keep their exact
geometry.

- `PhysicalPixelSnap` wraps the whole decorated page, not its margins. It
  measures `localToGlobal(Offset.zero) * dpr` against the root `RenderView`
  on every paint and applies one rigid correction to paint,
  `applyPaintTransform` and `hitTest`.
- The wrapper listens directly to both scroll controllers. Wheel, scrollbar,
  hand and middle-button travel therefore use the same correction, including
  while the page moves. The page may advance in whole physical pixel steps;
  continuous subpixel travel and a one-to-one bitmap copy cannot both hold.
- The one-physical-pixel page border keeps the first tile on the same integer
  grid. A fractional right or bottom remainder may be clipped by the border
  and `ClipRect`; it is never resampled to hide the mismatch.
- Build-time chrome snapping keeps its existing role. Other moving chrome
  keeps the anti-aliasing of the engine.
- A fractional OPERATING-SYSTEM window origin is outside Flutter's control.
  CI run 52850761435 validated the Linux, macOS and Windows builds, native
  self-tests and Flutter suites. The capture matrix still has to cover window
  moves and resizes at DPR 1, 1.25, 1.5, 2 and 3, zooms 100 / 125 / 150 /
  200 %, at rest and during every pan road. No visual capture validation is
  claimed by this amendment.
