/* Lot 558: local heartbeat scheduler.
   * Delays come from ping_schedule.dart; do not hard-code them here.
   * Usage: dart run tools/ci/heartbeat_scheduler.dart <jobs> [target]
   * Example with the four heartbeat targets: dart run tools/ci/heartbeat_scheduler.dart 4 all
   * SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'ping_schedule.dart';

const _repository = 'olivier-lestang/lestang-outils';
const _targets = <String>{
  'all',
  'macos',
  'windows',
  'linux-arm64',
  'linux-x64',
};

Future<void> main(List<String> args) async {
  if (args.isEmpty || args.length > 2) {
    stderr.writeln(
      'usage: dart run tools/ci/heartbeat_scheduler.dart <jobs> [target]',
    );
    exitCode = 64;
    return;
  }
  final jobs = int.tryParse(args[0]);
  if (jobs == null || jobs < 1) {
    stderr.writeln('jobs must be a positive integer');
    exitCode = 64;
    return;
  }
  final target = args.length == 2 ? args[1] : 'all';
  if (!_targets.contains(target)) {
    stderr.writeln('unknown target: $target');
    exitCode = 64;
    return;
  }

  final interval = pingIntervalSeconds(jobs);
  stdout.writeln(
    'heartbeat scheduler: $jobs job(s), initial delay ' +
    pingInitialDelaySeconds.toString() +
    's, interval ' +
    interval.toString() +
    's, target $target',
  );
  await Future<void>.delayed(Duration(seconds: pingInitialDelaySeconds));

  while (true) {
    try {
      final process = await Process.start(
        'gh',
        ['workflow', 'run', 'heartbeat.yml', '--repo', _repository, '--ref', 'main', '-f', 'target=$target'],
        mode: ProcessStartMode.inheritStdio,
      );
      final code = await process.exitCode;
      if (code != 0) {
        stderr.writeln(
          'gh workflow run failed with exit code $code; retrying after ' + interval.toString() + 's',
        );
      }
    } catch (error) {
      stderr.writeln('unable to run gh: $error; retrying after ' + interval.toString() + 's');
    }
    await Future<void>.delayed(Duration(seconds: interval));
  }
}
