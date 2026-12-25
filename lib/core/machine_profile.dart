/* The profile of the machine ( lot 242 ): the render pool answers
   the ram and the cores of the host, and the energy saver mode of
   the settings caps it further for the small machines and the
   laptops on battery. Pure functions, the test suite walks every
   decision without a process.
    */
import 'dart:math' show sqrt;

/// The tier of the machine, read from its ram and its cores.
enum MachineTier { low, standard, high }

/// The tier of one machine: less than four gigabytes or two cores
/// and less walks low, sixteen gigabytes and more or eight cores
/// and more walks high, the rest walks standard. A null ram ( the
/// channel silent ) never decides low.
MachineTier machineTierOf(int? ramMb, int cores) {
  if (ramMb != null && ramMb < 4 * 1024) return MachineTier.low;
  if (cores > 0 && cores <= 2) return MachineTier.low;
  if (ramMb != null && ramMb >= 16 * 1024) return MachineTier.high;
  if (cores >= 8) return MachineTier.high;
  return MachineTier.standard;
}

/// The budget of the tile cache in bytes, walking the ram of the
/// machine in megabytes ( the lot 231 road, moved here pure ): the
/// machines of twelve gigabytes and more hold the whole scroll of
/// a session ( 256 mo ), the machines of six hold half of it, the
/// small ones keep their air ( 64 mo ), a machine without an answer
/// keeps the middle road ( 96 mo ).
int tileBudgetFor(int? ramMb) {
  if (ramMb == null) return 96 * 1024 * 1024;
  if (ramMb >= 12 * 1024) return 256 * 1024 * 1024;
  if (ramMb >= 6 * 1024) return 128 * 1024 * 1024;
  return 64 * 1024 * 1024;
}

/// The budgets of one render session: the size of the pool, the
/// budget of the tile cache, the prefetch of the neighbours of the
/// stage and the dpi scale of the renders.
class PowerBudgets {
  const PowerBudgets({
    required this.poolSize,
    required this.tileBudgetBytes,
    required this.prefetch,
    required this.dpiScale,
  });

  /// The shards of the pool: one carries the stage alone in the
  /// energy saver mode, the lot 230 rule walks the cores otherwise.
  final int poolSize;

  /// The budget of the tile cache in bytes.
  final int tileBudgetBytes;

  /// True when the neighbours of the stage prefetch behind it.
  final bool prefetch;

  /// The scale of the renders, under 1 lightens the small machines.
  final double dpiScale;

  PowerBudgets copyWith({int? poolSize, int? tileBudgetBytes,
      bool? prefetch, double? dpiScale}) =>
      PowerBudgets(
        poolSize: poolSize ?? this.poolSize,
        tileBudgetBytes: tileBudgetBytes ?? this.tileBudgetBytes,
        prefetch: prefetch ?? this.prefetch,
        dpiScale: dpiScale ?? this.dpiScale,
      );
}

/// The budgets of one machine: the energy saver mode caps
/// everything ( one shard, a 32 mo cache, no prefetch, lighter
/// renders ), the low tier keeps the pool at two and skips the
/// prefetch, the standard and high tiers walk the lot 230 / 231
/// roads. [poolSize] carries the lot 230 answer of the caller.
PowerBudgets budgetsFor(MachineTier tier, int? ramMb, int poolSize,
    {bool energySaver = false}) {
  if (energySaver) {
    return const PowerBudgets(
      poolSize: 1,
      tileBudgetBytes: 32 * 1024 * 1024,
      prefetch: false,
      dpiScale: 0.75,
    );
  }
  final tile = tileBudgetFor(ramMb);
  switch (tier) {
    case MachineTier.low:
      return PowerBudgets(
        poolSize: poolSize > 2 ? 2 : poolSize,
        tileBudgetBytes: tile,
        prefetch: false,
        dpiScale: 0.85,
      );
    case MachineTier.standard:
    case MachineTier.high:
      return PowerBudgets(
        poolSize: poolSize,
        tileBudgetBytes: tile,
        prefetch: true,
        dpiScale: 1.0,
      );
  }
}

/* The pixel budget of a whole-page overview ask ( lot 609 ): the
   rail thumbnails, the print dialog and the OCR probes own their
   fit through [overviewScaleOf], no protocol ceiling walks the
   ask of the render anymore ( the visible road of the stage asks
   crops the size of the window instead, ADR 0017 ). */
const int kOverviewTilePixels = 4 * 1024 * 1024;

/// The fit scale of a whole-page overview ask ( lot 609 ): the
/// scale that keeps [dispW] x [dispH] display points inside
/// [budgetPixels]. The scale stays untouched when the page already
/// fits, min( scale, sqrt( budget / pixels ) ) when it does not.
/// The lot 232 math walks here since lot 609 as the CALLER'S OWN
/// choice: the worker of the render keeps no pixel ceiling, the
/// overview roads ( the thumbnails, the print dialog, the probes )
/// pick the budget their box needs. Pure, the test suite walks the
/// fit without an engine.
double overviewScaleOf(
    num dispW, num dispH, double scale, int budgetPixels) {
  final pixels = (dispW * dispH).toDouble();
  if (pixels <= 0 || budgetPixels <= 0 || scale <= 0) return scale;
  if (pixels * scale * scale <= budgetPixels) return scale;
  final f = sqrt(budgetPixels / pixels);
  return f < scale ? f : scale;
}

/// The tile budget under memory pressure ( lot 244 ): under one
/// free gigabyte the cache keeps 32 mo at most, a machine above
/// ninety percent of use halves its budget, the rest keeps it.
int tileBudgetUnderPressure(
    int budget, int? availableBytes, int? totalBytes) {
  if (availableBytes == null || totalBytes == null ||
      totalBytes <= 0) {
    return budget;
  }
  if (availableBytes < 1024 * 1024 * 1024) {
    const floor = 32 * 1024 * 1024;
    return budget < floor ? budget : floor;
  }
  final load = 1 - availableBytes / totalBytes;
  if (load > 0.9) return budget ~/ 2;
  return budget;
}
