# ADR 0018: the energy saver modes walk out

## Status

Accepted (25 December 2026). Follows ADR 0017.

## Context

The lot 242 traded density for air: an energy saver switch of the
settings and an auto floor for the laptops on battery ( the lot 246 )
capped the pool at one shard, the tile cache at 32 mo and, above all,
lightened every render through a dpiScale of 0.75 or 0.85. The
weakened raster was the point - a small machine renders faster at 85 %
of its pixels - but the price walked the whole app: the OCR walks
carried a hidden factor to map their boxes back ( the lot 479 ), the
native tile dpi of macOS rode the same factor, and every bitmap the
pool answered landed softer than the screen it painted.

ADR 0017 moved the stage to the visible raw crop: the window renders,
never the whole page, and a visible window costs the same on a giant
map as on a letter. The trade of the lot 242 now buys almost nothing
and costs the exact blur the raw road came to kill: a dpiScale under 1
stretches every crop the stage paints, whatever the sharpness of the
ask of ADR 0016.

## Decision

- The energy saver modes leave: the settings switch, the
  `mode-eco` preference, the `energySaverOn` and `lowBatteryEco`
  probes and the auto floor of the lot 246 walk out of the code. The
  power probes ( the source and the battery level ) stay: the machine
  panel keeps its display, and a laptop on battery still skips the
  prefetch of the neighbours.
- `budgetsFor` decides by the tier alone: the low tier keeps its pool
  of two and skips the prefetch, the standard and high tiers keep the
  lot 230 / 231 roads, and no branch walks lighter anymore.
- The dpiScale field leaves the budgets: every render walks the
  density the caller asks, the pool never lightens a scale behind its
  back, and the OCR walks map their boxes through the scale they ask (
  the factor of the lot 479 has nothing left to correct ).

## Consequences

- Every machine renders at full density: a small tier renders its
  visible window a bit slower, and the giant-page overview keeps its
  own fit through `overviewScaleOf` ( the caller's choice of ADR
  0017 ).
- The guards that matter stay: the tier rules of the pool and the
  cache, the memory pressure of the lot 244, the timeout and the
  isolation of the worker, and the wall of 16384 pixels per
  side ( the lot 616 doubles the bound of the lot 205 ).
- The machine panel loses its energy saver row, the settings screen
  loses its switch, and the four l10n keys of the feature leave every
  language of both layers.
