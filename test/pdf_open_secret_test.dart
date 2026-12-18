/* Lot 474: the password of an open never sleeps in a JSON file.
   SPDX-License-Identifier: MIT. */

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/file_channel/file_channel.dart'
    show secretFileName;
import 'package:lestang_outils/render_worker/open_secret.dart';

void main() {
  test('the sidecar of the password is raw bytes ( lot 474 )', () {
    expect(secretFileName('abc', 7), 'sec-abc-7.bin');
    expect(secretFileName('abc', 7).endsWith('.json'), isFalse);
  });

  test('the worker reads the password, then the file leaves', () {
    final dir = Directory.systemTemp.createTempSync('lestang-secret');
    addTearDown(() {
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final name = writeOpenSecret(dir.path, 'tok', 3, 'user123');
    expect(name, 'sec-tok-3.bin');
    final f = File('${dir.path}/$name');
    expect(f.existsSync(), isTrue);
    expect(f.readAsBytesSync(), utf8.encode('user123'));
    expect(readOpenSecret({'passFile': name}, dir.path), 'user123');
    expect(f.existsSync(), isFalse,
        reason: 'the sidecar leaves as soon as the worker read it');
  });

  test('an open without a password writes nothing ( lot 474 )', () {
    final dir = Directory.systemTemp.createTempSync('lestang-secret');
    addTearDown(() {
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    });
    expect(writeOpenSecret(dir.path, 'tok', 4, null), isNull);
    expect(writeOpenSecret(dir.path, 'tok', 5, ''), isNull);
    expect(readOpenSecret({}, dir.path), isNull);
    expect(readOpenSecret({'passFile': 'nope.bin'}, dir.path), isNull);
    expect(dir.listSync(), isEmpty);
  });
}
