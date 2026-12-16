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
import 'package:flutter/rendering.dart'
    show RenderBox, RenderEditable, RenderObject;
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/search_field.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/number_field.dart';
import 'package:lestang_outils/shared/ink_center.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/* lot 441: the editable of a field sits under the composition
   callbacks of the input connection ( the render object of the
   EditableText widget is the callback, the editable walks under
   it ) */
RenderEditable editableOf(WidgetTester tester) {
  final root =
      tester.renderObject<RenderObject>(find.byType(EditableText));
  RenderEditable? found;
  void walk(RenderObject o) {
    if (found != null) return;
    if (o is RenderEditable) {
      found = o;
      return;
    }
    o.visitChildren(walk);
  }
  walk(root);
  return found!;
}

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
    expect(tf.strutStyle, isNull);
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
    /* the hint and the words share the very baseline of the editable:
       the InputDecorator of the framework sits them together */
    final hintBox = tester.renderObject<RenderBox>(
        find.text('Rechercher dans les commentaires'));
    final editable = editableOf(tester);
    double base(RenderBox b) => b
        .localToGlobal(
            Offset(0, b.getDistanceToBaseline(TextBaseline.alphabetic)!))
        .dy;
    expect((base(hintBox) - base(editable)).abs(), lessThan(0.5));
    /* the line box of the words keeps the middle of the frame */
    final frame = tester.getRect(find.byType(EditorSearchField));
    final words = tester.getRect(find.byType(EditableText));
    expect((words.center.dy - frame.center.dy).abs(), lessThan(0.5));
  });
}
