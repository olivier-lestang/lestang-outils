/* Lot 439: the measured ink-centring of the small fields. The suite
   walks the helper ( whole pixels, a sane bound, the probe of the
   empty field ) and the fields that read it: the status field and
   the shared search field translate their line by the measured
   answer of their own words, and the ink keeps the middle of the
   frame once the shift lands.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/search_field.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/number_field.dart';
import 'package:lestang_outils/shared/ink_center.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the shift of the ink: whole logical pixels, a sane bound, the '
      'probe of the empty field', () {
    final style = ts(kFsCaption).copyWith(height: kInkCenteredHeight);
    final strut = const StrutStyle(
      fontSize: kFsCaption,
      height: kInkCenteredHeight,
      forceStrutHeight: true,
    );
    final s = inkCenterShift('123', style, strut);
    expect(s, s.roundToDouble());
    expect(s.abs(), lessThan(4));
    /* the empty field probes the glyph the caret rides */
    expect(inkCenterShift('', style, strut), inkCenterShift('1', style, strut));
  });

  testWidgets('the status field carries the measured shift, the digits '
      'keep the middle of the frame', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Center(
                child: StatusNumberField(
                    palette: editorPalette(false),
                    width: 34,
                    value: '1',
                    min: 1,
                    max: 9,
                    onApply: (_) {})))));
    /* the field translates its line by the measured answer */
    expect(
        find.descendant(
            of: find.byType(StatusNumberField),
            matching: find.byType(Transform)),
        findsWidgets);
    final digits =
        ts(kFsCaption, weight: FontWeight.w600).copyWith(height: kInkCenteredHeight);
    final strut = const StrutStyle(
      fontSize: kFsCaption,
      height: kInkCenteredHeight,
      forceStrutHeight: true,
    );
    final shift = inkCenterShift('1', digits, strut);
    final field = tester.getRect(find.byType(StatusNumberField));
    final words = tester.getRect(find.byType(EditableText));
    /* the INK sits on the middle of the frame: the rect of the words
       minus the shift answers the centre of the seat */
    expect((words.center.dy - shift - field.center.dy).abs(), lessThan(0.5));
    expect((words.center.dx - field.center.dx).abs(), lessThan(0.5));
  });

  testWidgets('the shared search field carries the measured shifts of '
      'its invite and of its words', (tester) async {
    final ctl = TextEditingController();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Center(
                child: SizedBox(
                    width: 600,
                    child: EditorSearchField(
                      controller: ctl,
                      hint: 'Rechercher dans les commentaires',
                      fill: Colors.white,
                      border: Colors.grey,
                      ink: Colors.black,
                      muted: Colors.grey))))));
    /* the invite and the words each read their own transform */
    expect(
        find.descendant(
            of: find.byType(EditorSearchField),
            matching: find.byType(Transform)),
        findsWidgets);
    final style =
        ts(10.5, color: Colors.black).copyWith(height: kInkCenteredHeight);
    final strut = StrutStyle(
      fontSize: 10.5,
      height: kInkCenteredHeight,
      forceStrutHeight: true,
    );
    final shift = inkCenterShift('1', style, strut);
    final box = tester.getRect(find.byType(EditorSearchField));
    final words = tester.getRect(find.byType(EditableText));
    expect((words.center.dy - shift - box.center.dy).abs(), lessThan(0.5));
  });
}
