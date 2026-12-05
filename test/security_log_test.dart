/* The tests of the security log ( lot 218 ): the path per
   platform and the rotation of the file. The paths answer pure
   functions, the rotation walks the file system of the machine
   that runs the tests ( the temporary folder of the system ).
   SPDX-License-Identifier: MIT. */
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/security_log.dart';

void main() {
  group('securityLogPathOf', () {
    test('windows answers the roaming folder of the app', () {
      expect(
          securityLogPathOf(
              {'APPDATA': r'C:\Users\olivl\AppData\Roaming'},
              'windows'),
          r'C:\Users\olivl\AppData\Roaming\Lestang Outils\security.log');
    });

    test('windows without APPDATA answers null', () {
      expect(securityLogPathOf({}, 'windows'), isNull);
      expect(
          securityLogPathOf({'APPDATA': ''}, 'windows'), isNull);
    });

    test('macos answers the application support folder', () {
      expect(
          securityLogPathOf({'HOME': '/Users/olivl'}, 'macos'),
          '/Users/olivl/Library/Application Support/'
          'Lestang Outils/security.log');
      expect(securityLogPathOf({}, 'macos'), isNull);
    });

    test('linux answers XDG_STATE_HOME first, the home fallback '
        'second', () {
      expect(
          securityLogPathOf({
            'XDG_STATE_HOME': '/home/user/.local/state',
            'HOME': '/home/user'
          }, 'linux'),
          '/home/user/.local/state/lestang/security.log');
      expect(securityLogPathOf({'HOME': '/home/user'}, 'linux'),
          '/home/user/.local/state/lestang/security.log');
      expect(securityLogPathOf({}, 'linux'), isNull);
    });

    test('android and ios answer null, the call stays a no-op', () {
      expect(
          securityLogPathOf({'HOME': '/data'}, 'android'), isNull);
      expect(securityLogPathOf({'HOME': '/data'}, 'ios'), isNull);
    });
  });

  group('appendSecurityLogLine', () {
    late Directory dir;
    late String path;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('lestang-seclog-');
      path = '${dir.path}${Platform.pathSeparator}security.log';
    });

    tearDown(() {
      dir.deleteSync(recursive: true);
    });

    test('the first line creates the folder and stamps the time',
        () {
      final now = DateTime(2026, 12, 5, 10, 0, 0);
      appendSecurityLogLine(path, now, 'worker died, respawn');
      final lines = File(path).readAsLinesSync();
      expect(lines, hasLength(1));
      expect(lines.single,
          '${now.toIso8601String()} worker died, respawn');
    });

    test('the second line lands under the first', () {
      final now = DateTime(2026, 12, 5, 10, 0, 0);
      appendSecurityLogLine(path, now, 'first');
      appendSecurityLogLine(path, now, 'second');
      final lines = File(path).readAsLinesSync();
      expect(lines, hasLength(2));
      expect(lines.last.endsWith('second'), isTrue);
    });

    test('the cap rotates, the old generation keeps its place',
        () {
      final now = DateTime(2026, 12, 5, 10, 0, 0);
      final big = kSecurityLogMaxBytes + 4096;
      File(path)
        ..createSync(recursive: true)
        ..writeAsBytesSync(List.filled(big, 0x61));
      appendSecurityLogLine(path, now, 'the rotate runs');
      expect(File('$path.old').existsSync(), isTrue);
      expect(File('$path.old').lengthSync(), big);
      final lines = File(path).readAsLinesSync();
      expect(lines.single, '${now.toIso8601String()} the rotate runs');
    });

    test('a broken path stays silent, the app never breaks', () {
      /* a file sits where the folder of the log should live: the
         creation of the parent refuses, the writer swallows */
      final blocker = File('${dir.path}${Platform.pathSeparator}blocker')
        ..writeAsStringSync('a file, not a folder');
      appendSecurityLogLine(
          '${blocker.path}/security.log',
          DateTime(2026, 12, 5, 10, 0, 0),
          'nothing happens');
    });
  });
}
