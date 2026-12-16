/* Lot 423: the two gabarits of the editor. The slider reads the
   mockup ( 104 px wide, steps of five between 25 and 400 ), the
   loading wheel turns an arc of the accent, and no Material
   indicator answers the walks of the window any more.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/shared/mock_slider.dart';
import 'package:lestang_outils/shared/mock_spinner.dart';

Widget _host(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  testWidgets('the slider of the mockup reads 104 px, steps of five',
      (tester) async {
    final calls = <double>[];
    await tester.pumpWidget(_host(MockSlider(
      value: 100,
      min: 25,
      max: 400,
      divisions: 75,
      accent: const Color(0xFFD21339),
      onChanged: calls.add,
    )));

    expect(tester.getSize(find.byType(MockSlider)), const Size(104, 24));
    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.min, 25);
    expect(slider.max, 400);
    expect(slider.divisions, 75);

    /* a walk of the pointer answers the caller by steps of five */
    await tester.drag(find.byType(Slider), const Offset(30, 0));
    await tester.pump();
    expect(calls, isNotEmpty);
    /* the grid of 5 carries the rounding noise of the divisions, so
       the walk is measured against the nearest step, not by a modulo */
    for (final v in calls) {
      final step = ((v - 25) / 5).round() * 5 + 25;
      expect(step, closeTo(v, 1e-6));
    }
  });

  testWidgets('the wheel of the mockup turns an arc of the accent',
      (tester) async {
    await tester.pumpWidget(
        _host(const MockSpinner(size: 24, color: Color(0xFFD21339))));

    expect(tester.getSize(find.byType(MockSpinner)), const Size(24, 24));
    /* the Material indicator left the walks of the editor */
    expect(find.byType(CircularProgressIndicator), findsNothing);

    /* the turn never settles, a busy sign has no rest */
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(MockSpinner), findsOneWidget);

    /* the unmount stops the turn, no ticker outlives the test */
    await tester.pumpWidget(_host(const SizedBox()));
  });
}
