/* Lot 453: the fields of the editor ride the shared framed box ( the
   dimensions, the radius, the colors, the icon or not, the hint
   that leaves when the field is active ), and the wheel glide is
   cut in slices of at most 1/120 s with a first tick of dt zero,
   so a long frame glides instead of snapping ( the residual jerk
   of the first notch of a new gesture ).
   Lot 456: the framed box is the search bar of the conjugations
   now ( the copy of the verb search, ui/shared/search_bar.dart ),
   and the wheel glide is a flywheel: the speed decays by the
   exact exponential, the slice never overshoots.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/pdf_editor/ui/shared/search_bar.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/pdf_viewer.dart';

void main() {
  test('a long frame does not snap the flywheel', () {
    /* one 50 ms frame from rest ( a hiccup of the machine ): the
       substeps glide, the decay never overshoots */
    const target = 60.0;
    final s = wheelGlideStep(0, target / kWheelGlideTau, 0.05);
    expect(s.pos, greaterThan(0));
    expect(s.pos, lessThan(target));
    expect(s.vel, greaterThan(0));
    /* and the glide still travels the whole impulse */
    var pos = s.pos;
    var vel = s.vel;
    for (var i = 0; i < 600; i++) {
      final r = wheelGlideStep(pos, vel, 1 / 60);
      pos = r.pos;
      vel = r.vel;
      expect(pos, lessThanOrEqualTo(target + 1e-9));
    }
    expect(pos, closeTo(target, 0.5));
  });

  testWidgets('the words sit on the middle of the frame', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Center(
                child: SearchBarTemplate(
      controller: TextEditingController(),
      hint: 'Chercher',
      fill: Colors.white,
      border: Colors.grey,
      ink: Colors.black,
      muted: Colors.grey,
      height: 40,
      width: 200,
    )))));
    final box = tester.getRect(find.byType(SearchBarTemplate));
    final words = tester.getRect(find.byType(EditableText));
    /* the row of the bar centres the line, whatever the line box */
    expect(words.center.dy, closeTo(box.center.dy, 0.5));
    /* left aligned by default */
    expect(tester.widget<TextField>(find.byType(TextField)).textAlign,
        TextAlign.left);
  });

  testWidgets('the invite leaves when the field is active', (tester) async {
    final c = TextEditingController();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Center(
                child: SearchBarTemplate(
      controller: c,
      hint: 'Chercher',
      fill: Colors.white,
      border: Colors.grey,
      ink: Colors.black,
      muted: Colors.grey,
      height: 28,
      width: 200,
      hideHintOnFocus: true,
    )))));
    expect(find.text('Chercher'), findsOneWidget);
    /* the field takes the focus: the invite walks out, the caret
       alone stays */
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(find.text('Chercher'), findsNothing);
  });

  test('the sources carry the shared bar and the flywheel', () {
    String src(String p) =>
        File(p).readAsStringSync().replaceAll('\r\n', '\n');

    /* lot 456: the bar of the conjugations copied in the editor, the
       geometry, the colors, the invite inside the field; the old
       framed box and the measured ink walked out */
    final bar = src('lib/pdf_editor/ui/shared/search_bar.dart');
    expect(bar.contains('class SearchBarTemplate'), isTrue);
    expect(bar.contains('radius'), isTrue);
    expect(bar.contains('focusBorder'), isTrue);
    expect(bar.contains('hintText'), isTrue);
    expect(bar.contains('inkCenterShift'), isFalse);
    expect(bar.contains('strutStyle'), isFalse);
    expect(File('lib/shared/box_field.dart').existsSync(), isFalse,
        reason: 'the old framed box still sits in the tree');
    expect(File('lib/pdf_editor/ui/shared/search_field.dart').existsSync(),
        isFalse,
        reason: 'the old search field still sits in the tree');

    /* the numeric field rides the bar too ( digits only, centred ) */
    final number = src('lib/pdf_editor/ui/statusbar/number_field.dart');
    expect(number.contains('SearchBarTemplate('), isTrue);
    expect(number.contains('digitsOnly'), isTrue);

    /* the viewer: the flywheel cut in slices, the first tick primed */
    final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart');
    expect(viewer.contains('maxStep'), isTrue);
    expect(viewer.contains('Duration? _wheelLast'), isTrue);
    expect(viewer.contains('kWheelGlideTau'), isTrue);

    /* the CI answers the branch of the lot */
    final ci = src('.github/workflows/ci.yml');
    expect(ci.contains('lot-453-box-field-wheel-glide'), isTrue);
  });
}
