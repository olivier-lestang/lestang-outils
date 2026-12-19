/* Lot 508: the realign dialog renders measured global and per-worker rates,
   follows its notifier and latches Cancel on the first tap. */
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_progress.dart';
import 'package:lestang_outils/pdf_editor/ui/dialogs/realign_progress_dialog.dart';

void main() {
  testWidgets('global and worker bars follow the measured notifier',
      (tester) async {
    final progress = ValueNotifier<OcrRealignProgressSnapshot>(
      const OcrRealignProgressSnapshot(
        totalPages: 4,
        processedPages: 1,
        fraction: 0.5,
        workers: [
          OcrRealignWorkerSnapshot(
            workerId: 1,
            pageId: 2,
            phase: 'ocr',
            fraction: 0.25,
            processedPages: 1,
          ),
          OcrRealignWorkerSnapshot(
            workerId: 2,
            pageId: 3,
            phase: 'transform',
            fraction: 0.75,
            processedPages: 0,
          ),
        ],
      ),
    );
    addTearDown(progress.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RealignProgressDialog(
            translator: Translator('fr'),
            dark: false,
            progress: progress,
            onCancel: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('1 / 4 pages traitées'), findsOneWidget);
    expect(find.text('50 %'), findsOneWidget);
    expect(find.text('Worker 1 · page 2'), findsOneWidget);
    expect(find.text('25 %'), findsOneWidget);
    expect(find.text('Worker 2 · page 3'), findsOneWidget);
    expect(find.text('75 %'), findsOneWidget);
    var bars = tester
        .widgetList<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator))
        .toList();
    expect(bars.map((bar) => bar.value), [0.5, 0.25, 0.75]);

    progress.value = const OcrRealignProgressSnapshot(
      totalPages: 4,
      processedPages: 2,
      fraction: 0.75,
      workers: [
        OcrRealignWorkerSnapshot(
          workerId: 1,
          pageId: 4,
          phase: 'ocr',
          fraction: 0.5,
          processedPages: 2,
        ),
      ],
    );
    await tester.pump();

    expect(find.text('2 / 4 pages traitées'), findsOneWidget);
    expect(find.text('75 %'), findsOneWidget);
    expect(find.text('Worker 1 · page 4'), findsOneWidget);
    expect(find.text('50 %'), findsOneWidget);
    expect(find.text('Worker 2 · page 3'), findsNothing);
    bars = tester
        .widgetList<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator))
        .toList();
    expect(bars.map((bar) => bar.value), [0.75, 0.5]);
  });

  testWidgets('cancel is latched and the system pop stays blocked',
      (tester) async {
    final progress = ValueNotifier<OcrRealignProgressSnapshot>(
      const OcrRealignProgressSnapshot(
        totalPages: 1,
        processedPages: 0,
        fraction: 0,
        workers: [],
      ),
    );
    addTearDown(progress.dispose);
    var cancellations = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RealignProgressDialog(
            translator: Translator('fr'),
            dark: false,
            progress: progress,
            onCancel: () => cancellations++,
          ),
        ),
      ),
    );
    await tester.pump();

    final popScope = tester.widget<PopScope<void>>(find.descendant(
      of: find.byType(RealignProgressDialog),
      matching: find.byType(PopScope<void>),
    ));
    expect(popScope.canPop, isFalse);
    final cancel = find.widgetWithText(TextButton, 'Annuler');
    await tester.tap(cancel);
    await tester.pump();
    expect(cancellations, 1);
    expect(tester.widget<TextButton>(cancel).onPressed, isNull);

    progress.value = const OcrRealignProgressSnapshot(
      totalPages: 1,
      processedPages: 0,
      fraction: 0.4,
      workers: [],
    );
    await tester.pump();
    await tester.tap(cancel);
    await tester.pump();
    expect(cancellations, 1);
    expect(tester.widget<TextButton>(cancel).onPressed, isNull);
  });
}
