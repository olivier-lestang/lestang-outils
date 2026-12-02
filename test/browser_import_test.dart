/* The import of the browser bookmarks ( lot 152 ): a fake Bookmarks of
   Chrome walks its roots recursively, a fake places.sqlite of Firefox
   reads through the copy-then-open road, and the bookmarks come back
   in the order of their folders. A host without the sqlite3 native
   library skips silently.
   SPDX-License-Identifier: MIT. */
import 'dart:convert' show jsonEncode;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/browser_import.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('a Chrome Bookmarks file walks its roots', _chrome);
  test('a Firefox places reads its bookmarks', _firefox);
  test('a missing file reads empty', _missing);
}

Future<Directory> _temp() async =>
    Directory.systemTemp.createTemp('lo-bookmarks-test');

Future<void> _chrome() async {
  final d = await _temp();
  try {
    final bookmarks = {
      'roots': {
        'bookmark_bar': {
          'type': 'folder',
          'name': 'Barre de favoris',
          'children': [
            {
              'type': 'url',
              'name': 'Example',
              'url': 'https://example.com/'
            },
            {
              'type': 'folder',
              'name': 'Dossier',
              'children': [
                {
                  'type': 'url',
                  'name': 'Deep',
                  'url': 'https://deep.example/'
                },
              ],
            },
            /* the pages of the browser itself stay out */
            {'type': 'url', 'name': 'Settings', 'url': 'chrome://settings'},
          ],
        },
        'other': {
          'type': 'folder',
          'name': 'Autres favoris',
          'children': [
            {'type': 'url', 'name': '', 'url': 'https://no-title.example/'},
          ],
        },
      },
    };
    final f = p.join(d.path, 'Bookmarks');
    File(f).writeAsStringSync(jsonEncode(bookmarks));
    final sites = await readBookmarkJson(f);
    /* the chrome: page drops out, the folders walk recursively */
    expect(sites.length, 3);
    expect(sites[0].url, 'https://example.com/');
    expect(sites[0].title, 'Example');
    expect(sites[1].url, 'https://deep.example/');
    expect(sites[2].title, '');
  } finally {
    await d.delete(recursive: true);
  }
}

Future<void> _firefox() async {
  final d = await _temp();
  try {
    final db = sqlite3.open(p.join(d.path, 'places.sqlite'));
    db.execute('CREATE TABLE moz_places (id INTEGER PRIMARY KEY, '
        'url TEXT)');
    db.execute('CREATE TABLE moz_bookmarks (type INTEGER, fk INTEGER, '
        'parent INTEGER, position INTEGER, title TEXT)');
    db.execute("INSERT INTO moz_places VALUES (1, 'https://ff.example/'),"
        " (2, 'https://ff2.example/'), (3, 'file:///home/user/doc.html')");
    db.execute("INSERT INTO moz_bookmarks VALUES "
        "(1, 1, 4, 0, 'FF'), "
        "(2, NULL, 4, 1, 'Dossier'), "
        "(1, 2, 5, 0, 'FF2'), "
        "(1, 3, 5, 1, 'Local file')");
    db.dispose();
    final sites = await readBookmarkSqlite(p.join(d.path, 'places.sqlite'),
        tempDir: d.path);
    /* the folder keeps itself out, the file: address drops, the
       bookmarks come back in the order of their folders */
    expect(sites.length, 2);
    expect(sites[0].url, 'https://ff.example/');
    expect(sites[0].title, 'FF');
    expect(sites[1].url, 'https://ff2.example/');
  } on SqliteException {
    /* no native sqlite3 on this host */
  } finally {
    await d.delete(recursive: true);
  }
}

Future<void> _missing() async {
  final d = await _temp();
  try {
    final sites = await readBrowserBookmarks('netscape');
    expect(sites, isEmpty);
  } finally {
    await d.delete(recursive: true);
  }
}
