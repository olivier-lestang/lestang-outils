/* The frame times of lot 159: the sliding window answers its
   average, the verdict of the slow machine comes slow itself and
   stays ( the blur that comes back would choke the frames again,
   the yo-yo serves nobody ), the modes of the blur travel through
   the store to the disk, the GlassCard drops its backdrop filter
   when the blur retires, and the settings pick the mode with the
   live frame time under it.
   SPDX-License-Identifier: MIT. */
import 'dart:ui' show FrameTiming;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/frame_time.dart';
import 'package:lestang_outils/shared/glass_card.dart';
import 'package:lestang_outils/features/tools/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('the window keeps its depth and answers its average', _window);
  test('the verdict comes slow and stays', _verdict);
  test('the modes of the blur answer the store', _modes);
  testWidgets('the glass card drops its filter when the blur retires',
      _glass);
  testWidgets('the settings pick the blur and read the frame time',
      _settings);
}

/* one frame of the given span, in microseconds: the total span
   runs from the vsync to the end of the raster */
FrameTiming _frame(int baseUs, int spanUs) => FrameTiming(
      vsyncStart: baseUs,
      buildStart: baseUs + 100,
      buildFinish: baseUs + 1000,
      rasterStart: baseUs + 1100,
      rasterFinish: baseUs + spanUs,
      rasterFinishWallTime: baseUs + spanUs,
    );

void _feed(FrameTimes store, int frames, int spanUs, {int from = 0}) {
  store.observe(
      [for (var i = 0; i < frames; i++) _frame((from + i) * 100000, spanUs)]);
}

/* the window answers the average of the frames it keeps; the old
   frames leave once the depth of 240 passes, the average follows
   the pace of the machine, not its history */
Future<void> _window() async {
  SharedPreferences.setMockInitialValues({});
  final s = FrameTimes();
  expect(s.measured, isFalse);
  expect(s.averageMs, 0);
  _feed(s, 30, 16700);
  expect(s.measured, isTrue);
  expect(s.averageMs, closeTo(16.7, 0.01));
  expect(s.fps, closeTo(59.9, 0.1));
  /* the depth: 300 slow frames push 300 fast ones out, the window
     keeps 240 at most, the average says 40 and not the mixed past */
  _feed(s, 300, 10000, from: 100);
  _feed(s, 300, 40000, from: 500);
  expect(s.averageMs, closeTo(40, 0.01));
  /* a fluent machine never says slow, whatever the batches */
  expect(s.lagging, isFalse);
}

/* the verdict: the average must cross the slow line three
   evaluations in a row ( a loading screen never condemns a
   machine ), then the word holds for the session — the frames
   that clear after the blur retires never bring it back, the
   visitor that wants it anyway picks the Enabled mode */
Future<void> _verdict() async {
  SharedPreferences.setMockInitialValues({});
  final s = FrameTimes();
  expect(s.blurEnabled.value, isTrue);
  _feed(s, 40, 50000);
  expect(s.lagging, isFalse, reason: 'one slow window says nothing');
  _feed(s, 40, 50000);
  expect(s.lagging, isFalse, reason: 'two slow windows say nothing yet');
  _feed(s, 40, 50000);
  expect(s.lagging, isTrue);
  expect(s.blurEnabled.value, isFalse,
      reason: 'the automatic mode retires the blur');
  /* the frames clear, the verdict holds: the blur that comes back
     would choke the frames again */
  _feed(s, 100, 8000);
  expect(s.lagging, isTrue);
  expect(s.blurEnabled.value, isFalse);
  /* the Enabled mode paints whatever the pace, the Automatic one
     keeps reading the session verdict */
  await s.setMode(BlurMode.on);
  expect(s.blurEnabled.value, isTrue);
  await s.setMode(BlurMode.auto);
  expect(s.blurEnabled.value, isFalse);
}

/* the modes travel through the disk: the settings write, the next
   run reads */
