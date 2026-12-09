/* Lot 287: the annotations of the v2 editor: the metadata module,
   the mark to annotation converter, the store of the overlay and
   the incremental write of the stamper.
   SPDX-License-Identifier: MIT. */

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_annot_meta.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_mark_annots.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_marks.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart';
import 'package:lestang_outils/pdf_editor_v2/model/marks_store.dart';
import 'package:lestang_outils/pdf_editor_v2/model/mark_runs.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pages_store.dart'
    show PageRef;

/* A one page file with one sticky note in its /Annots array ( the
   same builder as test/pdf_annots_test.dart ). */
Uint8List _onePage() {
  final bodies = <int, String>{
    1: '<< /Type /Catalog /Pages 2 0 R >>',
    2: '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    3: '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] '
        '/Contents 4 0 R /Annots [5 0 R] >>',
    4: '<< /Length 3 >>\nstream\nBT\nendstream',
    5: '<< /Type /Annot /Subtype /Text /Rect [10 10 50 30] '
        '/Contents (old note) /T (Olivier) /F 4 >>',
  };
  var out = '%PDF-1.4\n';
  final offsets = <int, int>{};
  for (final e in bodies.entries) {
    offsets[e.key] = out.length;
    out += '${e.key} 0 obj\n${e.value}\nendobj\n';
  }
  final xrefAt = out.length;
  out += 'xref\n0 6\n0000000000 65535 f \n';
  for (var n = 1; n <= 5; n++) {
    out += '${offsets[n]!.toString().padLeft(10, '0')} 00000 n \n';
  }
  out += 'trailer\n<< /Size 6 /Root 1 0 R >>\n';
  out += 'startxref\n$xrefAt\n%%EOF\n';
  return Uint8List.fromList(latin1.encode(out));
}

