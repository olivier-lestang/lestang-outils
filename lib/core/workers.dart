/* The worker count of the status bar: the main isolate plus every
   background isolate the app spawned. Today the decoding of the heavy
   layers of the base runs there, so the bar shows a second worker
   while a map loads its geometry.
   SPDX-License-Identifier: MIT. */

/// The counter of the background isolates the app spawned: the decoding of the heavy layers of the base runs off the main isolate ( lot 2f ), the status bar counts them.
class AppWorkers {
  static int spawned = 0;

  /// The worker processes the app spawned ( the pool of PDF render
  /// shards ); the status bar counts them with the isolates.
  static int processes = 0;
}
