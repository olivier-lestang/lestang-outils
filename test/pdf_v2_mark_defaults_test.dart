/* Lot 347: the frozen criteria of the Définir par défaut: the
   freeze reads a mark, the encode walks the preferences and back,
   a blank or a rotten string never breaks the birth of a mark.
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/model/mark_defaults.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_marks.dart';

void main() {
  test('the frozen criteria walk the preferences and back', () {
    const d = MarkDefaults(color: 0xff00ff00, fontSize: 18, dashed: true);
    final back = markDefaultsDecode(markDefaultsEncode(d));
    expect(back.color, 0xff00ff00);
    expect(back.fontSize, 18);
    expect(back.dashed, isTrue);
  });

  test('a blank or rotten string answers the plain defaults', () {
    expect(markDefaultsDecode('').color, 0xffdc2626);
    expect(markDefaultsDecode('nonsense').fontSize, 14);
    expect(markDefaultsDecode('x|y|z').dashed, isFalse);
    expect(markDefaultsDecode('1|2').color, 0xffdc2626);
  });

  test('the freeze reads the criteria of the selected mark', () {
    const m = PdfMarkModel(
        type: PdfMarkType.typewriter,
        page: 1,
        color: 0xff123456,
        fontSize: 22,
        dashed: true);
    final d = MarkDefaults.ofMark(m);
    expect(d.color, 0xff123456);
    expect(d.fontSize, 22);
    expect(d.dashed, isTrue);
  });
}
