/* Lot 453: the fields of the editor ride the shared BoxField ( the
   framed box: dimensions, radius, colors, icon or not, caret, hint
   that leaves when the field is active ), and the wheel spring is
   cut in slices of at most 1/120 s with a first tick of dt zero, so
   a long frame glides instead of snapping to the target ( the
   residual jerk of the first notch of a new gesture ).
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/pdf_editor/ui/viewer/pdf_viewer.dart';
import 'package:lestang_outils/shared/box_field.dart';

void main() {
  test('a long frame does not snap the spring to its target', () {
    /* one 50 ms frame from rest ( a hiccup of the machine ): the
       substeps glide, the guard never snaps */
    const target = 60.0;
    final s = wheelSpringStep(0, 0, target, 0.05);
    expect(s.pos, greaterThan(0));
    expect(s.pos, lessThan(target));
    expect(s.vel, greaterThan(0));
    /* and the glide still lands on the target */
    var pos = s.pos;
    var vel = s.vel;
    for (var i = 0; i < 600; i++) {
      final r = wheelSpringStep(pos, vel, target, 1 / 60);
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
                child: BoxField(
      controller: TextEditingController(),
      hint: 'Chercher',
      fill: Colors.white,
      border: Colors.grey,
      ink: Colors.black,
      muted: Colors.grey,
      height: 40,
      width: 200,
    )))));
    final box = tester.getRect(find.byType(BoxField));
    final words = tester.getRect(find.byType(EditableText));
    /* centred vertically by construction, whatever the line box */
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
                child: BoxField(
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

  test('the sources carry the shared box and the primed spring', () {
    String src(String p) =>
        File(p).readAsStringSync().replaceAll('\r\n', '\n');

    /* the shared box: the geometry, the colors, the icon, the caret,
       the invite inside the field */
    final box = src('lib/shared/box_field.dart');
    expect(box.contains('class BoxField'), isTrue);
    expect(box.contains('radius'), isTrue);
    expect(box.contains('focusBorder'), isTrue);
    expect(box.contains('Alignment.centerLeft'), isTrue);
    expect(box.contains('hintText'), isTrue);
    expect(box.contains('cursorHeight'), isTrue);

    /* the search field is the box now, no measuring, no DIAG probe */
    final search = src('lib/pdf_editor/ui/shared/search_field.dart');
    expect(search.contains('BoxField('), isTrue);
    expect(search.contains('fitText'), isFalse);
    expect(search.contains('_rideDiag'), isFalse);
    expect(search.contains('LayoutBuilder'), isFalse);

    /* the numeric field rides the box too ( digits only, centred ) */
    final number = src('lib/pdf_editor/ui/statusbar/number_field.dart');
    expect(number.contains('BoxField('), isTrue);
    expect(number.contains('digitsOnly'), isTrue);

    /* the viewer: the spring cut in slices, the first tick primed */
    final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart');
    expect(viewer.contains('maxStep'), isTrue);
    expect(viewer.contains('Duration? _wheelLast'), isTrue);
    expect(viewer.contains('kWheelSpringK'), isTrue);

    /* the CI answers the branch of the lot */
    final ci = src('.github/workflows/ci.yml');
    expect(ci.contains('lot-453-box-field-wheel-glide'), isTrue);
  });
}
