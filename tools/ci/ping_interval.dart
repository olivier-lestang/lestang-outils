/* Lot 549: command-line adapter for the pure ping schedule.
   It prints the initial delay and then the interval, one per line.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'ping_schedule.dart';

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln('usage: dart run tools/ci/ping_interval.dart <jobs>');
    exitCode = 64;
    return;
  }
  final jobs = int.tryParse(args.single);
  if (jobs == null) {
    stderr.writeln('jobs must be an integer');
    exitCode = 64;
    return;
  }
  try {
    stdout.writeln(pingInitialDelaySeconds);
    stdout.writeln(pingIntervalSeconds(jobs));
  } on ArgumentError catch (error) {
    stderr.writeln(error.message);
    exitCode = 64;
  }
}
