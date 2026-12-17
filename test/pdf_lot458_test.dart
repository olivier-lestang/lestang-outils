/* Lot 458: the loupe of the invited fields sits on the same air
   each side. The bar read its geometry alone, the gap after the
   icon kept the fixed 12 of the first day while the air of its
   left read padH ( 8 on the title bar and on the panel of the
   comments ): the loupe sat 4 px closer to its left. The gap
   reads padH itself now, the geometry of the bar carries it.
   And the measured seat of the digits follows the typing: the
   build of the 457 read the words once, a keystroke kept the
   seat of its predecessor for the frames the parent never
   rebuilt ( the digits of one, two, three places never sit the
   same ), the field listens to its controller and retells its
   bar at every change of its words.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/search_bar.dart';
import 'package:lestang_outils/pdf_editor/ui/statusbar/number_field.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the invited field seats its loupe on the same air each side',
      (tester) async {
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
                    padH: padH))));
    await tester.pumpAndSettle();
    final container =
        tester.widget<AnimatedContainer>(find.byType(AnimatedContainer));
    final pad = container.padding as EdgeInsets;
    /* the air of the left of the loupe, the air of the words at
       the right of the frame */
    expect(pad.left, padH);
    expect(pad.right, padH);
    /* lot 458: the air AFTER the loupe reads padH itself, the
       geometry of the bar carries the gap, never a width of its
       own ( the fixed 12 of the first day read 4 px wider than
       the air of its left ) */
    final row = container.child as Row;
    expect(row.children.first, isA<Icon>());
    final gap = row.children[1] as SizedBox;
    expect(gap.width, padH);
    expect(row.children[2], isA<Expanded>());
  });

  testWidgets('the number field retells its seat at every change of its words',
      (tester) async {
    final own = TextEditingController(text: '100 %');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Center(
                child: StatusNumberField(
                    palette: editorPalette(false),
                    width: 46,
                    value: '100 %',
                    min: 10,
                    max: 800,
                    controller: own,
                    onApply: (_) {})))));
    await tester.pump();
    SearchBarTemplate barOf() => tester.widget<SearchBarTemplate>(
        find.descendant(
            of: find.byType(StatusNumberField),
            matching: find.byType(SearchBarTemplate)));
    expect(barOf().controller, same(own));

    /* lot 458: a keystroke walks the words of the controller, the
       listener of the field retells the bar without a word of
       its parent ( the build alone kept the seat of the words
       the parent last rebuilt ) */
    await tester.enterText(find.byType(TextField), '200');
    await tester.pump();
    expect(barOf().controller.text, '200');

    /* the caller walks its words under another controller ( the
       zoom rides the node of its panel ), the listener follows
       the controller it listens to */
    final other = TextEditingController(text: '100 %');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Center(
                child: StatusNumberField(
                    palette: editorPalette(false),
                    width: 46,
                    value: '100 %',
                    min: 10,
                    max: 800,
                    controller: other,
                    onApply: (_) {})))));
    await tester.pump();
    expect(barOf().controller, same(other));
    expect(barOf().controller.text, '100 %');
  });

  test('the sources carry the wiring of the lot', () {
    String src(String p) =>
        File(p).readAsStringSync().replaceAll('\r\n', '\n');

    /* the bar: the gap after the loupe reads padH itself, the
       recipe of the conjugations stays untouched */
    final bar = src('lib/pdf_editor/ui/shared/search_bar.dart');
    expect(bar.contains('SizedBox(width: widget.padH)'), isTrue);
    expect(bar.contains('const SizedBox(width: 12)'), isFalse);
    expect(bar.contains('class SearchBarTemplate'), isTrue);
    expect(bar.contains('strutStyle'), isFalse);
    expect(bar.contains('Transform.translate'), isFalse);
    expect(bar.contains('inkCenterShift'), isFalse);

    /* the number field listens to the words of its controller */
    final number = src('lib/pdf_editor/ui/statusbar/number_field.dart');
    expect(number.contains('_controller.addListener(_onWords)'), isTrue);
    expect(number.contains('_controller.removeListener(_onWords)'), isTrue);
    expect(number.contains('void _onWords()'), isTrue);

    /* the CI answers the branch of the lot */
    final ci = src('.github/workflows/ci.yml');
    expect(ci.contains('lot-458-loupe-seat-ink-follow'), isTrue);
  });
}
