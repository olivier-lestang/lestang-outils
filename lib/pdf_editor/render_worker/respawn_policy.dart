/* RespawnPolicy ( lot 218 ): the pure clock of the respawns of the
   sandbox worker. The lots before counted the failed spawns alone
   and reset the counter on the first success, so a worker that
   died or left its confinement in a loop respawned at once
   forever: the flood drowned the user under one snackbar per
   incident ( the event log of the run of the 218 read one line
   every three seconds for hours ). The policy counts every
   incident ( a death, a violation, a failed spawn ) in one
   sliding window, the backoff between two attempts grows with
   the count ( 1, 2, 4, 8 then 30 s ), a success never clears the
   clock ( the decay of the window alone forgives an old incident,
   a worker that flaps keeps its place in the schedule ), and more
   incidents than the cap inside the window give up: the caller
   closes the sandbox road and falls back to the in-process render
   for the rest of the session. Pure Dart without any engine
   import, the tests drive the clock by hand.
   SPDX-License-Identifier: MIT. */

import 'dart:collection';

/// The wait after the [n]-th incident of the window ( zero based ),
/// the last step covers every count above.
const List<Duration> kRespawnBackoffSteps = [
  Duration(seconds: 1),
  Duration(seconds: 2),
  Duration(seconds: 4),
  Duration(seconds: 8),
  Duration(seconds: 30),
];

/// The respawn policy of the sandbox worker ( lot 218 ): one pure
/// clock, the caller records the incidents and asks the wait.
class RespawnPolicy {
  RespawnPolicy({
    this.window = const Duration(minutes: 10),
    this.maxIncidents = 5,
  });

  /// The sliding window an incident stays relevant in.
  final Duration window;

  /// The incidents the window tolerates, the incident over the cap
  /// gives up.
  final int maxIncidents;

  final Queue<DateTime> _incidents = Queue<DateTime>();
  bool _gaveUp = false;

  /// True once the window saw more than [maxIncidents] incidents,
  /// the session keeps the fallback ( the flag never comes back ).
  bool get gaveUp => _gaveUp;

  /// The incidents still inside the window at [now], oldest first.
  int incidentCount(DateTime now) {
    _prune(now);
    return _incidents.length;
  }

  void _prune(DateTime now) {
    while (_incidents.isNotEmpty &&
        now.difference(_incidents.first) > window) {
      _incidents.removeFirst();
    }
  }

  /// One incident ( a death, a violation, a failed spawn ): the
  /// backoff counts from here, the cap gives up.
  void recordIncident(DateTime now) {
    _prune(now);
    _incidents.addLast(now);
    if (_incidents.length > maxIncidents) _gaveUp = true;
  }

  /// The wait before the next spawn attempt at [now], zero when
  /// the policy allows one at once. The schedule walks the steps
  /// of the count of incidents inside the window and the clock
  /// starts at the last incident. A gave up policy answers one
  /// year: the caller that forgets the flag never floods.
  Duration waitBeforeNextSpawn(DateTime now) {
    _prune(now);
    if (_gaveUp) return const Duration(days: 365);
    if (_incidents.isEmpty) return Duration.zero;
    final backoff = _incidents.length < kRespawnBackoffSteps.length
        ? kRespawnBackoffSteps[_incidents.length - 1]
        : kRespawnBackoffSteps.last;
    final elapsed = now.difference(_incidents.last);
    return backoff > elapsed ? backoff - elapsed : Duration.zero;
  }
}
