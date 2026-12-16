/* Lot 440: the words ride the very path of the invite. Lot 441: the
   invite rides INSIDE the field ( InputDecoration.hintText ): the
   suite walks the two fields — the search field sits its words on
   the very baseline of its invite ( one renderer, no overlay, the
   element of the words survives the letters ), and the digits of
   the status field sit on the middle of their frame through the
   bare line box of their style.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show RenderBox, RenderEditable, RenderObject;
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/search_field.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/number_field.dart';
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

  testWidgets('the words of the search field sit on the very baseline '
      'of the invite, whatever the letters', (tester) async {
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
    /* lot 441: the invite rides inside the field, no overlay and no
       strut part the words from it any more */
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.strutStyle, isNull);
    expect(field.style?.height, kInkCenteredHeight);
    expect(field.decoration?.hintText, 'Rechercher dans les commentaires');
    /* the invite and the words share the very baseline of the field:
       the InputDecorator of the framework sits them together */
    final hintBox = tester.renderObject<RenderBox>(
        find.text('Rechercher dans les commentaires'));
    final editable = editableOf(tester);
    double base(RenderBox b) => b
        .localToGlobal(
            Offset(0, b.getDistanceToBaseline(TextBaseline.alphabetic)!))
        .dy;
    expect((base(hintBox) - base(editable)).abs(), lessThan(0.5));
    /* the line box of the words centres in the frame */
    final frame = tester.getRect(find.byType(EditorSearchField));
    final seat = tester.getRect(find.byType(EditableText));
    expect((seat.center.dy - frame.center.dy).abs(), lessThan(0.5));
    /* the first letters walk the invite out, the words keep their
       element and sit where the invite sat */
    final wordsBefore = tester.element(find.byType(EditableText));
    await tester.enterText(find.byType(TextField), 'Abg');
    await tester.pump();
    /* lot 441: the invite walks out with the fade of the decorator */
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.element(find.byType(EditableText)), same(wordsBefore));
    expect(find.text('Rechercher dans les commentaires'), findsNothing);
    final words = tester.getRect(find.byType(EditableText));
    expect((words.center.dy - seat.center.dy).abs(), lessThan(0.5));
  });

  testWidgets('the digits of the status field sit on the middle of '
      'their frame through the bare line box', (tester) async {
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
    expect((words.center.dx - field.center.dx).abs(), lessThan(0.5));
    expect((words.center.dy - field.center.dy).abs(), lessThan(0.5));
    final tf = tester.widget<TextField>(find.byType(TextField));
    expect(tf.strutStyle, isNull);
    expect(tf.style?.height, kInkCenteredHeight);
  });
}
