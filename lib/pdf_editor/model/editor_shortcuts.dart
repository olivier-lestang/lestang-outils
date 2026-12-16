/* Lot 430: the chords of the editor, in ONE table.

   The handler of the screen used to compare every key to a
   LogicalKeyboardKey in a long chain of ifs, in three different
   places, and the two other readers of the keyboard ( the tab strip
   and the numeric field of the status bar ) kept their own copy of
   the same rules. This file owns the chords now: the handler asks
   which COMMAND a key carries and answers that command, without ever
   naming a key. One place reads ( and remaps ) the keyboard of the
   whole editor.

   THE PRIMARY MODIFIER follows the platform: Ctrl on Windows and
   Linux, Cmd on macOS, and Ctrl stays accepted on macOS as well ( the
   hand that came from the other system keeps its gesture; Cmd+Tab
   belongs to the window manager, so the tab walk of the strip reads
   Ctrl+Tab on the Mac too ).

   A chord compares its EXACT modifiers: a stray Shift never answers
   the command of the plain key. The few keys of the hand ( the page
   walk, the zoom of the two hands, Suppr, Escape ) read LOOSE: they
   answer whatever the other modifiers do, so Shift+PageUp keeps
   walking the pages the way it always did.

   A future page of settings remaps the keyboard by editing the table
   alone: [chordLabel] already draws the words of a chord from the
   same rows, so a label can never part from the chord it names.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, immutable;
import 'package:flutter/services.dart';

/// Every command the keyboard of the editor answers. The handler of
/// the screen switches on these, never on a key.
enum EditorCommand {
  /// Ctrl+O: the open dialog of the start panel.
  openFile,

  /// Ctrl+W: the open tab walks out.
  closeDocument,

  /// Ctrl+S: the save of the document.
  save,

  /// Ctrl+Shift+S: the save under another name.
  saveAs,

  /// Ctrl+P: the print of the pages.
  printDocument,

  /// Ctrl+F: the field of the search in the title bar.
  find,

  /// Ctrl+F1: the fold of the ribbon.
  toggleRibbon,

  /// Ctrl+Tab and Ctrl+PageDown: the next tab of the strip.
  nextTab,

  /// Ctrl+Shift+Tab and Ctrl+PageUp: the previous tab.
  prevTab,

  /// Ctrl+C: the copy of the selection.
  copy,

  /// Ctrl+X: the cut of the selection.
  cut,

  /// Ctrl+V: the paste of the selection.
  paste,

  /// Ctrl+Z: one step back.
  undo,

  /// Ctrl+Y and Ctrl+Shift+Z: one step forward.
  redo,

  /// Suppr: the selected pages or the selected mark.
  deleteSelection,

  /// Escape: the inline edit, the selection, the ribbon of one visit.
  escape,

  /// The arrow left and PageUp: one page back.
  prevPage,

  /// The arrow right and PageDown: one page on.
  nextPage,

  /// The plus of the keyboard and the add of the keypad: the zoom.
  zoomIn,

  /// The minus of the keyboard and the subtract of the keypad.
  zoomOut,
}

/// True on the platforms whose primary modifier is Cmd.
bool get editorIsMac => defaultTargetPlatform == TargetPlatform.macOS;

/// One chord: a key and the modifiers it answers.
@immutable
class KeyChord {
  const KeyChord(
    this.key, {
    this.ctrl = false,
    this.shift = false,
    this.alt = false,
    this.loose = false,
  });

  /// The key of the chord.
  final LogicalKeyboardKey key;

  /// The PRIMARY modifier: Ctrl on Windows and Linux, Cmd on macOS
  /// ( Ctrl is read on the Mac as well ).
  final bool ctrl;

  /// The Shift of the chord, exact when the chord is not [loose].
  final bool shift;

  /// The Alt of the chord ( no chord of the editor reads it yet, the
  /// field is here so a remap can name it ).
  final bool alt;

  /// True for the keys of the hand: the key answers whatever the
  /// other modifiers do ( the page walk, the zoom, Suppr, Escape ).
  final bool loose;

  /// True when [key] and the modifiers down at that moment are the
  /// chord. [isMac] is the platform rule of the primary modifier, the
  /// tests pass it by hand.
  bool matches(
    LogicalKeyboardKey key, {
    required bool ctrl,
    required bool shift,
    required bool alt,
    required bool meta,
    required bool isMac,
  }) {
    if (this.key != key) return false;
    if (loose) return true;
    if (isMac) {
      /* the primary modifier of the Mac is Cmd, Ctrl stays accepted */
      if (this.ctrl != (meta || ctrl)) return false;
      if (this.shift != shift) return false;
      if (alt != this.alt) return false;
      return true;
    }
    if (this.ctrl != ctrl) return false;
    if (this.shift != shift) return false;
    if (alt != this.alt) return false;
    /* no Cmd on the platforms of Ctrl: a chord never swallows it */
    return !meta;
  }

  /// The words of the chord, the way the tooltips of a settings page
  /// will read it ( "Ctrl+Maj+S" ). Drawn from the chord itself, so
  /// the words and the key can never part.
  String label({bool isMac = false}) {
    final parts = <String>[
      if (ctrl) isMac ? 'Cmd' : 'Ctrl',
      if (shift) 'Maj',
      if (alt) 'Alt',
      key.keyLabel.isEmpty ? (key.debugName ?? '?') : key.keyLabel,
    ];
    return parts.join('+');
  }
}

