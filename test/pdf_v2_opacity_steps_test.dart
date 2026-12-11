/* Lot 353: the opacity steps of the ribbon button, pure walks:
   the cycle of the four steps, the store op of one tap, the
   button rides the object and the text strips.
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/model/marks_store.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_marks.dart';
import 'package:lestang_outils/pdf_editor_v2/ui/ribbon/format/format_buttons.dart';
import 'package:lestang_outils/pdf_editor_v2/ui/ribbon/format/format_tab.dart';

bool _carriesOpacity(String selKind) {
  for (final c in formatTabSpec(selKind).categories) {
    for (final b in c.buttons) {
      if (b.id == 'b_opacity') return true;
    }
  }
  return false;
}

void main() {
  test('the cycle of the opacity steps closes on itself', () {
    expect(nextOpacity(1.0), 0.75);
    expect(nextOpacity(0.75), 0.5);
    expect(nextOpacity(0.5), 0.25);
    expect(nextOpacity(0.25), 1.0);
    /* a wild imported value answers the full paint first */
    expect(nextOpacity(0.3), 1.0);
  });

  test('the store steps the selected mark, one undo op answers',
      () {
    final s = MarksStore(author: 'Olivier');
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 0, y: 0, w: 30, h: 40));
    expect(s.stepOpacitySelected(), isTrue);
    expect(s.marks[0].opacity, 0.75);
    expect(s.undo(), isTrue);
    expect(s.marks[0].opacity, 1.0);
    expect(s.redo(), isTrue);
    expect(s.marks[0].opacity, 0.75);
    s.clear();
    expect(s.stepOpacitySelected(), isFalse);
  });

  test('the b_opacity button rides the object and the text strips',
      () {
    expect(formatOpacity.id, 'b_opacity');
    expect(formatOpacity.icon, 'opacity');
    expect(formatOpacity.labelKey, 'pdf-ribbon-opacity');
    expect(_carriesOpacity('object'), isTrue);
    expect(_carriesOpacity('text'), isTrue);
    expect(_carriesOpacity('none'), isFalse);
  });
}
