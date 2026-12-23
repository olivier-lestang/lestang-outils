/* Lot 582: the pdf_realign family walks one file. Every original
   file keeps its header, its tests and its assertions
   verbatim below; its top-level declarations walk the
   top level of this file ( the lesson of the lot 581: a
   const demoted to a local of a closure reddens the
   analyze ), a colliding name walks the prefix of the
   original lot of its file. The ceiling pin of the
   living comment walks here too (2 sources, 311-582).
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/model/page_undo_stack.dart';
import 'package:lestang_outils/pdf_editor/model/pages_store.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart';
import 'package:lestang_outils/pdf_editor/model/realign_undo.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/thumbnails_panel.dart';

// original file: pdf_realign_undo_test.dart ( declarations hoisted, lot 582 )
RealignUndoState _state() => const RealignUndoState(
      pageIds: [11, 12, 13],
    );

// original file: pdf_realign_undo_widget_test.dart ( declarations hoisted, lot 582 )
Future<void> _rightClick(WidgetTester tester, Finder finder) async {
  final gesture = await tester.startGesture(
    tester.getCenter(finder),
    kind: PointerDeviceKind.mouse,
    buttons: kSecondaryButton,
  );
  await gesture.up();
}

void main() {
  group('pdf realign undo', () {
    // original file: pdf_realign_undo_test.dart
    /* Lot 511: pure contracts of the exact realignment undo state.
       No PDF engine and no Flutter widget are needed for these walks.
       SPDX-License-Identifier: MIT. */

    test('one snapshot restores several pages and keeps the others', () {
      final words = <int, List<PageOcrWord>>{
        1: [const PageOcrWord('avant', 1, 2, 30, 4)],
        3: [const PageOcrWord('trois', 5, 6, 20, 4)],
      };
      final state = _state().recordRealign(
        snapshotPath: '/tmp/before.pdf',
        pages: [1, 3],
        ocrWords: words,
      );
      expect(state.canUndoPage(1), isTrue);
      expect(state.canUndoPage(2), isFalse);
      expect(state.canUndoPage(3), isTrue);
      final plan = state.restorePlan([3, 1])!;
      expect(plan.snapshotPaths, ['/tmp/before.pdf']);
      expect(plan.pages, [
        const PageRef(1, 1, 0),
        const PageRef(0, 2, 0),
        const PageRef(1, 3, 0),
      ]);
      expect(plan.restoredPages, [1, 3]);
      expect(state.backups[11]!.ocrWords.single.text, 'avant');
      expect(state.backups[13]!.ocrWords.single.text, 'trois');
    });

    test('different snapshots become different sources in one plan', () {
      var state = _state().recordRealign(
        snapshotPath: '/tmp/first.pdf',
        pages: [1],
      );
      state = state.recordRealign(
        snapshotPath: '/tmp/second.pdf',
        pages: [2],
      );
      final plan = state.restorePlan([1, 2])!;
      expect(plan.snapshotPaths, ['/tmp/first.pdf', '/tmp/second.pdf']);
      expect(plan.pages, [
        const PageRef(1, 1, 0),
        const PageRef(2, 2, 0),
        const PageRef(0, 3, 0),
      ]);
    });

    test('move and delete keep identities with their pages', () {
      var state = _state().recordRealign(
        snapshotPath: '/tmp/before.pdf',
        pages: [1, 2, 3],
      );
      state = state.remap(movePlan(identityPlan(3), 1, 3));
      expect(state.pageIds, [12, 13, 11]);
      expect(state.undoablePages, [1, 2, 3]);
      final plan = state.restorePlan([3])!;
      expect(plan.pages, [
        const PageRef(0, 1, 0),
        const PageRef(0, 2, 0),
        const PageRef(1, 1, 0),
      ]);
      state = state.remap(deletePlan(identityPlan(3), [true, false, false]));
      expect(state.pageIds, [13, 11]);
      expect(state.backups.containsKey(12), isFalse);
      expect(state.canUndoPage(1), isTrue);
      expect(state.canUndoPage(2), isTrue);
    });

    test('duplicates get fresh identities and independent backups', () {
      var state = _state().recordRealign(
        snapshotPath: '/tmp/before.pdf',
        pages: [2],
      );
      state = state.remap(duplicatePlan(identityPlan(3), [false, true, false]));
      expect(state.pageIds.length, 4);
      expect(state.pageIds[1], 12);
      expect(state.pageIds[2], isNot(12));
      expect(state.backups.containsKey(state.pageIds[2]), isTrue);
      expect(state.canUndoPage(2), isTrue);
      expect(state.canUndoPage(3), isTrue);
      final restored = state.restorePlan([3])!;
      expect(restored.pages[2], const PageRef(1, 2, 0));
    });

    test('insertions and rotation never inherit a stale backup', () {
      var state = _state().recordRealign(
        snapshotPath: '/tmp/before.pdf',
        pages: [1],
      );
      state = state.remap(insertBlankPlan(identityPlan(3), [false, false, false]));
      expect(state.pageIds.length, 4);
      expect(state.pageIds.last, isNot(11));
      expect(state.canUndoPage(4), isFalse);
      state = state.remap(rotatePlan(identityPlan(4), [true, false, false, false], 1, 90));
      expect(state.pageIds[0], 11);
      expect(state.canUndoPage(1), isFalse);
    });

    test('history carries the exact realign state and OCR layer', () {
      final state = _state().recordRealign(
        snapshotPath: '/tmp/before.pdf',
        pages: [1],
        ocrWords: {
          1: [const PageOcrWord('avant', 1, 2, 30, 4)],
        },
      );
      final snap = PageSnapshot(
        path: '/tmp/current.pdf',
        marks: const [PdfMarkModel(type: PdfMarkType.rect, page: 1)],
        selection: const [false],
        currentPage: 1,
        savedMarks: 0,
        modified: true,
        temp: false,
        ocrWords: {
          1: [const PageOcrWord('avant', 1, 2, 30, 4)],
        },
        realignUndo: state,
      );
      final history = DocHistory();
      history.base(snap);
      history.push(snap);
      final back = history.undo(snap);
      expect(back!.realignUndo.canUndoPage(1), isTrue);
      expect(back.ocrWords[1]!.single.text, 'avant');
    });

    test('OCR quadrilaterals are copied and invalid selections are refused', () {
      final quad = <double>[0, 0, 1, 0, 1, 1, 0, 1];
      final words = <int, List<PageOcrWord>>{
        1: [PageOcrWord('mot', 0, 0, 2, 2, quad: quad)],
      };
      var state = _state().recordRealign(
        snapshotPath: '/tmp/before.pdf',
        pages: [1],
        ocrWords: words,
      );
      quad[0] = 99;
      expect(state.backups[11]!.ocrWords.single.quad!.first, 0);
      expect(state.restorePlan([]), isNull);
      expect(state.restorePlan([2]), isNull);
      expect(state.restorePlan([9]), isNull);
      final dropped = droppedRealignSnapshotPaths(
        state,
        const RealignUndoState(pageIds: [11, 12, 13]),
      );
      expect(dropped, ['/tmp/before.pdf']);
    });
  });

  group('pdf realign undo widget', () {
    // original file: pdf_realign_undo_widget_test.dart
    /* Lot 511: the thumbnail context menu of the exact realignment undo.
       SPDX-License-Identifier: MIT. */

    testWidgets('right click restores the selected realigned pages',
        (tester) async {
      List<int>? undone;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 420,
              height: 650,
              child: ThumbnailsPanel(
                dark: false,
                pageCount: 3,
                currentPage: 1,
                onPage: (_) {},
                pageSelected: const [true, true, false],
                onUndoRealign: (pages) => undone = pages,
                canUndoRealign: (page) => page != 3,
                undoRealignLabel: 'Annuler le réalignement',
              ),
            ),
          ),
        ),
      );
      await _rightClick(tester, find.text('1'));
      await tester.pumpAndSettle();
      expect(find.text('Annuler le réalignement'), findsOneWidget);
      await tester.tap(find.text('Annuler le réalignement'));
      await tester.pumpAndSettle();
      expect(undone, [1, 2]);
    });

    testWidgets('a page without a snapshot has no undo command',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 420,
              height: 650,
              child: ThumbnailsPanel(
                dark: false,
                pageCount: 1,
                currentPage: 1,
                onPage: (_) {},
                onUndoRealign: (_) {},
                canUndoRealign: (_) => false,
                undoRealignLabel: 'Annuler le réalignement',
              ),
            ),
          ),
        ),
      );
      await _rightClick(tester, find.text('1'));
      await tester.pumpAndSettle();
      expect(find.text('Annuler le réalignement'), findsNothing);
    });
  });
}
