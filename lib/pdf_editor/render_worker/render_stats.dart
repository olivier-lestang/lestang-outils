/* The live counters of the render pool, published for the machine
   panel of the settings ( lot 248 reads them, lot 244 publishes
   them ): the pool size, the tile budget and its current weight,
   the size of the sandbox folders. A ChangeNotifier, the panel
   listens and redraws.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/foundation.dart' show ChangeNotifier;

/// The live counters of the render pool.
class RenderStats extends ChangeNotifier {
  /// The shards of the pool right now.
  int poolSize = 0;

  /// The byte budget of the tile cache.
  int tileBudgetBytes = 0;

  /// The bytes the tile cache holds right now.
  int tilesBytes = 0;

  /// The bytes of the sandbox working folders right now.
  int sandboxBytes = 0;

  /// Moves the counters that answer, notifies the listeners.
  void update({
    int? poolSize,
    int? tileBudgetBytes,
    int? tilesBytes,
    int? sandboxBytes,
  }) {
    if (poolSize != null) this.poolSize = poolSize;
    if (tileBudgetBytes != null) {
      this.tileBudgetBytes = tileBudgetBytes;
    }
    if (tilesBytes != null) this.tilesBytes = tilesBytes;
    if (sandboxBytes != null) this.sandboxBytes = sandboxBytes;
    notifyListeners();
  }
}

/// The counters of the render pool, shared with the settings.
final RenderStats renderStats = RenderStats();
