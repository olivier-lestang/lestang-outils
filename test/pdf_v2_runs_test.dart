/* Lot 312: the styled runs of the typewriter. The export writes
   the /RC the readers of Foxit and PDF-XChange parse, the parser
   reads theirs back tolerantly, the mark to annotation bridge
   carries the fragments, the appearance paints them run by run
   and line by line. Pure walks, no widget, no io.
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/marks/mark_runs.dart';
import 'package:lestang_outils/pdf_editor_v2/marks/marks_store.dart';
import 'package:lestang_outils/pdf_editor_v2/marks/pdf_annot_meta.dart';
import 'package:lestang_outils/pdf_editor_v2/marks/pdf_mark_annots.dart';
import 'package:lestang_outils/pdf_editor_v2/marks/pdf_marks.dart';
import 'package:lestang_outils/pdf_editor_v2/pages/pages_store.dart'
    show PageRef;
import 'package:lestang_outils/pdf_format/pdf_annots.dart';

void main() {
  test('the runs walk to the rich contents and back, stable', () {
    const runs = [
      PdfMarkRun(text: 'Hello '),
      PdfMarkRun(
          text: 'world', bold: true, fontSize: 16, color: 0xff0000ff),
      PdfMarkRun(text: ' 2x', sup: true),
      PdfMarkRun(
          text: '\nsecond & <line>',
          italic: true,
          underline: true,
          strike: true),
    ];
    final rc = richContentsOfRuns(runs, 14, 0xffdc2626);
    expect(rc, startsWith('<?xml version="1.0"?><body'));
    expect(rc, contains('<p dir="ltr">'));
    /* the defaults of the mark ride on the first span, the run
       overrides on their own */
    expect(rc, contains('font-size:14pt'));
    expect(rc, contains('font-weight:bold'));
    expect(rc, contains('font-size:16pt'));
    expect(rc, contains('color:#0000ff'));
    expect(rc, contains('<sup> 2x</sup>'));
    expect(rc, contains('&amp;'));
    expect(rc, contains('&lt;line&gt;'));
    final back = runsFromRichContents(rc)!;
    expect(plainTextOfRuns(back), plainTextOfRuns(runs));
    /* the second export of the parse answers the same bytes */
    expect(richContentsOfRuns(back, 14, 0xffdc2626), rc);
    expect(back[1].bold, isTrue);
    expect(back[1].fontSize, 16);
    expect(back[1].color, 0xff0000ff);
    expect(back[2].sup, isTrue);
    expect(back.last.italic, isTrue);
    expect(back.last.underline, isTrue);
    expect(back.last.strike, isTrue);
  });

  test('the parser reads the wild bodies, the broken answer null', () {
    /* the numeric entities outside the Windows ANSI: 你好 */
    final cjk = runsFromRichContents(
        '<body><p dir="ltr"><span>&#20320;&#22909;</span></p></body>');
    expect(plainTextOfRuns(cjk!), '你好');
    /* the &#13; line break of Foxit, the <p> of XChange */
    final breaks = runsFromRichContents('<body><p dir="ltr">'
        '<span>a&#13;</span></p><p dir="ltr"><span>b</span></p></body>');
    expect(plainTextOfRuns(breaks!), 'a\nb');
    /* single quoted styles and the numeric weight of the wild */
    final wild = runsFromRichContents(
        "<body><p><span style='font-weight:700;color:#dc2626'>x</span>"
        '</p></body>');
    expect(wild![0].bold, isTrue);
    expect(wild[0].color, 0xffdc2626);
    /* the size of the style answers the run */
    final sized = runsFromRichContents(
        '<body><p><span style="font-size:9.9pt">2</span></p></body>');
    expect(sized![0].fontSize, 9.9);
    /* a broken body answers null, the caller falls back to the
       plain words of /Contents */
    expect(runsFromRichContents('no markup'), isNull);
    expect(runsFromRichContents('<body><p></p></body>'), isNull);
    expect(runsFromRichContents(null), isNull);
    expect(runsFromRichContents(''), isNull);
  });

  test('the run map round trips through PdfMarkRun', () {
    const r = PdfMarkRun(
        text: 'm2', bold: true, italic: true, underline: true,
        strike: true, sup: true, fontSize: 10, color: 0xff00ff00);
    final back = PdfMarkRun.fromMap(r.toMap())!;
    expect(back.text, 'm2');
    expect(back.bold, isTrue);
    expect(back.italic, isTrue);
    expect(back.underline, isTrue);
    expect(back.strike, isTrue);
    expect(back.sup, isTrue);
    expect(back.fontSize, 10);
    expect(back.color, 0xff00ff00);
    /* a map without words answers null */
    expect(PdfMarkRun.fromMap({'b': 1}), isNull);
    expect(runsFromMaps(null), isNull);
    expect(runsFromMaps(const []), isNull);
  });

  test('the mark to annotation bridge carries the runs', () {
    final meta = annotMeta(author: 'Olivier', now: DateTime.utc(2026, 12, 8));
    final a = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.typewriter,
            page: 1,
            x: 10, y: 10, w: 100, h: 30,
            text: 'Hello world',
            color: 0xffdc2626,
            fontSize: 12,
            runs: [
              PdfMarkRun(text: 'Hello '),
              PdfMarkRun(text: 'world', bold: true),
            ]),
        pageW: 200,
        pageH: 100,
        meta: meta);
    expect(a.contents, 'Hello world');
    expect(a.runs, isNotNull);
    expect(a.runs!.length, 2);
    expect(a.richContents, contains('font-weight:bold'));
    /* the appearance draws the faces and the words of every run */
    final ap = buildAppearanceObject(a);
    expect(ap, contains('/Helv-Bold'));
    expect(ap, contains('(Hello ) Tj'));
    expect(ap, contains('(world) Tj'));
    /* the map of the annotation round trips the runs ( the
       isolate of the save walks the same maps ) */
    final back = PdfAnnot.fromMap(a.toMap())!;
    expect(back.runs, isNotNull);
    expect(back.runs!.length, 2);
    expect(back.runs![1]['b'], 1);
    expect(back.runs![1]['tx'], 'world');
  });

  test('the annotation to mark bridge reads the runs and the size', () {
    const a = PdfAnnot(
      subtype: PdfAnnotSubtype.freeText,
      page: 1,
      rect: [10, 50, 110, 70],
      contents: 'Salut tout le monde',
      richContents: '<?xml version="1.0"?><body><p dir="ltr">'
          '<span style="font-size:11pt">Salut </span>'
          '<span style="font-weight:bold">tout</span>'
          '<span style="font-style:italic"> le monde</span>'
          '</p></body>',
      defaultStyle: 'font-family:sans-serif; font-size:11pt; '
          'color:#dc2626',
    );
    final m = markFromAnnot(a, pageH: 100)!;
    expect(m.type, PdfMarkType.typewriter);
    expect(m.text, 'Salut tout le monde');
    /* the /DS size answers the mark, the words keep the size
       their author chose */
    expect(m.fontSize, 11);
    expect(m.runs.length, 3);
    expect(m.runs[0].fontSize, 11);
    expect(m.runs[1].bold, isTrue);
    expect(m.runs[2].italic, isTrue);
    expect(plainTextOfRuns(m.runs), 'Salut tout le monde');
  });

  test('the appearance paints every line of the plain words', () {
    final ap = buildAppearanceObject(const PdfAnnot(
      subtype: PdfAnnotSubtype.freeText,
      page: 1,
      rect: [10, 40, 210, 80],
      contents: 'one\ntwo',
    ));
    /* lot 312: the second line paints too, the words never drop
       behind the first line, the four faces sit in the
       resources */
    expect(ap, contains('(one) Tj'));
    expect(ap, contains('(two) Tj'));
    expect(ap, contains('/Helvetica-BoldOblique'));
    /* the plain words paint no rule and no zone ( lot 309 ) */
    expect(ap, isNot(contains('re f')));
    expect(ap, isNot(contains('re S')));
  });

  test('the underline and the strike of a run paint their rules', () {
    final ap = buildAppearanceObject(const PdfAnnot(
      subtype: PdfAnnotSubtype.freeText,
      page: 1,
      rect: [10, 40, 210, 80],
      contents: 'grr',
      runs: [
        {'tx': 'grr', 'u': 1, 's': 1},
      ],
    ));
    /* two filled rules: one under the baseline, one through it */
    expect(ap.split('re f').length, 3);
    expect(ap, contains('/Helv '));
  });

  /* lot 312: the store walks the runs along the clipboard and
     the page plans, a text edit folds them back */
  test('the store keeps the runs through the walks', () {
    final s = MarksStore(author: 'Olivier');
    s.add(const PdfMarkModel(
        type: PdfMarkType.typewriter,
        page: 2,
        x: 0, y: 0, w: 50, h: 20,
        text: 'hi',
        runs: [PdfMarkRun(text: 'hi', bold: true)]));
    expect(s.copySelected(), isTrue);
    expect(s.paste(), isTrue);
    expect(s.marks[1].runs.length, 1);
    expect(s.marks[1].runs[0].bold, isTrue);
    /* every occurrence of the page owns its runs */
    s.remapPagesOfPlan(const [
      PageRef(0, 2, 0),
      PageRef(0, 2, 0),
    ]);
    expect(s.count, 4);
    for (final m in s.marks) {
      expect(m.runs.length, 1);
      expect(m.runs[0].bold, isTrue);
    }
    /* unchanged words keep their styles, a change folds the runs
       back into the plain words */
    expect(s.updateSelectedText('hi'), isTrue);
    expect(s.marks[s.selected].runs.length, 1);
    expect(s.updateSelectedText('hi!'), isTrue);
    expect(s.marks[s.selected].runs, isEmpty);
  });
}
