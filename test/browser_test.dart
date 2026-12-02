/* The browser of the shortcuts ( lot 142 ): the registry of the
   browsers, the lookup of their executables, the persisted global
   settings and the tab-separated records of the tiles, the old
   'name url' records still reading.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/browser.dart';
import 'package:lestang_outils/features/tools/shortcuts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('the registry knows its browsers', _registry);
  test('the lookup stays silent where it should', _lookup);
  test('the global settings read their defaults', _settings);
  test('the tiles keep their per-tile browser', _tiles);
  test('the old records still read', _legacy);
  test('the default browser resolves without a word', _defaultResolves);
}

/* default, chrome, edge, firefox: the default carries no executable
   and no private flag */
Future<void> _registry() async {
  expect(browserChoices.length, 4);
  expect(browserChoices.first.id, 'default');
  expect(findBrowserExe(browserDefault), isNull);
  expect(browserById('firefox').privateArgs, ['--private-window']);
  expect(browserById('edge').privateArgs, ['--inprivate']);
  expect(browserById('chrome').privateArgs, ['--incognito']);
  /* an unknown id falls back to the default */
  expect(browserById('netscape').id, 'default');
  /* the default always answers, the named ones only when installed */
  final l = await availableBrowsers();
  expect(l.first.id, 'default');
  expect(l.length, greaterThanOrEqualTo(1));
}

/* the executable lookup never throws: null on the platforms without
   a desktop, a path or null on the desktop */
void _lookup() {
  expect(() => findBrowserExe(browserById('chrome')),
      returnsNormally);
  final exe = findBrowserExe(browserById('firefox'));
  if (exe != null) expect(exe, isNotEmpty);
}

/* without stored preferences the global browser is the default one,
   the private mode off, the per-tile setting on */
Future<void> _settings() async {
  SharedPreferences.setMockInitialValues({});
  final s = await readBrowserSettings();
  expect(s.browser, 'default');
  expect(s.private, isFalse);
  expect(s.perTile, isTrue);
  SharedPreferences.setMockInitialValues({
    'navigateur': 'firefox',
    'navigateur-prive': true,
    'navigateur-par-tuile': false,
  });
  final s2 = await readBrowserSettings();
  expect(s2.browser, 'firefox');
  expect(s2.private, isTrue);
  expect(s2.perTile, isFalse);
}

/* the round trip of the tab-separated records keeps the per-tile
   browser and the private mode */
Future<void> _tiles() async {
  SharedPreferences.setMockInitialValues({});
  final list = [
    Shortcut('Mon site', 'https://example.com', browser: 'chrome', priv: true),
    Shortcut('Autre', 'https://example.org'),
  ];
  await writeShortcuts(list);
  final back = await readShortcuts();
  expect(back.length, 2);
  expect(back[0].name, 'Mon site');
  expect(back[0].url, 'https://example.com');
  expect(back[0].browser, 'chrome');
  expect(back[0].priv, isTrue);
  expect(back[1].browser, 'global');
  expect(back[1].priv, isNull);
}

/* the records of the first versions, 'name url' with a space, still
   read and upgrade to the inherit values */
Future<void> _legacy() async {
  SharedPreferences.setMockInitialValues({
    'raccourcis': ['Example example.com', 'Solo'],
  });
  final back = await readShortcuts();
  expect(back.length, 2);
  expect(back[0].name, 'Example');
  expect(back[0].url, 'example.com');
  expect(back[0].browser, 'global');
  expect(back[0].priv, isNull);
  expect(back[1].name, '');
  expect(back[1].url, 'Solo');
}

/* the private mode of the default browser needs the executable: the
   resolution reads the system and never throws, null when the
   machine keeps its secret ( the sandbox of the tests owns none ) */
Future<void> _defaultResolves() async {
  final b = await defaultBrowser();
  if (b != null) {
    expect(
        browserChoices.map((c) => c.id), contains(b.id));
    expect(findBrowserExe(b), isNotNull);
  }
  /* the flag of Edge carries its single word: --in-private never
     opened a private window, Edge answers --inprivate */
  expect(browserById('edge').privateArgs, ['--inprivate']);
  expect(browserById('edge').privateArgs, isNot(contains('--in-private')));
}
