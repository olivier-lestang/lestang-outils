/* Lot 632: the key tips of the ribbon, in ONE pure model.

   Microsoft Office and the large editors show badges of letters on
   the tabs of the ribbon while Alt is down: the key tips. This file
   owns the assignment of the mnemonic letters and the resolution of
   a pressed letter to a tab. It is pure data and pure functions, the
   tests walk it without a binding.

   The mnemonic of a tab is a letter of its LABEL, so it follows the
   language of the interface. When two tabs share a letter, the next
   letter of the label is taken, then the alphabet, so every visible
   tab keeps a UNIQUE key. Alt+Tab belongs to the window manager and
   is never a key tip.
    */

/// One tab of the ribbon that can carry a key tip.
class KeyTipTab {
  const KeyTipTab(this.id, this.label);

  /// The stable id of the tab ('file', 'home', ...).
  final String id;

  /// The label of the tab IN THE LANGUAGE of the interface.
  final String label;
}

/// One assigned key tip.
class KeyTip {
  const KeyTip(this.tabId, this.letter);

  /// The id of the tab the key activates.
  final String tabId;

  /// The lowercase letter that activates the tab while Alt is down.
  final String letter;
}

/// Assigns one UNIQUE mnemonic letter to every tab, in the order given.
/// The first free letter of the label wins, then the alphabet.
List<KeyTip> assignKeyTips(List<KeyTipTab> tabs) {
  final used = <String>{};
  final tips = <KeyTip>[];
  for (final tab in tabs) {
    String? letter;
    for (final rune in tab.label.toLowerCase().runes) {
      if (rune < 97 || rune > 122) continue; // plain a..z only
      final l = String.fromCharCode(rune);
      if (used.add(l)) {
        letter = l;
        break;
      }
    }
    letter ??= 'abcdefghijklmnopqrstuvwxyz'
        .split('')
        .firstWhere((l) => used.add(l));
    tips.add(KeyTip(tab.id, letter));
  }
  return tips;
}

/// The id of the tab whose key tip carries [letter], null when no tab
/// answers. The comparison ignores the case.
String? tabForKeyTip(List<KeyTip> tips, String letter) {
  final l = letter.toLowerCase();
  for (final tip in tips) {
    if (tip.letter == l) return tip.tabId;
  }
  return null;
}
