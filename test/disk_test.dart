/* The disk probes of the lot 247: the pure parsers of df and the
   WMI outputs, and a real size walk plus prune of a temp folder.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/disk.dart';

void main() {
  group('parseDfAvailKb', () {
    test('the last line of df -k carries the available kilobytes', () {
      const out = 'Filesystem 1K-blocks Used Available Use% Mounted on\n'
          '/dev/sda1 100000 40000 60000 40% /\n';
      expect(parseDfAvailKb(out), 60000);
    });
    test('a broken output answers null', () {
      expect(parseDfAvailKb(''), isNull);
      expect(parseDfAvailKb('one line'), isNull);
    });
  });

  group('parseWinFreeSpace', () {
    test('a bare byte count walks', () {
      expect(parseWinFreeSpace('123456789\n'), 123456789);
      expect(parseWinFreeSpace('abc'), isNull);
      expect(parseWinFreeSpace('-5'), isNull);
    });
  });

  group('dirSizeBytes and pruneStaleFiles', () {
    test('the size walks the tree, the prune frees the stale files',
        () async {
      final dir = await Directory.systemTemp.createTemp('disk-walk');
      try {
        final sub = Directory('${dir.path}/out');
        await sub.create();
        await File('${sub.path}/a.bin')
            .writeAsBytes(List.filled(100, 1));
        await File('${sub.path}/b.bin')
            .writeAsBytes(List.filled(50, 1));
        final old = File('${sub.path}/old.bin');
        await old.writeAsBytes(List.filled(70, 1));
        await old.setLastModifiedSync(
            DateTime.now().subtract(const Duration(days: 2)));
        expect(await dirSizeBytes(dir.path), 220);
        /* only the stale file leaves */
        final freed =
            await pruneStaleFiles(sub.path, const Duration(minutes: 10));
        expect(freed, 70);
        expect(await dirSizeBytes(dir.path), 150);
      } finally {
        await dir.delete(recursive: true);
      }
    });
  });
}
