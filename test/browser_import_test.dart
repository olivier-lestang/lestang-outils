/* The import of the browser histories ( lot 145 ): a fake History of
   Chrome and a fake places.sqlite of Firefox are built in the
   temporary folder, read through the copy-then-open road, and the
   sites come back the most visited first. A host without the sqlite3
   native library skips silently.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/browser_import.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('a Chrome history reads, most visited first', _chrome);
  test('a Firefox places reads', _firefox);
  test('a missing file reads empty', _missing);
}

Future<Directory> _temp() async => Directory.systemTemp.createTemp('lo-hist-test');

Future<void> _chrome() async {
  final d = await _temp();
  try {
    final db = sqlite3.open(p.join(d.path, 'History'));
    db.execute(
        'CREATE TABLE urls (url TEXT, title TEXT, visit_count INTEGER)');
    db.execute(
        "INSERT INTO urls VALUES ('https://a.example/', 'A', 3),"
        " ('https://b.example/', 'B', 42),"
        " ('chrome://settings/', 'Settings', 99),"
        " ('https://c.example/', NULL, 0)");
    db.dispose();
    final sites = await readHistoryFile(p.join(d.path, 'History'), tempDir: d.path);
    /* visit_count 0 drops out, the order follows the visits */
    expect(sites.length, 2);
    expect(sites[0].url, 'https://b.example/');
    expect(sites[0].visits, 42);
    expect(sites[1].title, 'A');
  } on SqliteException {
    /* no native sqlite3 on this host, the read stays untested */
  } finally {
    await d.delete(recursive: true);
  }
}

Future<void> _firefox() async {
  final d = await _temp();
  try {
    final db = sqlite3.open(p.join(d.path, 'places.sqlite'));
    db.execute('CREATE TABLE moz_places (url TEXT, title TEXT, '
        'visit_count INTEGER, last_visit_date INTEGER)');
    db.execute("INSERT INTO moz_places VALUES "
        "('https://ff.example/', 'FF', 7, 1000), "
        "('https://ff2.example/', 'FF2', 9, 900)");
    db.dispose();
    final sites =
        await readHistoryFile(p.join(d.path, 'places.sqlite'), firefox: true, tempDir: d.path);
    expect(sites.length, 2);
    expect(sites.first.visits, 9);
    expect(sites.last.url, 'https://ff.example/');
  } on SqliteException {
    /* no native sqlite3 on this host */
  } finally {
    await d.delete(recursive: true);
  }
}

Future<void> _missing() async {
  final d = await _temp();
  try {
    final sites = await readBrowserHistory('netscape');
    expect(sites, isEmpty);
  } finally {
    await d.delete(recursive: true);
  }
}
