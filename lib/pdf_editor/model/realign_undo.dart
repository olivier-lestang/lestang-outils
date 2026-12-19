/* Lot 511: exact per-page undo of the realignment.
   The bytes stay in a temporary PDF on disk. This file only keeps
   the stable page identities and the plans that name the snapshot
   pages, so the screen can assemble the restored document later.
   SPDX-License-Identifier: MIT. */

import '../ocr/ocr_text.dart' show PageOcrWord;
import 'pages_store.dart';

/// One page before a realignment. [snapshotPath] is a PDF copy made
/// before the pixels changed, [sourcePage] is its 1-based page number,
/// and [ocrWords] is the separate selectable text layer of that page.
class RealignPageBackup {
  const RealignPageBackup({
    required this.snapshotPath,
    required this.sourcePage,
    required this.ocrWords,
    this.temp = true,
  });

  final String snapshotPath;
  final int sourcePage;
  final List<PageOcrWord> ocrWords;
  final bool temp;
}

/// A plan over the current PDF (source 0) and one or more snapshots
/// (sources 1..n). [snapshotPaths] gives the extra sources in the same
/// order as the references in [pages].
class RealignRestorePlan {
  const RealignRestorePlan({
    required this.snapshotPaths,
    required this.pages,
    required this.restoredPages,
  });

  final List<String> snapshotPaths;
  final List<PageRef> pages;
  final List<int> restoredPages;
}

/// Copies the mutable quadrilateral of an OCR word. The words themselves
/// are immutable values, but their list and quad are owned by the backup.
List<PageOcrWord> cloneRealignOcrWords(List<PageOcrWord> words) => [
      for (final w in words)
        PageOcrWord(
          w.text,
          w.x,
          w.y,
          w.w,
          w.h,
          quad: w.quad == null ? null : List<double>.of(w.quad!),
          lineId: w.lineId,
          lineIndex: w.lineIndex,
        ),
    ];

/// The stable identities and exact snapshots of one open document.
/// A page id survives a move or a deletion of another page. A duplicate
/// receives a fresh id and a copy of the backup, so either copy can be
/// restored independently. A rotation drops the backup: the snapshot
/// would also restore the old rotation, which is a different operation.
class RealignUndoState {
  const RealignUndoState({
    this.pageIds = const [],
    this.backups = const {},
  });

  final List<int> pageIds;
  final Map<int, RealignPageBackup> backups;

  int get pageCount => pageIds.length;

  bool canUndoPage(int page) {
    if (page < 1 || page > pageIds.length) return false;
    return backups.containsKey(pageIds[page - 1]);
  }

  /// Current 1-based page numbers that have an exact snapshot.
  List<int> get undoablePages => [
        for (var i = 0; i < pageIds.length; i++)
          if (backups.containsKey(pageIds[i])) i + 1,
      ];

  /// Records one snapshot for the pages realigned in this operation.
  /// A new realignment replaces the previous backup of the same page:
  /// per-page undo answers the immediately preceding pixels, while the
  /// unified document history can still walk further back.
  RealignUndoState recordRealign({
    required String snapshotPath,
    required Iterable<int> pages,
    Map<int, List<PageOcrWord>> ocrWords = const {},
  }) {
    final selected = pages.toSet();
    if (selected.isEmpty) return this;
    for (final page in selected) {
      if (page < 1 || page > pageIds.length) {
        throw ArgumentError.value(page, 'pages', 'invalid page number');
      }
    }
    final next = Map<int, RealignPageBackup>.of(backups);
    for (final page in selected) {
      final id = pageIds[page - 1];
      next[id] = RealignPageBackup(
        snapshotPath: snapshotPath,
        sourcePage: page,
        ocrWords: cloneRealignOcrWords(ocrWords[page] ?? const []),
      );
    }
    return RealignUndoState(
      pageIds: List<int>.unmodifiable(pageIds),
      backups: Map<int, RealignPageBackup>.unmodifiable(next),
    );
  }

  /// Follows a page-operation plan. Source 0 entries keep their identity;
  /// a second occurrence of the same source is a fresh duplicate. Inserted
  /// documents and blank pages receive fresh identities without a backup.
  RealignUndoState remap(List<PageRef> plan) {
    var nextId = pageIds.fold<int>(0, (a, b) => b > a ? b : a) + 1;
    final used = <int>{};
    final ids = <int>[];
    final nextBackups = <int, RealignPageBackup>{};
    for (final e in plan) {
      int? sourceId;
      RealignPageBackup? backup;
      if (e.doc == 0 && e.page >= 1 && e.page <= pageIds.length) {
        final sid = pageIds[e.page - 1];
        sourceId = sid;
        if (normRotation(e.rotation) == 0) {
          backup = backups[sid];
        }
      }
      var id = sourceId;
      if (id == null || used.contains(id)) id = nextId++;
      ids.add(id);
      used.add(id);
      if (backup != null) nextBackups[id] = backup;
    }
    return RealignUndoState(
      pageIds: List<int>.unmodifiable(ids),
      backups: Map<int, RealignPageBackup>.unmodifiable(nextBackups),
    );
  }

  /// Builds the exact restoration plan for [pages]. Every requested page
  /// must have a backup; otherwise null refuses the whole operation rather
  /// than silently restoring only part of the selection.
  RealignRestorePlan? restorePlan(Iterable<int> pages) {
    final selected = pages.toSet();
    if (selected.isEmpty) return null;
    for (final page in selected) {
      if (!canUndoPage(page)) return null;
    }
    final paths = <String>[];
    final refs = <PageRef>[];
    final restored = <int>[];
    for (var i = 0; i < pageIds.length; i++) {
      final page = i + 1;
      if (!selected.contains(page)) {
        refs.add(PageRef(0, page, 0));
        continue;
      }
      final backup = backups[pageIds[i]]!;
      var source = paths.indexOf(backup.snapshotPath);
      if (source < 0) {
        source = paths.length;
        paths.add(backup.snapshotPath);
      }
      refs.add(PageRef(source + 1, backup.sourcePage, 0));
      restored.add(page);
    }
    return RealignRestorePlan(
      snapshotPaths: List<String>.unmodifiable(paths),
      pages: List<PageRef>.unmodifiable(refs),
      restoredPages: List<int>.unmodifiable(restored),
    );
  }
}

/// Snapshot files that the previous state used but the new state no
/// longer references. The screen may delete only files it created as
/// temporary realignment snapshots; the original document is never named
/// by this cleanup because every backup owns a temporary copy.
List<String> droppedRealignSnapshotPaths(
    RealignUndoState previous, RealignUndoState current) {
  final kept = current.backups.values.map((b) => b.snapshotPath).toSet();
  final dropped = <String>[];
  for (final b in previous.backups.values) {
    if (b.temp && !kept.contains(b.snapshotPath) &&
        !dropped.contains(b.snapshotPath)) {
      dropped.add(b.snapshotPath);
    }
  }
  return dropped;
}
