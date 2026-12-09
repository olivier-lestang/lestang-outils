/* Lot 312: the styled runs of the typewriter. The export writes
   the /RC the readers of Foxit and PDF-XChange parse, the parser
   reads theirs back tolerantly, the mark to annotation bridge
   carries the fragments, the appearance paints them run by run
   and line by line. Pure walks, no widget, no io.
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/model/mark_runs.dart';
import 'package:lestang_outils/pdf_editor_v2/model/marks_store.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_annot_meta.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_mark_annots.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_marks.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pages_store.dart'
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
    final clip = s.copySelection();
    expect(clip, isNotNull);
    expect(s.paste(clip!), isTrue);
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
    /* unchanged words keep their styles; lot 316: a change keeps
       the styles around the edit too, the typed words inherit the
       style of the char before the caret ( the old walk folded
       the runs back into plain words ) */
    expect(s.updateSelectedText('hi'), isTrue);
    expect(s.marks[s.selected].runs.length, 1);
    expect(s.updateSelectedText('hi!'), isTrue);
    expect(s.marks[s.selected].runs.length, 1);
    expect(s.marks[s.selected].runs[0].bold, isTrue);
    expect(s.marks[s.selected].text, 'hi!');
  });

  /* lot 316: the rich words of the inline editor. The merge keeps
     the styles around the edit, the style delta splits the range
     at the boundaries, the tri-state reads the uniform style of
     the selection. The cases answer the Python simulation of the
     lot ( work/sim316.walks ): every expect below landed there
     first. */
  test('the merge keeps the styles around the edit', () {
    const runs = [
      PdfMarkRun(text: 'Hello '),
      PdfMarkRun(text: 'world', bold: true),
      PdfMarkRun(text: ' 2x', sup: true),
    ];
    /* typing inside the bold run inherits the bold */
    final a = runsMergedIntoText(runs, 'Hello worlds 2x');
    expect(plainTextOfRuns(a), 'Hello worlds 2x');
    expect(a.length, 3);
    expect(a[0].bold, isFalse);
    expect(a[1].text, 'worlds');
    expect(a[1].bold, isTrue);
    expect(a[2].sup, isTrue);
    /* a deletion keeps the styles around it */
    final b = runsMergedIntoText(runs, 'Hello  2x');
    expect(plainTextOfRuns(b), 'Hello  2x');
    expect(b.length, 2);
    expect(b[1].sup, isTrue);
    /* a replace inside an italic run stays italic */
    final c = runsMergedIntoText(
        const [PdfMarkRun(text: 'abc', italic: true)], 'aXc');
    expect(c.length, 1);
    expect(c[0].italic, isTrue);
    expect(c[0].text, 'aXc');
    /* a whole replace answers plain words, the legacy shape */
    expect(
        runsMergedIntoText(
            const [PdfMarkRun(text: 'abc', italic: true)], 'XYZ'),
        isEmpty);
    expect(runsMergedIntoText(const [PdfMarkRun(text: 'hi')], 'hello'),
        isEmpty);
    /* the append inherits the last char, the prepend stays plain */
    final f = runsMergedIntoText(
        const [PdfMarkRun(text: 'a'), PdfMarkRun(text: 'b', bold: true)],
        'abc');
    expect(f.length, 2);
    expect(f[1].text, 'bc');
    expect(f[1].bold, isTrue);
    final g = runsMergedIntoText(
        const [PdfMarkRun(text: 'a'), PdfMarkRun(text: 'b', bold: true)],
        'Xab');
    expect(g.length, 2);
    expect(g[0].text, 'Xa');
    expect(g[0].bold, isFalse);
    /* the same words answer the same runs, the line breaks ride */
    final h = runsMergedIntoText(runs, 'Hello world 2x');
    expect(h.length, runs.length);
    expect(h[1].bold, isTrue);
    final i = runsMergedIntoText(
        const [PdfMarkRun(text: 'one\ntwo', underline: true)],
        'one\nTwo');
    expect(i.length, 1);
    expect(i[0].text, 'one\nTwo');
    expect(i[0].underline, isTrue);
  });

  test('the style delta splits the range at the boundaries', () {
    const runs = [
      PdfMarkRun(text: 'Hello '),
      PdfMarkRun(text: 'world', bold: true),
    ];
    /* bold over the first word: the run splits, the space keeps
       its plain style */
    final s1 = runsStyledInRange(runs, 0, 5,
        const PdfRunStyleDelta(bold: true));
    expect(plainTextOfRuns(s1), 'Hello world');
    expect(s1.length, 3);
    expect(s1[0].text, 'Hello');
    expect(s1[0].bold, isTrue);
    expect(s1[1].text, ' ');
    expect(s1[1].bold, isFalse);
    expect(s1[2].bold, isTrue);
    /* the whole range wears the ask, the adjacent folds join */
    final s2 = runsStyledInRange(runs, 0, 11, const PdfRunStyleDelta(
        underline: true, fontSize: 18, color: 0xff0000ff));
    expect(s2.length, 2);
    expect(s2[0].underline, isTrue);
    expect(s2[1].bold, isTrue);
    expect(s2[1].underline, isTrue);
    expect(s2[1].fontSize, 18);
    expect(s2[1].color, 0xff0000ff);
    /* unbolding the only styled run answers plain words */
    expect(
        runsStyledInRange(runs, 6, 11,
            const PdfRunStyleDelta(bold: false)),
        isEmpty);
    /* an empty range or an empty delta changes nothing */
    expect(runsStyledInRange(runs, 0, 0, const PdfRunStyleDelta(bold: true)),
        runs);
    expect(
        runsStyledInRange(runs, 0, 11, const PdfRunStyleDelta()),
        runs);
    /* a style spanning a line break splits the fragment */
    final j = runsStyledInRange(
        const [PdfMarkRun(text: 'one\ntwo', underline: true)], 2, 6,
        const PdfRunStyleDelta(bold: true));
    expect(j.length, 3);
    expect(j[1].text, 'e\ntw');
    expect(j[1].bold, isTrue);
    expect(j[1].underline, isTrue);
    expect(j[2].text, 'o');
    expect(j[2].bold, isFalse);
  });

  test('the tri-state reads the uniform style of the range', () {
    const runs = [
      PdfMarkRun(text: 'Hello '),
      PdfMarkRun(text: 'world', bold: true),
    ];
    /* the bold range answers true, the plain flags answer false */
    final t1 = runsStyleInRange(runs, 6, 11);
    expect(t1.bold, isTrue);
    expect(t1.italic, isFalse);
    expect(t1.underline, isFalse);
    expect(t1.strike, isFalse);
    expect(t1.fontSize, isNull);
    expect(t1.color, isNull);
    /* a range that mixes answers null */
    final t2 = runsStyleInRange(runs, 0, 11);
    expect(t2.bold, isNull);
    expect(t2.italic, isFalse);
    /* a mixed underline answers null, the plain flags false */
    final t3 = runsStyleInRange(
        const [PdfMarkRun(text: 'a', underline: true), PdfMarkRun(text: 'b')],
        0, 2);
    expect(t3.underline, isNull);
    expect(t3.bold, isFalse);
    /* an empty range answers the empty delta */
    expect(runsStyleInRange(runs, 0, 0).isEmpty, isTrue);
    /* the uniform size and colour answer their value */
    final t4 = runsStyleInRange(const [
      PdfMarkRun(text: 'ab', fontSize: 16, color: 0xff0000ff),
    ], 0, 2);
    expect(t4.fontSize, 16);
    expect(t4.color, 0xff0000ff);
  });
}
