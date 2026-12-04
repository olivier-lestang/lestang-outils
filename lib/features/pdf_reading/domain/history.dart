/* The detailed history of the editor ( lot 186 ): every action of
   the run lands here with its label and the size of the mark list
   after it, the panel shows the actions and a tap walks the marks
   back to the chosen point. Pure code, the test suite walks it.
   SPDX-License-Identifier: MIT. */

/// One recorded action: its label and the mark count after it.
class HistoryEntry {
  const HistoryEntry(this.label, this.markCount);

  final String label;

  /// The length of the mark list right after the action.
  final int markCount;
}

/// The log of the actions of the run, oldest first.
class HistoryLog {
  final List<HistoryEntry> _entries = [];

  /// Records one action.
  void record(String label, int markCount) {
    _entries.add(HistoryEntry(label, markCount));
  }

  /// Every recorded action.
  List<HistoryEntry> get entries => List.unmodifiable(_entries);

  /// The actions to show in the panel, newest first.
  List<HistoryEntry> get reversed => _entries.reversed.toList();

  bool get isEmpty => _entries.isEmpty;

  /// How many marks to pop to walk back to [entry]: the actions
  /// after it leave the stage.
  int popsTo(HistoryEntry entry) {
    final i = _entries.indexOf(entry);
    if (i < 0) return 0;
    return _entries.length - 1 - i;
  }

  /// Drops every action from [entry] on, the undo of the panel.
  void truncateFrom(HistoryEntry entry) {
    final i = _entries.indexOf(entry);
    if (i >= 0) _entries.removeRange(i, _entries.length);
  }
}
