/* Lot 455: the ground of the stage stays a FLAT solid ( the two
   hairline washes of the lot 436 walked out, the file
   stage_shadow.dart itself ), the pages of the screen and the
   thumbnails of the rail trade their shadows for a plain frame
   of the kGray500 of the charte ( #6B7280 ), the wheel glide
   rides its OWN seat and rebases when the outside world moves
   the stage ( the back-notch of a glide mid-flight walks out ),
   the page report walks only after a real travel, and the
   framed box of the editor carried the strut recipe of the lot
   439 for one lot.
   Lot 456: the boxes ride the search bar of the conjugations
   ( the copy of the verb search ) and the wheel glide is a
   FLYWHEEL: the strut and the measured ink walked out, the
   speed decays by the exact exponential.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/pdf_viewer.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/search_bar.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

PdfViewer _stage(Translator tr, {int layout = 2}) => PdfViewer(
      translator: tr,
      dark: false,
      layout: layout,
      zoomPercent: 100,
      pageCount: 3,
      currentPage: 1,
      onPage: (_) {},
      pageOf: (page) => SizedBox(key: ValueKey('page$page')),
      onOpen: () {},
    );

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  await tester.pumpAndSettle();
}

BoxDecoration _frameOf(WidgetTester tester, Key pageKey) {
  /* the nearest Container above the page content wears the frame */
  final frame = find
      .ancestor(of: find.byKey(pageKey), matching: find.byType(Container))
      .first;
  return tester.widget<Container>(frame).decoration! as BoxDecoration;
}

void main() {
  testWidgets('the continuous page wears the flat frame, no shadow',
      (tester) async {
    final tr = Translator('fr');
    await _pump(tester, _stage(tr));
    final deco = _frameOf(tester, const ValueKey('page1'));
    /* lot 455: the shadow walked out, a plain 1 px frame of the
       kGray500 of the charte walks in */
    expect(deco.boxShadow, isNull);
    expect(deco.border!.top.color, kGray500);
    expect(deco.border!.top.width, 1.0);
  });

  testWidgets('the single page wears the same flat frame', (tester) async {
    final tr = Translator('fr');
    await _pump(tester, _stage(tr, layout: 0));
    final deco = _frameOf(tester, const ValueKey('page1'));
    expect(deco.boxShadow, isNull);
    expect(deco.border!.top.color, kGray500);
    expect(deco.border!.top.width, 1.0);
  });

  testWidgets('the box of the editor is the bar of the conjugations',
      (tester) async {
    /* lot 456: the framed box walked out, the copy of the search
       bar of the conjugations walks in: a plain TextField on the
       natural line of its font, no strut, no forced height, no
       transform, the row of the bar centres the line */
    final controller = TextEditingController();
    await _pump(
      tester,
      Center(
        child: SizedBox(
          width: 220,
          child: SearchBarTemplate(
            controller: controller,
            hint: 'page du document',
            fill: Colors.white,
            border: kGray500,
            ink: Colors.black,
            muted: Colors.grey,
            height: 28,
          ),
        ),
      ),
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.strutStyle, isNull,
        reason: 'the bar of the conjugations carries no strut');
    expect(field.style?.height, isNull,
        reason: 'the line rides the natural metrics of its font');
    expect(
        find.descendant(
            of: find.byType(SearchBarTemplate),
            matching: find.byType(Transform)),
        findsNothing,
        reason: 'no lift walks in any more');
    final box = tester.getRect(find.byType(SearchBarTemplate));
    final words = tester.getRect(find.byType(EditableText));
    expect(words.center.dy, closeTo(box.center.dy, 0.5));
  });

  test('the flywheel merges two notches into one glide', () {
    /* lot 456: the flywheel pours each cran as speed, the second
       notch lands 120 ms after the first: the speed carries across,
       the glide never walks a cran back, the decay is exact */
    var pos = 0.0;
    var vel = 0.0;
    var target = 0.0;
    var walked = false;
    for (var t = 0; t < 1000; t += 5) {
      if (t == 0 || t == 120) {
        /* two notches of 100 px, the second lands while the first
           still glides */
        target += 100;
        vel += 100 / kWheelGlideTau;
      }
      final s = wheelGlideStep(pos, vel, 5 / 1000);
      expect(s.pos, greaterThanOrEqualTo(pos - 1e-9),
          reason: 'a backward step at t=$t');
      pos = s.pos;
      vel = s.vel;
      if (pos < target - kWheelSettlePx) {
        expect(vel, greaterThan(0.0), reason: 'the glide stops at t=$t');
        walked = true;
      }
    }
    expect(walked, isTrue, reason: 'the glide never really ran');
    expect(pos, closeTo(200, kWheelSettlePx + 0.5));
  });

  test('the sources carry the wiring of the lot', () {
    String src(String p) =>
        File(p).readAsStringSync().replaceAll('\r\n', '\n');

    final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart');
    /* lot 456: the flywheel answers the wheel now ( the spring
       tokens walked out ), the seat keeps its rebase */
    expect(viewer.contains('kWheelGlideTau = 0.10'), isTrue);
    expect(viewer.contains('kWheelSpringK'), isFalse);
    expect(viewer.contains('rebase'), isTrue);
    /* the page report walks only after a real travel */
    expect(viewer.contains('kReportStep = 8.0'), isTrue);
    /* the flat frame of the charte walks in, the shadow walks out */
    expect(viewer.contains('kPageFrame'), isTrue);
    expect(viewer.contains('kPageShadow'), isFalse);

    /* the ground of the stage stays flat: the bands walked out */
    final shell = src('lib/pdf_editor/ui/shell/pdf_editor_shell.dart');
    expect(shell.contains('StageShadow'), isFalse);
    expect(File('lib/pdf_editor/ui/shell/stage_shadow.dart').existsSync(),
        isFalse,
        reason: 'the file of the bands still sits in the tree');

    /* the thumbnails of the rail wear the same frame */
    final thumbs = src('lib/pdf_editor/ui/rail/thumbnails_panel.dart');
    expect(thumbs.contains('on ? p.accent : kGray500'), isTrue);

    /* lot 456: the box walked out, the bar of the conjugations
       walks in ( no strut, no measured ink ) */
    expect(File('lib/shared/box_field.dart').existsSync(), isFalse,
        reason: 'the old framed box still sits in the tree');
    final bar = src('lib/pdf_editor/ui/shared/search_bar.dart');
    expect(bar.contains('class SearchBarTemplate'), isTrue);
    expect(bar.contains('strutStyle'), isFalse);
    expect(bar.contains('inkCenterShift'), isFalse);
    expect(bar.contains('Transform.translate'), isFalse);

    /* the CI answers the branch of the lot */
    final ci = src('.github/workflows/ci.yml');
    expect(ci.contains('lot-455-flat-ground-framed-pages'), isTrue);
  });
}
