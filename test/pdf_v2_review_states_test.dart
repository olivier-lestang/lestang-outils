/* Lot 352: the review states of the third parties ( /Marked,
   /Accepted ... ) parse into the model, they never become marks
   and the map voyage keeps them. Pure walks, the suite judges.
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_mark_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';

void main() {
  test('annotFromParsedDict reads /StateModel and its /State', () {
    final a = annotFromParsedDict({
      'Subtype': '/Text',
      'Rect': [10, 30, 110, 80],
      'StateModel': '/Marked',
      'State': '/Marked',
    }, page: 1)!;
    expect(a.stateModel, 'Marked');
    expect(a.state, 'Marked');
    final b = annotFromParsedDict({
      'Subtype': '/Text',
      'Rect': [10, 30, 110, 80],
      'StateModel': '/Review',
      'State': '/Accepted',
    }, page: 1)!;
    expect(b.stateModel, 'Review');
    expect(b.state, 'Accepted');
  });

  test('markFromAnnot refuses the state annots, no parasite mark', () {
    final a = PdfAnnot(
      subtype: PdfAnnotSubtype.text,
      page: 1,
      rect: const [10, 30, 110, 80],
      stateModel: 'Marked',
      state: 'Marked',
    );
    expect(markFromAnnot(a, pageH: 100), isNull);
  });

  test('toMap and fromMap keep the review state on the voyage', () {
    final a = PdfAnnot(
      subtype: PdfAnnotSubtype.text,
      page: 1,
      rect: const [10, 30, 110, 80],
      stateModel: 'Review',
      state: 'Accepted',
    );
    final back = PdfAnnot.fromMap(a.toMap())!;
    expect(back.stateModel, 'Review');
    expect(back.state, 'Accepted');
  });
}
