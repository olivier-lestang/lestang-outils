/* Lot 632: the key tips of the ribbon, in ONE pure model.

   Microsoft Office and the large editors show badges of letters on
   the tabs of the ribbon while Alt is down: the key tips. This file
   owns the assignment of the mnemonic letters and the resolution of
   a pressed letter to a target. It is pure data and pure functions,
   the tests walk it without a binding.

   The mnemonic of a target is a letter of its LABEL, so it follows
   the language of the interface. When two targets share a letter,
   the next letter of the label is taken, then the alphabet, so every
   visible target keeps a UNIQUE key. Alt+Tab belongs to the window
   manager and is never a key tip. Lot 633 extends the model from
   tabs alone to tabs AND command buttons, with one shared alphabet.
    */

/// One tab of the ribbon that can carry a key tip.
class KeyTipTab {
  const KeyTipTab(this.id, this.label);

  /// The stable id of the tab ('file', 'home', ...).
  final String id;

  /// The label of the tab IN THE LANGUAGE of the interface.
  final String label;
}

/// One assigned key tip of a tab.
class KeyTip {
  const KeyTip(this.tabId, this.letter);

  /// The id of the tab the key activates.
  final String tabId;

  /// The lowercase letter that activates the tab while Alt is down.
  final String letter;
}

/// The kind of a key tip target. Tabs and commands share one alphabet,
/// so a letter never activates two different targets.
enum KeyTipTargetKind { tab, command }

/// One tab or command button that can carry a key tip.
class KeyTipTarget {
  const KeyTipTarget(
    this.id,
    this.label, {
    this.kind = KeyTipTargetKind.tab,
  });

  /// The stable id: 'tab:home' or the ribbon button id 'b_cut'.
  final String id;

  /// The label IN THE LANGUAGE of the interface.
  final String label;

  final KeyTipTargetKind kind;
}

/// One target and its assigned letter. A target beyond the 26-letter
/// alphabet keeps a null letter: it remains reachable with the arrows,
/// but no misleading badge is drawn.
class TargetKeyTip {
  const TargetKeyTip(this.target, this.letter);

  final KeyTipTarget target;
  final String? letter;
}

String? _freeLetter(Iterable<String> candidates, Set<String> used) {
  for (final candidate in candidates) {
    if (used.add(candidate)) return candidate;
  }
  return null;
}

Iterable<String> _labelLetters(String label) sync* {
  for (final rune in label.toLowerCase().runes) {
    if (rune < 97 || rune > 122) continue; // plain a..z only
    yield String.fromCharCode(rune);
  }
}

const _alphabet = 'abcdefghijklmnopqrstuvwxyz';

/// Assigns one UNIQUE mnemonic letter to every target, in the order
/// given. The first free letter of the label wins, then the alphabet.
/// Targets beyond the alphabet keep a null letter instead of throwing.
List<TargetKeyTip> assignTargetKeyTips(List<KeyTipTarget> targets) {
  final used = <String>{};
  return [
    for (final target in targets)
      TargetKeyTip(
        target,
        _freeLetter(_labelLetters(target.label), used) ??
            _freeLetter(_alphabet.split(''), used),
      ),
  ];
}

/// The target whose key tip carries [letter], null when no target
/// answers. The comparison ignores the case.
TargetKeyTip? targetForKeyTip(
    List<TargetKeyTip> tips, String letter) {
  final l = letter.toLowerCase();
  for (final tip in tips) {
    if (tip.letter == l) return tip;
  }
  return null;
}

/// The id of the tab whose key tip carries [letter], null when no tab
/// answers. Kept for the lot 632 callers.
String? tabForKeyTip(List<KeyTip> tips, String letter) {
  final l = letter.toLowerCase();
  for (final tip in tips) {
    if (tip.letter == l) return tip.tabId;
  }
  return null;
}

/// Assigns one UNIQUE mnemonic letter to every tab, in the order given.
List<KeyTip> assignKeyTips(List<KeyTipTab> tabs) {
  final assigned = assignTargetKeyTips([
    for (final tab in tabs) KeyTipTarget(tab.id, tab.label),
  ]);
  return [
    for (final tip in assigned)
      if (tip.letter != null) KeyTip(tip.target.id, tip.letter!),
  ];
}

/// Moves the arrow-key selection by [delta], wrapping at both ends.
/// A null or unknown current id selects the first target forward and
/// the last target backward. Pure, so the widget only renders it.
String? moveKeyTipSelection(
    List<TargetKeyTip> tips, String? currentId, int delta) {
  if (tips.isEmpty || delta == 0) return currentId;
  var index = tips.indexWhere((tip) => tip.target.id == currentId);
  if (index < 0) {
    index = delta > 0 ? 0 : tips.length - 1;
  } else {
    index += delta > 0 ? 1 : -1;
    if (index < 0) index = tips.length - 1;
    if (index >= tips.length) index = 0;
  }
  return tips[index].target.id;
}
