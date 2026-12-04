/* Windows implementation of the disk port ( lot 185 ): the media
   type of the first physical disk tells SSD from HDD, an unknown
   answer counts as SSD so the check keeps the short delay.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import '../application/ports.dart';

class WindowsDiskReader implements DiskTypeReader {
  @override
  Future<bool> isPrimaryDiskSsd() async {
    try {
      final r = await Process.run('powershell', [
        '-NoProfile',
        '-NonInteractive',
        '-Command',
        '(Get-PhysicalDisk | Select-Object -First 1).MediaType',
      ]);
      return (r.stdout as String).trim().toUpperCase().contains('SSD');
    } catch (_) {
      return true;
    }
  }
}