Future<void> _modes() async {
  SharedPreferences.setMockInitialValues({});
  final s = FrameTimes();
  expect(s.blurEnabled.value, isTrue);
  await s.setMode(BlurMode.off);
  expect(s.blurEnabled.value, isFalse);
  final p = await SharedPreferences.getInstance();
  expect(p.getString('flou'), 'desactive');
  await s.setMode(BlurMode.on);
  expect(p.getString('flou'), 'actif');
  /* the next run of the app reads its mode back */
  final fresh = FrameTimes();
  expect(fresh.mode, BlurMode.auto);
  expect(fresh.blurEnabled.value, isTrue);
  await fresh.readMode();
  expect(fresh.mode, BlurMode.on);
  expect(fresh.blurEnabled.value, isTrue);
}

/* the GlassCard paints its backdrop filter while the blur stays,
   the plain translucent glass replaces it when the blur retires —
   the content never leaves */
Future<void> _glass(WidgetTester tester) async {
  frameTimes.blurEnabled.value = true;
  addTearDown(() => frameTimes.blurEnabled.value = true);
  await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: GlassCard(child: Text('inside')))));
  expect(find.byType(BackdropFilter), findsOneWidget);
  expect(find.text('inside'), findsOneWidget);
  /* the verdict retires the blur of every card on the screen */
  frameTimes.blurEnabled.value = false;
  await tester.pump();
  expect(find.byType(BackdropFilter), findsNothing);
  expect(find.text('inside'), findsOneWidget,
      reason: 'the card keeps its content, only the blur leaves');
}

/* the settings of lot 159: the three chips pick the mode, the
   live frame time reads under them */
Future<void> _settings(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  addTearDown(() async {
    await frameTimes.setMode(BlurMode.auto);
  });
  await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: SettingsScreen('fr', AppThemeMode.system, const [],
              const {}, (_) {}, (_) {}, (_) {}, (_) {}, const {},
              (_) {}))));
  expect(find.text('Flou des blocs'), findsOneWidget);
  /* the language chips stretch the page: the blur block lives
     below the fold, dragUntilVisible walks it in sight then the
     ensureVisible inside animates the last stretch of the scroll,
     the settle waits for the end of the walk before the reading */
  await tester.dragUntilVisible(find.textContaining('Frame time'),
      find.byType(ListView), const Offset(0, -50));
  await tester.pumpAndSettle();
  /* the machine panel reads its eco state with the same words: the
     chips alone own the blur, the finder names the chip, not the
     text of the whole tree */
  expect(find.widgetWithText(ChoiceChip, 'Automatique'), findsOneWidget);
  expect(find.widgetWithText(ChoiceChip, 'Activé'), findsOneWidget);
  expect(find.widgetWithText(ChoiceChip, 'Désactivé'), findsOneWidget);
  expect(find.textContaining('Frame time'), findsOneWidget);
  expect(find.byType(BackdropFilter), findsNothing,
      reason: 'the settings screen owns no glass card');
  /* the disabled chip turns the blur off everywhere: the scroll
     of the settle owns the last word of the walk, the tap reads
     the chips where they really sit */
  await tester.dragUntilVisible(find.widgetWithText(ChoiceChip, 'Désactivé'),
      find.byType(ListView), const Offset(0, -50));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ChoiceChip, 'Désactivé'));
  await tester.pump();
  expect(frameTimes.mode, BlurMode.off);
  expect(frameTimes.blurEnabled.value, isFalse);
  final p = await SharedPreferences.getInstance();
  expect(p.getString('flou'), 'desactive');
  /* the enabled chip paints whatever the pace */
  await tester.dragUntilVisible(find.widgetWithText(ChoiceChip, 'Activé'),
      find.byType(ListView), const Offset(0, -50));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ChoiceChip, 'Activé'));
  await tester.pump();
  expect(frameTimes.mode, BlurMode.on);
  expect(frameTimes.blurEnabled.value, isTrue);
  expect(p.getString('flou'), 'actif');
}
