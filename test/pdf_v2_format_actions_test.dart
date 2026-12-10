/* Lot 358: the format buttons of the strip act for real: the
   justification, the line spacing and the colours of the
   marks, their /Q /DS /IC export and their read back, the
   palette hands its swatch. Pure walks.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_v2/model/marks_store.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_mark_annots.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_marks.dart';
import 'package:lestang_outils/pdf_editor_v2/ui/dialogs/color_palette_dialog.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';

void main() {
  test('the copies keep align, lineSpacing and fillColor', () {
    const m = PdfMarkModel(
        type: PdfMarkType.typewriter,
        page: 1,
        x: 10,
        y: 20,
        w: 100,
        h: 40,
        align: 1,
        lineSpacing: 1.6,
        fillColor: 0xff00ff00);
    expect(m.withBox(x: 20).align, 1);
    expect(m.withBox(x: 20).lineSpacing, 1.6);
    expect(m.styled(color: 0xff0000ff).align, 1);
    expect(m.styled(color: 0xff0000ff).fillColor, 0xff00ff00);
    expect(m.cloneMark().lineSpacing, 1.6);
    expect(turnMark(m, 1, 200, 100).align, 1);
    expect(unrotateMark(m, 1, 200, 100).fillColor, 0xff00ff00);
  });

  test('the export writes /Q, the line height of /DS and /IC',
      () {
    final tw = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.typewriter,
            page: 1,
            x: 10,
            y: 20,
            w: 100,
            h: 40,
            align: 2,
            lineSpacing: 1.6,
            text: 'hello'),
        pageW: 200,
        pageH: 100);
    expect(tw.align, 2);
    expect(tw.defaultStyle, contains('line-height:1.6'));
    final pdf = annotObjectToPdf(tw, pageNum: 3, apNum: 7);
    expect(pdf.contains(' /Q 2'), isTrue);
    final box = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.rect,
            page: 1,
            x: 10,
            y: 20,
            w: 100,
            h: 50,
            fillColor: 0xffff0000),
        pageW: 200,
        pageH: 100);
    expect(box.interior, isNotNull);
    expect(annotObjectToPdf(box, pageNum: 3, apNum: 7)
        .contains(' /IC'), isTrue);
  });

  test('markFromAnnot reads /Q, the line height and /IC back',
      () {
    const a = PdfAnnot(
      subtype: PdfAnnotSubtype.freeText,
      page: 1,
      rect: [10, 30, 110, 80],
      align: 1,
      defaultStyle: 'font-size:14pt; line-height:1.3',
    );
    final m = markFromAnnot(a, pageH: 100)!;
    expect(m.align, 1);
    expect(m.lineSpacing, 1.3);
    const sq = PdfAnnot(
      subtype: PdfAnnotSubtype.square,
      page: 1,
      rect: [10, 30, 110, 80],
      interior: [1.0, 0.0, 0.0],
    );
    expect(markFromAnnot(sq, pageH: 100)!.fillColor, 0xffff0000);
  });

  test('the appearance fills /IC and shifts the centred line',
      () {
    final box = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.rect,
            page: 1,
            x: 10,
            y: 20,
            w: 100,
            h: 50,
            fillColor: 0xffff0000),
        pageW: 200,
        pageH: 100);
    expect(buildAppearanceObject(box).contains(' re f'), isTrue);
    final left = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.typewriter,
            page: 1,
            x: 10,
            y: 20,
            w: 100,
            h: 40,
            text: 'hello'),
        pageW: 200,
        pageH: 100);
    final centre = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.typewriter,
            page: 1,
            x: 10,
            y: 20,
            w: 100,
            h: 40,
            align: 1,
            text: 'hello'),
        pageW: 200,
        pageH: 100);
    expect(buildAppearanceObject(centre),
        isNot(buildAppearanceObject(left)));
  });

  test('the store lands the align, the spacing and the colours',
      () {
    final s = MarksStore(author: 'Olivier');
    s.add(const PdfMarkModel(
        type: PdfMarkType.typewriter, page: 1, x: 0, y: 0, w: 80, h: 30));
    expect(s.alignSelected(1), isTrue);
    expect(s.marks[0].align, 1);
    expect(s.alignSelected(1), isFalse);
    expect(s.undo(), isTrue);
    expect(s.marks[0].align, 0);
    expect(s.stepLineSpacingSelected(), isTrue);
    expect(s.marks[0].lineSpacing, 1.3);
    expect(s.colorSelected(0xff0000ff), isTrue);
    expect(s.marks[0].color, 0xff0000ff);
    s.add(const PdfMarkModel(
        type: PdfMarkType.ellipse, page: 1, x: 0, y: 60, w: 40, h: 20));
    expect(s.fillSelected(0xff00ff00), isTrue);
    expect(s.marks[1].fillColor, 0xff00ff00);
    expect(s.marks[0].fillColor, isNull);
  });

  testWidgets('the palette hands the tapped swatch back',
      (tester) async {
    var picked = -1;
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (c) => Scaffold(
                body: FilledButton(
                    onPressed: () async {
                      picked = await showColorPalette(
                              c, Translator('fr'), 'Couleurs') ??
                          -1;
                    },
                    child: const Text('open'))))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('swatch0')));
    await tester.pumpAndSettle();
    expect(picked, kPaletteColors.first);
  });
}
