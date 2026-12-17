/* Lot 459: the boxes of the editor walk back to the seat of the
   456. The measured lift of the digits of the 457 sat the INK on
   the middle of the frame and the 458 read the air after the
   loupe from the padH of its left, but Olivier asks the geometry
   of the 456 back: the digits ride the natural centred line of
   their font, the loupe keeps the fixed air of the first day (
   12 after its icon ), the bar of the conjugations keeps its
   recipe untouched. The wheel of the stage never moves in this
   lot: the sealed flywheel of the 456-457 keeps its glide.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/pdf_editor/ui/shared/search_bar.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/number_field.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the boxes ride the seat of the 456 again', (tester) async {
    /* the invited field: the loupe keeps the fixed air of the first
       day after its icon, the padH stays the air of its left */
    const padH = 8.0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Center(
                child: SearchBarTemplate(
                    controller: TextEditingController(),
                    fill: kGray100,
                    border: kGray400,
                    ink: kBlack900,
                    muted: kGray400,
                    hint: 'Rechercher',
                    icon: Icons.search,
                    iconSize: 11,
                    height: kStatusFieldH,
                    radius: 4,
                    padH: padH)))));
    await tester.pumpAndSettle();
    final container =
        tester.widget<AnimatedContainer>(find.byType(AnimatedContainer));
    final pad = container.padding as EdgeInsets;
    expect(pad.left, padH);
    expect(pad.right, padH);
    final row = container.child as Row;
    expect(row.children.first, isA<Icon>());
    final gap = row.children[1] as SizedBox;
    expect(gap.width, 12);
    expect(row.children[2], isA<Expanded>());

    /* the numeric field of the status bar: the digits on the
       natural centred line of their font, the words never lift */
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Center(
                child: StatusNumberField(
                    palette: editorPalette(false),
                    width: 34,
                    value: '27',
                    min: 1,
                    max: 72,
                    onApply: (_) {})))));
    await tester.pumpAndSettle();
    final bar = tester.widget<SearchBarTemplate>(find.descendant(
        of: find.byType(StatusNumberField),
        matching: find.byType(SearchBarTemplate)));
    expect(bar.textAlign, TextAlign.center);
    expect(bar.padH, 0);
    expect(bar.icon, isNull);
    expect(bar.hint, isNull);
  });

  test('the sources carry the seat of the 456 and the sealed wheel', () {
    String src(String p) =>
        File(p).readAsStringSync().replaceAll('\r\n', '\n');

    /* the bar: the fixed air after the loupe, the recipe of the
       conjugations, no measured machinery */
    final bar = src('lib/pdf_editor/ui/shared/search_bar.dart');
    expect(bar.contains('const SizedBox(width: 12)'), isTrue);
    expect(bar.contains('SizedBox(width: widget.padH)'), isFalse,
        reason: 'the air of the 458 still rides the bar');
    expect(bar.contains('wordShift'), isFalse,
        reason: 'the measured lift of the 457 still rides the bar');
    expect(bar.contains('class SearchBarTemplate'), isTrue);
    expect(bar.contains('strutStyle'), isFalse);
    expect(bar.contains('Transform.translate'), isFalse);
    expect(bar.contains('inkCenterShift'), isFalse);

    /* the number field: no ink probe, no ear on the words */
    final number = src('lib/pdf_editor/ui/statusbar/number_field.dart');
    expect(number.contains('statusWordShift'), isFalse,
        reason: 'the ink probe of the 457 still sits in the field');
    expect(number.contains('wordShift:'), isFalse,
        reason: 'the field still hands its measured answer to the bar');
    expect(number.contains('SearchBarTemplate('), isTrue);
    expect(number.contains('digitsOnly'), isTrue);

    /* the wheel of the stage never moves in this lot */
    final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart');
    expect(viewer.contains('kWheelGlideTau = 0.10'), isTrue);
    expect(viewer.split('onPointerSignal: _onWheelSignal').length, 3);
    expect(viewer.contains('behavior: HitTestBehavior.opaque'), isTrue);

    /* the CI answers the branch of the lot */
    final ci = src('.github/workflows/ci.yml');
    expect(ci.contains('lot-459-boxes-back-to-456-seat'), isTrue);
  });
}