/// The keyboard of the editor: every command and the chords that
/// answer it. A remap edits this table, nothing else.
const Map<EditorCommand, List<KeyChord>> kEditorShortcuts =
    <EditorCommand, List<KeyChord>>{
  EditorCommand.openFile: <KeyChord>[
    KeyChord(LogicalKeyboardKey.keyO, ctrl: true),
  ],
  EditorCommand.closeDocument: <KeyChord>[
    KeyChord(LogicalKeyboardKey.keyW, ctrl: true),
  ],
  EditorCommand.save: <KeyChord>[
    KeyChord(LogicalKeyboardKey.keyS, ctrl: true),
  ],
  EditorCommand.saveAs: <KeyChord>[
    KeyChord(LogicalKeyboardKey.keyS, ctrl: true, shift: true),
  ],
  EditorCommand.printDocument: <KeyChord>[
    KeyChord(LogicalKeyboardKey.keyP, ctrl: true),
  ],
  EditorCommand.find: <KeyChord>[
    KeyChord(LogicalKeyboardKey.keyF, ctrl: true),
  ],
  EditorCommand.toggleRibbon: <KeyChord>[
    KeyChord(LogicalKeyboardKey.f1, ctrl: true),
  ],
  EditorCommand.nextTab: <KeyChord>[
    KeyChord(LogicalKeyboardKey.tab, ctrl: true),
    KeyChord(LogicalKeyboardKey.pageDown, ctrl: true),
  ],
  EditorCommand.prevTab: <KeyChord>[
    KeyChord(LogicalKeyboardKey.tab, ctrl: true, shift: true),
    KeyChord(LogicalKeyboardKey.pageUp, ctrl: true),
  ],
  EditorCommand.copy: <KeyChord>[
    KeyChord(LogicalKeyboardKey.keyC, ctrl: true),
  ],
  EditorCommand.cut: <KeyChord>[
    KeyChord(LogicalKeyboardKey.keyX, ctrl: true),
  ],
  EditorCommand.paste: <KeyChord>[
    KeyChord(LogicalKeyboardKey.keyV, ctrl: true),
  ],
  EditorCommand.undo: <KeyChord>[
    KeyChord(LogicalKeyboardKey.keyZ, ctrl: true),
  ],
  EditorCommand.redo: <KeyChord>[
    KeyChord(LogicalKeyboardKey.keyY, ctrl: true),
    KeyChord(LogicalKeyboardKey.keyZ, ctrl: true, shift: true),
  ],
  EditorCommand.deleteSelection: <KeyChord>[
    KeyChord(LogicalKeyboardKey.delete, loose: true),
  ],
  EditorCommand.escape: <KeyChord>[
    KeyChord(LogicalKeyboardKey.escape, loose: true),
  ],
  EditorCommand.prevPage: <KeyChord>[
    KeyChord(LogicalKeyboardKey.arrowLeft, loose: true),
    KeyChord(LogicalKeyboardKey.pageUp, loose: true),
  ],
  EditorCommand.nextPage: <KeyChord>[
    KeyChord(LogicalKeyboardKey.arrowRight, loose: true),
    KeyChord(LogicalKeyboardKey.pageDown, loose: true),
  ],
  EditorCommand.zoomIn: <KeyChord>[
    KeyChord(LogicalKeyboardKey.equal, loose: true),
    KeyChord(LogicalKeyboardKey.numpadAdd, loose: true),
  ],
  EditorCommand.zoomOut: <KeyChord>[
    KeyChord(LogicalKeyboardKey.minus, loose: true),
    KeyChord(LogicalKeyboardKey.numpadSubtract, loose: true),
  ],
};