void main() {
  test('pdfAnnotDateTz writes the instant with its UTC offset', () {
    expect(pdfAnnotDateTz(DateTime.utc(2026, 12, 8, 0, 56)),
        "D:20261208005600+00'00'");
    final d = DateTime(2026, 12, 8, 1, 56, 0);
    final s = pdfAnnotDateTz(d);
    expect(
        RegExp(r"^D:[0-9]{14}[+-][0-9]{2}'[0-9]{2}'$").hasMatch(s), isTrue);
    final off = d.timeZoneOffset.abs();
    final sign = d.timeZoneOffset.isNegative ? '-' : '+';
    expect(
        s,
        endsWith(
            "$sign${off.inHours.toString().padLeft(2, '0')}'"
            "${(off.inMinutes % 60).toString().padLeft(2, '0')}'"));
  });

  test('the metadata bundle wears author, dates and a uuid name', () {
    final m = annotMeta(author: 'Olivier', now: DateTime.utc(2026, 12, 8));
    expect(m.author, 'Olivier');
    expect(m.created, startsWith('D:20261208'));
    expect(m.modified, m.created);
    final uuid = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}'
        r'-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
    expect(uuid.hasMatch(m.nm), isTrue);
  });

  test('the store walks add, undo, redo, erase, move and text', () {
    final s = MarksStore(author: 'Olivier');
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 0, y: 0, w: 30, h: 40));
    s.add(const PdfMarkModel(
        type: PdfMarkType.typewriter, page: 1, x: 50, y: 50, text: 'hi'));
    expect(s.count, 2);
    expect(s.selected, 1);
    expect(s.marks[0].author, 'Olivier');
    expect(s.marks[0].created, isNotNull);
    expect(s.updateSelectedText('hello'), isTrue);
    expect(s.marks[1].text, 'hello');
    expect(s.undo(), isTrue);
    expect(s.redo(), isTrue);
    expect(s.marks[1].text, 'hello');
    expect(s.moveSelected(2, 3), isTrue);
    expect(s.marks[1].x, 52);
    expect(s.eraseAt(10, 10), isTrue);
    expect(s.count, 1);
    expect(s.selected, -1);
  });

  test('the selection counts inside the page ( lot 295 )', () {
    final s = MarksStore(author: 'Olivier');
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 0, y: 0, w: 10, h: 10));
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 2, x: 0, y: 0, w: 10, h: 10));
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 5, y: 5, w: 10, h: 10));
    /* the last add selected the second mark of page 1 */
    expect(s.selected, 2);
    expect(s.selectedOnPage(1), 1);
    expect(s.selectedOnPage(2), -1);
    /* the overlay picks the first mark of page 2 by its local
       index, the store maps it to the global one */
    s.selectOnPage(2, 0);
    expect(s.selected, 1);
    expect(s.selectedOnPage(2), 0);
    s.selectOnPage(1, -1);
    expect(s.selected, -1);
    s.selectOnPage(9, 0);
    expect(s.selected, -1);
  });

  test('markFromDrag normalizes the box, a tremble leaves no mark', () {
    final m = markFromDrag(
        tool: 'rect', page: 1, x1: 50, y1: 60, x2: 10, y2: 20);
    expect(m, isNotNull);
    expect(m!.type, PdfMarkType.rect);
    expect(m.x, 10);
    expect(m.y, 20);
    expect(m.w, 40);
    expect(m.h, 40);
    expect(
        markFromDrag(tool: 'rect', page: 1, x1: 5, y1: 5, x2: 6, y2: 6),
        isNull);
  });

  test('the highlight wears yellow, the arrow snaps to the ray', () {
    final h = markFromDrag(
        tool: 'highlight', page: 1, x1: 0, y1: 0, x2: 20, y2: 10);
    expect(h!.color, kHighlightColor);
    final a =
        markFromDrag(tool: 'arrow', page: 1, x1: 0, y1: 0, x2: 10, y2: 1);
    expect(a!.type, PdfMarkType.arrow);
    expect(a.points[3], closeTo(0, 0.001));
    expect(
        markFromDrag(
            tool: 'freehand', page: 1, x1: 0, y1: 0, x2: 1, y2: 1,
            points: const [0, 0]),
        isNull);
    final f = markFromDrag(
        tool: 'freehand', page: 1, x1: 0, y1: 0, x2: 8, y2: 8,
        points: const [0, 0, 8, 8]);
    expect(f!.w, 8);
    expect(f.h, 8);
  });

  test('annotFromMark flips the frame and maps the subtypes', () {
    final meta =
        annotMeta(author: 'Olivier', now: DateTime.utc(2026, 12, 8, 0, 56));
    final r = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 30, h: 40),
        pageW: 200,
        pageH: 100,
        meta: meta);
    expect(r.subtype, PdfAnnotSubtype.square);
    expect(r.rect, [10, 40, 40, 80]);
    expect(r.author, 'Olivier');
    expect(r.created, "D:20261208005600+00'00'");
    expect(r.nm, isNotNull);
    expect(r.flags, 4);

    final a = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.arrow, page: 1, points: [0, 0, 50, 0]),
        pageW: 200, pageH: 100, meta: meta);
    expect(a.subtype, PdfAnnotSubtype.line);
    expect(a.line, [0, 100, 50, 100]);
    expect(a.lineEnds, ['None', 'OpenArrow']);

    final ink = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.freehand, page: 1, points: [0, 0, 10, 10]),
        pageW: 200, pageH: 100, meta: meta);
    expect(ink.subtype, PdfAnnotSubtype.ink);
    expect(ink.inkList, [
      [0, 100, 10, 90]
    ]);

    final h = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.highlight, page: 1, x: 5, y: 6, w: 20, h: 8),
        pageW: 200, pageH: 100, meta: meta);
    expect(h.subtype, PdfAnnotSubtype.highlight);
    expect(h.quadPoints, [5, 94, 25, 94, 5, 86, 25, 86]);

    final t = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.typewriter, page: 1, x: 7, y: 8, text: 'Bonjour'),
        pageW: 200, pageH: 100, meta: meta);
    expect(t.subtype, PdfAnnotSubtype.freeText);
    expect(t.contents, 'Bonjour');
  });

  test('a mark that wears its own metadata keeps it', () {
    const m = PdfMarkModel(
      type: PdfMarkType.rect,
      page: 1,
      x: 1,
      y: 2,
      w: 3,
      h: 4,
      author: 'Ada',
      created: "D:20260101000000+01'00'",
      modified: "D:20260102000000+01'00'",
    );
    final a = annotFromMark(m, pageW: 200, pageH: 100);
    expect(a.author, 'Ada');
    expect(a.created, "D:20260101000000+01'00'");
    expect(a.modified, "D:20260102000000+01'00'");
  });

  test('stampAnnots writes the annotation with metadata and appearance', () {
    final meta =
        annotMeta(author: 'Olivier', now: DateTime.utc(2026, 12, 8, 0, 56));
    final a = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 30, h: 40),
        pageW: 200,
        pageH: 100,
        meta: meta);
    final out = stampAnnots(_onePage(), [a]);
    final raw = latin1.decode(out);
    expect(raw, contains('/Subtype /Square'));
    expect(raw, contains('/T (Olivier)'));
    expect(raw, contains("/CreationDate (D:20261208005600+00'00')"));
    expect(raw, contains('/AP << /N'));
    final back = readAnnots(out);
    expect(back.length, 2);
    final sq = back.firstWhere((e) => e.subtype == PdfAnnotSubtype.square);
    expect(sq.author, 'Olivier');
    expect(sq.created, "D:20261208005600+00'00'");
    expect(sq.rect, [10, 40, 40, 80]);
  });

  test('the clipboard copies, cuts and pastes a mark ( lots 299 '
      'and 331 )', () {
    final s = MarksStore(author: 'Olivier');
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 2, x: 10, y: 10, w: 30, h: 40));
    final clip = s.copySelection();
    expect(clip, isNotNull);
    expect(s.paste(clip!), isTrue);
    expect(s.count, 2);
    /* the paste lands a step right and down, fresh metadata */
    expect(s.marks[1].x, 24);
    expect(s.marks[1].y, 20);
    expect(s.marks[1].author, 'Olivier');
    expect(s.marks[1].created, isNotNull);
    /* the second paste of the same clip steps again */
    s.selected = 0;
    expect(s.paste(clip), isTrue);
    expect(s.marks[2].x, 38);
    /* the cut copies then drops, undo brings the drop back */
    s.selected = 0;
    final cut = s.cutSelection();
    expect(cut, isNotNull);
    expect(s.count, 2);
    expect(s.undo(), isTrue);
    expect(s.count, 3);
    /* the paste walks its own undo entry */
    expect(s.paste(cut!, page: 5), isTrue);
    expect(s.marks.last.page, 5);
    expect(s.undo(), isTrue);
    expect(s.marks.last.page, 2);
    /* nothing selected: nothing copies */
    s.selected = -1;
    expect(s.copySelection(), isNull);
    expect(s.cutSelection(), isNull);
  });

  /* lot 331: the clip rides between the stores, the screen owns
     one clipboard for every document of the tabs */
  test('the clip travels between stores ( lot 331 )', () {
    final a = MarksStore(author: 'Anna');
    a.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 2, x: 10, y: 10, w: 30, h: 40));
    final b = MarksStore(author: 'Olivier');
    final clip = a.copySelection();
    expect(clip, isNotNull);
    /* the paste into the other store stamps the author of that
       store and lands the page the screen hands, the source
       keeps its mark untouched */
    expect(b.paste(clip!, page: 3), isTrue);
    expect(b.count, 1);
    expect(b.marks[0].author, 'Olivier');
    expect(b.marks[0].page, 3);
    expect(b.marks[0].x, 24);
    expect(a.count, 1);
    expect(a.marks[0].author, 'Anna');
  });

  /* lot 332: every op the store lands tells the screen, the
     unified history of the document pushes one step per op */
  test('every op of the store tells the listener ( lot 332 )', () {
    final heard = <int>[];
    final s = MarksStore(author: 'Olivier')..onOp = () => heard.add(1);
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 10, y: 10, w: 30, h: 40));
    expect(heard.length, 1);
    final clip = s.copySelection();
    expect(clip, isNotNull);
    expect(s.paste(clip!, page: 2), isTrue);
    expect(heard.length, 2);
    s.selected = 0;
    expect(s.cutSelection(), isNotNull);
    expect(heard.length, 3);
    /* the walk of the store moves an op between the stacks, it
       lands nothing: the listener stays silent */
    expect(s.undo(), isTrue);
    expect(s.undo(), isTrue);
    expect(heard.length, 3);
    expect(s.redo(), isTrue);
    expect(heard.length, 3);
    /* the restore of a step lands nothing either */
    s.restore(const []);
    expect(heard.length, 3);
    expect(s.count, 0);
  });

  test('the annotations wear the subject, the rich text and the '
      'intent ( lot 300 )', () {
    final marks = [
      const PdfMarkModel(
          type: PdfMarkType.typewriter,
          page: 1,
          x: 10, y: 10, w: 100, h: 30,
          text: 'hello',
          color: 0xff0000ff,
          fontSize: 12),
      const PdfMarkModel(
          type: PdfMarkType.arrow,
          page: 1,
          x: 10, y: 60, w: 80, h: 2,
          points: [10, 60, 90, 60]),
    ];
    final annots = annotsFromMarks(
      marks,
      const [
        [595.0, 842.0]
      ],
      author: 'Olivier',
      now: DateTime(2026, 12, 9),
      subjectOf: (t) =>
          t == PdfMarkType.typewriter ? 'Machine à écrire' : 'Flèche',
    );
    expect(annots[0].subj, 'Machine à écrire');
    expect(annots[0].richContents, contains('hello'));
    expect(annots[0].richContents, contains('<body'));
    expect(annots[0].defaultStyle, contains('font-size:12pt'));
    /* lot 310: the typewriter wears the intent and the border of
       the readers, Foxit and PDF-XChange stamp the same pair */
    expect(annots[0].intent, 'FreeTextTypewriter');
    expect(annots[1].intent, 'LineArrow');
    expect(annots[1].richContents, isNull);
    /* the file carries them: the stamped bytes hold the keys */
    final out = stampAnnots(_onePage(), annots);
    final raw = String.fromCharCodes(out);
    /* lot 304: the accented subject travels as the UTF-16BE of
       the metadata strings, the bytes walk as octal escapes */
    expect(raw, contains('/Subj (\\376\\377'));
    expect(raw, contains('/RC (<?xml'));
    expect(raw, contains('/DS (font-family:'));
    expect(raw, contains('/IT /FreeTextTypewriter'));
    expect(raw, contains('/BS << /W 0 >>'));
  });

  /* lot 300: the Ctrl selection of the overlay: the toggle, the
     multi copy/cut/paste, the batch undo and the group move */
  test('marks store: ctrl selection toggles, copies and pastes as a batch',
      () {
    final s = MarksStore(author: 'Olivier');
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 10, y: 10, w: 40, h: 20));
    s.add(const PdfMarkModel(
        type: PdfMarkType.ellipse, page: 1, x: 60, y: 10, w: 40, h: 20));
    s.selectOnPage(1, 0);
    s.toggleMultiOnPage(1, 1);
    /* the ctrl tap folds the primary into the group: the painter
       of page 1 frames both objects */
    expect(s.multiOnPage(1), {0, 1});
    final clip = s.copySelection();
    expect(clip, isNotNull);
    expect(s.paste(clip!, page: 1), true);
    /* both objects of the clip landed, one undo drops them both */
    expect(s.count, 4);
    expect(s.undo(), true);
    expect(s.count, 2);
    expect(s.redo(), true);
    expect(s.count, 4);
  });

  test('marks store: the ctrl cut of N objects is one undo op', () {
    final s = MarksStore(author: 'Olivier');
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 10, y: 10, w: 40, h: 20));
    s.add(const PdfMarkModel(
        type: PdfMarkType.ellipse, page: 1, x: 60, y: 10, w: 40, h: 20));
    s.selectOnPage(1, 0);
    s.toggleMultiOnPage(1, 1);
    expect(s.cutSelection(), isNotNull);
    expect(s.count, 0);
    expect(s.undo(), true);
    expect(s.count, 2);
  });

  test('marks store: one drag moves the whole ctrl selection as one op', () {
    final s = MarksStore(author: 'Olivier');
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 10, y: 10, w: 40, h: 20));
    s.add(const PdfMarkModel(
        type: PdfMarkType.ellipse, page: 1, x: 60, y: 10, w: 40, h: 20));
    s.selectOnPage(1, 0);
    s.toggleMultiOnPage(1, 1);
    s.beginGesture();
    expect(s.moveSelected(5, 5), true);
    expect(s.moveSelected(5, 5), true);
    s.endGesture();
    final marks = s.marks;
    expect(marks[0].x, 20);
    expect(marks[1].x, 70);
    /* the whole group drag lands as ONE op: one undo puts both
       objects back */
    expect(s.undo(), true);
    expect(s.marks[0].x, 10);
    expect(s.marks[1].x, 60);
  });

  test('marks store: a plain selection drops the ctrl set', () {
    final s = MarksStore(author: 'Olivier');
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 10, y: 10, w: 40, h: 20));
    s.add(const PdfMarkModel(
        type: PdfMarkType.ellipse, page: 1, x: 60, y: 10, w: 40, h: 20));
    /* after the adds the primary is the ellipse ( the last one ):
       the first ctrl tap folds it into the group with the rect */
    s.toggleMultiOnPage(1, 0);
    expect(s.multiOnPage(1), {0, 1});
    /* a ctrl tap on a mark of the group drops it out again */
    s.toggleMultiOnPage(1, 1);
    expect(s.multiOnPage(1), {0});
    s.selectOnPage(1, 0);
    expect(s.multiOnPage(1), isEmpty);
  });

  /* lot 311: the idempotent save. The legacy stampAnnots wrote
     over the seats of the pages without dropping the seats read
     by the older saves, the doubles of the KIP file landed this
     way: the save task reads every seat of the file itself and
     drops them all before writing the marks back, so a save on
     a save answers the same file, a fixpoint. */
  test('the save owns every seat, a save on a save never doubles', () {
    final annot = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.typewriter,
            page: 1,
            x: 10, y: 20, w: 100, h: 30,
            text: 'Bonjour'),
        pageW: 200,
        pageH: 100);
    /* the legacy save wrote its annot over the page without
       dropping the old sticky seat: two seats on one page */
    final legacy = stampAnnots(_onePage(), [annot], removeNums: const []);
    expect(readAnnotSeats(legacy).length, 2);
    /* the idempotent save reads the seats itself, drops them all
       ( the sticky seat too, the store owns every mark ) and
       writes the typewriter back exactly once */
    final saved = stampAnnotsSaveTask((legacy, [annot.toMap()], const {}));
    var seats = readAnnotSeats(saved);
    expect(seats.length, 1, reason: 'the old seats dropped, one mark back');
    expect(seats[0].value.subtype, PdfAnnotSubtype.freeText);
    expect(seats[0].value.contents, 'Bonjour');
    /* the save of the saved file answers the same shape: the
       walk is a fixpoint, no doubling ever grows again */
    final again = stampAnnotsSaveTask((saved, [annot.toMap()], const {}));
    seats = readAnnotSeats(again);
    expect(seats.length, 1);
    expect(seats[0].value.contents, 'Bonjour');
  });

  /* lot 311: the faithful paste. The legacy first-wins remap left
     a duplicated or pasted page empty, its marks never traveled:
     the plan walk maps EVERY seat a page owns. */
  test('remapPagesOfPlan carries the marks to every occurrence', () {
    final s = MarksStore(author: 'Olivier');
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 5, y: 5, w: 10, h: 10));
    s.add(const PdfMarkModel(
        type: PdfMarkType.typewriter, page: 2, x: 1, y: 2, text: 'Bonjour'));
    s.add(const PdfMarkModel(
        type: PdfMarkType.ellipse, page: 9, x: 0, y: 0, w: 4, h: 4));
    /* the plan duplicates page 1 and keeps page 2, page 9 walks
       out of the document with the ellipse on it */
    s.remapPagesOfPlan(const [
      PageRef(0, 1, 0),
      PageRef(0, 1, 0),
      PageRef(0, 2, 0),
    ]);
    /* the rect landed on BOTH copies of page 1, the typewriter
       walked to its new seat, the ellipse dropped with its page */
    expect(s.count, 3);
    expect(s.marks[0].page, 1);
    expect(s.marks[1].page, 2);
    expect(s.marks[1].type, PdfMarkType.rect);
    expect(s.marks[2].page, 3);
    expect(s.marks[2].text, 'Bonjour');
    /* the metadata rides along on every copy */
    expect(s.marks[1].created, s.marks[0].created);
    expect(s.marks[2].author, 'Olivier');
    /* the indices of the undo stack point into a list that no
       longer exists: the walk empties the stacks */
    expect(s.undo(), isFalse);
  });

  /* lot 311: the deep copy the undo snapshots of the page
     operations own */
  test('cloneMark copies every field, the points own a fresh list', () {
    const m = PdfMarkModel(
        type: PdfMarkType.freehand,
        page: 2,
        x: 1, y: 2, w: 3, h: 4,
        points: [5, 6],
        text: 'hello',
        author: 'Ada');
    final c = m.cloneMark();
    expect(c.type, PdfMarkType.freehand);
    expect(c.page, 2);
    expect(c.points, [5, 6]);
    expect(identical(c.points, m.points), isFalse);
    expect(c.text, 'hello');
    expect(c.author, 'Ada');
  });

  /* lot 316: the format bar of the inline editor styles a range
     of the words, the words of the editor commit inside the same
     ask, ONE undo op lands the whole walk ( the cases answer the
     Python simulation of the lot ) */
  test('the store styles a range of the words in one undo op', () {
    final s = MarksStore(author: 'Olivier');
    s.add(const PdfMarkModel(
        type: PdfMarkType.typewriter,
        page: 1,
        x: 0, y: 0, w: 100, h: 20,
        text: 'Hello world'));
    expect(s.selected, 0);
    /* bold over the first word, the rest stays plain */
    expect(
        s.styleSelectedText('Hello world', 0, 5,
            const PdfRunStyleDelta(bold: true)),
        isTrue);
    expect(s.marks[0].text, 'Hello world');
    expect(s.marks[0].runs.length, 2);
    expect(s.marks[0].runs[0].text, 'Hello');
    expect(s.marks[0].runs[0].bold, isTrue);
    expect(s.marks[0].runs[1].bold, isFalse);
    /* ONE undo op lands the whole ask */
    expect(s.undo(), isTrue);
    expect(s.marks[0].runs, isEmpty);
    expect(s.redo(), isTrue);
    expect(s.marks[0].runs[0].bold, isTrue);
    /* the words of the editor commit inside the same ask: the
       typed words inherit the style of the char before the caret */
    expect(
        s.styleSelectedText('Hello world!', 11, 12,
            const PdfRunStyleDelta(underline: true)),
        isTrue);
    expect(s.marks[0].text, 'Hello world!');
    expect(s.marks[0].runs.length, 3);
    expect(s.marks[0].runs[1].text, ' world');
    expect(s.marks[0].runs[1].underline, isFalse);
    expect(s.marks[0].runs[2].text, '!');
    expect(s.marks[0].runs[2].underline, isTrue);
    /* an empty delta or no selection answers false */
    expect(
        s.styleSelectedText(
            'Hello world!', 0, 1, const PdfRunStyleDelta()),
        isFalse);
    s.selected = -1;
    expect(
        s.styleSelectedText(
            'Hello world!', 0, 1, const PdfRunStyleDelta(bold: true)),
        isFalse);
  });
}
