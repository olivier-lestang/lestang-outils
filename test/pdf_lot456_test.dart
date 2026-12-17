/* Lot 456: two walks of one ask. The framed boxes of the editor read
   their words low since the lot 436 ( three lots of measured ink
   never healed them ): the shared module walks out, the search bar
   of the CONJUGATIONS walks in ( the copy of the verb search,
   ui/shared/search_bar.dart, word for word, no strut, no measured
   shift, no transform ), and the boxes of the editor call it. And
   the wheel of the stage never glided: the spring of the 454 chased
   the seat of every notch, the stage pulsed a crank at a time; a
   FLYWHEEL carries the speed now, every notch pours its dy in the
   wheel, the speed decays by the exact exponential: one notch walks
   its whole dy, a burst walks the sum of its notches.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/ui/rail/comments_panel.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/search_bar.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/number_field.dart';
import 'package:lestang_outils/pdf_editor/ui/titlebar/title_search_box.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/pdf_viewer.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

class _FakeActions implements PdfEditorActions {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  Widget host(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('the boxes of the editor call the bar of the conjugations',
      (tester) async {
    /* the box of the title bar */
    await tester.pumpWidget(host(TitleSearchBox(
      translator: Translator('fr'),
      palette: editorPalette(false),
      actions: _FakeActions(),
    )));
    final title = find.descendant(
        of: find.byType(TitleSearchBox),
        matching: find.byType(SearchBarTemplate));
    expect(title, findsOneWidget);
    expect(tester.widget<SearchBarTemplate>(title).hint,
        'Rechercher dans le document');

    /* the search of the comments panel */
    await tester.pumpWidget(host(SizedBox(
      width: 320,
      height: 420,
      child: CommentsPanel(
        dark: false,
        translator: Translator('fr'),
        rows: const [],
        onOpen: (_, _) {},
      ),
    )));
    final comments = find.byType(SearchBarTemplate);
    expect(comments, findsOneWidget);
    expect(tester.widget<SearchBarTemplate>(comments).hint,
        'Rechercher dans les commentaires');

    /* the numeric field of the status bar: the digits keyboard, the
       words centred, the line natural */
    await tester.pumpWidget(host(StatusNumberField(
      palette: editorPalette(false),
      width: 34,
      value: '1',
      min: 1,
      max: 9,
      onApply: (_) {},
    )));
    expect(
        find.descendant(
            of: find.byType(StatusNumberField),
            matching: find.byType(SearchBarTemplate)),
        findsOneWidget);
    final tf = tester.widget<TextField>(find.byType(TextField));
    expect(tf.keyboardType, TextInputType.number);
    expect(tf.textAlign, TextAlign.center);
    expect(tf.strutStyle, isNull);
  });

  test('the flywheel melts a burst of notches into one glide', () {
    /* the wheel of the stage: four notches of 100 px, one frame of
       25 ms between them ( the log of the machine of Olivier read
       the burst ), the speed never falls between the notches, the
       seat accumulates the landing */
    var pos = 0.0;
    var vel = 0.0;
    var seat = 0.0;
    for (var i = 0; i < 4; i++) {
      vel += 100 / kWheelGlideTau;
      seat += 100;
      final s = wheelGlideStep(pos, vel, 0.025);
      pos = s.pos;
      vel = s.vel;
      expect(pos, lessThan(seat));
    }
    /* the burst left a living wheel: it glides the rest of the way
       and never walks back a single crank */
    expect(vel, greaterThan(0));
    var guard = 0;
    while ((seat - pos) > 0.5 && guard++ < 20000) {
      final s = wheelGlideStep(pos, vel, 1 / 120);
      expect(s.pos, greaterThanOrEqualTo(pos));
      pos = s.pos;
      vel = s.vel;
    }
    expect(pos, closeTo(seat, 0.5));
  });

  test('the sources carry the bar of the conjugations and the flywheel',
      () {
    String src(String p) =>
        File(p).readAsStringSync().replaceAll('\r\n', '\n');

    /* the bar: the recipe of the conjugations, no ink machinery */
    final bar = src('lib/pdf_editor/ui/shared/search_bar.dart');
    expect(bar.contains('class SearchBarTemplate'), isTrue);
    expect(bar.contains('hintText'), isTrue);
    expect(bar.contains('strutStyle'), isFalse);
    expect(bar.contains('inkCenterShift'), isFalse);
    expect(bar.contains('Transform.translate'), isFalse);

    /* the modules of the measured ink walked out of the tree */
    expect(File('lib/shared/box_field.dart').existsSync(), isFalse,
        reason: 'the old framed box still sits in the tree');
    expect(File('lib/pdf_editor/ui/shared/search_field.dart').existsSync(),
        isFalse,
        reason: 'the old search field still sits in the tree');
    expect(File('lib/shared/ink_center.dart').existsSync(), isFalse,
        reason: 'the measured ink still sits in the tree');

    /* every box of the editor calls the bar */
    final title =
        src('lib/pdf_editor/ui/titlebar/title_search_box.dart');
    expect(title.contains('SearchBarTemplate('), isTrue);
    final comments = src('lib/pdf_editor/ui/rail/comments_panel.dart');
    expect(comments.split('SearchBarTemplate(').length, 3);
    final number = src('lib/pdf_editor/ui/statusbar/number_field.dart');
    expect(number.contains('SearchBarTemplate('), isTrue);
    expect(number.contains('digitsOnly'), isTrue);

    /* the viewer: the flywheel, the seat that rebases, no spring */
    final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart');
    expect(viewer.contains('kWheelGlideTau = 0.10'), isTrue);
    expect(viewer.contains('wheelGlideStep'), isTrue);
    expect(viewer.contains('rebase'), isTrue);
    expect(viewer.contains('kWheelSpringK'), isFalse);

    /* the CI answers the branch of the lot */
    final ci = src('.github/workflows/ci.yml');
    expect(ci.contains('lot-456-conj-bar-flywheel'), isTrue);
  });
}
