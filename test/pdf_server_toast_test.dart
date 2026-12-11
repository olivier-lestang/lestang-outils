/* The toast of the lot 364: the body of the come back composes
   the name of the file in front of the words of the glossary.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n_gen/fr.dart' as fr;
import 'package:lestang_outils/core/l10n_gen/en.dart' as en;
import 'package:lestang_outils/pdf_editor_v2/pdf_editor_v2_screen.dart'
    show serverBackToastBody;

void main() {
  test('the fr words of the toast answer the glossary', () {
    expect(fr.l10nGenFr['pdf-toast-server-back'],
        'est de nouveau accessible sur le serveur.');
  });

  test('the en words of the toast answer the glossary', () {
    expect(en.l10nGenEn['pdf-toast-server-back'],
        'is reachable again on the server.');
  });

  test('the body walks the name in front of the words', () {
    expect(serverBackToastBody('doc.pdf', (k) => k),
        'doc.pdf pdf-toast-server-back');
  });
}
