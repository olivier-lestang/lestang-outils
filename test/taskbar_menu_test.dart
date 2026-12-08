/* The menu of the taskbar ( lot 262 ): the builder alone walks
   here, pure inputs, pure outputs, the labels of the French
   glossary answer the sections. SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/features/taskbar/taskbar_menu.dart';

void main() {
  test('the menu walks three sections in their display order', () {
    final menu = taskbarMenuOf(Translator('fr'), const []);
    expect(menu, hasLength(3));
    expect(menu[0].label, 'Récent');
    expect(menu[1].label, 'Outils');
    expect(menu[2].label, 'PDF');
  });

  test('the tools section carries the three daily tools', () {
    final menu = taskbarMenuOf(Translator('fr'), const []);
    final tools = menu[1].entries;
    expect(tools, hasLength(3));
    expect(tools[0].label, 'Mot de passe');
    expect(tools[0].argument, '--toolbox --card motdepasse');
    expect(tools[1].label, 'Météo');
    expect(tools[1].argument, '--toolbox --card météo');
    expect(tools[2].label, 'Raccourcis');
    expect(tools[2].argument, '--toolbox --card raccourcis');
    expect(tools[0].path, isNull);
  });

  test('the pdf section carries the compressor and the editor', () {
    final menu = taskbarMenuOf(Translator('fr'), const []);
    final pdf = menu[2].entries;
    expect(pdf, hasLength(2));
    expect(pdf[0].label, 'Compresseur');
    expect(pdf[0].argument, '--toolbox --card pdf');
    expect(pdf[1].label, 'Éditeur PDF');
    expect(pdf[1].argument, '');
  });

  test('the recent section caps at ten, the newest first', () {
    final paths = [
      for (var i = 1; i <= 12; i++) 'C:\\docs\\rapport-$i.pdf',
    ];
    final menu = taskbarMenuOf(Translator('fr'), paths);
    final recent = menu[0].entries;
    expect(recent, hasLength(10));
    expect(recent.first.label, 'rapport-1');
    expect(recent.first.path, 'C:\\docs\\rapport-1.pdf');
    expect(recent.last.label, 'rapport-10');
  });

  test('an empty recent list carries an empty section', () {
    final menu = taskbarMenuOf(Translator('fr'), const []);
    expect(menu[0].entries, isEmpty);
  });
}
