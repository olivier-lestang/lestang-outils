/* Lot 439: the measured ink-centring of the small fields. The suite
   walks the helper ( whole pixels, a sane bound, the probe of the
   empty field ) and the fields that read it: the shared search
   field translates its line by the measured answer of its own
   words, and the ink keeps the middle of the frame once the shift
   lands. Lot 440: the status field rides the bare line box of its
   style ( no strut, no shift ), the search field measures the way
   the invite does.
   Lot 441: the invite of the search field rides INSIDE the field
   ( InputDecoration.hintText ): the overlay of the measured shifts
   walks out, the decorator sits the hint on the very baseline of
   the words.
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
    const strut = StrutStyle(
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

  testWidgets('the status field rides the bare line box, the digits '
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
    final field = tester.getRect(find.byType(StatusNumberField));
    final words = tester.getRect(find.byType(EditableText));
    /* lot 440: no strut, no measured shift: the line box centres in
       the frame, the digits sit on its middle by construction */
    expect((words.center.dy - field.center.dy).abs(), lessThan(0.5));
    expect((words.center.dx - field.center.dx).abs(), lessThan(0.5));
    final tf = tester.widget<TextField>(find.byType(TextField));
    /* lot 455: the strut of this very lot rides again, the words of
       the machine of Olivier read low without it */
    expect(tf.strutStyle, isNotNull);
    expect(tf.strutStyle!.forceStrutHeight, isTrue);
  });

  testWidgets('the invite of the search field rides inside the field, '
      'the words and it share one baseline', (tester) async {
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
    /* lot 441: the overlay of the measured shifts walks out, the
       invite lives in the decoration of the field itself */
    expect(
        find.descendant(
            of: find.byType(EditorSearchField),
            matching: find.byType(Transform)),
        findsNothing);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.decoration?.hintText, 'Rechercher dans les commentaires');
    /* the hint and the words share the very baseline of the field: the
       InputDecorator of the framework sits them together, and the
       baseline of an editable answers the very text painter of a
       paragraph ( the two boxes read the same top and the same
       height, their baselines are the same by construction ) */
    final hint = tester.getRect(find.text('Rechercher dans les commentaires'));
    final words = tester.getRect(find.byType(EditableText));
    expect((hint.top - words.top).abs(), lessThan(0.5));
    expect((hint.height - words.height).abs(), lessThan(0.5));
    /* the line box of the words keeps the middle of the frame */
    final frame = tester.getRect(find.byType(EditorSearchField));
    expect((words.center.dy - frame.center.dy).abs(), lessThan(0.5));
  });
}