/// The chords of one command, empty when the table names none.
List<KeyChord> chordsOf(EditorCommand command) =>
    kEditorShortcuts[command] ?? const <KeyChord>[];

/// The command [key] carries with those modifiers, null when the
/// keyboard of the editor answers nothing for it.
EditorCommand? commandOf(
  LogicalKeyboardKey key, {
  required bool ctrl,
  required bool shift,
  required bool alt,
  required bool meta,
  required bool isMac,
}) {
  for (final entry in kEditorShortcuts.entries) {
    for (final chord in entry.value) {
      if (chord.matches(key,
          ctrl: ctrl, shift: shift, alt: alt, meta: meta, isMac: isMac)) {
        return entry.key;
      }
    }
  }
  return null;
}

/// The words of the chord of [command] on this platform, the empty
/// string when the table names none ( the status bar tooltips and the
/// settings page of a future lot read it ).
String chordLabel(EditorCommand command, {bool? isMac}) {
  final chords = chordsOf(command);
  if (chords.isEmpty) return '';
  return chords.first.label(isMac: isMac ?? editorIsMac);
}

/// The digits of the strip: Ctrl+1 to Ctrl+9 jump to the tab of that
/// rank ( the keyboard of the browsers and of Word ).
const List<LogicalKeyboardKey> kDocSlotKeys = <LogicalKeyboardKey>[
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
  LogicalKeyboardKey.digit5,
  LogicalKeyboardKey.digit6,
  LogicalKeyboardKey.digit7,
  LogicalKeyboardKey.digit8,
  LogicalKeyboardKey.digit9,
];

/// The same rank from the keypad.
const List<LogicalKeyboardKey> kDocPadSlotKeys = <LogicalKeyboardKey>[
  LogicalKeyboardKey.numpad1,
  LogicalKeyboardKey.numpad2,
  LogicalKeyboardKey.numpad3,
  LogicalKeyboardKey.numpad4,
  LogicalKeyboardKey.numpad5,
  LogicalKeyboardKey.numpad6,
  LogicalKeyboardKey.numpad7,
  LogicalKeyboardKey.numpad8,
  LogicalKeyboardKey.numpad9,
];

/// The rank of the tab a digit names ( 1 based ), null for a key that
/// names none.
int? docSlotOf(LogicalKeyboardKey key) {
  final i = kDocSlotKeys.indexOf(key);
  if (i >= 0) return i + 1;
  final j = kDocPadSlotKeys.indexOf(key);
  if (j >= 0) return j + 1;
  return null;
}
