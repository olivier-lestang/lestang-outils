/* Lot 288: the pure plan of the page operations of the v2 editor:
   the selection of the thumbnails, the rotation, the deletion, the
   duplication, the insertion and the extraction all compute a plan
   of page references first, the assembler ( pages_assemble.dart )
   turns the plan into bytes, the screen reopens the result. Pure
   Dart, the test suite walks it without any engine.
   SPDX-License-Identifier: MIT. */

/// One page of a plan: [doc] 0 is the open document, -1 the blank
/// page, above the pages of an inserted file; [page] the 1-based
/// number in its document, 0 meaning every page of an inserted
/// file; [rotation] 0, 90, 180 or 270.
class PageRef {
  const PageRef(this.doc, this.page, this.rotation);

  final int doc;
  final int page;
  final int rotation;

  PageRef rotated(int delta) =>
      PageRef(doc, page, normRotation(rotation + delta));

  @override
  bool operator ==(Object other) =>
      other is PageRef &&
      other.doc == doc &&
      other.page == page &&
      other.rotation == rotation;

  @override
  int get hashCode => Object.hash(doc, page, rotation);

  @override
  String toString() => 'PageRef($doc, $page, $rotation)';
}

/// Keeps a rotation inside 0..359.
int normRotation(int r) => ((r % 360) + 360) % 360;

/// The plan of an untouched document: one reference per page.
List<PageRef> identityPlan(int count) => [
      for (var i = 1; i <= count; i++) PageRef(0, i, 0),
    ];

/// The slot of the next insertion: after the last selected tile,
/// at the end when nothing is selected.
int insertAtOf(List<bool> selected) {
  for (var i = selected.length - 1; i >= 0; i--) {
    if (selected[i]) return i + 1;
  }
  return selected.length;
}

/// How many tiles the selection holds.
int selectedCountOf(List<bool> selected) =>
    selected.where((s) => s).length;

/// One tap of the selection on tile [i].
List<bool> toggleAtOf(List<bool> selected, int i) => [
      ...selected.sublist(0, i),
      !selected[i],
      ...selected.sublist(i + 1),
    ];

/// Selects every tile, or none when every tile was selected.
List<bool> toggleAllOf(List<bool> selected) {
  final all = selected.isNotEmpty && selected.every((s) => s);
  return [for (final _ in selected) !all];
}

/// Rotates the selected tiles by [delta] degrees, the tile on stage
/// when nothing is selected.
List<PageRef> rotatePlan(
    List<PageRef> plan, List<bool> selected, int current, int delta) {
  final any = selected.isNotEmpty && selected.any((s) => s);
  return [
    for (var i = 0; i < plan.length; i++)
      any && selected[i] || !any && i + 1 == current
          ? plan[i].rotated(delta)
          : plan[i],
  ];
}

/// Drops the selected tiles, the caller refuses an empty result.
List<PageRef> deletePlan(List<PageRef> plan, List<bool> selected) => [
      for (var i = 0; i < plan.length; i++)
        if (!selected[i]) plan[i],
    ];

/// Duplicates every selected tile right after itself.
List<PageRef> duplicatePlan(List<PageRef> plan, List<bool> selected) {
  final any = selected.isNotEmpty && selected.any((s) => s);
  final out = <PageRef>[];
  for (var i = 0; i < plan.length; i++) {
    out.add(plan[i]);
    if (any && selected[i]) out.add(plan[i]);
  }
  return out;
}

/* Lot 299: the clipboard of the rail, two pure walks. The copy
   keeps the references of the selected tiles ( their rotation
   rides along ), only the pages of the open document answer: a
   reference into an inserted source would dangle once the
   operation that carried the source closed. The paste splices
   the clipboard at the slot of insertAtOf. */
List<PageRef> copyPagesOf(List<PageRef> plan, List<bool> selected) => [
      for (var i = 0; i < plan.length; i++)
        if (selected[i] && plan[i].doc == 0) plan[i],
    ];

List<PageRef> pastePagesOf(
    List<PageRef> plan, List<PageRef> clip, List<bool> selected) {
  final at = insertAtOf(selected);
  return [...plan.sublist(0, at), ...clip, ...plan.sublist(at)];
}

/// Lot 300: one tile walks from its seat [from] to the seat [to]
/// ( 1-based, the tile at [to] slides away ): the plan of the
/// drag and drop of the rail, the marks follow their pages
/// through the remap of the result.
List<PageRef> movePlan(List<PageRef> plan, int from, int to) {
  if (from < 1 || from > plan.length || to < 1 || to > plan.length ||
      from == to) {
    return plan;
  }
  final out = List.of(plan);
  final e = out.removeAt(from - 1);
  out.insert(to - 1, e);
  return out;
}
/// Lot 326: one tile COPIES from its seat [from] to the seat
/// [to] ( 1-based ): the copy sits before the page of [to], past
/// the end when [to] is the last seat. The original keeps its
/// seat, the marks of the page ride along through the remap of
/// the caller ( the rule of the duplicate ).
List<PageRef> copyPagePlan(List<PageRef> plan, int from, int to) {
  if (from < 1 || from > plan.length || to < 1 || to > plan.length) {
    return plan;
  }
  final out = List.of(plan);
  out.insert(to == plan.length ? to : to - 1, plan[from - 1]);
  return out;
}

/// Inserts one blank page at the slot of [insertAtOf].
List<PageRef> insertBlankPlan(List<PageRef> plan, List<bool> selected) {
  final at = insertAtOf(selected);
  return [
    ...plan.sublist(0, at),
    const PageRef(-1, 0, 0),
    ...plan.sublist(at),
  ];
}

/// Inserts every page of the document [doc] at the slot of
/// [insertAtOf]: the plan keeps one marker ( page 0 ), the assembler
/// expands it.
List<PageRef> insertDocPlan(
    List<PageRef> plan, List<bool> selected, int doc) {
  final at = insertAtOf(selected);
  return [...plan.sublist(0, at), PageRef(doc, 0, 0), ...plan.sublist(at)];
}

/// The kept tiles of the extraction: the selection when it holds one
/// tile at least, every page otherwise.
List<PageRef> extractPlan(List<PageRef> plan, List<bool> selected) {
  final any = selected.isNotEmpty && selected.any((s) => s);
  if (!any) return List.of(plan);
  return [
    for (var i = 0; i < plan.length; i++)
      if (selected[i]) plan[i],
  ];
}

/// Expands the markers of an inserted document into one reference
/// per page: [docPageCounts] holds the page count of every source
/// document ( index 0 the open document ).
List<PageRef> expandPlan(List<PageRef> plan, List<int> docPageCounts) {
  final out = <PageRef>[];
  for (final e in plan) {
    if (e.doc > 0 && e.page == 0) {
      final n = docPageCounts[e.doc];
      for (var p = 1; p <= n; p++) {
        out.add(PageRef(e.doc, p, e.rotation));
      }
    } else {
      out.add(e);
    }
  }
  return out;
}

/// Maps every page of the open document to its 1-based index in the
/// plan, the first occurrence wins ( a duplicated page keeps the
/// marks of its first copy ): the marks follow their pages through
/// a reorder, a page left out drops its marks.
Map<int, int> remapOf(List<PageRef> plan) {
  final m = <int, int>{};
  for (var i = 0; i < plan.length; i++) {
    final e = plan[i];
    if (e.doc == 0) m.putIfAbsent(e.page, () => i + 1);
  }
  return m;
}
