/* Lot 632: the tests of the pure key tips model of the ribbon.

   Every test ensures its own preconditions. The invariants walked
   here: one UNIQUE letter per tab, the label letters first, and a
   pressed letter resolves to exactly one tab.
    */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ui/ribbon/ribbon_keytips.dart';

List<KeyTipTab> tabsOf(List<String> labels) => [
      for (var i = 0; i < labels.length; i++)
        KeyTipTab('tab$i', labels[i]),
    ];

void main() {
  group('Lot 632 key tips', () {
    test('every tab gets a UNIQUE letter', () {
      final tips = assignKeyTips(tabsOf([
        'Fichier', 'Accueil', 'Insertion', 'Commentaire', 'Affichage',
        'Protection', 'Organiser', 'Convertir', 'Format',
      ]));
      final letters = tips.map((t) => t.letter).toList();
      expect(letters.toSet().length, letters.length);
    });

    test('the first free letter of the label wins', () {
      final tips = assignKeyTips(tabsOf(['Fichier', 'Accueil', 'Insertion']));
      expect(tips[0].letter, 'f');
      expect(tips[1].letter, 'a');
      expect(tips[2].letter, 'i');
    });

    test('a collision takes the next letter of the label', () {
      final tips = assignKeyTips(tabsOf(['Accueil', 'Affichage']));
      expect(tips[0].letter, 'a');
      expect(tips[1].letter, 'f'); // 'a' is taken, 'f' follows in the label
    });

    test('a pressed letter resolves to exactly one tab', () {
      final tips = assignKeyTips(tabsOf(['Fichier', 'Accueil']));
      expect(tabForKeyTip(tips, 'F'), 'tab0');
      expect(tabForKeyTip(tips, 'a'), 'tab1');
      expect(tabForKeyTip(tips, 'z'), isNull);
      expect(tabForKeyTip(tips, ''), isNull);
    });
  });
}
