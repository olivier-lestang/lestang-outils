/* Lot 440: the words ride the very path of the invite. The suite
   walks the two fields: the search field sits its words on the very
   baseline of its invite ( no strut parts them any more, the element
   of the words survives the letters ), and the digits of the status
   field sit on the middle of their frame through the bare line box
   of their style.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/search_field.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/number_field.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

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
    /* the words ride the path of the invite: no strut any more */
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.strutStyle, isNull);
    expect(field.style?.height, kInkCenteredHeight);
    /* the invite sits on the middle of the frame */
    final box = tester.getRect(find.byType(EditorSearchField));
    final hint = tester.getRect(find.text('Rechercher dans les commentaires'));
    expect((hint.center.dy - box.center.dy).abs(), lessThan(0.5));
    /* the first letters walk the invite out, the words keep their
       element and sit where the invite sat */
    final wordsBefore = tester.element(find.byType(EditableText));
    await tester.enterText(find.byType(TextField), 'Abg');
    await tester.pump();
    expect(tester.element(find.byType(EditableText)), same(wordsBefore));
    final words = tester.getRect(find.byType(EditableText));
    expect((words.center.dy - hint.center.dy).abs(), lessThan(0.5));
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
