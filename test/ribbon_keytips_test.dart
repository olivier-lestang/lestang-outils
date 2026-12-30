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

  group('Lot 633 interactive key tips', () {
    test('tabs and commands share one UNIQUE alphabet', () {
      final tips = assignTargetKeyTips([
        const KeyTipTarget('tab:file', 'Fichier'),
        const KeyTipTarget('tab:home', 'Accueil'),
        const KeyTipTarget('b_copy', 'Copier', kind: KeyTipTargetKind.command),
        const KeyTipTarget('b_cut', 'Couper', kind: KeyTipTargetKind.command),
      ]);
      final letters = tips.map((tip) => tip.letter).toList();
      expect(letters.toSet().length, letters.length);
      expect(targetForKeyTip(tips, 'f')?.target.id, 'tab:file');
      expect(targetForKeyTip(tips, 'a')?.target.id, 'tab:home');
    });

    test('a target beyond the alphabet keeps no badge', () {
      final tips = assignTargetKeyTips([
        for (var i = 0; i < 27; i++)
          KeyTipTarget('target$i', 'Ziel-$i'),
      ]);
      expect(tips.where((tip) => tip.letter == null).length, 1);
      expect(tips.where((tip) => tip.letter != null)
          .map((tip) => tip.letter)
          .toSet()
          .length, 26);
    });

    test('arrows wrap through tabs and commands', () {
      final tips = assignTargetKeyTips([
        const KeyTipTarget('tab:file', 'Fichier'),
        const KeyTipTarget('b_copy', 'Copier', kind: KeyTipTargetKind.command),
      ]);
      expect(moveKeyTipSelection(tips, 'tab:file', 1), 'b_copy');
      expect(moveKeyTipSelection(tips, 'b_copy', 1), 'tab:file');
      expect(moveKeyTipSelection(tips, 'tab:file', -1), 'b_copy');
      expect(moveKeyTipSelection(tips, null, 1), 'tab:file');
    });
  });
}
