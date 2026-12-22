/* Lot 549: adaptive spacing for the local heartbeat scheduler.
   The function is pure so the schedule can be tested without
   triggering any GitHub workflow.
   SPDX-License-Identifier: MIT. */
const int pingInitialDelaySeconds = 60;

/// Returns the delay in seconds between two heartbeat triggers.
///
/// [jobCount] is the number of jobs the local scheduler must ping.
/// heartbeat_scheduler.dart must call this function instead of
/// hard-coding delays in workflow files or scheduler scripts.
int pingIntervalSeconds(int jobCount) {
  if (jobCount < 1) {
    throw ArgumentError.value(
      jobCount,
      'jobCount',
      'must be positive',
    );
  }
  if (jobCount == 1) {
    return 30;
  }
  if (jobCount <= 5) {
    return 60;
  }
  return 120;
}
