/* Windows implementation of the boot scheduler port ( lot 185 ):
   the Run key of the current user carries the command of the boot
   check. SPDX-License-Identifier: MIT. */
import 'dart:io';

import '../application/ports.dart';
import '../domain/pdf_association.dart';

class WindowsBootScheduler implements BootScheduler {
  @override
  Future<bool> isScheduled(String valueName) async {
    try {
      final r =
          await Process.run('reg', ['query', kBootRunKey, '/v', valueName]);
      return r.exitCode == 0 && (r.stdout as String).contains(valueName);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> schedule(String valueName, String command) async {
    await Process.run('reg', [
      'add', kBootRunKey, '/v', valueName, '/t', 'REG_SZ', '/d', command, '/f'
    ]);
  }

  @override
  Future<void> unschedule(String valueName) async {
    await Process.run(
        'reg', ['delete', kBootRunKey, '/v', valueName, '/f']);
  }
}
